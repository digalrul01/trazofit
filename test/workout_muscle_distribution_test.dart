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

Future<void> _pumpWorkoutAnimations(WidgetTester tester) {
  return tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(milliseconds: 800),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'muscle distribution counts completed primary and secondary sets only',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const exercise = Exercise(
        id: 'bench',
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
        target: 'pectorals',
        primaryMuscles: ['pectorals'],
        secondaryMuscles: ['triceps'],
      );
      final startedAt = DateTime.now().subtract(const Duration(minutes: 5));
      final activeSession = WorkoutSession(
        id: 'active',
        routineId: 'routine',
        routineName: 'Push',
        startedAt: startedAt,
        completedAt: null,
        notes: '',
        sets: [
          for (var index = 1; index <= 3; index++)
            WorkoutSetEntry(
              id: 'set_$index',
              exerciseId: exercise.id,
              exerciseName: 'Bench Press',
              setNumber: index,
              isWarmup: false,
              weightKg: 50,
              reps: 10,
              restSeconds: 90,
              completed: index < 3,
              completedAt: index < 3 ? startedAt : null,
            ),
        ],
      );
      final controller = TrazofitController(
        repository: _InMemoryRepo(
          AppState.seeded(exercises: const [exercise]).copyWith(
            activeSession: activeSession,
          ),
        ),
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

      await tester.tap(find.byKey(const ValueKey('mini_muscle_map_button')));
      await _pumpWorkoutAnimations(tester);

      expect(find.byKey(const ValueKey('muscle_distribution_sheet')), findsOneWidget);
      expect(find.text('pectorals'), findsOneWidget);
      expect(find.text('Tríceps'), findsOneWidget);

      final pectoralRow = find.ancestor(
        of: find.text('pectorals'),
        matching: find.byType(Row),
      ).first;
      final tricepsRow = find.ancestor(
        of: find.text('Tríceps'),
        matching: find.byType(Row),
      ).first;
      expect(
        find.descendant(of: pectoralRow, matching: find.text('2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tricepsRow, matching: find.text('1')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'active workout discard asks for confirmation with keep-training emphasized',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const exercise = Exercise(
        id: 'bench',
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
      final startedAt = DateTime.now().subtract(const Duration(minutes: 5));
      final controller = TrazofitController(
        repository: _InMemoryRepo(
          AppState.seeded(exercises: const [exercise]).copyWith(
            activeSession: WorkoutSession(
              id: 'active',
              routineId: 'routine',
              routineName: 'Push',
              startedAt: startedAt,
              completedAt: null,
              notes: '',
              sets: [
                WorkoutSetEntry(
                  id: 'set_1',
                  exerciseId: exercise.id,
                  exerciseName: 'Bench Press',
                  setNumber: 1,
                  isWarmup: false,
                  weightKg: 50,
                  reps: 10,
                  restSeconds: 90,
                  completed: false,
                  completedAt: null,
                ),
              ],
            ),
          ),
        ),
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

      final discardAction = find.byKey(
        const ValueKey('discard_workout_action'),
      );
      await tester.ensureVisible(discardAction);
      await tester.tap(discardAction);
      await _pumpWorkoutAnimations(tester);

      final confirmDiscardBtn = find.byKey(
        const ValueKey('confirm_discard_active_workout_button'),
      );
      final cancelDiscardBtn = find.byKey(
        const ValueKey('cancel_discard_workout_button'),
      );
      expect(confirmDiscardBtn, findsOneWidget);
      expect(cancelDiscardBtn, findsOneWidget);
      expect(
        find.descendant(
          of: confirmDiscardBtn,
          matching: find.text('Descartar Entreno'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: cancelDiscardBtn,
          matching: find.text('Cancelar'),
        ),
        findsOneWidget,
      );
      await tester.tap(cancelDiscardBtn);
      await _pumpWorkoutAnimations(tester);
      expect(controller.state.activeSession, isNotNull);
    },
  );
}
