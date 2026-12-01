import 'dart:math';

import '../models/app_models.dart';
import 'nutrition_calculator.dart';

/// Translates user profile data into calorie, protein, fat, carb, and water targets
/// with full formula traceability (`NutritionAudit`).
abstract final class NutritionRecommendations {
  static const String formulaId = 'mifflin_st_jeor';
  static const String algorithmVersion = '2.0.0';
  static const double efsaFatEnergyShare = 0.25;

  /// Returns the relative calorie percentage adjustment applied on top of TDEE
  /// for the given [goal] and [pace].
  static double calorieAdjustmentPercentage(FitnessGoal goal, GoalPace pace) {
    return switch (goal) {
      FitnessGoal.fatLoss || FitnessGoal.bikini => switch (pace) {
          GoalPace.gentle => -0.10,
          GoalPace.moderate => -0.15,
          GoalPace.aggressive => -0.20,
        },
      FitnessGoal.maintenance => 0.0,
      FitnessGoal.recomposition => switch (pace) {
          GoalPace.gentle => 0.0,
          GoalPace.moderate => -0.05,
          GoalPace.aggressive => -0.10,
        },
      FitnessGoal.bulk => switch (pace) {
          GoalPace.gentle => 0.10,
          GoalPace.moderate || GoalPace.aggressive => 0.15,
        },
    };
  }

  /// Computes Body Mass Index (`kg / m^2`).
  static double calculateBmi({
    required double weightKg,
    required double heightCm,
  }) {
    final heightM = heightCm / 100.0;
    if (heightM <= 0 || weightKg <= 0) return 0.0;
    return weightKg / (heightM * heightM);
  }

  /// Computes reference weight for protein dosing.
  /// If BMI >= 30, uses adjusted body weight: `refWeight + 0.4 * (weight - refWeight)`
  /// where `refWeight = 25 * heightM^2`.
  static ({double referenceWeightKg, double bmi, bool adjusted})
      proteinReferenceWeight({
    required double weightKg,
    required double heightCm,
  }) {
    final heightM = heightCm / 100.0;
    final bmi = calculateBmi(weightKg: weightKg, heightCm: heightCm);
    if (bmi >= 30.0 && heightM > 0) {
      final refWeight = 25.0 * heightM * heightM;
      final adjustedWeight = refWeight + 0.4 * (weightKg - refWeight);
      return (referenceWeightKg: adjustedWeight, bmi: bmi, adjusted: true);
    }
    return (referenceWeightKg: weightKg, bmi: bmi, adjusted: false);
  }

  /// Protein target in `g/kg`:
  /// - `1.4 g/kg` for 0–1 training days/week
  /// - `2.0 g/kg` for deficit with >= 2 training days/week
  /// - `1.8 g/kg` for bulk/maintenance with >= 2 training days/week
  static double proteinMultiplierGPerKg({
    required FitnessGoal goal,
    required int trainingDaysPerWeek,
  }) {
    if (trainingDaysPerWeek <= 1) {
      return 1.4;
    }
    final isDeficit = goal == FitnessGoal.fatLoss ||
        goal == FitnessGoal.bikini ||
        goal == FitnessGoal.recomposition;
    return isDeficit ? 2.0 : 1.8;
  }

  /// Generates a complete recommended [NutritionGoal] including [NutritionAudit].
  static NutritionGoal calculate(UserProfile profile, {DateTime? now}) {
    final timestamp = (now ?? DateTime.now()).toUtc();
    final bmr = NutritionCalculator.calculateBmr(
      weightKg: profile.weightKg,
      heightCm: profile.heightCm,
      age: profile.age,
      sex: profile.sex,
    );
    final activityFactor = NutritionCalculator.calculateActivityFactor(
      profile.activityLevel,
      profile.trainingDaysPerWeek,
    );
    final tdee = NutritionCalculator.calculateTdee(
      bmr: bmr,
      activityFactor: activityFactor,
    );
    final adjustmentPct =
        calorieAdjustmentPercentage(profile.goal, profile.goalPace);
    final targetCalories =
        max(800, (tdee * (1.0 + adjustmentPct)).round());

    final weightRef = proteinReferenceWeight(
      weightKg: profile.weightKg,
      heightCm: profile.heightCm,
    );
    final proteinPerKg = proteinMultiplierGPerKg(
      goal: profile.goal,
      trainingDaysPerWeek: profile.trainingDaysPerWeek,
    );
    final proteinG = max(20, (weightRef.referenceWeightKg * proteinPerKg).round());

    // Fats: 25% of target calories (EFSA 20–35% acceptable macronutrient range).
    final fatG = max(
      15,
      ((targetCalories * efsaFatEnergyShare) /
              NutritionCalculator.kcalPerFatGram)
          .round(),
    );

    // Remaining calories allocated to carbs (>= 0).
    final remainingKcal = targetCalories -
        (proteinG * NutritionCalculator.kcalPerProteinGram) -
        (fatG * NutritionCalculator.kcalPerFatGram);
    final carbsG = max(
      0,
      (remainingKcal / NutritionCalculator.kcalPerCarbGram).round(),
    );

    final waterMl = max(
      1800,
      (profile.weightKg * 35 + profile.trainingDaysPerWeek * 250).round(),
    );

    final audit = NutritionAudit(
      formula: formulaId,
      algorithmVersion: algorithmVersion,
      calculatedAt: timestamp,
      bmr: bmr.roundToDouble(),
      tdee: tdee.roundToDouble(),
      activityFactor: activityFactor,
      calorieAdjustmentPct: adjustmentPct,
      bmi: double.parse(weightRef.bmi.toStringAsFixed(2)),
      usedAdjustedProteinWeight: weightRef.adjusted,
      proteinReferenceWeightKg:
          double.parse(weightRef.referenceWeightKg.toStringAsFixed(2)),
      proteinMultiplierGPerKg: proteinPerKg,
      inputs: NutritionAuditInputs(
        weightKg: profile.weightKg,
        heightCm: profile.heightCm,
        age: profile.age,
        sex: profile.sex,
        activityLevel: profile.activityLevel,
        trainingDaysPerWeek: profile.trainingDaysPerWeek,
        goal: profile.goal,
        goalPace: profile.goalPace,
      ),
    );

    return NutritionGoal(
      calories: targetCalories,
      proteinG: proteinG,
      fatG: fatG,
      carbsG: carbsG,
      waterMl: waterMl,
      isCustom: false,
      audit: audit,
    );
  }

  /// Preserves manual user overrides (`isCustom == true`) unless explicitly recalculated.
  static NutritionGoal recommendIfAllowed({
    required UserProfile profile,
    required NutritionGoal currentGoal,
    DateTime? now,
  }) {
    if (currentGoal.isCustom) {
      return currentGoal;
    }
    return calculate(profile, now: now);
  }
}
