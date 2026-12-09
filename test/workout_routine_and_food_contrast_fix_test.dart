import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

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
import 'package:trazofit/core/supabase/supabase_sync_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/presentation/pages/food_tracking_pages.dart';
import 'package:trazofit/features/workout_session/presentation/pages/workout_pages.dart';

class _DelayedRepo implements AppRepository {
  _DelayedRepo(this.stored, {this.loadCompleter});

  AppState stored;
  Completer<void>? loadCompleter;

  @override
  Future<AppState> load() async {
    if (loadCompleter != null && !loadCompleter!.isCompleted) {
      await loadCompleter!.future;
    }
    return stored;
  }

  @override
  Future<void> save(AppState state) async {
    stored = state;
  }

  @override
  Future<void> clear() async {
    stored = AppState.cleanSignedOut();
  }
}

class _ControlledFakeSyncService implements SupabaseSyncService {
  Completer<AppState?>? nextSyncCompleter;

  @override
  bool get hasActiveUser => true;

  @override
  Future<AppState> sync(AppState localState) async {
    final completer = nextSyncCompleter;
    final overrideState = completer == null ? null : await completer.future;
    return (overrideState ?? localState).copyWith(
      lastSyncedAt: DateTime(2026, 12, 9, 12, 0),
      clearSyncError: true,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => Future<void>.value();
}

class _FakeNotificationService implements NotificationService {
  @override
  bool get lastWorkoutNotificationPermissionGranted => true;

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

double _channelLuminance(double channel) {
  return channel <= 0.03928
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

double _contrastRatio(Color a, Color b) {
  final l1 =
      0.2126 * _channelLuminance(a.r) +
      0.7152 * _channelLuminance(a.g) +
      0.0722 * _channelLuminance(a.b);
  final l2 =
      0.2126 * _channelLuminance(b.r) +
      0.7152 * _channelLuminance(b.g) +
      0.0722 * _channelLuminance(b.b);
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

Color? _renderedTextColorForFinder(WidgetTester tester, Finder finder) {
  final textWidget = tester.widget<Text>(finder);
  final textElement = tester.element(finder);
  final defaultStyle = DefaultTextStyle.of(textElement).style;
  return textWidget.style?.color ?? defaultStyle.color;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Routine exercise preservation & live set stability', () {
    const catalogBench = Exercise(
      id: 'ex_bench',
      name: 'Bench Press',
      nameTranslations: {'es': 'Press de banca'},
      muscleGroup: MuscleGroup.chest,
      type: ExerciseType.strength,
      description: '',
      equipment: 'Barra',
      instructions: [],
      commonMistakes: [],
      mediaLabel: '',
      imageAsset: '',
    );

    final mixedRoutine = Routine(
      id: 'routine_mixed',
      name: 'Full Mix',
      notes: '',
      isTemplate: false,
      updatedAt: DateTime(2026, 12, 9, 9, 0),
      exercises: const [
        RoutineExercise(
          id: 're_1',
          exerciseId: 'ex_bench',
          order: 0,
          warmupSets: 0,
          workingSets: 1,
          targetReps: 8,
          restSeconds: 60,
          notes: '',
        ),
        RoutineExercise(
          id: 're_2',
          exerciseId: 'hevy_sentadilla_frontal',
          order: 1,
          warmupSets: 0,
          workingSets: 1,
          targetReps: 10,
          restSeconds: 90,
          notes: '',
        ),
        RoutineExercise(
          id: 're_3',
          exerciseId: 'custom_elevaciones_laterales',
          order: 2,
          warmupSets: 0,
          workingSets: 1,
          targetReps: 12,
          restSeconds: 45,
          notes: '',
        ),
      ],
    );

    test(
      'SharedPrefsAppRepository keeps non-catalog & Hevy exercises inside routines',
      () async {
        final seeded = AppState.seeded().copyWith(
          authMode: AuthMode.signedIn,
          routines: [mixedRoutine],
        );
        SharedPreferences.setMockInitialValues({
          'trazofit.app_state.v1': jsonEncode(seeded.toJson()),
        });

        final repo = SharedPrefsAppRepository();
        final loaded = await repo.load();
        final reloadedRoutine = loaded.routines.firstWhere(
          (r) => r.id == 'routine_mixed',
        );

        expect(reloadedRoutine.exercises, hasLength(3));
        expect(
          reloadedRoutine.exercises.map((e) => e.exerciseId).toList(),
          ['ex_bench', 'hevy_sentadilla_frontal', 'custom_elevaciones_laterales'],
        );
      },
    );

    test(
      'startWorkout waits for initial load if pending and preserves all routine exercises',
      () async {
        final loadCompleter = Completer<void>();
        final repo = _DelayedRepo(
          AppState.seeded().copyWith(
            authMode: AuthMode.signedIn,
            exercises: [catalogBench],
            routines: [mixedRoutine],
          ),
          loadCompleter: loadCompleter,
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'https://trazofit.local/auth',
        );

        final loadFuture = controller.load();
        final startFuture = controller.startWorkout('routine_mixed');
        loadCompleter.complete();
        await loadFuture;
        final session = await startFuture;

        expect(session, isNotNull);
        expect(
          session!.sets.map((s) => s.exerciseId).toList(),
          ['ex_bench', 'hevy_sentadilla_frontal', 'custom_elevaciones_laterales'],
        );
      },
    );

    test(
      'syncWithSupabase and initial load sync never uncheck or overwrite live sets edited while syncing',
      () async {
        final initialSession = WorkoutSession(
          id: 'sess_live',
          routineId: 'routine_mixed',
          routineName: 'Full Mix',
          startedAt: DateTime(2026, 12, 9, 10, 0),
          completedAt: null,
          sets: const [
            WorkoutSetEntry(
              id: 'set_1',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 8,
              restSeconds: 60,
              completed: false,
              completedAt: null,
            ),
          ],
          notes: '',
        );
        final repo = _DelayedRepo(
          AppState.seeded().copyWith(
            authMode: AuthMode.signedIn,
            bootstrapped: true,
            exercises: [catalogBench],
            routines: [mixedRoutine],
            activeSession: initialSession,
          ),
        );
        final syncService = _ControlledFakeSyncService();
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'https://trazofit.local/auth',
          syncService: syncService,
        );

        // 1. Slow initial load() sync must not revert set completed while sync runs.
        final bootCompleter = Completer<AppState?>();
        syncService.nextSyncCompleter = bootCompleter;
        final bootFuture = controller.load();
        await Future<void>.delayed(Duration.zero);

        final rest = await controller.completeWorkoutSet('set_1', 82.5, 9);
        expect(rest, 60);
        expect(controller.state.activeSession!.sets.first.completed, isTrue);

        bootCompleter.complete(repo.stored.copyWith(activeSession: initialSession));
        await bootFuture;

        expect(controller.state.activeSession!.sets.first.completed, isTrue);
        expect(controller.state.activeSession!.sets.first.weightKg, 82.5);
        expect(controller.state.activeSession!.sets.first.reps, 9);

        // 2. Subsequent background syncWithSupabase() completing after toggle must preserve live toggle.
        final midCompleter = Completer<AppState?>();
        syncService.nextSyncCompleter = midCompleter;
        final preToggleSnapshot = controller.state;
        final syncFuture = controller.syncWithSupabase();
        await Future<void>.delayed(Duration.zero);

        await controller.toggleSetCompleted('set_1');
        expect(controller.state.activeSession!.sets.first.completed, isFalse);

        midCompleter.complete(preToggleSnapshot);
        await syncFuture;

        expect(controller.state.activeSession!.sets.first.completed, isFalse);
        controller.dispose();
      },
    );

    testWidgets(
      'ActiveWorkoutPage renders all non-catalog routine exercises and checks/unchecks on first tap under rest ticks',
      (tester) async {
        final repo = _DelayedRepo(
          AppState.seeded().copyWith(
            authMode: AuthMode.signedIn,
            bootstrapped: true,
            exercises: [catalogBench],
            routines: [mixedRoutine],
          ),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'https://trazofit.local/auth',
        );
        await controller.load();
        await controller.startWorkout('routine_mixed');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((_) => controller),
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

        expect(find.text('Press de banca'), findsOneWidget);
        expect(find.text('Sentadilla frontal'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Custom elevaciones laterales'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Custom elevaciones laterales'), findsOneWidget);

        final firstSetId = controller.state.activeSession!.sets.first.id;
        final scrollableFinder = find.byType(Scrollable).first;
        tester.state<ScrollableState>(scrollableFinder).position.jumpTo(0);
        await tester.pump();
        final textFields = find.descendant(
          of: find.byKey(ValueKey('dismiss_set_$firstSetId')),
          matching: find.byType(TextField),
        );
        await tester.enterText(textFields.at(0), '60');
        await tester.enterText(textFields.at(1), '10');
        await tester.pump();

        final toggleFinder = find.byKey(ValueKey('toggle_set_$firstSetId'));
        await tester.ensureVisible(toggleFinder);
        await tester.tap(toggleFinder);
        await tester.pump();

        expect(controller.state.activeSession!.sets.first.completed, isTrue);
        expect(controller.state.activeSession!.sets.first.weightKg, 60);
        expect(controller.state.activeSession!.sets.first.reps, 10);

        await tester.pump(const Duration(seconds: 2));
        expect(controller.state.activeSession!.sets.first.completed, isTrue);

        await tester.tap(toggleFinder);
        await tester.pump();
        expect(controller.state.activeSession!.sets.first.completed, isFalse);
      },
    );
  });

  group('FoodLogEditorPage chips and buttons high contrast', () {
    const sampleFood = FoodProduct(
      id: 'sample_oat',
      barcode: '1234567890123',
      name: 'Avena integral',
      brand: 'TrazoTest',
      imageUrl: '',
      caloriesPer100g: 365,
      proteinPer100g: 13,
      carbsPer100g: 58,
      fatPer100g: 7,
      servingQuantityG: 50,
      servingLabel: '50 g',
    );

    for (final mode in [
      ('light', AppTheme.light, AppThemeTokens.light, const Locale('es')),
      ('dark', AppTheme.dark, AppThemeTokens.dark, const Locale('en')),
    ]) {
      final modeName = mode.$1;
      final buildTheme = mode.$2;
      final tokens = mode.$3;
      final locale = mode.$4;

      testWidgets(
        'Registrar alimento ($modeName / ${locale.languageCode}) meal ChoiceChips and quantity ActionChips have >= 4.5:1 contrast',
        (tester) async {
          SharedPreferences.setMockInitialValues({
            'trazofit_app_language': locale.languageCode,
          });
          final seeded = AppState.seeded();
          final targetLang = locale.languageCode == 'en'
              ? ExerciseCatalogLanguage.english
              : ExerciseCatalogLanguage.spanish;
          final repo = _DelayedRepo(
            seeded.copyWith(
              authMode: AuthMode.signedIn,
              bootstrapped: true,
              deviceLanguage: targetLang,
              profile: seeded.profile?.copyWith(exerciseLanguage: targetLang),
            ),
          );
          final controller = TrazofitController(
            repository: repo,
            notifications: _FakeNotificationService(),
            supabaseClient: null,
            authRedirectUrl: 'https://trazofit.local/auth',
          );
          await controller.load();

          final tr = AppTranslations(targetLang);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                trazofitControllerProvider.overrideWith((_) => controller),
                appTranslationsProvider.overrideWithValue(tr),
                notificationServiceProvider.overrideWithValue(
                  _FakeNotificationService(),
                ),
              ],
              child: MaterialApp(
                theme: buildTheme(),
                locale: locale,
                localizationsDelegates: const [
                  AppTranslations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: const [Locale('es'), Locale('en')],
                home: const FoodLogEditorPage(
                  product: sampleFood,
                  initialMealType: MealType.lunch,
                ),
              ),
            ),
          );
          await tester.pump();

          await tester.scrollUntilVisible(
            find.text(tr.mealTypeName(MealType.breakfast)),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pump();

          for (final meal in [
            MealType.breakfast,
            MealType.snacks,
            MealType.dinner,
            MealType.extra,
          ]) {
            final label = tr.mealTypeName(meal);
            final textColor = _renderedTextColorForFinder(
              tester,
              find.descendant(
                of: find.byType(ChoiceChip),
                matching: find.text(label),
              ),
            );
            expect(textColor, isNotNull, reason: '$modeName $label text color');
            expect(
              _contrastRatio(textColor!, tokens.surface),
              greaterThanOrEqualTo(4.5),
              reason: '$modeName unselected ChoiceChip "$label" contrast',
            );
          }

          final selectedLabel = tr.mealTypeName(MealType.lunch);
          final selectedColor = _renderedTextColorForFinder(
            tester,
            find.descendant(
              of: find.byType(ChoiceChip),
              matching: find.text(selectedLabel),
            ),
          );
          expect(selectedColor, isNotNull);
          expect(
            _contrastRatio(selectedColor!, tokens.limeFill),
            greaterThanOrEqualTo(4.5),
            reason: '$modeName selected ChoiceChip "$selectedLabel" contrast',
          );

          tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
          await tester.pump();

          for (final qtyLabel in ['100 g', '200 g']) {
            final qtyColor = _renderedTextColorForFinder(
              tester,
              find.descendant(
                of: find.byType(ActionChip),
                matching: find.text(qtyLabel),
              ),
            );
            expect(qtyColor, isNotNull, reason: '$modeName $qtyLabel color');
            expect(
              _contrastRatio(qtyColor!, tokens.surface),
              greaterThanOrEqualTo(4.5),
              reason: '$modeName ActionChip "$qtyLabel" contrast',
            );
          }
        },
      );
    }
  });
}
