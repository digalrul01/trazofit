import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/nutrition/nutrition_engine.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/presentation/pages/nutrition_page.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';

class _EngineTestController extends StateNotifier<AppState>
    implements TrazofitController {
  _EngineTestController(super.initialState);

  NutritionProgressSuggestion? appliedSuggestion;
  String? dismissedKey;

  @override
  Future<void> applyWeeklyNutritionSuggestion(
    NutritionProgressSuggestion suggestion,
  ) async {
    appliedSuggestion = suggestion;
    state = state.copyWith(
      nutritionGoal: suggestion.suggestedGoal,
      dismissedNutritionSuggestionKey: suggestion.latestWeekKey,
    );
  }

  @override
  Future<void> dismissWeeklyNutritionSuggestion(String weekKey) async {
    dismissedKey = weekKey;
    state = state.copyWith(dismissedNutritionSuggestionKey: weekKey);
  }

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) => const FoodMacroTotals(
        calories: 1400,
        proteinG: 110,
        carbsG: 140,
        fatG: 45,
      );

  @override
  List<FoodLogEntry> foodLogsForDay(DateTime date) => const [];

  @override
  int waterForDay(DateTime date) => 1000;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserProfile _profile({
  Sex sex = Sex.male,
  int age = 30,
  double weightKg = 75.0,
  double heightCm = 175.0,
  ActivityLevel activityLevel = ActivityLevel.moderate,
  int trainingDays = 4,
  FitnessGoal goal = FitnessGoal.fatLoss,
  GoalPace pace = GoalPace.moderate,
}) {
  return UserProfile(
    id: 'test-user',
    email: 'test@trazofit.local',
    displayName: 'Test Athlete',
    username: 'test_athlete',
    bio: '',
    photoUrl: '',
    sex: sex,
    age: age,
    heightCm: heightCm,
    weightKg: weightKg,
    goal: goal,
    goalPace: pace,
    level: TrainingLevel.intermediate,
    activityLevel: activityLevel,
    trainingDaysPerWeek: trainingDays,
    trainingTime: '18:00',
    isPrivate: true,
    onboardingCompleted: true,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('NutritionCalculator', () {
    test('computes exact Mifflin-St Jeor BMR for male and female', () {
      final maleBmr = NutritionCalculator.calculateBmr(
        weightKg: 80,
        heightCm: 180,
        age: 30,
        sex: Sex.male,
      );
      final femaleBmr = NutritionCalculator.calculateBmr(
        weightKg: 60,
        heightCm: 165,
        age: 28,
        sex: Sex.female,
      );

      // 10*80 + 6.25*180 - 5*30 + 5 = 800 + 1125 - 150 + 5 = 1780
      expect(maleBmr, closeTo(1780.0, 0.01));
      // 10*60 + 6.25*165 - 5*28 - 161 = 600 + 1031.25 - 140 - 161 = 1330.25
      expect(femaleBmr, closeTo(1330.25, 0.01));
    });

    test('maps daily activity + training days into single [1.20, 1.90] factor',
        () {
      expect(
        NutritionCalculator.calculateActivityFactor(ActivityLevel.sedentary, 0),
        1.20,
      );
      expect(
        NutritionCalculator.calculateActivityFactor(ActivityLevel.athlete, 7),
        1.90,
      );

      for (final level in ActivityLevel.values) {
        for (var days = 0; days <= 7; days++) {
          final f = NutritionCalculator.calculateActivityFactor(level, days);
          expect(f, inInclusiveRange(1.20, 1.90));
        }
      }
    });
  });

  group('NutritionRecommendations', () {
    test('applies exact goal/pace percentages, EFSA 25% fat and protein tiers',
        () {
      final lowDays = NutritionRecommendations.calculate(
        _profile(trainingDays: 1, goal: FitnessGoal.maintenance),
      );
      expect(lowDays.audit!.proteinMultiplierGPerKg, 1.4);
      expect(lowDays.audit!.calorieAdjustmentPct, 0.0);

      final bulkMod = NutritionRecommendations.calculate(
        _profile(
          trainingDays: 4,
          goal: FitnessGoal.bulk,
          pace: GoalPace.moderate,
        ),
      );
      expect(bulkMod.audit!.proteinMultiplierGPerKg, 1.8);
      expect(bulkMod.audit!.calorieAdjustmentPct, 0.15);

      final cutAggressive = NutritionRecommendations.calculate(
        _profile(
          trainingDays: 4,
          goal: FitnessGoal.fatLoss,
          pace: GoalPace.aggressive,
        ),
      );
      expect(cutAggressive.audit!.proteinMultiplierGPerKg, 2.0);
      expect(cutAggressive.audit!.calorieAdjustmentPct, -0.20);
      expect(cutAggressive.calories, (cutAggressive.audit!.tdee * 0.80).round());
      // EFSA 25% fats rule
      expect(
        cutAggressive.fatG,
        ((cutAggressive.calories * 0.25) / 9.0).round(),
      );
    });

    test('applies BMI >= 30 adjusted weight rule (90 kg & 169 cm)', () {
      // IMC = 90 / (1.69^2) = 31.51 >= 30
      // pesoRef = 25 * 1.69^2 = 71.4025
      // pesoAjustado = 71.4025 + 0.4 * (90 - 71.4025) = 78.8415
      final p = _profile(
        weightKg: 90,
        heightCm: 169,
        age: 32,
        sex: Sex.male,
        trainingDays: 3,
        goal: FitnessGoal.fatLoss,
        pace: GoalPace.moderate,
      );
      final goal = NutritionRecommendations.calculate(p);

      expect(goal.audit, isNotNull);
      expect(goal.audit!.formula, 'mifflin_st_jeor');
      expect(goal.audit!.algorithmVersion, '2.0.0');
      expect(goal.audit!.usedAdjustedProteinWeight, isTrue);
      expect(goal.audit!.proteinReferenceWeightKg, closeTo(78.84, 0.02));
      expect(goal.proteinG, (78.8415 * 2.0).round());

      // Round-trip audit in NutritionGoal JSON (Isar/Supabase payload parity)
      final roundTrip = NutritionGoal.fromJson(goal.toJson());
      expect(roundTrip.audit?.formula, 'mifflin_st_jeor');
      expect(roundTrip.audit?.usedAdjustedProteinWeight, isTrue);
      expect(roundTrip.audit?.inputs.goalPace, GoalPace.moderate);
    });

    test('never overwrites manual targets when isCustom == true', () {
      final p = _profile(weightKg: 82, goal: FitnessGoal.bulk);
      const custom = NutritionGoal(
        calories: 3100,
        proteinG: 200,
        carbsG: 360,
        fatG: 90,
        waterMl: 3500,
        isCustom: true,
      );
      final res = NutritionRecommendations.recommendIfAllowed(
        profile: p,
        currentGoal: custom,
      );
      expect(res.calories, 3100);
      expect(res.proteinG, 200);
      expect(res.isCustom, isTrue);
    });
  });

  group('NutritionProgressAdjuster', () {
    test('returns null when weeks have < 2 weigh-ins (isolated weigh-ins ignored)',
        () {
      final profile = _profile(goal: FitnessGoal.fatLoss, pace: GoalPace.moderate);
      final goal = NutritionRecommendations.calculate(profile);
      final isolated = const [
        BodyMetric(day: '2026-04-06', weightKg: 80.0), // 1 weigh-in W1
        BodyMetric(day: '2026-04-13', weightKg: 82.0), // 1 weigh-in W2
        BodyMetric(day: '2026-04-20', weightKg: 84.0), // 1 weigh-in W3
      ];

      expect(
        NutritionProgressAdjuster.evaluate(
          bodyMetrics: isolated,
          profile: profile,
          goal: goal,
        ),
        isNull,
      );
    });

    test('suggests moderate calorie adjustment after 2-3 deviated weeks', () {
      final profile = _profile(
        weightKg: 80.0,
        goal: FitnessGoal.fatLoss,
        pace: GoalPace.moderate,
      );
      final goal = NutritionRecommendations.calculate(profile);

      // 3 calendar weeks with >= 2 weigh-ins each where weight did not drop
      final stalledMetrics = const [
        BodyMetric(day: '2026-04-06', weightKg: 80.1),
        BodyMetric(day: '2026-04-09', weightKg: 79.9), // W1 avg: 80.0
        BodyMetric(day: '2026-04-13', weightKg: 80.1),
        BodyMetric(day: '2026-04-16', weightKg: 80.1), // W2 avg: 80.1
        BodyMetric(day: '2026-04-20', weightKg: 80.3),
        BodyMetric(day: '2026-04-23', weightKg: 80.1), // W3 avg: 80.2
      ];

      final suggestion = NutritionProgressAdjuster.evaluate(
        bodyMetrics: stalledMetrics,
        profile: profile,
        goal: goal,
      );
      expect(suggestion, isNotNull);
      expect(suggestion!.calorieDelta, inInclusiveRange(-200, -100));
      expect(suggestion.suggestedGoal.calories, goal.calories + suggestion.calorieDelta);
      expect(suggestion.weeksAnalyzed, 3);

      // Does not suggest if isCustom == true
      final suppressedCustom = NutritionProgressAdjuster.evaluate(
        bodyMetrics: stalledMetrics,
        profile: profile,
        goal: goal.copyWith(isCustom: true),
      );
      expect(suppressedCustom, isNull);
    });
  });

  testWidgets('ProfilePage opens ¿Cómo se calcula? modal with sources & disclaimer',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final profile = _profile(
      weightKg: 90,
      heightCm: 169,
      goal: FitnessGoal.fatLoss,
      pace: GoalPace.moderate,
    );
    final goal = NutritionRecommendations.calculate(profile);
    final controller = _EngineTestController(
      AppState.seeded().copyWith(profile: profile, nutritionGoal: goal),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [trazofitControllerProvider.overrideWith((_) => controller)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          localizationsDelegates: const [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('es'), Locale('en')],
          home: const ProfilePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('¿Cómo se calcula?'));
    await tester.pumpAndSettle();

    expect(find.text('¿Cómo se calculan tus objetivos?'), findsOneWidget);
    expect(find.textContaining('NICE NG246'), findsOneWidget);
    expect(find.textContaining('ISSN Position Stand'), findsOneWidget);
    expect(find.textContaining('EFSA'), findsOneWidget);
    expect(
      find.textContaining('estimación inicial orientativa'),
      findsOneWidget,
    );
  });

  testWidgets('NutritionPage shows weekly adjustment card with Apply/Dismiss',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final profile = _profile(
      weightKg: 80,
      goal: FitnessGoal.fatLoss,
      pace: GoalPace.moderate,
    );
    final goal = NutritionRecommendations.calculate(profile);
    final controller = _EngineTestController(
      AppState.seeded().copyWith(
        profile: profile,
        nutritionGoal: goal,
        bodyMetrics: const [
          BodyMetric(day: '2026-04-06', weightKg: 80.0),
          BodyMetric(day: '2026-04-09', weightKg: 80.0),
          BodyMetric(day: '2026-04-13', weightKg: 80.1),
          BodyMetric(day: '2026-04-16', weightKg: 80.3),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [trazofitControllerProvider.overrideWith((_) => controller)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          localizationsDelegates: const [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('es'), Locale('en')],
          home: const NutritionPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ajuste semanal sugerido'), findsOneWidget);
    expect(find.text('Aplicar ajuste'), findsOneWidget);
    expect(find.text('Descartar'), findsOneWidget);

    await tester.tap(find.text('Aplicar ajuste'));
    await tester.pumpAndSettle();

    expect(controller.appliedSuggestion, isNotNull);
    expect(find.text('Ajuste semanal sugerido'), findsNothing);
  });
}
