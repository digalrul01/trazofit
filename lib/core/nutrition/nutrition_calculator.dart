import '../models/app_models.dart';

/// Core energy expenditure and macronutrient conversion calculations.
abstract final class NutritionCalculator {
  static const int kcalPerProteinGram = 4;
  static const int kcalPerCarbGram = 4;
  static const int kcalPerFatGram = 9;

  /// Computes Basal Metabolic Rate (MB / BMR) in kcal/day using Mifflin-St Jeor (1990).
  static double calculateBmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required Sex sex,
  }) {
    final sexConstant = switch (sex) {
      Sex.male => 5.0,
      Sex.female => -161.0,
      Sex.other => -78.0,
    };
    return (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + sexConstant;
  }

  /// Maps daily non-gym activity level and weekly training days into a single
  /// unified PAL factor in `[1.20, 1.90]` without double-counting exercise energy.
  static double calculateActivityFactor(
    ActivityLevel dailyActivity,
    int trainingDaysPerWeek,
  ) {
    final baseDailyFactor = switch (dailyActivity) {
      ActivityLevel.sedentary => 1.20,
      ActivityLevel.light => 1.32,
      ActivityLevel.moderate => 1.45,
      ActivityLevel.high => 1.58,
      ActivityLevel.athlete => 1.72,
    };
    final clampedDays = trainingDaysPerWeek.clamp(0, 6);
    final combined = baseDailyFactor + (clampedDays * 0.03);
    return combined.clamp(1.20, 1.90);
  }

  /// Computes Total Daily Energy Expenditure (GET / TDEE) = BMR * activityFactor.
  static double calculateTdee({
    required double bmr,
    required double activityFactor,
  }) {
    return bmr * activityFactor;
  }

  /// Computes total kcal from macronutrient grams (`4/4/9`).
  static int caloriesFromMacros({
    required int proteinG,
    required int carbsG,
    required int fatG,
  }) {
    return (proteinG * kcalPerProteinGram) +
        (carbsG * kcalPerCarbGram) +
        (fatG * kcalPerFatGram);
  }

  /// Distributes [dailyGoalCalories] across [MealType] slots so their sum
  /// strictly equals `dailyGoalCalories` (100%, never >100%).
  /// [MealType.extra] stays flexible (0 kcal target) outside the fixed split.
  static Map<MealType, int> mealCalorieTargets(int dailyGoalCalories) {
    if (dailyGoalCalories <= 0) {
      return {
        for (final type in MealType.values) type: 0,
      };
    }
    final breakfast = (dailyGoalCalories * 0.25).round();
    final snacks = (dailyGoalCalories * 0.15).round();
    final dinner = (dailyGoalCalories * 0.25).round();
    final lunch = dailyGoalCalories - breakfast - snacks - dinner;
    return {
      MealType.breakfast: breakfast,
      MealType.lunch: lunch < 0 ? 0 : lunch,
      MealType.snacks: snacks,
      MealType.dinner: dinner,
      MealType.extra: 0,
    };
  }
}
