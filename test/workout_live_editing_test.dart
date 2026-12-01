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
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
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
}
