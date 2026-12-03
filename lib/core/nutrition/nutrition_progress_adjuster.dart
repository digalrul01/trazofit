import 'dart:math';

import '../formatting/app_number_format.dart';
import '../models/app_models.dart';
import 'nutrition_calculator.dart';
import 'nutrition_recommendations.dart';

/// Weekly average weight summary for one calendar week with >= 2 weigh-ins.
class WeeklyWeightAverage {
  const WeeklyWeightAverage({
    required this.weekStart,
    required this.weekKey,
    required this.meanWeightKg,
    required this.sampleCount,
  });

  final DateTime weekStart;
  final String weekKey;
  final double meanWeightKg;
  final int sampleCount;
}

/// Moderate calorie adjustment recommendation derived from multi-week weight trends.
class NutritionProgressSuggestion {
  const NutritionProgressSuggestion({
    required this.calorieDelta,
    required this.suggestedGoal,
    required this.observedKgPerWeek,
    required this.weeksAnalyzed,
    required this.latestWeekKey,
    required this.reasonEs,
    required this.reasonEn,
  });

  final int calorieDelta;
  final NutritionGoal suggestedGoal;
  final double observedKgPerWeek;
  final int weeksAnalyzed;
  final String latestWeekKey;
  final String reasonEs;
  final String reasonEn;
}

/// Evaluates 2–3 week average weight trends (never isolated single weigh-ins)
/// and proposes moderate `±100` to `±200 kcal` adjustments when off-pace.
abstract final class NutritionProgressAdjuster {
  static const int minWeighInsPerWeek = 2;
  static const int minValidWeeks = 2;

  /// Groups [bodyMetrics] by Monday-start calendar week and filters out weeks
  /// with fewer than [minWeighInsPerWeek] weigh-ins.
  static List<WeeklyWeightAverage> weeklyAverages(List<BodyMetric> metrics) {
    final buckets = <DateTime, List<double>>{};
    for (final metric in metrics) {
      if (metric.weightKg <= 0) continue;
      final parsed = DateTime.tryParse(metric.day.trim());
      if (parsed == null) continue;
      final dateOnly = DateTime.utc(parsed.year, parsed.month, parsed.day);
      final monday = dateOnly.subtract(Duration(days: dateOnly.weekday - 1));
      buckets.putIfAbsent(monday, () => []).add(metric.weightKg);
    }

    final result = <WeeklyWeightAverage>[];
    for (final entry in buckets.entries) {
      if (entry.value.length < minWeighInsPerWeek) continue;
      final mean = entry.value.reduce((a, b) => a + b) / entry.value.length;
      final monday = entry.key;
      final key =
          '${monday.year.toString().padLeft(4, '0')}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
      result.add(
        WeeklyWeightAverage(
          weekStart: monday,
          weekKey: key,
          meanWeightKg: mean,
          sampleCount: entry.value.length,
        ),
      );
    }
    result.sort((a, b) => a.weekStart.compareTo(b.weekStart));
    return result;
  }

  /// Returns expected weekly weight change bounds `(minKgPerWeek, maxKgPerWeek)`.
  static ({double minKgPerWeek, double maxKgPerWeek}) expectedWeeklyRange({
    required FitnessGoal goal,
    required GoalPace pace,
    required double referenceWeightKg,
  }) {
    final w = referenceWeightKg > 0 ? referenceWeightKg : 75.0;
    return switch (goal) {
      FitnessGoal.fatLoss || FitnessGoal.bikini => switch (pace) {
          GoalPace.gentle => (
              minKgPerWeek: -0.0055 * w,
              maxKgPerWeek: -0.0015 * w,
            ),
          GoalPace.moderate => (
              minKgPerWeek: -0.0085 * w,
              maxKgPerWeek: -0.0025 * w,
            ),
          GoalPace.aggressive => (
              minKgPerWeek: -0.0115 * w,
              maxKgPerWeek: -0.0040 * w,
            ),
        },
      FitnessGoal.maintenance || FitnessGoal.recomposition => (
          minKgPerWeek: -0.25,
          maxKgPerWeek: 0.25,
        ),
      FitnessGoal.bulk => switch (pace) {
          GoalPace.gentle => (
              minKgPerWeek: 0.0010 * w,
              maxKgPerWeek: 0.0040 * w,
            ),
          GoalPace.moderate || GoalPace.aggressive => (
              minKgPerWeek: 0.0015 * w,
              maxKgPerWeek: 0.0055 * w,
            ),
        },
    };
  }

