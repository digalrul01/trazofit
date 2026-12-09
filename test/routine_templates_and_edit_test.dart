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
import 'package:trazofit/features/routines/domain/routine_templates.dart';
import 'package:trazofit/features/routines/presentation/pages/routines_pages.dart';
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

  const squat = Exercise(
    id: 'ex_squat',
    name: 'barbell full squat',
    nameTranslations: {
      'es': 'Sentadilla con barra',
      'en': 'Barbell full squat',
    },
    muscleGroup: MuscleGroup.legs,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );
  const bench = Exercise(
    id: 'ex_bench',
    name: 'barbell bench press',
    nameTranslations: {
      'es': 'Press de banca con barra',
      'en': 'Barbell bench press',
    },
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
  );
  const row = Exercise(
    id: 'ex_row',
    name: 'barbell bent over row',
    nameTranslations: {'es': 'Remo con barra', 'en': 'Barbell bent over row'},
    muscleGroup: MuscleGroup.back,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );
  const calf = Exercise(
    id: 'ex_calf',
    name: 'standing calf raise',
    nameTranslations: {
      'es': 'Elevación de gemelos',
      'en': 'Standing calf raise',
    },
    muscleGroup: MuscleGroup.calves,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Máquina',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );

  group('Starter routine templates & structured import', () {
    test(
      'creates editable user routine from template, allows full edits & keeps completed workout history intact',
      () async {
        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [squat, bench, row, calf],
          ).copyWith(routines: const []),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        addTearDown(controller.dispose);
        await controller.load();

        // 1. Create from Pierna — Fuerza starter template.
        final legsPreset = starterRoutineTemplates.firstWhere(
          (t) => t.id == 'tpl_legs_strength',
        );
        final created = await controller.createRoutineFromTemplate(legsPreset);

        expect(created.isTemplate, isFalse);
        expect(created.name, equals('Pierna — Fuerza'));
        expect(created.exercises.length, equals(4));
        expect(controller.state.routines.length, equals(1));

        // 2. Complete a workout session using this routine.
        final started = await controller.startWorkout(created.id);
        expect(started, isNotNull);
        for (final s in started!.sets) {
          await controller.updateWorkoutSet(
            setId: s.id,
            weightKg: 100,
            reps: 6,
          );
          await controller.toggleSetCompleted(s.id);
        }
        final completed = await controller.finishWorkout();
        expect(completed, isNotNull);
        expect(controller.state.completedSessions.length, equals(1));
        final originalCompletedCount = completed!.sets.length;
        final originalCompletedName = completed.routineName;

        // 3. Edit the routine freely (rename, change warmup/working/reps/rest, add & remove exercise).
        final edited = created.copyWith(
          name: 'Pierna Pesada Custom',
          exercises: [
            created.exercises.first.copyWith(
              warmupSets: 3,
              workingSets: 5,
              targetRepsMin: 4,
              targetRepsMax: 6,
              restSeconds: 210,
            ),
            const RoutineExercise(
              id: 'extra_row',
              exerciseId: 'ex_row',
              order: 1,
              warmupSets: 0,
              workingSets: 3,
              targetReps: 10,
              targetRepsMin: 8,
              targetRepsMax: 10,
              restSeconds: 120,
              notes: 'Añadido manual',
            ),
          ],
        );
        await controller.saveRoutine(edited);

        final persistedRoutine = controller.routineById(created.id);
        expect(persistedRoutine?.name, equals('Pierna Pesada Custom'));
        expect(persistedRoutine?.exercises.length, equals(2));
        expect(persistedRoutine?.exercises.first.warmupSets, equals(3));
        expect(persistedRoutine?.exercises.first.workingSets, equals(5));
        expect(persistedRoutine?.exercises.first.restSeconds, equals(210));
        expect(
          repo.stored.routines.single.name,
          equals('Pierna Pesada Custom'),
        );

        // 4. Past completed workout session remains completely untouched.
        final historySession = controller.state.completedSessions.single;
        expect(historySession.routineName, equals(originalCompletedName));
        expect(historySession.sets.length, equals(originalCompletedCount));
        expect(historySession.sets.every((s) => s.weightKg == 100), isTrue);
      },
    );

    test(
      'imports a structured routine block into an editable user routine',
      () async {
        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [squat, bench, row, calf],
          ).copyWith(routines: const []),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        addTearDown(controller.dispose);
        await controller.load();

        final imported = await controller.importStructuredRoutine('''
Torso Empuje/Tirón
Press de banca con barra | 2C+4x6-8 | 150s
Remo con barra | 4x8-10 | 2m
''');

        expect(imported, isNotNull);
        expect(imported!.isTemplate, isFalse);
        expect(imported.name, equals('Torso Empuje/Tirón'));
        expect(imported.exercises.length, equals(2));
        expect(imported.exercises[0].exerciseId, equals('ex_bench'));
        expect(imported.exercises[0].warmupSets, equals(2));
        expect(imported.exercises[0].workingSets, equals(4));
        expect(imported.exercises[0].targetRepsMin, equals(6));
        expect(imported.exercises[0].targetRepsMax, equals(8));
        expect(imported.exercises[0].restSeconds, equals(150));
        expect(imported.exercises[1].exerciseId, equals('ex_row'));
        expect(imported.exercises[1].restSeconds, equals(120));
      },
    );
  });

  group('RoutinesPage template modal & direct card actions', () {
    testWidgets(
      'loads starter template and keeps one primary action on the routine card',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [squat, bench, row, calf],
          ).copyWith(routines: const []),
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
              home: const RoutinesPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Visible Load template button in empty state
        expect(find.text('Cargar plantilla'), findsOneWidget);
        await tester.tap(find.text('Cargar plantilla'));
        await tester.pumpAndSettle();

        // Predefined starter templates appear in modal sheet
        expect(find.text('Pierna — Fuerza'), findsOneWidget);
        expect(find.text('Torso — Fuerza'), findsOneWidget);
        expect(find.text('Empuje'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Tirón'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Tirón'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Pierna — Fuerza'),
          -200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();

        // Tap 'Cargar y editar' on first template (Pierna — Fuerza)
        await tester.tap(
          find.widgetWithText(FilledButton, 'Cargar y editar').first,
        );
        await tester.pumpAndSettle();

        // Opens RoutineEditorPage pre-populated and editable
        expect(find.byType(RoutineEditorPage), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'Pierna Editada');
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text('Guardar rutina'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Guardar rutina'));
        await tester.pumpAndSettle();

        // The card keeps Start as its only prominent action. Edit lives in detail.
        expect(find.byType(RoutinesPage), findsOneWidget);
        expect(find.text('Pierna Editada'), findsOneWidget);
        expect(find.byTooltip('Editar rutina'), findsNothing);
        expect(find.text('Empezar entrenamiento'), findsOneWidget);
        expect(find.text('Plantillas'), findsOneWidget);

        await tester.tap(find.text('Pierna Editada'));
        await tester.pumpAndSettle();
        expect(find.byType(RoutineDetailPage), findsOneWidget);
        expect(find.byTooltip('Editar'), findsOneWidget);
        await tester.tap(find.byTooltip('Editar'));
        await tester.pumpAndSettle();
        expect(find.byType(RoutineEditorPage), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        // Tapping direct 'Empezar entrenamiento' launches active workout
        await tester.tap(find.text('Empezar entrenamiento'));
        await tester.pumpAndSettle();
        expect(find.byType(ActiveWorkoutPage), findsOneWidget);
      },
    );

    testWidgets(
      'RoutinesPage opens clean bottom sheet for routine actions (Edit, Duplicate, Delete with confirmation)',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final routine = Routine(
          id: 'r_torso',
          name: 'Torso (Fuerza) Día 1',
          notes: '',
          isTemplate: false,
          updatedAt: DateTime(2026, 12, 8),
          exercises: const [
            RoutineExercise(
              id: 're_bench',
              exerciseId: 'ex_bench',
              order: 0,
              warmupSets: 0,
              workingSets: 3,
              targetReps: 8,
              restSeconds: 120,
              notes: '',
            ),
            RoutineExercise(
              id: 're_row',
              exerciseId: 'ex_row',
              order: 1,
              warmupSets: 0,
              workingSets: 3,
              targetReps: 10,
              restSeconds: 120,
              notes: '',
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [squat, bench, row, calf],
          ).copyWith(routines: [routine]),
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
              home: const RoutinesPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mis rutinas (1)'), findsOneWidget);
        expect(
          find.text(
            '${bench.nameForLanguage('es')}, ${row.nameForLanguage('es')}',
          ),
          findsOneWidget,
        );
        expect(find.byType(PopupMenuButton<String>), findsNothing);

        // Open clean routine actions bottom sheet
        await tester.tap(find.byKey(const ValueKey('routine_menu_r_torso')));
        await tester.pumpAndSettle();

        expect(find.text('Torso (Fuerza) Día 1'), findsNWidgets(2));
        expect(find.text('Editar rutina'), findsOneWidget);
        expect(find.text('Duplicar rutina'), findsOneWidget);
        expect(find.text('Eliminar rutina'), findsOneWidget);

        // Duplicate routine via bottom sheet
        await tester.tap(
          find.byKey(const ValueKey('routine_sheet_duplicate_r_torso')),
        );
        await tester.pumpAndSettle();
        expect(controller.state.routines.length, equals(2));
        expect(find.text('Mis rutinas (2)'), findsOneWidget);

        // Open sheet again and trigger Edit
        await tester.tap(find.byKey(const ValueKey('routine_menu_r_torso')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('routine_sheet_edit_r_torso')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RoutineEditorPage), findsOneWidget);
        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        // Open sheet and trigger Delete -> shows confirmation first
        await tester.tap(find.byKey(const ValueKey('routine_menu_r_torso')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('routine_sheet_delete_r_torso')),
        );
        await tester.pumpAndSettle();

        expect(find.text('¿Eliminar rutina?'), findsOneWidget);
        expect(controller.state.routines.length, equals(2));

        // Cancel preserves both routines
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
        expect(controller.state.routines.length, equals(2));

        // Confirm delete removes target routine
        await tester.tap(find.byKey(const ValueKey('routine_menu_r_torso')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('routine_sheet_delete_r_torso')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
        await tester.pumpAndSettle();

        expect(controller.state.routines.length, equals(1));
        expect(find.text('Mis rutinas (1)'), findsOneWidget);
      },
    );
  });
}
