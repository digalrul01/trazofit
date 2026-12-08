import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/formatting/app_number_format.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/nutrition/nutrition_calculator.dart';
import 'package:trazofit/core/reports/monthly_report_logic.dart';
import 'package:trazofit/core/widgets/muscle_map_widget.dart';
import 'package:trazofit/features/exercises/data/exercise_dataset_loader.dart';
import 'package:trazofit/features/exercises/domain/exercise_3d_pose.dart';
import 'package:trazofit/features/exercises/domain/exercise_records.dart';
import 'package:trazofit/features/exercises/presentation/pages/exercises_pages.dart';
import 'package:trazofit/features/exercises/presentation/widgets/pepe_3d_viewport.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/home/presentation/pages/home_page.dart';
import 'package:trazofit/features/nutrition/presentation/widgets/add_meal_sheet.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';
import 'package:trazofit/features/routines/presentation/pages/routines_pages.dart';
import 'package:trazofit/features/workout_session/domain/workout_celebration_logic.dart';
import 'package:trazofit/features/workout_session/presentation/pages/workout_pages.dart';

class _InMemoryRepo implements AppRepository {
  _InMemoryRepo(this.stored);

  AppState stored;

  @override
  Future<AppState> load() async => stored;

  @override
  Future<void> save(AppState state) async {
    stored = state;
  }

  @override
  Future<void> clear() async {
    stored = AppState.cleanSignedOut();
  }
}

