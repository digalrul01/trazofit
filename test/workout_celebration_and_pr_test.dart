import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:trazofit/features/workout_session/domain/workout_celebration_logic.dart';
import 'package:trazofit/features/workout_session/presentation/pages/workout_celebration_page.dart';
import 'package:trazofit/features/workout_session/presentation/pages/workout_pages.dart';

class _CelebrationTestController extends StateNotifier<AppState>
    implements TrazofitController {
  _CelebrationTestController(super.initialState);

  bool discarded = false;
  String? savedTitle;

  @override
  Exercise? exerciseById(String id) {
    return state.exercises.where((e) => e.id == id).firstOrNull;
  }

  @override
  WorkoutSetEntry? personalRecordForExercise(String exerciseId) => null;

  @override
  Future<void> discardWorkout() async {
    discarded = true;
    state = state.copyWith(clearActiveSession: true);
  }

  @override
  Future<WorkoutSession?> finishWorkout({
    String? routineName,
    String photoPath = '',
    String comment = '',
  }) async {
    savedTitle = routineName;
    final active = state.activeSession!;
    final titled = active.copyWith(
      routineName: (routineName != null && routineName.trim().isNotEmpty)
          ? routineName.trim()
          : active.routineName,
    );
    final completed = titled.copyWith(
      completedAt: DateTime.now(),
      photoPath: photoPath,
      comment: comment,
      personalRecords:
          calculateSessionPersonalRecords(titled, state.completedSessions),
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

WorkoutSession _session({
  required String id,
  required DateTime date,
  String name = 'Upper A',
  List<WorkoutSetEntry> sets = const [],
}) {
  return WorkoutSession(
    id: id,
    routineId: 'r1',
    routineName: name,
    startedAt: date,
    completedAt: date.add(const Duration(minutes: 45)),
    sets: sets,
    notes: '',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('workout_celebration_logic', () {
    test('volumeEquivalenceFor maps all volume buckets accurately', () {
      expect(volumeEquivalenceFor(350).labelEs, 'un piano de cola');
      expect(volumeEquivalenceFor(1800).labelEs, 'un coche compacto');
      expect(volumeEquivalenceFor(3200).labelEs, 'una camioneta pickup');
      expect(volumeEquivalenceFor(7500).labelEs, 'un elefante africano');
      expect(volumeEquivalenceFor(12500).labelEs, 'un autobús urbano');
    });

    test('calculateWeeklyWorkoutStreak counts consecutive ISO weeks and stops at gaps',
        () {
      final ref = DateTime(2026, 5, 13, 18, 0); // Week of May 11
      final sessions = [
        _session(id: 'w4', date: DateTime(2026, 5, 12, 18, 0)), // current week
        _session(id: 'w3', date: DateTime(2026, 5, 5, 18, 0)), // -1 week
        _session(id: 'w2', date: DateTime(2026, 4, 28, 18, 0)), // -2 weeks
        // Missing week of Apr 20 (gap!)
        _session(id: 'w0', date: DateTime(2026, 4, 14, 18, 0)),
      ];

      expect(calculateWeeklyWorkoutStreak(sessions, referenceDate: ref), 3);
      expect(calculateWeeklyWorkoutStreak(const [], referenceDate: ref), 0);
    });

    test(
        'deterministic PRs exclude warmups, cap 1 per category per exercise, and match across History & Summary',
        () {
      final prior = _session(
        id: 's1',
        date: DateTime(2026, 5, 1, 10, 0),
        sets: const [
          WorkoutSetEntry(
            id: 'p1',
            exerciseId: 'bench',
            exerciseName: 'Press banca',
            setNumber: 1,
            isWarmup: false,
            weightKg: 80,
            reps: 5,
            restSeconds: 90,
            completed: true,
            completedAt: null,
          ),
        ],
      );

      // Today has a 120 kg warmup (must be excluded!), plus 4 improved working sets
      // for Press banca -> must yield at most 3 PRs (weight, 1RM, volume), NEVER 11!
      final today = _session(
        id: 's2',
        date: DateTime(2026, 5, 8, 10, 0),
        sets: const [
          WorkoutSetEntry(
            id: 'w1',
            exerciseId: 'bench',
            exerciseName: 'Press banca',
            setNumber: 1,
            isWarmup: true,
            weightKg: 120,
            reps: 5,
            restSeconds: 60,
            completed: true,
            completedAt: null,
          ),
          WorkoutSetEntry(
            id: 't1',
            exerciseId: 'bench',
            exerciseName: 'Press banca',
            setNumber: 1,
            isWarmup: false,
            weightKg: 82.5,
            reps: 6,
            restSeconds: 90,
            completed: true,
            completedAt: null,
          ),
          WorkoutSetEntry(
            id: 't2',
            exerciseId: 'bench',
            exerciseName: 'Press banca',
            setNumber: 2,
            isWarmup: false,
            weightKg: 85,
            reps: 6,
            restSeconds: 90,
            completed: true,
            completedAt: null,
          ),
          WorkoutSetEntry(
            id: 't3',
            exerciseId: 'bench',
            exerciseName: 'Press banca',
            setNumber: 3,
            isWarmup: false,
            weightKg: 85,
            reps: 5,
            restSeconds: 90,
            completed: true,
            completedAt: null,
          ),
          WorkoutSetEntry(
            id: 't4',
            exerciseId: 'bench',
            exerciseName: 'Press banca',
            setNumber: 4,
            isWarmup: false,
            weightKg: 82.5,
            reps: 7,
            restSeconds: 90,
            completed: true,
            completedAt: null,
          ),
        ],
      );

      // Even if persisted session had stale/empty PRs (like remote pull), recompute unifies both!
      final recomputed = recomputeAllSessionPersonalRecords([today, prior]);
      final recomputedToday = recomputed.firstWhere((s) => s.id == 's2');
      final viaHelper = sessionPersonalRecordsFor(today, [today, prior]);

      expect(recomputedToday.personalRecords.length, 3);
      expect(viaHelper.length, recomputedToday.personalRecords.length);
      expect(
        viaHelper.map((r) => r.type).toSet(),
        equals({'weight', 'estimated_1rm', 'volume'}),
      );
      expect(viaHelper.firstWhere((r) => r.type == 'weight').value, '85 kg × 6');
    });
  });

  testWidgets(
      'Save workout edits title, shows Series label, supports Discard dialog and launches CelebrationPage',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final base = AppState.seeded();
    final active = _session(
      id: 'active-1',
      date: DateTime.now().subtract(const Duration(minutes: 40)),
      name: 'Rutina Torso',
      sets: const [
        WorkoutSetEntry(
          id: 's1',
          exerciseId: 'bench_press',
          exerciseName: 'Press banca',
          setNumber: 1,
          isWarmup: false,
          weightKg: 75,
          reps: 8,
          restSeconds: 90,
          completed: true,
          completedAt: null,
        ),
        WorkoutSetEntry(
          id: 's2',
          exerciseId: 'bench_press',
          exerciseName: 'Press banca',
          setNumber: 2,
          isWarmup: false,
          weightKg: 75,
          reps: 8,
          restSeconds: 90,
          completed: true,
          completedAt: null,
        ),
      ],
    );
    final controller = _CelebrationTestController(
      base.copyWith(activeSession: active, completedSessions: const []),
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
          path: '${AppRoutes.workoutCelebration}/:sessionId',
          builder: (context, state) => WorkoutCelebrationPage(
            sessionId: state.pathParameters['sessionId'] ?? '',
            fallbackSession: state.extra as WorkoutSession?,
          ),
        ),
        GoRoute(
          path: AppRoutes.routines,
          builder: (_, _) => const Scaffold(body: Text('Routines Page')),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('Home Page')),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [trazofitControllerProvider.overrideWith((_) => controller)],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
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

    expect(find.text('Series'), findsOneWidget);
    expect(find.text('Descartar entreno'), findsOneWidget);

    await tester.tap(find.text('Descartar entreno'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Seguir entrenando'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Descartar entreno'), findsOneWidget);
    final keepButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Seguir entrenando'),
    );
    expect(keepButton.onPressed, isNotNull);
    await tester.tap(find.text('Seguir entrenando'));
    await tester.pumpAndSettle();

    // Edit workout title before saving
    await tester.enterText(
      find.widgetWithText(TextField, 'Título del entreno'),
      'Torso Fuerza PR',
    );
    await tester.tap(find.text('Guardar y finalizar'));
    await tester.pumpAndSettle();

    expect(controller.savedTitle, 'Torso Fuerza PR');
    expect(find.text('¡Bien hecho!'), findsOneWidget);
    expect(find.text('Este es tu entreno número 1'), findsOneWidget);
    expect(find.text('Torso Fuerza PR'), findsWidgets);
    expect(find.text('TRAZOFIT'), findsWidgets);
    expect(find.text('@atleta'), findsWidgets);
  });

  testWidgets('WorkoutCelebrationPage carousel renders Volume, Streak, PR cards & Copy Text',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );

    final base = AppState.seeded();
    final ex = base.exercises.first;
    final now = DateTime.now();
    final completed = _session(
      id: 'c1',
      date: now.subtract(const Duration(minutes: 45)),
      name: 'Empuje Pesado',
      sets: [
        WorkoutSetEntry(
          id: 's1',
          exerciseId: ex.id,
          exerciseName: ex.name,
          setNumber: 1,
          isWarmup: false,
          weightKg: 100,
          reps: 15, // 1500 kg -> coche compacto
          restSeconds: 90,
          completed: true,
          completedAt: now,
        ),
      ],
    );
    final controller = _CelebrationTestController(
      base.copyWith(completedSessions: [completed]),
    );

    Uint8List? exportedBytes;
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
          home: WorkoutCelebrationPage(
            sessionId: 'c1',
            onImageExported: (bytes) => exportedBytes = bytes,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Slide 1: Summary
    expect(find.text('Empuje Pesado'), findsWidgets);
    expect(find.text('3 🏆'), findsOneWidget);

    // Swipe to Slide 2: Anatomical Muscle Map
    await tester.drag(find.byType(PageView), const Offset(-450, 0));
    await tester.pumpAndSettle();
    expect(find.text('MÚSCULOS'), findsOneWidget);
    expect(find.text('Frontal'), findsOneWidget);
    expect(find.text('Posterior'), findsOneWidget);

    // Swipe to Slide 3: Breakdown
    await tester.drag(find.byType(PageView), const Offset(-450, 0));
    await tester.pumpAndSettle();
    expect(find.textContaining('1× '), findsWidgets);

    // Swipe to Slide 4: Volume equivalence
    await tester.drag(find.byType(PageView), const Offset(-450, 0));
    await tester.pumpAndSettle();
    expect(find.text('Has levantado un total de 1.500 kg'), findsOneWidget);
    expect(find.textContaining('un coche compacto'), findsOneWidget);

    // Swipe to Slide 5: Weekly Streak
    await tester.drag(find.byType(PageView), const Offset(-450, 0));
    await tester.pumpAndSettle();
    expect(find.text('semana consecutiva entrenando'), findsOneWidget);

    // Swipe to Slide 6: PR card
    await tester.drag(find.byType(PageView), const Offset(-450, 0));
    await tester.pumpAndSettle();
    expect(find.text('Mayor peso'), findsOneWidget);
    expect(find.text('100 kg × 15'), findsOneWidget);

    // Copy text button copies full summary
    await tester.tap(find.text('Copiar texto'));
    await tester.pumpAndSettle();
    expect(copiedText, isNotNull);
    expect(copiedText, contains('Empuje Pesado — TRAZOFIT'));

    // Share image captures non-empty PNG via RepaintBoundary
    await tester.tap(find.text('Compartir imagen'));
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 30 && exportedBytes == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pump();
    expect(exportedBytes, isNotNull);
    expect(exportedBytes!.length, greaterThan(100));
  });

  testWidgets('HistoryPage shows consistent PR count matching deterministic calculator',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final s = _session(
      id: 'h1',
      date: DateTime(2026, 5, 10, 18, 0),
      name: 'Pierna A',
      sets: const [
        WorkoutSetEntry(
          id: 'w',
          exerciseId: 'squat',
          exerciseName: 'Sentadilla',
          setNumber: 1,
          isWarmup: true,
          weightKg: 140,
          reps: 3,
          restSeconds: 60,
          completed: true,
          completedAt: null,
        ),
        WorkoutSetEntry(
          id: 'e1',
          exerciseId: 'squat',
          exerciseName: 'Sentadilla',
          setNumber: 1,
          isWarmup: false,
          weightKg: 100,
          reps: 8,
          restSeconds: 120,
          completed: true,
          completedAt: null,
        ),
        WorkoutSetEntry(
          id: 'e2',
          exerciseId: 'squat',
          exerciseName: 'Sentadilla',
          setNumber: 2,
          isWarmup: false,
          weightKg: 100,
          reps: 8,
          restSeconds: 120,
          completed: true,
          completedAt: null,
        ),
      ],
    );

    // Even if stored personalRecords had stale `personalRecords: const []` (`0 PR`),
    // HistoryPage shows `3 PR` (consistent with Summary/Celebration).
    final controller = _CelebrationTestController(
      AppState.seeded().copyWith(completedSessions: [s]),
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
          home: const HistoryPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 PR'), findsOneWidget);
  });
}
