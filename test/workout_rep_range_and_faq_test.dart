import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/help/faq_guide_page.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const benchExercise = Exercise(
    id: 'ex_bench',
    name: 'Bench Press',
    nameTranslations: {'es': 'Press de banca', 'en': 'Bench Press'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
  );

  group('Live rep range editing during active workout', () {
    test(
      'updateWorkoutExerciseRepRange persists range, keeps completed sets intact & updates progression hint',
      () async {
        final prevDate = DateTime(2026, 11, 29, 18);
        final routine = Routine(
          id: 'r_upper',
          name: 'Torso',
          notes: '',
          isTemplate: false,
          updatedAt: prevDate,
          exercises: const [
            RoutineExercise(
              id: 're_bench',
              exerciseId: 'ex_bench',
              order: 0,
              warmupSets: 0,
              workingSets: 2,
              targetReps: 12,
              targetRepsMin: 8,
              targetRepsMax: 12,
              restSeconds: 120,
              notes: '',
            ),
          ],
        );
        final previousSession = WorkoutSession(
          id: 'prev_1',
          routineId: 'r_upper',
          routineName: 'Torso',
          startedAt: prevDate,
          completedAt: prevDate.add(const Duration(minutes: 40)),
          notes: '',
          sets: [
            WorkoutSetEntry(
              id: 'p1',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 10,
              restSeconds: 120,
              completed: true,
              completedAt: prevDate,
            ),
            WorkoutSetEntry(
              id: 'p2',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca',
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

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [benchExercise],
          ).copyWith(routines: [routine], completedSessions: [previousSession]),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        final started = await controller.startWorkout('r_upper');
        expect(started, isNotNull);
        expect(started!.exerciseRepRanges['ex_bench']?.label, equals('8–12'));

        // Complete first set before editing range.
        final firstSetId = started.sets.first.id;
        await controller.updateWorkoutSet(
          setId: firstSetId,
          weightKg: 82.5,
          reps: 9,
        );
        await controller.toggleSetCompleted(firstSetId);

        // Under 8-12 target, previous 10-rep sets do NOT trigger +2.5 kg yet.
        final beforeHint = buildExerciseLastSessionHint(
          exercise: benchExercise,
          completedSessions: controller.state.completedSessions,
          excludeSessionId: controller.state.activeSession?.id,
          targetRepsMax: controller
              .state
              .activeSession
              ?.exerciseRepRanges['ex_bench']
              ?.max,
        );
        expect(beforeHint?.suggestion, isNull);

        // Live edit rep range to 6-10 -> persists & triggers +2.5 kg suggestion,
        // while leaving completed first set untouched!
        await controller.updateWorkoutExerciseRepRange(
          exerciseId: 'ex_bench',
          minReps: 6,
          maxReps: 10,
        );

        final active = controller.state.activeSession!;
        expect(active.exerciseRepRanges['ex_bench']?.min, equals(6));
        expect(active.exerciseRepRanges['ex_bench']?.max, equals(10));
        expect(active.sets.first.completed, isTrue);
        expect(active.sets.first.weightKg, equals(82.5));
        expect(active.sets.first.reps, equals(9));

        final reloaded = WorkoutSession.fromJson(
          repo.stored.activeSession!.toJson(),
        );
        expect(reloaded.exerciseRepRanges['ex_bench']?.min, equals(6));
        expect(reloaded.exerciseRepRanges['ex_bench']?.max, equals(10));

        final afterHint = buildExerciseLastSessionHint(
          exercise: benchExercise,
          completedSessions: controller.state.completedSessions,
          excludeSessionId: active.id,
          targetRepsMax: active.exerciseRepRanges['ex_bench']?.max,
        );
        expect(
          afterHint?.suggestion?.kind,
          equals(ProgressionSuggestionKind.increaseWeight),
        );
        expect(afterHint?.suggestion?.weightIncrementKg, equals(2.5));
      },
    );

    testWidgets(
      'ActiveWorkoutPage edits the rep target from the exercise menu without rendering old hint cards',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final prevDate = DateTime(2026, 11, 30, 18);
        final routine = Routine(
          id: 'r_upper',
          name: 'Torso',
          notes: '',
          isTemplate: false,
          updatedAt: prevDate,
          exercises: const [
            RoutineExercise(
              id: 're_bench',
              exerciseId: 'ex_bench',
              order: 0,
              warmupSets: 0,
              workingSets: 2,
              targetReps: 12,
              targetRepsMin: 8,
              targetRepsMax: 12,
              restSeconds: 120,
              notes: '',
            ),
          ],
        );
        final previousSession = WorkoutSession(
          id: 'prev_ui',
          routineId: 'r_upper',
          routineName: 'Torso',
          startedAt: prevDate,
          completedAt: prevDate.add(const Duration(minutes: 40)),
          notes: '',
          sets: [
            WorkoutSetEntry(
              id: 'pu1',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 8,
              restSeconds: 120,
              completed: true,
              completedAt: prevDate,
            ),
            WorkoutSetEntry(
              id: 'pu2',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca',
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
          id: 'act_ui',
          routineId: 'r_upper',
          routineName: 'Torso',
          startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
          completedAt: null,
          notes: '',
          exerciseRepRanges: const {
            'ex_bench': WorkoutRepRange(min: 8, max: 12),
          },
          sets: const [
            WorkoutSetEntry(
              id: 'as1',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 8,
              restSeconds: 120,
              completed: true,
              completedAt: null,
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(exercises: const [benchExercise]).copyWith(
            routines: [routine],
            completedSessions: [previousSession],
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

        expect(find.textContaining('Última vez'), findsNothing);
        expect(find.textContaining('Sugerencia'), findsNothing);
        final initialRepsField = tester
            .widgetList<TextField>(find.byType(TextField))
            .last;
        expect(initialRepsField.decoration?.hintText, '8–12');

        await tester.tap(find.byKey(const ValueKey('exercise_menu_ex_bench')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Editar rango de reps'));
        await tester.pumpAndSettle();

        expect(find.text('Rango objetivo de reps'), findsOneWidget);
        await tester.tap(find.text('5–8'));
        await tester.pump();
        await tester.tap(find.text('Listo'));
        await tester.pumpAndSettle();

        // The input placeholder updates and the completed state stays intact.
        final liveRepsField = tester
            .widgetList<TextField>(find.byType(TextField))
            .firstWhere((field) => field.decoration?.hintText == '5–8');
        expect(liveRepsField.decoration?.hintText, equals('5–8'));
        expect(find.textContaining('Sugerencia'), findsNothing);
        expect(controller.state.activeSession?.sets.first.completed, isTrue);
      },
    );

    testWidgets(
      'starting a routine with 2-digit rep ranges (10–12, 12–15) renders full hintText without ellipsis or overflow and allows live edit',
      (tester) async {
        // Narrow 360px logical phone viewport to catch hint truncation/overflow.
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        const rowExercise = Exercise(
          id: 'ex_row',
          name: 'Barbell Row',
          nameTranslations: {'es': 'Remo con barra', 'en': 'Barbell Row'},
          muscleGroup: MuscleGroup.back,
          type: ExerciseType.strength,
          description: '',
          equipment: 'Barra',
          instructions: [],
          commonMistakes: [],
          mediaLabel: '',
          imageAsset: 'assets/images/Pepe_remo_barra.png',
        );

        final routine = Routine(
          id: 'r_ranges',
          name: 'Fuerza/Hipertrofia',
          notes: '',
          isTemplate: false,
          updatedAt: DateTime(2026, 12, 2),
          exercises: const [
            RoutineExercise(
              id: 're1',
              exerciseId: 'ex_bench',
              order: 0,
              warmupSets: 0,
              workingSets: 2,
              targetReps: 12,
              targetRepsMin: 10,
              targetRepsMax: 12,
              restSeconds: 120,
              notes: '',
            ),
            RoutineExercise(
              id: 're2',
              exerciseId: 'ex_row',
              order: 1,
              warmupSets: 0,
              workingSets: 1,
              targetReps: 8,
              targetRepsMin: 6,
              targetRepsMax: 8,
              restSeconds: 150,
              notes: '',
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [benchExercise, rowExercise],
          ).copyWith(routines: [routine]),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        final started = await controller.startWorkout('r_ranges');
        expect(started, isNotNull);
        expect(started!.sets.every((s) => s.reps == 0), isTrue);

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

        // ActiveWorkoutPage omits legacy rep range / hint cards cleanly.
        expect(find.text('Objetivo: 10–12'), findsNothing);

        // Warmup action lives cleanly inside the exercise menu without clutter.
        await tester.tap(find.byKey(const ValueKey('exercise_menu_ex_bench')));
        await tester.pumpAndSettle();
        expect(find.text('Calentamiento'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        final benchRepsFields = tester
            .widgetList<TextField>(find.byType(TextField))
            .where((field) => field.decoration?.hintText == '10–12')
            .toList();
        expect(benchRepsFields.length, greaterThanOrEqualTo(2));
        expect(benchRepsFields[0].decoration?.hintText, equals('10–12'));
        expect(benchRepsFields[0].decoration?.hintMaxLines, equals(1));
        expect(
          benchRepsFields[0].decoration?.hintStyle?.fontSize,
          equals(12.5),
        );
        expect(benchRepsFields[0].controller?.text, isEmpty);
        expect(benchRepsFields[1].decoration?.hintText, equals('10–12'));
        expect(benchRepsFields[1].controller?.text, isEmpty);

        // Verify full "10–12" placeholder fits on 1 line inside the rendered TextField width without ellipsis.
        final firstRepsBox = tester.renderObject<RenderBox>(
          find.byWidget(benchRepsFields.first),
        );
        final hintPainter = TextPainter(
          text: TextSpan(
            text: '10–12',
            style: benchRepsFields[0].decoration?.hintStyle,
          ),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();
        expect(hintPainter.width, lessThan(firstRepsBox.size.width - 12));

        final setToggle = find.byKey(
          ValueKey('toggle_set_${started.sets.first.id}'),
        );
        final setRow = find
            .ancestor(of: setToggle, matching: find.byType(AnimatedContainer))
            .first;
        final firstWeightField = find
            .descendant(of: setRow, matching: find.byType(TextField))
            .first;
        await tester.enterText(firstWeightField, '40');
        await tester.pump();

        final rowFinder = setRow;
        Color? rowColor() =>
            (tester.widget<AnimatedContainer>(rowFinder).decoration
                    as BoxDecoration)
                .color;
        final initialRowColor = rowColor();

        // Completing a set with zero reps is rejected and leaves the row uncompleted.
        await tester.tap(setToggle);
        await tester.pumpAndSettle();
        expect(controller.state.activeSession!.sets.first.completed, isFalse);
        expect(controller.state.activeSession!.sets.first.reps, equals(0));

        // Enter valid weight and reps on set 1 before marking it completed.
        final firstRepsField = find
            .descendant(of: setRow, matching: find.byType(TextField))
            .last;
        await tester.enterText(firstRepsField, '11');
        await tester.pump();
        await tester.tap(setToggle);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(controller.state.activeSession!.sets.first.reps, equals(11));
        expect(controller.state.activeSession!.sets.first.completed, isTrue);
        final completedRowColor = rowColor();
        expect(completedRowColor, isNot(equals(initialRowColor)));

        // Edit rep range live to 12–15 -> set rows update cleanly, completed reps preserved.
        await controller.updateWorkoutExerciseRepRange(
          exerciseId: 'ex_bench',
          minReps: 12,
          maxReps: 15,
        );
        await tester.pump();

        final updatedRepsFields = tester
            .widgetList<TextField>(find.byType(TextField))
            .where((field) => field.decoration?.hintText == '12–15')
            .toList();
        expect(updatedRepsFields[0].decoration?.hintText, equals('12–15'));
        expect(updatedRepsFields[1].decoration?.hintText, equals('12–15'));
        expect(controller.state.activeSession!.sets.first.reps, equals(11));

        // Scroll to second exercise ("Remo con barra") and verify 6–8 hintText.
        await tester.scrollUntilVisible(
          find.text('Remo con barra'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        final lastRepsField = tester
            .widgetList<TextField>(find.byType(TextField))
            .firstWhere((field) => field.decoration?.hintText == '6–8');
        expect(lastRepsField.decoration?.hintText, equals('6–8'));
      },
    );
  });

  group('User-profile FAQ guide (ES & EN)', () {
    testWidgets(
      'ProfilePage opens "Guía y dudas frecuentes" and filters all 4 profiles in ES',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _InMemoryRepo(AppState.seeded());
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
              home: const ProfilePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Guía y dudas frecuentes'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Guía y dudas frecuentes'), findsOneWidget);
        await tester.tap(find.text('Guía y dudas frecuentes'));
        await tester.pumpAndSettle();

        expect(find.byType(UserHelpGuidePage), findsOneWidget);
        expect(find.text('Principiante'), findsAtLeastNWidgets(1));
        expect(find.textContaining('calorías y macros'), findsOneWidget);

        // Filter to Control y pérdida de peso
        await tester.tap(find.text('Control y pérdida de peso'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('código de barras'),
          findsAtLeastNWidgets(1),
        );

        // Filter to Avanzado
        await tester.tap(find.text('Avanzado'));
        await tester.pumpAndSettle();
        expect(find.textContaining('1RM estimado'), findsAtLeastNWidgets(1));
        expect(
          find.textContaining('mapa de calor muscular'),
          findsAtLeastNWidgets(1),
        );

        // Filter to Poco tiempo
        await tester.tap(find.text('Poco tiempo'));
        await tester.pumpAndSettle();
        expect(find.textContaining('registro rápido'), findsAtLeastNWidgets(1));
        expect(find.textContaining('plantilla'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'UserHelpGuidePage renders localized English content & filters',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final seeded = AppState.seeded();
        final enController = TrazofitController(
          repository: _InMemoryRepo(
            seeded.copyWith(
              deviceLanguage: ExerciseCatalogLanguage.english,
              profile: seeded.profile?.copyWith(
                exerciseLanguage: ExerciseCatalogLanguage.english,
              ),
            ),
          ),
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await enController.load();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => enController),
              notificationServiceProvider.overrideWithValue(
                _FakeNotificationService(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.dark(),
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: const UserHelpGuidePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('GUIDE & FAQ'), findsOneWidget);
        expect(find.text('Beginner'), findsAtLeastNWidgets(1));
        expect(find.textContaining('calories and macros'), findsOneWidget);

        await tester.tap(find.text('Advanced'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Epley'), findsOneWidget);
        expect(
          find.textContaining('weekly (Mon–Sun) muscle heatmap'),
          findsOneWidget,
        );
      },
    );
  });
}