class _FakeNotificationService implements NotificationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group(
    'Block 1 — Sets without reps, PRs, calorie targets, yesterday repeat, monthly report & seeds',
    () {
      test(
        'toggleSetCompleted blocks 0-rep sets and PRs exclude 0-rep sets & separate weight from volume',
        () async {
          const bench = Exercise(
            id: 'bench_press',
            name: 'Barbell Bench Press',
            nameTranslations: {'es': 'Press de banca con barra'},
            muscleGroup: MuscleGroup.chest,
            type: ExerciseType.strength,
            description: '',
            equipment: 'Barra',
            instructions: [],
            commonMistakes: [],
            mediaLabel: '',
            imageAsset: 'assets/images/pepe_press_banca.png',
          );
          final routine = Routine(
            id: 'r1',
            name: 'Pecho',
            notes: '',
            isTemplate: false,
            updatedAt: DateTime(2026, 11, 20),
            exercises: const [
              RoutineExercise(
                id: 're1',
                exerciseId: 'bench_press',
                order: 0,
                warmupSets: 0,
                workingSets: 2,
                targetReps: 10,
                targetRepsMin: 8,
                targetRepsMax: 10,
                restSeconds: 90,
                notes: '',
              ),
            ],
          );

          // Historical sessions: one invalid 0-rep heavy set (must NOT count as PR),
          // one high-volume 60 kg × 10 (=600 volume), and one heavier 80 kg × 3 (=240 volume).
          final hist = WorkoutSession(
            id: 'hist_1',
            routineId: 'r1',
            routineName: 'Pecho',
            startedAt: DateTime(2026, 11, 10, 18),
            completedAt: DateTime(2026, 11, 10, 18, 45),
            notes: '',
            sets: [
              WorkoutSetEntry(
                id: 'zero_rep_set',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca con barra',
                setNumber: 1,
                isWarmup: false,
                weightKg: 140,
                reps: 0,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 11, 10, 18, 10),
              ),
              WorkoutSetEntry(
                id: 'high_vol_set',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca con barra',
                setNumber: 2,
                isWarmup: false,
                weightKg: 60,
                reps: 10,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 11, 10, 18, 20),
              ),
              WorkoutSetEntry(
                id: 'max_weight_set',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca con barra',
                setNumber: 3,
                isWarmup: false,
                weightKg: 80,
                reps: 3,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 11, 10, 18, 30),
              ),
            ],
          );

          // Session PR calculation must ignore the 140 kg × 0 set.
          final sessionPrs = calculateSessionPersonalRecords(hist, const []);
          expect(
            sessionPrs.firstWhere((r) => r.type == 'weight').value,
            equals('80 kg × 3'),
          );
          final exercisePrs = calculateExercisePersonalRecords([
            hist,
          ], 'bench_press');
          expect(exercisePrs.maxWeightKg, equals(80.0));
          expect(exercisePrs.maxWeightReps, equals(3));

          final repo = _InMemoryRepo(
            AppState.seeded(
              exercises: const [bench],
            ).copyWith(routines: [routine], completedSessions: [hist]),
          );
          final controller = TrazofitController(
            repository: repo,
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          addTearDown(controller.dispose);
          await controller.load();

          // personalRecordForExercise picks real heaviest load 80 kg × 3, never 140×0 or 60×10 volume.
          final prSet = controller.personalRecordForExercise('bench_press');
          expect(prSet?.id, equals('max_weight_set'));
          expect(prSet?.weightKg, equals(80.0));
          expect(prSet?.reps, equals(3));

          // Active workout: new ranged set has 0 reps -> toggleSetCompleted must block completion.
          final active = await controller.startWorkout('r1');
          expect(active, isNotNull);
          await controller.updateWorkoutSet(
            setId: active!.sets.first.id,
            reps: 0,
          );
          final blockedRest = await controller.toggleSetCompleted(
            active.sets.first.id,
          );
          expect(blockedRest, isNull);
          expect(controller.state.activeSession!.sets.first.completed, isFalse);

          await controller.updateWorkoutSet(
            setId: active.sets.first.id,
            weightKg: 0,
            reps: 10,
          );
          final blockedMissingWeightRest = await controller.toggleSetCompleted(
            active.sets.first.id,
          );
          expect(blockedMissingWeightRest, isNull);
          expect(controller.state.activeSession!.sets.first.completed, isFalse);

          // Working set counter stays invariant when adding and removing warmup sets.
          expect(controller.state.activeSession!.totalWorkingSets, equals(2));
          await controller.addWorkoutSet(
            exerciseId: 'bench_press',
            isWarmup: true,
          );
          expect(controller.state.activeSession!.totalWorkingSets, equals(2));
          expect(controller.state.activeSession!.totalWarmupSets, equals(1));
          final warmupId = controller.state.activeSession!.sets
              .firstWhere((s) => s.isWarmup)
              .id;
          await controller.removeWorkoutSet(warmupId);
          expect(controller.state.activeSession!.totalWorkingSets, equals(2));
          expect(controller.state.activeSession!.totalWarmupSets, equals(0));
        },
      );

      testWidgets(
        'ActiveWorkoutPage blocks completing 0-rep set & offers target reps action; RoutineDetailPage shows weight PR instead of volume',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          const bench = Exercise(
            id: 'bench_press',
            name: 'Barbell Bench Press',
            nameTranslations: {'es': 'Press de banca con barra'},
            muscleGroup: MuscleGroup.chest,
            type: ExerciseType.strength,
            description: '',
            equipment: 'Barra',
            instructions: [],
            commonMistakes: [],
            mediaLabel: '',
            imageAsset: 'assets/images/pepe_press_banca.png',
          );
          final routine = Routine(
            id: 'r1',
            name: 'Torso A',
            notes: '',
            isTemplate: false,
            updatedAt: DateTime(2026, 11, 20),
            exercises: const [
              RoutineExercise(
                id: 're1',
                exerciseId: 'bench_press',
                order: 0,
                warmupSets: 0,
                workingSets: 1,
                targetReps: 12,
                targetRepsMin: 10,
                targetRepsMax: 12,
                restSeconds: 90,
                notes: '',
              ),
            ],
          );
          final hist = WorkoutSession(
            id: 'hist_1',
            routineId: 'r1',
            routineName: 'Torso A',
            startedAt: DateTime(2026, 11, 10, 18),
            completedAt: DateTime(2026, 11, 10, 18, 45),
            notes: '',
            sets: [
              WorkoutSetEntry(
                id: 'h1',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca con barra',
                setNumber: 1,
                isWarmup: false,
                weightKg: 60,
                reps: 10,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 11, 10, 18, 20),
              ),
            ],
          );
          final activeSession = WorkoutSession(
            id: 'act_1',
            routineId: 'r1',
            routineName: 'Torso A',
            startedAt: DateTime.now(),
            completedAt: null,
            notes: '',
            exerciseRepRanges: const {
              'bench_press': WorkoutRepRange(min: 10, max: 12),
            },
            sets: const [
              WorkoutSetEntry(
                id: 's_zero',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca con barra',
                setNumber: 1,
                isWarmup: false,
                weightKg: 60,
                reps: 0,
                restSeconds: 90,
                completed: false,
                completedAt: null,
              ),
            ],
          );

          final repo1 = _InMemoryRepo(
            AppState.seeded(exercises: const [bench]).copyWith(
              routines: [routine],
              completedSessions: [hist],
              activeSession: activeSession,
            ),
          );
          final controller1 = TrazofitController(
            repository: repo1,
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await controller1.load();

          // 1) RoutineDetailPage shows "60 kg × 10" as PR, NOT "600 kg" volume.
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith((ref) => controller1),
              ],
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
                home: RoutineDetailPage(routineId: 'r1'),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('600 kg'), findsNothing);
          expect(find.text('60 kg × 10'), findsOneWidget);

          // 2) ActiveWorkoutPage blocks 0-rep set completion and shows target snackbar action.
          final repo2 = _InMemoryRepo(
            AppState.seeded(exercises: const [bench]).copyWith(
              routines: [routine],
              completedSessions: [hist],
              activeSession: activeSession,
            ),
          );
          final controller2 = TrazofitController(
            repository: repo2,
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await controller2.load();

          tester.view.physicalSize = const Size(640, 2400);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith((ref) => controller2),
              ],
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
                home: const ActiveWorkoutPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final setHeader = tester.widget<Text>(find.text('SERIE'));
          expect(setHeader.maxLines, 1);
          expect(setHeader.softWrap, isFalse);
          final prevHeaderFinder = find.text('ANTERIOR');
          final prevHeader = tester.widget<Text>(prevHeaderFinder);
          expect(prevHeader.maxLines, 1);
          expect(prevHeader.softWrap, isFalse);
          final prevBox = tester.getSize(
            find
                .ancestor(
                  of: prevHeaderFinder,
                  matching: find.byType(SizedBox),
                )
                .first,
          );
          expect(prevBox.width, greaterThanOrEqualTo(58));
          expect(find.text('KG'), findsOneWidget);
          expect(find.text('REPS'), findsOneWidget);
          expect(find.text('kg'), findsNothing);
          expect(find.text('reps'), findsNothing);
          await tester.tap(find.byKey(const ValueKey('toggle_set_s_zero')));
          await tester.pumpAndSettle();
          expect(
            controller2.state.activeSession!.sets.single.completed,
            isFalse,
          );
          expect(find.text('Usar 12 reps'), findsOneWidget);
        },
      );

      test('mealCalorieTargets sums strictly to 100% of dailyGoalCalories', () {
        for (final goal in [2000, 2137, 2400, 2753]) {
          final targets = NutritionCalculator.mealCalorieTargets(goal);
          final total = targets.values.fold<int>(0, (sum, v) => sum + v);
          expect(total, equals(goal));
          expect(targets[MealType.extra], equals(0));
        }
      });

      test(
        'findPreviousMealEntriesForType requires strictly yesterday logs and excludes older days',
        () {
          const food = FoodProduct(
            id: 'f_oats',
            barcode: '',
            name: 'Avena',
            brand: '',
            imageUrl: '',
            caloriesPer100g: 380,
            proteinPer100g: 13,
            carbsPer100g: 60,
            fatPer100g: 7,
            servingQuantityG: 100,
            servingLabel: '100 g',
          );
          final targetDate = DateTime(2026, 12, 3, 12);
          final twoDaysAgo = FoodLogEntry(
            id: 'old_log',
            product: food,
            loggedAt: DateTime(2026, 12, 1, 8, 30),
            mealType: MealType.breakfast,
            quantityGrams: 100,
            servings: 1,
            calories: 380,
            proteinG: 13,
            carbsG: 60,
            fatG: 7,
          );

          // Yesterday (Dec 2) has no logs -> must return empty even though Dec 1 has breakfast.
          expect(
            findPreviousMealEntriesForType(
              [twoDaysAgo],
              mealType: MealType.breakfast,
              targetDate: targetDate,
            ),
            isEmpty,
          );

          final yesterdayLog = FoodLogEntry(
            id: 'yday_log',
            product: food,
            loggedAt: DateTime(2026, 12, 2, 8, 30),
            mealType: MealType.breakfast,
            quantityGrams: 100,
            servings: 1,
            calories: 380,
            proteinG: 13,
            carbsG: 60,
            fatG: 7,
          );
          final result = findPreviousMealEntriesForType(
            [twoDaysAgo, yesterdayLog],
            mealType: MealType.breakfast,
            targetDate: targetDate,
          );
          expect(result.length, equals(1));
          expect(result.single.id, equals('yday_log'));
        },
      );

      test(
        'calculateMonthlyReport excludes warmups and 0-rep sets from volume & effective sets',
        () {
          const bench = Exercise(
            id: 'bench_press',
            name: 'Barbell Bench Press',
            nameTranslations: {'es': 'Press de banca con barra'},
            muscleGroup: MuscleGroup.chest,
            type: ExerciseType.strength,
            description: '',
            equipment: 'Barra',
            instructions: [],
            commonMistakes: [],
            mediaLabel: '',
          );
          final novSession = WorkoutSession(
            id: 'nov_s1',
            routineId: 'r1',
            routineName: 'Torso',
            startedAt: DateTime(2026, 11, 14, 18, 0),
            completedAt: DateTime(2026, 11, 14, 18, 50),
            notes: '',
            sets: [
              WorkoutSetEntry(
                id: 'warm',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca',
                setNumber: 1,
                isWarmup: true,
                weightKg: 40,
                reps: 10,
                restSeconds: 60,
                completed: true,
                completedAt: DateTime(2026, 11, 14, 18, 5),
              ),
              WorkoutSetEntry(
                id: 'zero',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca',
                setNumber: 1,
                isWarmup: false,
                weightKg: 100,
                reps: 0,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 11, 14, 18, 10),
              ),
              WorkoutSetEntry(
                id: 'work_1',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca',
                setNumber: 2,
                isWarmup: false,
                weightKg: 80,
                reps: 8,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 11, 14, 18, 15),
              ),
            ],
          );

          final report = calculateMonthlyReport(
            targetMonth: DateTime(2026, 11, 1),
            completedSessions: [novSession],
            exercises: const [bench],
          );
          expect(report.workoutsCount, equals(1));
          expect(report.totalDuration.inMinutes, equals(50));
          expect(report.effectiveSetsCount, equals(1));
          expect(report.totalVolumeKg, equals(640.0));
        },
      );

      test(
        'AppState.seeded has empty customMeals and load() strips legacy seed meal IDs',
        () async {
          final seeded = AppState.seeded();
          expect(seeded.customMeals, isEmpty);

          final legacySeeded = seeded.copyWith(
            customMeals: suggestedCustomMealTemplates(),
          );
          final repo = _InMemoryRepo(legacySeeded);
          final controller = TrazofitController(
            repository: repo,
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          addTearDown(controller.dispose);
          await controller.load();

          expect(controller.state.customMeals, isEmpty);
        },
      );
    },
  );

  group(
    'Block 2 — Exercise translations, tags, formatting, copy, legend, 3D & overflow UI',
    () {
      test(
        'translateExerciseNameToSpanish cleanly translates mixed ES/EN phrases without broken tokens',
        () {
          expect(
            translateExerciseNameToSpanish('back and forth step'),
            equals('Paso adelante y atrás'),
          );
          final twisting = translateExerciseNameToSpanish(
            'band one arm twisting chest press',
          );
          expect(twisting.toLowerCase(), isNot(contains('giroing')));
          expect(twisting.toLowerCase(), contains('press de pecho'));

          final calves = translateExerciseNameToSpanish(
            'assisted lying calves stretch',
          );
          expect(calves.toLowerCase(), isNot(contains('calves')));
          expect(calves.toLowerCase(), contains('gemelos'));

          final wideDip = translateExerciseNameToSpanish('wide-grip chest dip');
          expect(wideDip.toLowerCase(), isNot(contains('wide-grip')));
          expect(wideDip.toLowerCase(), contains('agarre ancho'));

          final closePushUp = translateExerciseNameToSpanish(
            'close-grip push-up',
          );
          expect(closePushUp.toLowerCase(), isNot(contains('close-grip')));
          expect(closePushUp.toLowerCase(), contains('agarre cerrado'));

          final benchSquat = translateExerciseNameToSpanish(
            'barbell bench squat',
          );
          expect(
            benchSquat.toLowerCase(),
            isNot(startsWith('banco sentadilla')),
          );
          expect(benchSquat.toLowerCase(), contains('sentadilla a banco'));
        },
      );

      test(
        'AssetExerciseDatasetLoader assigns ankle circles outside calves and non-generic descriptions',
        () async {
          final bundle = await AssetExerciseDatasetLoader().load();
          final ankle = bundle.exercises.firstWhere(
            (e) => e.name.toLowerCase() == 'ankle circles',
          );
          expect(ankle.muscleGroup, isNot(equals(MuscleGroup.calves)));
          expect(ankle.description.startsWith('Ejercicio de '), isFalse);
        },
      );

      test(
        'formatLocaleDecimal, formatVolumeCompact & formatWaterLiters use consistent ES commas and 1000-threshold k',
        () {
          expect(
            formatLocaleDecimal(75.4, decimals: 1, isEnglish: false),
            '75,4',
          );
          expect(
            formatLocaleDecimal(75.4, decimals: 1, isEnglish: true),
            '75.4',
          );
          expect(formatVolumeCompact(1640, isEnglish: false), '1,6k kg');
          expect(formatVolumeCompact(1640, isEnglish: true), '1.6k kg');
          expect(formatVolumeCompact(950, isEnglish: false), '950 kg');
          expect(formatWaterLiters(1250, isEnglish: false), '1,25 L');
          expect(formatWaterLiters(1250, isEnglish: true), '1.25 L');
        },
      );

      testWidgets(
        'ExerciseDetailPage deduplicates tags and fits Indicaciones tab without wrap/ellipsis on 320px screen',
        (tester) async {
          tester.view.physicalSize = const Size(640, 1600);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          const pushUps = Exercise(
            id: 'push_ups',
            name: 'Push-ups',
            nameTranslations: {'es': 'Flexiones'},
            muscleGroup: MuscleGroup.chest,
            type: ExerciseType.bodyweight,
            description: 'Controla el descenso manteniendo el core firme.',
            equipment: 'Peso corporal',
            bodyPart: 'chest',
            primaryMuscles: ['Pectorales'],
            instructions: ['Baja el pecho hacia el suelo.'],
            commonMistakes: [],
            mediaLabel: '',
          );

          final repo = _InMemoryRepo(
            AppState.seeded(exercises: const [pushUps]),
          );
          final controller = TrazofitController(
            repository: repo,
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await controller.load();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith((ref) => controller),
              ],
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
                home: const ExerciseDetailPage(exerciseId: 'push_ups'),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Deduplicated tags: "Peso corporal" appears only once, redundant "Pecho" omitted when "Pectorales" is present.
          expect(find.text('Peso corporal'), findsOneWidget);
          expect(find.text('Pecho'), findsNothing);
          expect(find.text('Pectorales'), findsWidgets);

          // "Indicaciones" tab renders cleanly on 320px without ellipsis or wrapping.
          final indicacionesText = tester.widget<Text>(
            find.text('Indicaciones'),
          );
          expect(indicacionesText.maxLines, equals(1));
          expect(indicacionesText.softWrap, isFalse);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'HomePage displays numeric weight trend badge and unified volume k format',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final state = AppState.seeded().copyWith(
            bodyMetrics: const [
              BodyMetric(day: '2026-12-01', weightKg: 76.0),
              BodyMetric(day: '2026-12-03', weightKg: 75.4),
            ],
          );
          final homeController = TrazofitController(
            repository: _InMemoryRepo(state),
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await homeController.load();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith(
                  (ref) => homeController,
                ),
              ],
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
                home: const HomePage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('75,4 kg'), findsOneWidget);
          expect(find.text('-0,6 kg'), findsOneWidget);
          expect(find.text('Tendencia'), findsNothing);
          expect(
            find.byKey(const ValueKey('home_daily_summary')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('home_calorie_ring')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('home_calorie_consumed_target')),
            findsOneWidget,
          );
          expect(find.byType(LinearProgressIndicator), findsNWidgets(3));
          expect(
            find.byKey(const ValueKey('home_start_workout_action')),
            findsOneWidget,
          );
          expect(find.textContaining('ejerc.'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('home_nutrition_card')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('home_weight_card')),
            findsOneWidget,
          );
          expect(find.byType(GridView), findsNothing);
          expect(find.text('Proteína'), findsOneWidget);
          expect(find.text('Agua'), findsOneWidget);
          expect(find.text('Entrenos semana'), findsOneWidget);
          expect(find.text('75,4 kg'), findsOneWidget);
          expect(find.text('-0,6 kg'), findsOneWidget);
          expect(find.byType(AppBar), findsNothing);
          expect(find.text('TRAZOFIT'), findsOneWidget);
          expect(find.text('Hola, Atleta'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('home_initials_avatar')),
            findsOneWidget,
          );
          expect(find.text('A'), findsOneWidget);
          expect(find.byKey(const ValueKey('home_trazo_mark')), findsNothing);
          expect(find.text('Nutrición hoy'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('home_nutrition_food_count')),
            findsOneWidget,
          );
          expect(find.text('Registrar comida'), findsOneWidget);
          expect(find.text('Registrar peso'), findsOneWidget);

          await tester.ensureVisible(
            find.byKey(const ValueKey('home_nutrition_card')),
          );
          await tester.tap(find.byKey(const ValueKey('home_nutrition_card')));
          await tester.pumpAndSettle();
          expect(find.byType(AddMealBottomSheet), findsOneWidget);

          Navigator.of(
            tester.element(find.byKey(const ValueKey('home_weight_card'))),
            rootNavigator: true,
          ).pop();
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('home_weight_card')));
          await tester.pumpAndSettle();
          expect(find.text('Registrar peso corporal'), findsOneWidget);
        },
      );

      testWidgets(
        'HomePage renders reactive profile photo when photoUrl changes and formats near-zero delta as 0,0 kg without -0,0 kg',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final tempDir = Directory.systemTemp.createTempSync(
            'trazofit_avatar_test_',
          );
          addTearDown(() => tempDir.deleteSync(recursive: true));
          final pngBytes = <int>[
            0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00,
            0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00,
            0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89,
            0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63,
            0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4,
            0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60,
            0x82,
          ];
          final avatarFile = File('${tempDir.path}/avatar_test.png')
            ..writeAsBytesSync(pngBytes);

          final seeded = AppState.seeded();
          final state = seeded.copyWith(
            profile: seeded.profile!.copyWith(
              displayName: 'Diego',
              photoUrl: '',
            ),
            bodyMetrics: const [
              BodyMetric(day: '2026-12-01', weightKg: 75.44),
              BodyMetric(day: '2026-12-07', weightKg: 75.42),
            ],
          );
          final homeController = TrazofitController(
            repository: _InMemoryRepo(state),
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await homeController.load();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith(
                  (ref) => homeController,
                ),
              ],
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
                home: const HomePage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Near-zero negative delta (-0.02) normalizes to 0,0 kg (never -0,0 kg)
          expect(find.text('0,0 kg'), findsOneWidget);
          expect(find.text('-0,0 kg'), findsNothing);

          // Initially no photo -> shows initial 'D'
          expect(find.text('D'), findsOneWidget);

          // Updating profile photo updates HomePage header reactively
          await homeController.updateProfile(
            homeController.state.profile!.copyWith(photoUrl: avatarFile.path),
          );
          await tester.pumpAndSettle();

          expect(find.text('D'), findsNothing);
          expect(
            find.byKey(ValueKey('profile_avatar_file_${avatarFile.path}')),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'HomePage balances vertical spacing across viewport sizes, locales, dark mode, and optional banner without overflow',
        (tester) async {
          SharedPreferences.setMockInitialValues({});
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          Future<void> pumpHome({
            required Size logicalSize,
            required AppState state,
            required Locale locale,
            required ThemeMode themeMode,
            double textScale = 1.0,
          }) async {
            tester.view.physicalSize = logicalSize;
            tester.view.devicePixelRatio = 1.0;

            final controller = TrazofitController(
              repository: _InMemoryRepo(state),
              notifications: _FakeNotificationService(),
              supabaseClient: null,
              authRedirectUrl: 'trazofit://auth',
            );
            await controller.load();

            await tester.pumpWidget(
              ProviderScope(
                key: ValueKey(
                  '${logicalSize.width}_${logicalSize.height}_${locale.languageCode}_${themeMode.name}_${state.completedSessions.length}_$textScale',
                ),
                overrides: [
                  trazofitControllerProvider.overrideWith((ref) => controller),
                ],
                child: MaterialApp(
                  theme: AppTheme.light(),
                  darkTheme: AppTheme.dark(),
                  themeMode: themeMode,
                  locale: locale,
                  localizationsDelegates: const [
                    AppTranslations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                    GlobalCupertinoLocalizations.delegate,
                  ],
                  supportedLocales: const [Locale('es'), Locale('en')],
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(textScale)),
                    child: child!,
                  ),
                  home: const HomePage(),
                ),
              ),
            );
            await tester.pumpAndSettle();
          }

          Future<void> expectHomeScrollBlocked() async {
            final scrollFinder = find.byKey(const ValueKey('home_scroll_view'));
            final scrollWidget = tester.widget<SingleChildScrollView>(
              scrollFinder,
            );
            expect(scrollWidget.physics, isA<NeverScrollableScrollPhysics>());

            final scrollable = tester.state<ScrollableState>(
              find.descendant(
                of: scrollFinder,
                matching: find.byType(Scrollable),
              ),
            );
            expect(scrollable.position.maxScrollExtent, equals(0.0));
            await tester.drag(scrollFinder, const Offset(0, -250));
            await tester.pumpAndSettle();
            expect(scrollable.position.pixels, equals(0.0));
          }

          // 1. Standard 412x915 without monthly report banner (ES light)
          await pumpHome(
            logicalSize: const Size(412, 915),
            state: AppState.seeded(),
            locale: const Locale('es'),
            themeMode: ThemeMode.light,
          );
          expect(tester.takeException(), isNull);
          await expectHomeScrollBlocked();
          expect(
            find.byKey(const ValueKey('home_monthly_report_banner')),
            findsNothing,
          );
          final summaryLight = tester.getRect(
            find.byKey(const ValueKey('home_daily_summary')),
          );
          final nutritionLight = tester.getRect(
            find.byKey(const ValueKey('home_nutrition_card')),
          );
          final weightLight = tester.getRect(
            find.byKey(const ValueKey('home_weight_card')),
          );
          expect(nutritionLight.top, greaterThan(summaryLight.bottom));
          expect(
            nutritionLight.height,
            moreOrLessEquals(weightLight.height, epsilon: 0.1),
          );
          expect(
            nutritionLight.bottom,
            moreOrLessEquals(weightLight.bottom, epsilon: 0.1),
          );
          // On a 915dp viewport, bottom cards fill downward proportionally without stretching
          expect(nutritionLight.bottom, greaterThan(685));
          expect(nutritionLight.height, lessThan(230));

          // 2. Standard 412x915 WITH monthly report banner (EN dark)
          final now = DateTime.now();
          final prevMonth = DateTime(now.year, now.month - 1, 10, 18);
          final stateWithBanner = AppState.seeded().copyWith(
            completedSessions: [
              WorkoutSession(
                id: 'home_layout_prev',
                routineId: 'r_torso',
                routineName: 'Torso',
                startedAt: prevMonth,
                completedAt: prevMonth.add(const Duration(minutes: 45)),
                notes: '',
                sets: [
                  WorkoutSetEntry(
                    id: 'home_layout_s1',
                    exerciseId: 'ex_bench',
                    exerciseName: 'Press de banca',
                    setNumber: 1,
                    isWarmup: false,
                    weightKg: 70,
                    reps: 8,
                    restSeconds: 90,
                    completed: true,
                    completedAt: prevMonth.add(const Duration(minutes: 10)),
                  ),
                ],
              ),
            ],
          );
          await pumpHome(
            logicalSize: const Size(412, 915),
            state: stateWithBanner,
            locale: const Locale('en'),
            themeMode: ThemeMode.dark,
          );
          expect(tester.takeException(), isNull);
          await expectHomeScrollBlocked();
          expect(
            find.byKey(const ValueKey('home_monthly_report_banner')),
            findsOneWidget,
          );
          final bannerRect = tester.getRect(
            find.byKey(const ValueKey('home_monthly_report_banner')),
          );
          final summaryBanner = tester.getRect(
            find.byKey(const ValueKey('home_daily_summary')),
          );
          final nutritionBanner = tester.getRect(
            find.byKey(const ValueKey('home_nutrition_card')),
          );
          final weightBanner = tester.getRect(
            find.byKey(const ValueKey('home_weight_card')),
          );
          expect(summaryBanner.top, greaterThan(bannerRect.bottom));
          expect(nutritionBanner.top, greaterThan(summaryBanner.bottom));
          expect(
            nutritionBanner.height,
            moreOrLessEquals(weightBanner.height, epsilon: 0.1),
          );

          // 3a. Compact 360x640 viewport WITHOUT banner (EN dark) — fits without scroll & overflow-free
          await pumpHome(
            logicalSize: const Size(360, 640),
            state: AppState.seeded(),
            locale: const Locale('en'),
            themeMode: ThemeMode.dark,
          );
          expect(tester.takeException(), isNull);
          await expectHomeScrollBlocked();
          final nutritionSmallNoBanner = tester.getRect(
            find.byKey(const ValueKey('home_nutrition_card')),
          );
          final weightSmallNoBanner = tester.getRect(
            find.byKey(const ValueKey('home_weight_card')),
          );
          expect(nutritionSmallNoBanner.bottom, lessThanOrEqualTo(640));
          expect(
            nutritionSmallNoBanner.height,
            moreOrLessEquals(weightSmallNoBanner.height, epsilon: 0.1),
          );

          // 3b. Compact 360x640 viewport WITH banner (EN dark) — unlocks scroll if content exceeds viewport
          await pumpHome(
            logicalSize: const Size(360, 640),
            state: stateWithBanner,
            locale: const Locale('en'),
            themeMode: ThemeMode.dark,
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(
            find.byKey(const ValueKey('home_nutrition_card')),
          );
          await tester.pumpAndSettle();
          final nutritionSmall = tester.getRect(
            find.byKey(const ValueKey('home_nutrition_card')),
          );
          final weightSmall = tester.getRect(
            find.byKey(const ValueKey('home_weight_card')),
          );
          expect(nutritionSmall.bottom, lessThanOrEqualTo(640));
          expect(
            nutritionSmall.height,
            moreOrLessEquals(weightSmall.height, epsilon: 0.1),
          );

          // 4. Compact 360x640 with banner + large accessibility text scale unlocks scroll fallback
          // instead of silently clipping bottom cards.
          await pumpHome(
            logicalSize: const Size(360, 640),
            state: stateWithBanner,
            locale: const Locale('en'),
            themeMode: ThemeMode.dark,
            textScale: 1.6,
          );
          expect(tester.takeException(), isNull);
          final largeTextScroll = tester.widget<SingleChildScrollView>(
            find.byKey(const ValueKey('home_scroll_view')),
          );
          expect(largeTextScroll.physics, isA<ClampingScrollPhysics>());
          await tester.ensureVisible(
            find.byKey(const ValueKey('home_nutrition_card')),
          );
          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.byKey(const ValueKey('home_nutrition_card'))).bottom,
            lessThanOrEqualTo(640),
          );
        },
      );

      testWidgets(
        'ProfilePage Appearance reflects Claro, Oscuro and Sistema and Quick Log requires calories only',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final profileController = TrazofitController(
            repository: _InMemoryRepo(AppState.seeded()),
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await profileController.load();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith(
                  (ref) => profileController,
                ),
              ],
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
          await tester.scrollUntilVisible(
            find.text('Elige entre modo Claro, Oscuro o Sistema.'),
            300,
            scrollable: find.byType(Scrollable).first,
          );
          expect(
            find.text('Elige entre modo Claro, Oscuro o Sistema.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'AddMealBottomSheet Quick Log accepts calories only without requiring protein or name',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2400);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(() => tester.view.resetPhysicalSize());

          final mealController = TrazofitController(
            repository: _InMemoryRepo(AppState.seeded()),
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'trazofit://auth',
          );
          await mealController.load();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith(
                  (ref) => mealController,
                ),
              ],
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
                home: Scaffold(
                  body: Builder(
                    builder: (ctx) => Center(
                      child: FilledButton(
                        onPressed: () => AddMealBottomSheet.show(
                          ctx,
                          mealType: MealType.lunch,
                          date: DateTime(2026, 12, 3),
                          initialTab: 2,
                        ),
                        child: const Text('Abrir modal'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Abrir modal'));
          await tester.pumpAndSettle();
          expect(find.text('Calorías *'), findsOneWidget);
          expect(find.text('Proteína *'), findsNothing);
          expect(find.text('Proteína (opc.)'), findsOneWidget);

          await tester.enterText(
            find.widgetWithText(TextField, 'Calorías *'),
            '450',
          );
          await tester.pump();
          expect(find.text('450'), findsOneWidget);
          final addBtn = find.byKey(const ValueKey('quick_log_submit_btn'));
          await tester.ensureVisible(addBtn);
          await tester.pumpAndSettle();
          await tester.tap(addBtn);
          await tester.pumpAndSettle();
          expect(find.textContaining('Indica al menos'), findsNothing);
          expect(find.byType(AddMealBottomSheet), findsNothing);
          expect(mealController.state.foodLogs.length, equals(1));
          expect(mealController.state.foodLogs.single.calories, equals(450.0));
        },
      );

      testWidgets(
        'MuscleMapWidget legend shows non-color indicators and Pepe3dViewport places rotation hint outside CustomPaint canvas',
        (tester) async {
          await tester.pumpWidget(
            ProviderScope(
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
                home: Scaffold(
                  body: Column(
                    children: [
                      const MuscleMapWidget(
                        primaryMuscles: ['Pectorales'],
                        secondaryMuscles: ['Tríceps'],
                      ),
                      Expanded(
                        child: Pepe3dViewport(
                          snapshot: buildPepe3dSceneSnapshot(
                            type: Exercise3dType.barbellSquat,
                            phase: 0.25,
                          ),
                          camera: Exercise3dCameraState.forPreset(
                            Exercise3dType.barbellSquat,
                            Exercise3dCameraPreset.overview,
                          ),
                          hintLabel:
                              'Arrastra para rotar 360º · Pellizca para zoom',
                          onCameraChanged: (_) {},
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Non-color legend indicators (100% / 50%)
          expect(find.text('Principal'), findsOneWidget);
          expect(find.text('100%'), findsOneWidget);
          expect(find.text('Secundario'), findsOneWidget);
          expect(find.text('50%'), findsOneWidget);
          expect(find.bySemanticsLabel('Frontal'), findsWidgets);
          expect(find.bySemanticsLabel('Posterior'), findsWidgets);

          // Hint strip is placed strictly below the CustomPaint canvas (no overlap over feet).
          final canvasRect = tester.getRect(
            find.byKey(const ValueKey('pepe_3d_canvas')),
          );
          final hintRect = tester.getRect(
            find.text('Arrastra para rotar 360º · Pellizca para zoom'),
          );
          expect(hintRect.top, greaterThanOrEqualTo(canvasRect.bottom));
        },
      );

      test(
        'computeWorkoutSummaryMetrics ignores completed 0-rep sets and NumberFormat formats ES/EN locales cleanly',
        () {
          final session = WorkoutSession(
            id: 'sum_zero_reps',
            routineId: 'r1',
            routineName: 'Torso',
            startedAt: DateTime(2026, 12, 1, 18),
            completedAt: DateTime(2026, 12, 1, 18, 40),
            notes: '',
            sets: [
              WorkoutSetEntry(
                id: 'warm_zero',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca',
                setNumber: 1,
                isWarmup: true,
                weightKg: 40,
                reps: 0,
                restSeconds: 60,
                completed: true,
                completedAt: DateTime(2026, 12, 1, 18, 5),
              ),
              WorkoutSetEntry(
                id: 'work_zero',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca',
                setNumber: 2,
                isWarmup: false,
                weightKg: 100,
                reps: 0,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 12, 1, 18, 10),
              ),
              WorkoutSetEntry(
                id: 'work_valid',
                exerciseId: 'bench_press',
                exerciseName: 'Press de banca',
                setNumber: 3,
                isWarmup: false,
                weightKg: 80,
                reps: 8,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 12, 1, 18, 15),
              ),
            ],
          );

          final summary = computeWorkoutSummaryMetrics(session);
          expect(summary.completedSetsCount, equals(1));
          expect(summary.exercisesCount, equals(1));
          expect(summary.exercises.single.completedSets, equals(1));
          expect(summary.totalVolumeKg, equals(640.0));

          expect(formatLocaleDecimal(75.4), equals('75,4'));
          expect(formatLocaleDecimal(75.4, isEnglish: true), equals('75.4'));
          expect(formatCompactLocaleNumber(2.5), equals('2,5'));
          expect(
            formatCompactLocaleNumber(2.5, isEnglish: true),
            equals('2.5'),
          );
          expect(formatCompactLocaleNumber(80.0), equals('80'));
          expect(formatGroupedInt(12345), equals('12.345'));
          expect(formatGroupedInt(12345, isEnglish: true), equals('12,345'));
          expect(formatWeightKg(75.4), equals('75,4 kg'));
          expect(formatWeightKg(75.4, isEnglish: true), equals('75.4 kg'));
          expect(formatVolumeCompact(1250), equals('1,3k kg'));
          expect(formatVolumeCompact(1250, isEnglish: true), equals('1.3k kg'));
        },
      );
    },
  );
}
