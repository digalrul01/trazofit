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
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/workout_session/domain/exercise_progression.dart';
import 'package:trazofit/features/workout_session/presentation/pages/workout_pages.dart';
import 'package:trazofit/shared/widgets/exercise_media_image.dart';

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
  Future<void> requestWorkoutNotificationPermission() async {}

  @override
  Future<void> showActiveWorkout({
    required String title,
    required String body,
    DateTime? targetEndTime,
  }) async {}

  @override
  Future<void> cancelActiveWorkout() async {}

  @override
  Future<void> showWorkoutRestDone({String? title, String? body}) async {}

  @override
  Future<void> scheduleWorkoutRestDone({
    required DateTime scheduledAt,
    String? title,
    String? body,
  }) async {}

  @override
  Future<void> cancelWorkoutRestDone() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<void> _pumpWorkoutAnimations(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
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
          AppState.seeded(
            exercises: const [ex1, ex2, ex3],
          ).copyWith(routines: [routine]),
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

        final ex1Sets = session!.sets
            .where((s) => s.exerciseId == 'ex_1')
            .toList();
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
        expect(
          updatedEx1.where((s) => !s.isWarmup).single.setNumber,
          equals(1),
        );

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
          controller.state.activeSession!.sets.where(
            (s) => s.exerciseId == 'ex_2',
          ),
          isEmpty,
        );

        // Remove ex_3
        await controller.removeWorkoutExercise('ex_3');
        expect(
          controller.state.activeSession!.sets.where(
            (s) => s.exerciseId == 'ex_3',
          ),
          isEmpty,
        );

        await controller.addWorkoutExercise(ex3);
        final addedSets = controller.state.activeSession!.sets
            .where((set) => set.exerciseId == ex3.id)
            .toList();
        expect(addedSets, hasLength(3));
        expect(addedSets.map((set) => set.setNumber), [1, 2, 3]);
        expect(addedSets.map((set) => set.restSeconds).toSet(), {90});
        expect(
          controller
              .routineById('r_test')!
              .exercises
              .map((item) => item.exerciseId),
          ['ex_1', 'ex_2'],
        );
        expect(
          repo.stored.activeSession!.sets.where(
            (set) => set.exerciseId == ex3.id,
          ),
          hasLength(3),
        );
      },
    );

    test(
      'RestTimerController.addSeconds adjusts remainingSeconds by ±10s and skips at <=0',
      () {
        final container = ProviderContainer(
          overrides: [
            notificationServiceProvider.overrideWithValue(
              _FakeNotificationService(),
            ),
          ],
        );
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
      },
    );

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
      },
    );
  });

  group('ActiveWorkoutPage light theme & live UI controls', () {
    testWidgets(
      'uses Hevy header, ±15 s rest controls, warmup sheet, rest sheet and exercise menu',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 3200);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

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
          AppState.seeded(
            exercises: const [ex1, ex2, ex3],
          ).copyWith(activeSession: session),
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
              notificationServiceProvider.overrideWithValue(
                _FakeNotificationService(),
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
              home: const ActiveWorkoutPage(),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Torso'), findsOneWidget);

        // Start rest timer and verify the ±15-second controls.
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ActiveWorkoutPage)),
        );
        container.read(restTimerProvider.notifier).start(120);
        await tester.pump();
        expect(find.text('-15 s'), findsOneWidget);
        expect(find.text('+15 s'), findsOneWidget);
        expect(find.text('02:00'), findsOneWidget);

        // Tap +15 s -> 02:15, tap -15 s -> 02:00, then skip rest timer.
        await tester.tap(find.text('+15 s'));
        await tester.pump();
        expect(find.text('02:15'), findsOneWidget);
        await tester.tap(find.text('-15 s'));
        await tester.pump();
        expect(find.text('02:00'), findsOneWidget);

        // Advance fake clock 15s and resume lifecycle -> countdown jumps accurately
        await tester.pump(const Duration(seconds: 15));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(find.text('01:45'), findsOneWidget);

        await tester.tap(find.text('Omitir'));
        await tester.pump();

        // Tap set badge C1 -> opens warmup options.
        await tester.tap(find.text('C1'));
        await _pumpWorkoutAnimations(tester);
        expect(find.text('Cambiar a serie normal'), findsOneWidget);
        expect(find.text('Eliminar serie'), findsNothing);
        await tester.binding.handlePopRoute();
        await _pumpWorkoutAnimations(tester);

        // Change the exercise rest value through its menu.
        await tester.tap(find.byIcon(Icons.more_vert));
        await _pumpWorkoutAnimations(tester);
        await tester.tap(find.text('Descanso del ejercicio'));
        await _pumpWorkoutAnimations(tester);
        expect(find.text('Descanso del ejercicio'), findsOneWidget);
        expect(find.text('2m 30s'), findsOneWidget);
        await tester.tap(find.text('2m 30s'));
        await tester.pump();
        await tester.tap(find.text('Listo'));
        await _pumpWorkoutAnimations(tester);
        expect(
          controller.state.activeSession!.sets.every(
            (set) => set.restSeconds == 150,
          ),
          isTrue,
        );

        // Tap 3-dot menu -> Reordenar, Reemplazar, Eliminar (NO superseries)
        await tester.tap(find.byIcon(Icons.more_vert));
        await _pumpWorkoutAnimations(tester);
        expect(find.text('Reordenar ejercicios'), findsOneWidget);
        expect(find.text('Reemplazar ejercicio'), findsOneWidget);
        expect(find.text('Eliminar ejercicio'), findsOneWidget);
        expect(find.textContaining('Superserie'), findsNothing);
        await tester.tapAt(const Offset(10, 10));
        await _pumpWorkoutAnimations(tester);
      },
    );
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
          nameTranslations: {
            'es': 'Elevaciones laterales',
            'en': 'Lateral Raise',
          },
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
      },
    );

    testWidgets(
      'adds/removes sets with swipe, shows previous values in the table and opens muscle distribution',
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
              notificationServiceProvider.overrideWithValue(
                _FakeNotificationService(),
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
              home: const ActiveWorkoutPage(),
            ),
          ),
        );
        await tester.pump();

        // Previous performance appears in the table column, not a separate card.
        expect(find.text('ANTERIOR'), findsOneWidget);
        expect(find.text('80×8'), findsOneWidget);
        expect(find.textContaining('Última vez'), findsNothing);

        // Initially 1 set -> swiping left does NOT reveal delete when only 1 set remains.
        expect(find.text('0/1'), findsOneWidget);
        final soleRowFinder = find.byKey(const ValueKey('dismiss_set_cur_s1'));
        final soleRect = tester.getRect(soleRowFinder);
        await tester.dragFrom(
          Offset(soleRect.right - 20, soleRect.center.dy),
          const Offset(-200, 0),
        );
        await _pumpWorkoutAnimations(tester);
        expect(
          find.byKey(const ValueKey('delete_set_action_cur_s1')),
          findsNothing,
        );

        // Add a working set and a warmup set live.
        await tester.tap(find.text('Añadir serie'));
        await tester.pump();
        expect(find.text('0/2'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('exercise_menu_ex_1')));
        await _pumpWorkoutAnimations(tester);
        await tester.tap(find.text('Calentamiento'));
        await _pumpWorkoutAnimations(tester);
        expect(find.text('0/3'), findsOneWidget);
        expect(find.text('0/1'), findsNothing);
        expect(find.text('C1'), findsOneWidget);
        // Swiping left reveals & pins "Eliminar serie" WITHOUT deleting immediately.
        final warmupSet = controller.state.activeSession!.sets.firstWhere(
          (set) => set.isWarmup,
        );
        final warmupFinder = find.byKey(
          ValueKey('dismiss_set_${warmupSet.id}'),
        );
        final warmupRect = tester.getRect(warmupFinder);
        await tester.dragFrom(
          Offset(warmupRect.right - 20, warmupRect.center.dy),
          const Offset(-300, 0),
        );
        await _pumpWorkoutAnimations(tester);
        expect(
          controller.state.activeSession!.sets.where((set) => set.isWarmup),
          isNotEmpty,
        );
        final warmupDeleteBtn = find.byKey(
          ValueKey('delete_set_action_${warmupSet.id}'),
        );
        expect(warmupDeleteBtn, findsOneWidget);

        // Explicit tap deletes the set.
        await tester.tap(warmupDeleteBtn);
        await _pumpWorkoutAnimations(tester);
        expect(
          controller.state.activeSession!.sets.where((set) => set.isWarmup),
          isEmpty,
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('C1'), findsNothing);
        expect(find.text('0/2'), findsOneWidget);

        final addedWorkingSet = controller.state.activeSession!.sets.firstWhere(
          (set) => !set.isWarmup && set.id != 'cur_s1',
        );
        final workingFinder = find.byKey(
          ValueKey('dismiss_set_${addedWorkingSet.id}'),
        );
        final workingRect = tester.getRect(workingFinder);
        await tester.dragFrom(
          Offset(workingRect.right - 20, workingRect.center.dy),
          const Offset(-300, 0),
        );
        await _pumpWorkoutAnimations(tester);
        expect(find.text('0/2'), findsOneWidget);
        await tester.tap(
          find.byKey(ValueKey('delete_set_action_${addedWorkingSet.id}')),
        );
        await _pumpWorkoutAnimations(tester);
        expect(find.text('0/1'), findsOneWidget);

        // Attempting controller removal of the last remaining set is a safe no-op.
        await controller.removeWorkoutSet('cur_s1');
        expect(controller.state.activeSession?.totalSets, equals(1));

        await tester.tap(find.byKey(const ValueKey('mini_muscle_map_button')));
        await _pumpWorkoutAnimations(tester);

        expect(find.byType(MuscleMapWidget), findsNWidgets(2));
        expect(
          find.byKey(const ValueKey('muscle_distribution_sheet')),
          findsOneWidget,
        );
        expect(find.text('Frontal'), findsOneWidget);
        expect(find.text('Posterior'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await _pumpWorkoutAnimations(tester);
        expect(find.byType(ActiveWorkoutPage), findsOneWidget);
      },
    );

    testWidgets(
      'ActiveWorkoutPage reorder sheet moves exercise down & up accurately via onReorderItem',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final now = DateTime(2026, 12, 7, 10, 0);
        final active = WorkoutSession(
          id: 'active_reorder',
          routineId: 'r_reord',
          routineName: 'Full Body',
          startedAt: now,
          completedAt: null,
          notes: '',
          sets: [
            WorkoutSetEntry(
              id: 's1',
              exerciseId: 'ex_1',
              exerciseName: 'Press banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 60,
              reps: 10,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 's2',
              exerciseId: 'ex_2',
              exerciseName: 'Sentadilla',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 8,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 's3',
              exerciseId: 'ex_3',
              exerciseName: 'Remo',
              setNumber: 1,
              isWarmup: false,
              weightKg: 70,
              reps: 10,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(exercises: const [ex1, ex2, ex3]).copyWith(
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
              notificationServiceProvider.overrideWithValue(
                _FakeNotificationService(),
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
              home: const ActiveWorkoutPage(),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byKey(const ValueKey('exercise_menu_ex_1')));
        await _pumpWorkoutAnimations(tester);
        await tester.tap(find.text('Reordenar ejercicios'));
        await _pumpWorkoutAnimations(tester);

        final reorderList = tester.widget<ReorderableListView>(
          find.byType(ReorderableListView),
        );
        // Move item 0 (ex_1) to final index 2 -> [ex_2, ex_3, ex_1]
        reorderList.onReorderItem!(0, 2);
        await tester.pump();
        // Move item 1 (ex_3) up to index 0 -> [ex_3, ex_2, ex_1]
        reorderList.onReorderItem!(1, 0);
        await tester.pump();

        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(FilledButton),
          ),
        );
        await _pumpWorkoutAnimations(tester);

        final finalOrder = controller.state.activeSession!.sets
            .map((s) => s.exerciseId)
            .toList();
        expect(finalOrder, equals(['ex_3', 'ex_2', 'ex_1']));
      },
    );

    testWidgets(
      'ActiveWorkoutPage opens exercise animation modal on header tap without blocking menu and styles discard actions in red',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final active = WorkoutSession(
          id: 'ws_anim_discard',
          routineId: 'r_1',
          routineName: 'Torso 1',
          startedAt: DateTime(2026, 12, 1, 10, 0),
          completedAt: null,
          notes: '',
          sets: const [
            WorkoutSetEntry(
              id: 's1',
              exerciseId: 'ex_1',
              exerciseName: 'Press banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 60,
              reps: 10,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(exercises: const [ex1]).copyWith(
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
              notificationServiceProvider.overrideWithValue(
                _FakeNotificationService(),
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
              home: const ActiveWorkoutPage(),
            ),
          ),
        );
        await tester.pump();

        // 1. Tap exercise header/thumbnail -> opens animation modal
        await tester.tap(
          find.byKey(const ValueKey('workout_exercise_animation_tap_ex_1')),
        );
        await _pumpWorkoutAnimations(tester);

        expect(find.text('Animación del ejercicio · Barra'), findsOneWidget);
        final media = tester.widget<ExerciseMediaImage>(
          find.byKey(const ValueKey('exercise_animation_media_ex_1')),
        );
        expect(media.showAnimation, isTrue);

        // Close modal
        await tester.tap(
          find.byKey(const ValueKey('close_exercise_animation_sheet')),
        );
        await _pumpWorkoutAnimations(tester);
        expect(find.text('Animación del ejercicio · Barra'), findsNothing);

        // 2. Three-dot menu still works independently
        await tester.tap(find.byKey(const ValueKey('exercise_menu_ex_1')));
        await _pumpWorkoutAnimations(tester);
        expect(find.text('Descanso del ejercicio'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await _pumpWorkoutAnimations(tester);

        // 3. Discard button & confirmation dialog use destructive red
        final discardFinder = find.byKey(
          const ValueKey('discard_workout_action'),
        );
        await tester.ensureVisible(discardFinder);
        await _pumpWorkoutAnimations(tester);

        final discardBtn = tester.widget<TextButton>(discardFinder);
        expect(
          discardBtn.style?.foregroundColor?.resolve({}),
          AppColors.destructive,
        );

        await tester.tap(discardFinder);
        await _pumpWorkoutAnimations(tester);

        final confirmDiscardBtn = tester.widget<TextButton>(
          find.byKey(const ValueKey('confirm_discard_active_workout_button')),
        );
        expect(
          confirmDiscardBtn.style?.foregroundColor?.resolve({}),
          AppColors.destructive,
        );
        expect(
          confirmDiscardBtn.style?.backgroundColor?.resolve({}),
          AppColors.lightSurface,
        );
        final cancelDiscardBtn = tester.widget<TextButton>(
          find.byKey(const ValueKey('cancel_discard_workout_button')),
        );
        expect(
          cancelDiscardBtn.style?.foregroundColor?.resolve({}),
          AppColors.lightTextPrimary,
        );
        expect(
          cancelDiscardBtn.style?.backgroundColor?.resolve({}),
          AppColors.lightSurface,
        );
        expect(find.text('Descartar Entreno'), findsOneWidget);
        expect(find.text('Cancelar'), findsOneWidget);
        final confirmRect = tester.getRect(
          find.byKey(const ValueKey('confirm_discard_active_workout_button')),
        );
        final cancelRect = tester.getRect(
          find.byKey(const ValueKey('cancel_discard_workout_button')),
        );
        expect(confirmRect.bottom, lessThanOrEqualTo(cancelRect.top));
        expect(
          confirmRect.width,
          moreOrLessEquals(cancelRect.width, epsilon: 1.0),
        );
      },
    );
  });
}
