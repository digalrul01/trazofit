import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/router/app_router.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/history/presentation/pages/history_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/workout_session/presentation/pages/workout_pages.dart';

class FakeWorkoutSummaryController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeWorkoutSummaryController(super.initialState);

  bool finishCalled = false;
  String? savedComment;
  String? savedTitle;

  @override
  Exercise? exerciseById(String id) {
    return state.exercises.where((e) => e.id == id).firstOrNull;
  }

  @override
  Future<WorkoutSession?> finishWorkout({
    String? routineName,
    String photoPath = '',
    String comment = '',
  }) async {
    finishCalled = true;
    savedComment = comment;
    savedTitle = routineName;
    final active = state.activeSession;
    if (active == null) return null;
    final completed = active.copyWith(
      routineName: (routineName != null && routineName.trim().isNotEmpty)
          ? routineName.trim()
          : active.routineName,
      completedAt: DateTime.now(),
      photoPath: photoPath,
      comment: comment,
    );
    state = state.copyWith(
      clearActiveSession: true,
      completedSessions: [completed, ...state.completedSessions],
    );
    return completed;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('WorkoutSummaryPage & metrics calculation', () {
    test(
      'uses recorded load times completed reps consistently for total volume',
      () {
        final session = WorkoutSession(
          id: 'volume-rule',
          routineId: 'r1',
          routineName: 'Fuerza',
          startedAt: DateTime(2026, 12, 1, 10),
          completedAt: DateTime(2026, 12, 1, 11),
          notes: '',
          sets: const [
            WorkoutSetEntry(
              id: 'warmup',
              exerciseId: 'squat',
              exerciseName: 'Sentadilla',
              setNumber: 1,
              isWarmup: true,
              weightKg: 30,
              reps: 10,
              restSeconds: 60,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 'ballast',
              exerciseId: 'pullup',
              exerciseName: 'Dominada con lastre',
              setNumber: 1,
              isWarmup: false,
              weightKg: 8.5,
              reps: 12,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 'unilateral',
              exerciseId: 'curl',
              exerciseName: 'Curl unilateral con mancuerna',
              setNumber: 1,
              isWarmup: false,
              weightKg: 20,
              reps: 10,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 'bodyweight-only',
              exerciseId: 'pushup',
              exerciseName: 'Flexiones',
              setNumber: 1,
              isWarmup: false,
              weightKg: 0,
              reps: 12,
              restSeconds: 60,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 'unchecked',
              exerciseId: 'squat',
              exerciseName: 'Sentadilla',
              setNumber: 2,
              isWarmup: false,
              weightKg: 100,
              reps: 10,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
          ],
        );

        expect(session.sets[0].volume, equals(300));
        expect(session.sets[1].volume, equals(102));
        expect(session.sets[2].volume, equals(200));
        expect(session.sets[3].volume, equals(0));
        expect(session.sets[4].volume, equals(0));
        expect(session.totalVolume, equals(602));
        expect(computeWorkoutSummaryMetrics(session).totalVolumeKg, equals(602));
      },
    );

    test(
      'computeWorkoutSummaryMetrics calculates volume, sets, exercises and best set',
      () {
        final session = WorkoutSession(
          id: 's1',
          routineId: 'r1',
          routineName: 'Push A',
          startedAt: DateTime(2026, 12, 1, 10, 0),
          completedAt: DateTime(2026, 12, 1, 10, 54),
          notes: '',
          sets: const [
            WorkoutSetEntry(
              id: '1',
              exerciseId: 'bench',
              exerciseName: 'Press banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 60,
              reps: 10,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: '2',
              exerciseId: 'bench',
              exerciseName: 'Press banca',
              setNumber: 2,
              isWarmup: false,
              weightKg: 70,
              reps: 8,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: '3',
              exerciseId: 'bench',
              exerciseName: 'Press banca',
              setNumber: 3,
              isWarmup: false,
              weightKg: 70,
              reps: 6,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: '4',
              exerciseId: 'bench',
              exerciseName: 'Press banca',
              setNumber: 4,
              isWarmup: false,
              weightKg: 65,
              reps: 8,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
            // Uncompleted set must be ignored
            WorkoutSetEntry(
              id: '5',
              exerciseId: 'bench',
              exerciseName: 'Press banca',
              setNumber: 5,
              isWarmup: false,
              weightKg: 100,
              reps: 10,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: '6',
              exerciseId: 'row',
              exerciseName: 'Remo con barra',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 10,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
          ],
        );

        final metrics = computeWorkoutSummaryMetrics(session);
        // 60*10 + 70*8 + 70*6 + 65*8 + 80*10 = 600 + 560 + 420 + 520 + 800 = 2900
        expect(metrics.totalVolumeKg, equals(2900));
        expect(metrics.completedSetsCount, equals(5));
        expect(metrics.exercisesCount, equals(2));
        expect(metrics.exercises.first.exerciseName, equals('Press banca'));
        expect(metrics.exercises.first.completedSets, equals(4));
        expect(metrics.exercises.first.bestSet.weightKg, equals(70));
        expect(metrics.exercises.first.bestSet.reps, equals(8));
        expect(
          formatExerciseBestSet(metrics.exercises.first),
          equals('4×8 (70 kg)'),
        );
        expect(formatSummaryVolume(8420), equals('8.420 kg'));
        expect(formatSummaryVolume(8420, isEnglish: true), equals('8,420 kg'));
        expect(
          formatSummaryDuration(const Duration(minutes: 54)),
          equals('54 min'),
        );
      },
    );

    testWidgets(
      'WorkoutSummaryPage shows Hevy layout and saves on primary button tap',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final startedAt = DateTime.now().subtract(const Duration(minutes: 54));
        final activeSession = WorkoutSession(
          id: 'active-1',
          routineId: 'r1',
          routineName: 'Push Hipertrofia',
          startedAt: startedAt,
          completedAt: null,
          notes: '',
          sets: const [
            WorkoutSetEntry(
              id: '1',
              exerciseId: 'bench',
              exerciseName: 'Press banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 70,
              reps: 8,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: '2',
              exerciseId: 'bench',
              exerciseName: 'Press banca',
              setNumber: 2,
              isWarmup: false,
              weightKg: 70,
              reps: 8,
              restSeconds: 90,
              completed: true,
              completedAt: null,
            ),
          ],
        );

        final fakeController = FakeWorkoutSummaryController(
          AppState.seeded().copyWith(activeSession: activeSession),
        );

        final router = GoRouter(
          initialLocation: '/workout/summary/active',
          routes: [
            GoRoute(
              path: '/workout/summary/:sessionId',
              builder: (context, state) => WorkoutSummaryPage(
                sessionId: state.pathParameters['sessionId'] ?? '',
              ),
            ),
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) =>
                  const Scaffold(body: Center(child: Text('Home Destination'))),
            ),
            GoRoute(
              path: AppRoutes.history,
              builder: (context, state) => const Scaffold(
                body: Center(child: Text('History Destination')),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => fakeController),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Push Hipertrofia'), findsOneWidget);
        expect(find.text('54 min'), findsOneWidget);
        expect(find.text('1.120 kg'), findsOneWidget);
        expect(find.text('2 series'), findsOneWidget);
        expect(find.text('1 ej.'), findsOneWidget);
        expect(find.text('Series'), findsOneWidget);
        expect(find.text('Descartar entrenamiento'), findsOneWidget);
        expect(find.text('Press banca'), findsNWidgets(2));
        expect(find.text('2×8 (70 kg)'), findsOneWidget);
        expect(find.text('Récords'), findsOneWidget);
        expect(find.text('Primera vez'), findsOneWidget);
        expect(find.text('Mapa muscular'), findsOneWidget);
        expect(find.text('Compartir imagen'), findsNothing);
        expect(find.text('Copiar texto'), findsNothing);

        final saveButton = find.text('Guardar y finalizar');
        expect(saveButton, findsOneWidget);

        // Save button dominates as FilledButton; discard is a subdued red TextButton below with clear gap
        final saveBox = tester.getRect(
          find.byKey(const ValueKey('summary_save_workout_button')),
        );
        final discardFinder = find.byKey(
          const ValueKey('summary_discard_workout_button'),
        );
        final discardBtn = tester.widget<TextButton>(discardFinder);
        final discardBox = tester.getRect(discardFinder);
        expect(saveBox.width, greaterThan(discardBox.width));
        expect(discardBox.top - saveBox.bottom, greaterThanOrEqualTo(10));
        expect(
          discardBtn.style?.foregroundColor?.resolve({}),
          AppColors.destructive,
        );

        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        expect(fakeController.finishCalled, isTrue);
        expect(find.text('History Destination'), findsOneWidget);
        expect(
          find.text('Entrenamiento guardado en el historial.'),
          findsOneWidget,
        );
      },
    );
  });

  group('WorkoutConsistencyHeatMap', () {
    testWidgets(
      'paints 3 months grid, lime green trained days, legend and tooltip',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final refDate = DateTime(2026, 12, 1);
        final sessions = [
          WorkoutSession(
            id: 'w1',
            routineId: 'r1',
            routineName: 'Push A',
            startedAt: DateTime(2026, 12, 1, 18, 0),
            completedAt: DateTime(2026, 12, 1, 19, 0),
            sets: const [],
            notes: '',
          ),
          WorkoutSession(
            id: 'w2',
            routineId: 'r2',
            routineName: 'Pull B',
            startedAt: DateTime(2026, 11, 15, 18, 0),
            completedAt: DateTime(2026, 11, 15, 19, 0),
            sets: const [],
            notes: '',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            theme: AppTheme.dark(),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: WorkoutConsistencyHeatMap(
                  sessions: sessions,
                  referenceDate: refDate,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Constancia en el gimnasio'), findsOneWidget);
        expect(find.text('2 entrenos en 3 meses'), findsOneWidget);
        expect(find.text('Oct'), findsOneWidget);
        expect(find.text('Nov'), findsOneWidget);
        expect(find.text('Dic'), findsOneWidget);
        expect(find.text('Entrenado'), findsOneWidget);
        expect(find.text('Descanso'), findsOneWidget);

        // Trained days use lime data color and retain the compact cell geometry.
        final trainedCell = find.byKey(
          const ValueKey('heatmap_day_2026-12-01'),
        );
        expect(trainedCell, findsOneWidget);
        final trainedContainer = tester.widget<Container>(trainedCell);
        final trainedDecoration = trainedContainer.decoration as BoxDecoration;
        expect(trainedDecoration.color, equals(AppColors.dataLime));
        expect(
          trainedDecoration.borderRadius,
          equals(BorderRadius.circular(3)),
        );

        // Rest day cells stay neutral.
        final restCell = find.byKey(const ValueKey('heatmap_day_2026-11-10'));
        expect(restCell, findsOneWidget);
        final restContainer = tester.widget<Container>(restCell);
        final restDecoration = restContainer.decoration as BoxDecoration;
        expect(restDecoration.color, isNot(equals(AppColors.dataLime)));
        expect(restDecoration.borderRadius, equals(BorderRadius.circular(3)));

        // Tap trained day shows snackbar with date and routine name
        await tester.tap(trainedCell);
        await tester.pump();
        expect(find.text('01/12/2026 · Push A'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping WorkoutConsistencyHeatMap opens 12-month view with year switcher and TrazoFit colors',
      (tester) async {
        final refDate = DateTime(2026, 12, 10);
        final sessions = [
          WorkoutSession(
            id: 's_2026',
            routineId: 'r1',
            routineName: 'Torso 2026',
            startedAt: DateTime(2026, 12, 1, 18, 0),
            completedAt: DateTime(2026, 12, 1, 18, 45),
            sets: const [],
            notes: '',
          ),
          WorkoutSession(
            id: 's_2025',
            routineId: 'r2',
            routineName: 'Pierna 2025',
            startedAt: DateTime(2025, 5, 10, 18, 0),
            completedAt: DateTime(2025, 5, 10, 18, 45),
            sets: const [],
            notes: '',
          ),
          WorkoutSession(
            id: 's_2024',
            routineId: 'r3',
            routineName: 'Full Body 2024',
            startedAt: DateTime(2024, 2, 14, 18, 0),
            completedAt: DateTime(2024, 2, 14, 18, 45),
            sets: const [],
            notes: '',
          ),
        ];

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            theme: AppTheme.light(),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: WorkoutConsistencyHeatMap(
                  sessions: sessions,
                  referenceDate: refDate,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ver año completo'), findsOneWidget);
        await tester.tap(find.text('Constancia en el gimnasio'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('consistency_calendar_page')),
          findsOneWidget,
        );
        expect(find.text('1 entreno en 2026'), findsOneWidget);
        for (final month in const [
          'Ene',
          'Feb',
          'Mar',
          'Abr',
          'May',
          'Jun',
          'Jul',
          'Ago',
          'Sep',
          'Oct',
          'Nov',
          'Dic',
        ]) {
          expect(find.text(month), findsOneWidget);
        }

        final cell2026 = find.byKey(const ValueKey('heatmap_day_2026-12-01'));
        final container2026 = tester.widget<Container>(cell2026);
        expect(
          (container2026.decoration as BoxDecoration).color,
          equals(AppColors.dataLime),
        );

        // Navigate back one year to 2025 via arrow button.
        await tester.tap(find.byKey(const ValueKey('consistency_prev_year')));
        await tester.pumpAndSettle();
        expect(find.text('1 entreno en 2025'), findsOneWidget);
        final cell2025 = find.byKey(const ValueKey('heatmap_day_2025-05-10'));
        final container2025 = tester.widget<Container>(cell2025);
        expect(
          (container2025.decoration as BoxDecoration).color,
          equals(AppColors.dataLime),
        );

        // Rest day in 2025 stays neutral (not lime).
        final rest2025 = find.byKey(const ValueKey('heatmap_day_2025-05-11'));
        final restContainer = tester.widget<Container>(rest2025);
        expect(
          (restContainer.decoration as BoxDecoration).color,
          equals(AppColors.lightProgressTrack),
        );

        // Jump directly to 2024 using the year chip.
        await tester.tap(
          find.byKey(const ValueKey('consistency_year_chip_2024')),
        );
        await tester.pumpAndSettle();
        expect(find.text('1 entreno en 2024'), findsOneWidget);
        final cell2024 = find.byKey(const ValueKey('heatmap_day_2024-02-14'));
        final container2024 = tester.widget<Container>(cell2024);
        expect(
          (container2024.decoration as BoxDecoration).color,
          equals(AppColors.dataLime),
        );
      },
    );
  });
}
