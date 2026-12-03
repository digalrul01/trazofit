import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/widgets/muscle_map_widget.dart';
import 'package:trazofit/features/exercises/presentation/pages/exercises_pages.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/workout_session/domain/exercise_progression.dart';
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
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const ex1 = Exercise(
    id: 'ex_1',
    name: 'Bench Press',
    nameTranslations: {'es': 'Press banca', 'en': 'Bench Press'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
  );
  const ex2 = Exercise(
    id: 'ex_2',
    name: 'Squat',
    nameTranslations: {'es': 'Sentadilla', 'en': 'Squat'},
    muscleGroup: MuscleGroup.legs,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );
  const ex3 = Exercise(
    id: 'ex_3',
    name: 'Barbell Row',
    nameTranslations: {'es': 'Remo con barra', 'en': 'Barbell Row'},
    muscleGroup: MuscleGroup.back,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );

  group('Active workout live editing & RestTimerController', () {
    test(
        'startWorkout creates C1/C2 warmups + 1..N working sets, and live editing updates sets, rest, order, replace and remove',
        () async {
      final routine = Routine(
        id: 'r_test',
        name: 'Full Body',
        notes: '',
        isTemplate: false,
        updatedAt: DateTime(2026, 12, 1),
        exercises: const [
          RoutineExercise(
            id: 're1',
            exerciseId: 'ex_1',
            order: 0,
            warmupSets: 2,
            workingSets: 2,
            targetReps: 10,
            targetRepsMin: 8,
            targetRepsMax: 10,
            restSeconds: 150,
            notes: '',
          ),
          RoutineExercise(
            id: 're2',
            exerciseId: 'ex_2',
            order: 1,
            warmupSets: 0,
            workingSets: 2,
            targetReps: 8,
            restSeconds: 120,
            notes: '',
          ),
        ],
      );

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [ex1, ex2, ex3])
            .copyWith(routines: [routine]),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      addTearDown(controller.dispose);
      await controller.load();

      final session = await controller.startWorkout('r_test');
      expect(session, isNotNull);

      final ex1Sets =
          session!.sets.where((s) => s.exerciseId == 'ex_1').toList();
      expect(ex1Sets.length, equals(4));
      expect(ex1Sets[0].isWarmup, isTrue);
      expect(ex1Sets[0].setNumber, equals(1));
      expect(ex1Sets[1].isWarmup, isTrue);
      expect(ex1Sets[1].setNumber, equals(2));
      expect(ex1Sets[2].isWarmup, isFalse);
      expect(ex1Sets[2].setNumber, equals(1));
      expect(ex1Sets[3].isWarmup, isFalse);
      expect(ex1Sets[3].setNumber, equals(2));

      // Toggle a normal set to warmup & verify renumbering
      await controller.toggleSetWarmup(ex1Sets[2].id);
      var updatedEx1 = controller.state.activeSession!.sets
          .where((s) => s.exerciseId == 'ex_1')
          .toList();
      expect(updatedEx1.where((s) => s.isWarmup).length, equals(3));
      expect(updatedEx1.where((s) => !s.isWarmup).single.setNumber, equals(1));

      // Delete one set
      await controller.removeWorkoutSet(updatedEx1.first.id);
      updatedEx1 = controller.state.activeSession!.sets
          .where((s) => s.exerciseId == 'ex_1')
          .toList();
      expect(updatedEx1.length, equals(3));

      // Live rest update
      await controller.updateWorkoutExerciseRest('ex_1', 90);
      expect(
        controller.state.activeSession!.sets
            .where((s) => s.exerciseId == 'ex_1')
            .every((s) => s.restSeconds == 90),
        isTrue,
      );

      // Reorder exercises: ex_2 before ex_1
      await controller.reorderWorkoutExercises(['ex_2', 'ex_1']);
      expect(
        controller.state.activeSession!.sets.first.exerciseId,
        equals('ex_2'),
      );

      // Replace ex_2 with ex_3 keeping position
      await controller.replaceWorkoutExercise(
        oldExerciseId: 'ex_2',
        newExercise: ex3,
      );
      expect(
        controller.state.activeSession!.sets.first.exerciseId,
        equals('ex_3'),
      );
      expect(
        controller.state.activeSession!.sets
            .where((s) => s.exerciseId == 'ex_2'),
        isEmpty,
      );

      // Remove ex_3
      await controller.removeWorkoutExercise('ex_3');
      expect(
        controller.state.activeSession!.sets
            .where((s) => s.exerciseId == 'ex_3'),
        isEmpty,
      );
    });

    test('RestTimerController.addSeconds adjusts remainingSeconds by ±10s and skips at <=0',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final timer = container.read(restTimerProvider.notifier);
      timer.start(25);
      expect(container.read(restTimerProvider).remainingSeconds, equals(25));

      timer.addSeconds(10);
      expect(container.read(restTimerProvider).remainingSeconds, equals(35));
      expect(container.read(restTimerProvider).totalSeconds, equals(35));

      timer.addSeconds(-10);
      expect(container.read(restTimerProvider).remainingSeconds, equals(25));

      timer.addSeconds(-30);
      expect(container.read(restTimerProvider).active, isFalse);
    });

    test(
        'RestTimerController computes remaining time from wall-clock targetEndTime across delayed ticks, pause/resume and expiry',
        () async {
      var fakeNow = DateTime(2026, 12, 2, 18, 0, 0);
      final repo = _InMemoryRepo(AppState.seeded());
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      final container = ProviderContainer(
        overrides: [
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
          trazofitControllerProvider.overrideWith((ref) => controller),
          restTimerClockProvider.overrideWithValue(() => fakeNow),
        ],
      );
      addTearDown(container.dispose);

      final timer = container.read(restTimerProvider.notifier);
      timer.start(90);
      var state = container.read(restTimerProvider);
      expect(state.remainingSeconds, equals(90));
      expect(state.targetEndTime, equals(DateTime(2026, 12, 2, 18, 1, 30)));

      // Simulate 42.3s passing without any timer ticks firing (e.g. backgrounded/delayed)
      fakeNow = fakeNow.add(const Duration(milliseconds: 42300));
      timer.syncWithClock();
      state = container.read(restTimerProvider);
      expect(state.remainingSeconds, equals(48));
      expect(state.label, equals('00:48'));

      // Pause and advance wall clock 60s -> remaining time must stay frozen
      timer.pause();
      state = container.read(restTimerProvider);
      expect(state.running, isFalse);
      expect(state.remainingSeconds, equals(48));

      fakeNow = fakeNow.add(const Duration(seconds: 60));
      timer.syncWithClock();
      expect(container.read(restTimerProvider).remainingSeconds, equals(48));

      // Adjust +15s while paused -> 47.7 + 15 = 62.7 -> 63s
      timer.addSeconds(15);
      expect(container.read(restTimerProvider).remainingSeconds, equals(63));

      // Resume -> sets new targetEndTime relative to current fakeNow
      timer.resume();
      state = container.read(restTimerProvider);
      expect(state.running, isTrue);
      expect(
        state.targetEndTime,
        equals(fakeNow.add(const Duration(milliseconds: 62700))),
      );

      // Advance past targetEndTime -> finishes cleanly to idle
      fakeNow = fakeNow.add(const Duration(seconds: 63));
      timer.syncWithClock();
      state = container.read(restTimerProvider);
      expect(state.active, isFalse);
      expect(state.running, isFalse);
      expect(state.remainingSeconds, equals(0));
    });
  });

  group('ActiveWorkoutPage light theme & live UI controls', () {
    testWidgets(
        'uses light neobrutalist colors for hero & rest bar, ±10s buttons, warmup sheet, rest sheet and 3-dot menu',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final session = WorkoutSession(
        id: 'active_1',
        routineId: 'r_1',
        routineName: 'Torso',
        startedAt: DateTime.now().subtract(const Duration(minutes: 10)),
        completedAt: null,
        notes: '',
        sets: const [
          WorkoutSetEntry(
            id: 'set_c1',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 1,
            weightKg: 40,
            reps: 10,
            isWarmup: true,
            completed: false,
            restSeconds: 120,
            completedAt: null,
          ),
          WorkoutSetEntry(
            id: 'set_1',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 1,
            weightKg: 80,
            reps: 8,
            isWarmup: false,
            completed: false,
            restSeconds: 120,
            completedAt: null,
          ),
        ],
      );

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [ex1, ex2, ex3])
            .copyWith(activeSession: session),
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
            home: const ActiveWorkoutPage(),
          ),
        ),
      );
      await tester.pump();

      // Hero uses light surface (#FFFFFF) and #111111 ink title
      final heroTitle = tester.widget<Text>(find.text('Entrenamiento activo'));
      expect(heroTitle.style?.color, equals(AppColors.ink));

      // Start rest timer to verify _RestBar with ±10s buttons in light neobrutalist style
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ActiveWorkoutPage)),
      );
      container.read(restTimerProvider.notifier).start(120);
      await tester.pump();
      expect(find.text('-10s'), findsOneWidget);
      expect(find.text('+10s'), findsOneWidget);
      expect(find.text('02:00'), findsOneWidget);

      // Tap +10s -> 02:10, tap -10s -> 02:00, then skip rest timer
      await tester.tap(find.text('+10s'));
      await tester.pump();
      expect(find.text('02:10'), findsOneWidget);
      await tester.tap(find.text('-10s'));
      await tester.pump();
      expect(find.text('02:00'), findsOneWidget);

      // Advance fake clock 15s and resume lifecycle -> countdown jumps accurately
      await tester.pump(const Duration(seconds: 15));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('01:45'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.skip_next));
      await tester.pump();

      // Tap set badge C1 -> opens Warmup / Delete sheet
      await tester.tap(find.text('C1'));
      await tester.pumpAndSettle();
      expect(find.text('Cambiar a serie normal'), findsOneWidget);
      expect(find.text('Eliminar serie'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Tap 'Descanso 2 min' -> opens live rest editor sheet
      await tester.tap(find.text('Descanso 2 min'));
      await tester.pumpAndSettle();
      expect(find.text('Descanso del ejercicio'), findsOneWidget);
      expect(find.text('2m 30s'), findsOneWidget);
      await tester.tap(find.text('2m 30s'));
      await tester.pump();
      await tester.tap(find.text('Listo'));
      await tester.pumpAndSettle();
      expect(find.text('Descanso 2 min 30s'), findsOneWidget);

      // Tap 3-dot menu -> Reordenar, Reemplazar, Eliminar (NO superseries)
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      expect(find.text('Reordenar ejercicios'), findsOneWidget);
      expect(find.text('Reemplazar ejercicio'), findsOneWidget);
      expect(find.text('Eliminar ejercicio'), findsOneWidget);
      expect(find.textContaining('Superserie'), findsNothing);
    });
  });

  group('Live add/remove sets, full exercise detail & progression hints', () {
    test(
        'buildExerciseLastSessionHint suggests +2.5 kg or +1 rep cleanly when top reps are hit',
        () {
      final prevDate = DateTime(2026, 11, 28, 18);
      final completedBenchSession = WorkoutSession(
        id: 'done_bench',
        routineId: 'r1',
        routineName: 'Torso',
        startedAt: prevDate,
        completedAt: prevDate.add(const Duration(minutes: 45)),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'w1',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 1,
            isWarmup: true,
            weightKg: 40,
            reps: 12,
            restSeconds: 120,
            completed: true,
            completedAt: prevDate,
          ),
          WorkoutSetEntry(
            id: 's1',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 1,
            isWarmup: false,
            weightKg: 80,
            reps: 10,
            restSeconds: 120,
            completed: true,
            completedAt: prevDate,
          ),
          WorkoutSetEntry(
            id: 's2',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 2,
            isWarmup: false,
            weightKg: 80,
            reps: 10,
            restSeconds: 120,
            completed: true,
            completedAt: prevDate,
          ),
        ],
      );

      final barbellHint = buildExerciseLastSessionHint(
        exercise: ex1,
        completedSessions: [completedBenchSession],
        targetRepsMax: 10,
      );
      expect(barbellHint, isNotNull);
      expect(barbellHint!.referenceWeightKg, equals(80));
      expect(barbellHint.referenceReps, equals(10));
      expect(
        barbellHint.suggestion?.kind,
        equals(ProgressionSuggestionKind.increaseWeight),
      );
      expect(barbellHint.suggestion?.weightIncrementKg, equals(2.5));
      expect(barbellHint.suggestion?.suggestedWeightKg, equals(82.5));

      // Small dumbbell suggests +1 rep rather than +2.5 kg jump.
      const smallDumbbellEx = Exercise(
        id: 'ex_db',
        name: 'Lateral Raise',
        nameTranslations: {'es': 'Elevaciones laterales', 'en': 'Lateral Raise'},
        muscleGroup: MuscleGroup.shoulders,
        type: ExerciseType.strength,
        description: '',
        equipment: 'Mancuerna',
        instructions: [],
        commonMistakes: [],
        mediaLabel: '',
        imageAsset: '',
      );
      final smallDbSession = WorkoutSession(
        id: 'done_db',
        routineId: 'r1',
        routineName: 'Hombros',
        startedAt: prevDate,
        completedAt: prevDate.add(const Duration(minutes: 30)),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'db1',
            exerciseId: 'ex_db',
            exerciseName: 'Elevaciones laterales',
            setNumber: 1,
            isWarmup: false,
            weightKg: 8,
            reps: 12,
            restSeconds: 60,
            completed: true,
            completedAt: prevDate,
          ),
          WorkoutSetEntry(
            id: 'db2',
            exerciseId: 'ex_db',
            exerciseName: 'Elevaciones laterales',
            setNumber: 2,
            isWarmup: false,
            weightKg: 8,
            reps: 12,
            restSeconds: 60,
            completed: true,
            completedAt: prevDate,
          ),
        ],
      );
      final smallDbHint = buildExerciseLastSessionHint(
        exercise: smallDumbbellEx,
        completedSessions: [smallDbSession],
        targetRepsMax: 12,
      );
      expect(
        smallDbHint?.suggestion?.kind,
        equals(ProgressionSuggestionKind.increaseReps),
      );
      expect(smallDbHint?.suggestion?.repIncrement, equals(1));
      expect(smallDbHint?.suggestion?.suggestedReps, equals(13));

      // Incomplete top reps in at least one working set -> no suggestion.
      final missedRepsSession = completedBenchSession.copyWith(
        sets: [
          completedBenchSession.sets[1],
          completedBenchSession.sets[2].copyWith(reps: 8),
        ],
      );
      final noSuggestionHint = buildExerciseLastSessionHint(
        exercise: ex1,
        completedSessions: [missedRepsSession],
        targetRepsMax: 10,
      );
      expect(noSuggestionHint, isNotNull);
      expect(noSuggestionHint!.suggestion, isNull);
    });

    testWidgets(
        'adds/removes live sets safely, shows last-session hint and opens full ExerciseDetailPage from info icon',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      await tester.runAsync(() => MuscleMapWidget.loadTemplates());

      final prevDate = DateTime(2026, 11, 30, 18);
      final routine = Routine(
        id: 'r_prog',
        name: 'Pecho fuerza',
        notes: '',
        isTemplate: false,
        updatedAt: prevDate,
        exercises: const [
          RoutineExercise(
            id: 're_prog',
            exerciseId: 'ex_1',
            order: 0,
            warmupSets: 0,
            workingSets: 2,
            targetReps: 8,
            targetRepsMin: 6,
            targetRepsMax: 8,
            restSeconds: 120,
            notes: '',
          ),
        ],
      );

      final previousCompleted = WorkoutSession(
        id: 'prev_done',
        routineId: 'r_prog',
        routineName: 'Pecho fuerza',
        startedAt: prevDate,
        completedAt: prevDate.add(const Duration(minutes: 40)),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'prev_s1',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 1,
            isWarmup: false,
            weightKg: 80,
            reps: 8,
            restSeconds: 120,
            completed: true,
            completedAt: prevDate,
          ),
          WorkoutSetEntry(
            id: 'prev_s2',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 2,
            isWarmup: false,
            weightKg: 80,
            reps: 8,
            restSeconds: 120,
            completed: true,
            completedAt: prevDate,
          ),
        ],
      );

      final active = WorkoutSession(
        id: 'active_prog',
        routineId: 'r_prog',
        routineName: 'Pecho fuerza',
        startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
        completedAt: null,
        notes: '',
        sets: const [
          WorkoutSetEntry(
            id: 'cur_s1',
            exerciseId: 'ex_1',
            exerciseName: 'Press banca',
            setNumber: 1,
            isWarmup: false,
            weightKg: 80,
            reps: 8,
            restSeconds: 120,
            completed: false,
            completedAt: null,
          ),
        ],
      );

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [ex1, ex2, ex3]).copyWith(
          routines: [routine],
          completedSessions: [previousCompleted],
          activeSession: active,
        ),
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
            home: const ActiveWorkoutPage(),
          ),
        ),
      );
      await tester.pump();

      // Shows last-session compact reference + conservative progression hint.
      expect(find.text('Última vez: 80 kg × 8'), findsOneWidget);
      expect(find.text('Sugerencia: +2.5 kg'), findsOneWidget);

      // Initially 1 set -> progress is 0/1 and delete icon is safely disabled.
      expect(find.text('0/1'), findsOneWidget);
      final deleteBtnFinder =
          find.widgetWithIcon(IconButton, Icons.delete_outline_rounded);
      expect(deleteBtnFinder, findsOneWidget);
      final soleDeleteBtn = tester.widget<IconButton>(deleteBtnFinder);
      expect(soleDeleteBtn.onPressed, isNull);

      // Add a working set and a warmup set live.
      await tester.tap(find.text('Añadir serie'));
      await tester.pump();
      expect(find.text('0/2'), findsOneWidget);

      await tester.tap(find.text('Calentamiento'));
      await tester.pump();
      expect(find.text('0/2'), findsOneWidget);
      expect(find.text('0/1'), findsOneWidget);
      expect(find.text('C1'), findsOneWidget);
      final warmupBtnText = tester.widget<Text>(find.text('Calentamiento'));
      expect(warmupBtnText.softWrap, isFalse);
      expect(warmupBtnText.maxLines, equals(1));

      // Remove the warmup set (first delete icon) and 1 working set cleanly.
      await tester.tap(
        find.widgetWithIcon(IconButton, Icons.delete_outline_rounded).first,
      );
      await tester.pump();
      expect(find.text('C1'), findsNothing);
      expect(find.text('0/2'), findsOneWidget);

      await tester.tap(
        find.widgetWithIcon(IconButton, Icons.delete_outline_rounded).last,
      );
      await tester.pump();
      expect(find.text('0/1'), findsOneWidget);

      // Attempting controller removal of the last remaining set is a safe no-op.
      await controller.removeWorkoutSet('cur_s1');
      expect(controller.state.activeSession?.totalSets, equals(1));

      // Tapping (i) opens the full new ExerciseDetailPage with 3 tabs & MuscleMapWidget.
      await tester.tap(find.byIcon(Icons.info_outline));
      await tester.pumpAndSettle();

      expect(find.byType(ExerciseDetailPage), findsOneWidget);
      expect(find.text('Resumen'), findsOneWidget);
      expect(find.text('Historial'), findsOneWidget);
      expect(find.text('Indicaciones'), findsOneWidget);
      expect(find.byType(MuscleMapWidget), findsOneWidget);
      expect(find.text('Récords personales'), findsOneWidget);

      // Navigate back safely to ActiveWorkoutPage.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveWorkoutPage), findsOneWidget);
    });
  });
}