  /// Returns a moderate adjustment suggestion (`±100` to `±200 kcal`) or `null`
  /// when data is insufficient, progress is on track, or `goal.isCustom == true`.
  static NutritionProgressSuggestion? evaluate({
    required List<BodyMetric> bodyMetrics,
    required UserProfile? profile,
    required NutritionGoal goal,
    DateTime? now,
  }) {
    if (profile == null || goal.isCustom) {
      return null;
    }
    final validWeeks = weeklyAverages(bodyMetrics);
    if (validWeeks.length < minValidWeeks) {
      return null;
    }

    final window = validWeeks.length > 3
        ? validWeeks.sublist(validWeeks.length - 3)
        : validWeeks;
    final first = window.first;
    final last = window.last;
    final spanWeeks =
        max(1, (last.weekStart.difference(first.weekStart).inDays / 7).round());
    final observedKgPerWeek =
        (last.meanWeightKg - first.meanWeightKg) / spanWeeks;

    final range = expectedWeeklyRange(
      goal: profile.goal,
      pace: profile.goalPace,
      referenceWeightKg: first.meanWeightKg,
    );

    if (observedKgPerWeek >= range.minKgPerWeek &&
        observedKgPerWeek <= range.maxKgPerWeek) {
      return null;
    }

    final int calorieDelta;
    final String reasonEs;
    final String reasonEn;
    final weeksText = '${window.length}';
    final rateStr =
        '${observedKgPerWeek >= 0 ? '+' : ''}${formatLocaleDecimal(observedKgPerWeek, decimals: 2, isEnglish: false)} kg/sem';
    final rateStrEn =
        '${observedKgPerWeek >= 0 ? '+' : ''}${formatLocaleDecimal(observedKgPerWeek, decimals: 2, isEnglish: true)} kg/wk';

    if (observedKgPerWeek > range.maxKgPerWeek) {
      final excess = observedKgPerWeek - range.maxKgPerWeek;
      calorieDelta = excess > 0.30 ? -200 : -150;
      reasonEs = profile.goal == FitnessGoal.fatLoss ||
              profile.goal == FitnessGoal.bikini
          ? 'Tu media semanal de peso ($rateStr en $weeksText semanas) baja más despacio de lo previsto.'
          : 'Tu peso sube por encima del ritmo objetivo ($rateStr en $weeksText semanas).';
      reasonEn = profile.goal == FitnessGoal.fatLoss ||
              profile.goal == FitnessGoal.bikini
          ? 'Your weekly average weight ($rateStrEn over $weeksText weeks) is dropping slower than planned.'
          : 'Your weight is rising faster than your target pace ($rateStrEn over $weeksText weeks).';
    } else {
      final shortfall = range.minKgPerWeek - observedKgPerWeek;
      calorieDelta = shortfall > 0.30 ? 200 : 150;
      reasonEs = profile.goal == FitnessGoal.bulk
          ? 'Tu media semanal ($rateStr en $weeksText semanas) está por debajo del ritmo de volumen.'
          : 'Tu media semanal ($rateStr en $weeksText semanas) baja más rápido de lo previsto.';
      reasonEn = profile.goal == FitnessGoal.bulk
          ? 'Your weekly average ($rateStrEn over $weeksText weeks) is below your lean bulk pace.'
          : 'Your weekly average ($rateStrEn over $weeksText weeks) is dropping faster than planned.';
    }

    final nextCalories = max(1000, goal.calories + calorieDelta);
    final nextFatG = max(
      15,
      ((nextCalories * NutritionRecommendations.efsaFatEnergyShare) /
              NutritionCalculator.kcalPerFatGram)
          .round(),
    );
    final remainingKcal = nextCalories -
        (goal.proteinG * NutritionCalculator.kcalPerProteinGram) -
        (nextFatG * NutritionCalculator.kcalPerFatGram);
    final nextCarbsG = max(
      0,
      (remainingKcal / NutritionCalculator.kcalPerCarbGram).round(),
    );

    final suggestedGoal = goal.copyWith(
      calories: nextCalories,
      fatG: nextFatG,
      carbsG: nextCarbsG,
      isCustom: false,
      audit: goal.audit != null
          ? NutritionAudit(
              formula: goal.audit!.formula,
              algorithmVersion: goal.audit!.algorithmVersion,
              calculatedAt: (now ?? DateTime.now()).toUtc(),
              bmr: goal.audit!.bmr,
              tdee: goal.audit!.tdee,
              activityFactor: goal.audit!.activityFactor,
              calorieAdjustmentPct: goal.audit!.tdee > 0
                  ? (nextCalories - goal.audit!.tdee) / goal.audit!.tdee
                  : goal.audit!.calorieAdjustmentPct,
              bmi: goal.audit!.bmi,
              usedAdjustedProteinWeight: goal.audit!.usedAdjustedProteinWeight,
              proteinReferenceWeightKg: goal.audit!.proteinReferenceWeightKg,
              proteinMultiplierGPerKg: goal.audit!.proteinMultiplierGPerKg,
              inputs: goal.audit!.inputs,
            )
          : NutritionRecommendations.calculate(profile, now: now).audit,
    );

    return NutritionProgressSuggestion(
      calorieDelta: calorieDelta,
      suggestedGoal: suggestedGoal,
      observedKgPerWeek: observedKgPerWeek,
      weeksAnalyzed: window.length,
      latestWeekKey: last.weekKey,
      reasonEs: reasonEs,
      reasonEn: reasonEn,
    );
  }
}
