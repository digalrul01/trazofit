import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/router/app_router.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/nutrition/barcode_cache_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/data/open_food_facts_service.dart';
import 'package:trazofit/features/nutrition/presentation/pages/food_tracking_pages.dart';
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

class _FakeRemoteBarcodeCache implements RemoteBarcodeCache {
  _FakeRemoteBarcodeCache({this.entries = const {}});

  final Map<String, BarcodeCacheEntry> entries;
  int lookupCount = 0;

  @override
  Future<BarcodeCacheEntry?> getByBarcode(String barcode) async {
    lookupCount++;
    return entries[barcode.trim()];
  }

  @override
  Future<bool> upsert(BarcodeCacheEntry entry) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const benchExercise = Exercise(
    id: 'ex_bench',
    name: 'Barbell Bench Press',
    nameTranslations: {'es': 'Press de banca con barra'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'Barra',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_press_banca.png',
  );

  const pullUpExercise = Exercise(
    id: 'ex_pullups',
    name: 'Pull-ups',
    nameTranslations: {'es': 'Dominadas'},
    muscleGroup: MuscleGroup.back,
    type: ExerciseType.bodyweight,
    description: '',
    equipment: 'Barra de dominadas',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );

  const pushUpEquipmentOnlyExercise = Exercise(
    id: 'ex_pushups',
    name: 'Push-ups',
    nameTranslations: {'es': 'Flexiones'},
    muscleGroup: MuscleGroup.chest,
    type: ExerciseType.strength,
    description: '',
    equipment: 'bodyweight',
    instructions: [],
    commonMistakes: [],
    mediaLabel: '',
    imageAsset: 'assets/images/Pepe_flex.png',
  );

  group('Workout set single-tap & bodyweight UI fixes', () {
    testWidgets(
      'first working set completes after entering weight and reps with keyboard open',
      (tester) async {
        tester.view.physicalSize = const Size(720, 1600);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        const firstSet = WorkoutSetEntry(
          id: 'first_working_set',
          exerciseId: 'ex_bench',
          exerciseName: 'Press de banca con barra',
          setNumber: 1,
          isWarmup: false,
          weightKg: 0,
          reps: 0,
          restSeconds: 0,
          completed: false,
          completedAt: null,
        );
        final session = WorkoutSession(
          id: 'first_set_repro',
          routineId: 'r_bench',
          routineName: 'Torso',
          startedAt: DateTime.now().subtract(const Duration(minutes: 1)),
          completedAt: null,
          notes: '',
          sets: const [
            firstSet,
            WorkoutSetEntry(
              id: 'missing_weight_set',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca con barra',
              setNumber: 2,
              isWarmup: false,
              weightKg: 0,
              reps: 0,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
          ],
        );
        final repository = _InMemoryRepo(
          AppState.seeded(
            exercises: const [benchExercise],
          ).copyWith(activeSession: session),
        );
        final controller = TrazofitController(
          repository: repository,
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
        await tester.pumpAndSettle();

        final row = find.byKey(const ValueKey('first_working_set'));
        final fields = find.descendant(
          of: row,
          matching: find.byType(TextField),
        );
        expect(fields, findsNWidgets(2));

        final weightField = fields.first;
        await tester.tap(weightField);
        await tester.enterText(weightField, '40');

        final repsField = fields.last;
        await tester.tap(repsField);
        await tester.enterText(repsField, '8');
        expect(
          tester
              .widget<EditableText>(
                find.descendant(
                  of: repsField,
                  matching: find.byType(EditableText),
                ),
              )
              .focusNode
              .hasFocus,
          isTrue,
        );

        final check = find.byKey(
          const ValueKey('toggle_set_first_working_set'),
        );
        final checkSize = tester.getSize(check);
        expect(checkSize.width, greaterThanOrEqualTo(48));
        expect(checkSize.height, greaterThanOrEqualTo(48));

        await tester.tap(check);
        await tester.pump();

        final completedSet = controller.state.activeSession!.sets.firstWhere(
          (set) => set.id == firstSet.id,
        );
        expect(completedSet.completed, isTrue);
        expect(completedSet.weightKg, 40);
        expect(completedSet.reps, 8);
        final persistedSet = repository.stored.activeSession!.sets.firstWhere(
          (set) => set.id == firstSet.id,
        );
        expect(persistedSet.completed, isTrue);
        expect(persistedSet.weightKg, 40);
        expect(persistedSet.reps, 8);

        await controller.updateWorkoutSet(setId: 'missing_weight_set', reps: 8);
        await tester.pumpAndSettle();
        final missingWeightCheck = find.byKey(
          const ValueKey('toggle_set_missing_weight_set'),
        );
        await tester.ensureVisible(missingWeightCheck);
        await tester.tap(missingWeightCheck);
        await tester.pumpAndSettle();

        final missingWeightSet = controller.state.activeSession!.sets
            .firstWhere((set) => set.id == 'missing_weight_set');
        expect(missingWeightSet.completed, isFalse);
        expect(
          find.text(
            'Introduce un peso válido (> 0 kg) antes de completar la serie.',
          ),
          findsOneWidget,
        );
      },
    );

    test(
      'Exercise.isBodyweight detects bodyweight types and equipment strings',
      () {
        expect(pullUpExercise.isBodyweight, isTrue);
        expect(pushUpEquipmentOnlyExercise.isBodyweight, isTrue);
        expect(benchExercise.isBodyweight, isFalse);
      },
    );

    testWidgets(
      'Completes set and deletes C1/working sets on first tap even with focused TextField',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final session = WorkoutSession(
          id: 'sess_1',
          routineId: 'r_bench',
          routineName: 'Torso',
          startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
          completedAt: null,
          notes: '',
          sets: const [
            WorkoutSetEntry(
              id: 'w_c1',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca con barra',
              setNumber: 1,
              isWarmup: true,
              weightKg: 40,
              reps: 10,
              restSeconds: 60,
              completed: false,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 'w_c2',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca con barra',
              setNumber: 2,
              isWarmup: true,
              weightKg: 60,
              reps: 5,
              restSeconds: 60,
              completed: false,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 's_1',
              exerciseId: 'ex_bench',
              exerciseName: 'Press de banca con barra',
              setNumber: 1,
              isWarmup: false,
              weightKg: 80,
              reps: 8,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [benchExercise],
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
        await tester.pumpAndSettle();

        final dismissible = find.byKey(const ValueKey('dismiss_set_w_c1'));
        expect(dismissible, findsOneWidget);

        // Focus REPS TextField on working set s_1 and keep focus active.
        final s1RepsField = find
            .descendant(
              of: find.byKey(const ValueKey('s_1')),
              matching: find.byType(TextField),
            )
            .last;
        await tester.tap(s1RepsField);
        await tester.enterText(s1RepsField, '11');
        await tester.pump();
        expect(
          tester
              .widget<EditableText>(
                find.descendant(
                  of: s1RepsField,
                  matching: find.byType(EditableText),
                ),
              )
              .focusNode
              .hasFocus,
          isTrue,
        );

        // Single tap on green check button completes s_1 on the FIRST tap.
        await tester.tap(find.byKey(const ValueKey('toggle_set_s_1')));
        await tester.pumpAndSettle();
        expect(
          controller.state.activeSession!.sets
              .firstWhere((s) => s.id == 's_1')
              .completed,
          isTrue,
        );
        expect(
          controller.state.activeSession!.sets
              .firstWhere((s) => s.id == 's_1')
              .reps,
          equals(11),
        );

        // Focus KG TextField on warmup C1, then tap C1 delete ONCE.
        final c1WeightField = find
            .descendant(
              of: find.byKey(const ValueKey('w_c1')),
              matching: find.byType(TextField),
            )
            .first;
        await tester.tap(c1WeightField);
        await tester.pump();

        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump();
        await tester.ensureVisible(dismissible);
        final dismissibleRect = tester.getRect(dismissible);
        await tester.dragFrom(
          Offset(dismissibleRect.right - 16, dismissibleRect.center.dy),
          const Offset(-300, 0),
        );
        await tester.pumpAndSettle();

        // Swiping alone reveals & pins "Eliminar serie" without deleting immediately.
        expect(
          controller.state.activeSession!.sets.map((s) => s.id).toList(),
          equals(['w_c1', 'w_c2', 's_1']),
        );
        await tester.tap(find.byKey(const ValueKey('delete_set_action_w_c1')));
        await tester.pumpAndSettle();

        final remainingIds = controller.state.activeSession!.sets
            .map((s) => s.id)
            .toList();
        expect(remainingIds, equals(['w_c2', 's_1']));
        // Remaining warmup keeps its stable ValueKey(w_c2) and renumbers cleanly to C1.
        expect(find.byKey(const ValueKey('w_c2')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('w_c2')),
            matching: find.text('C1'),
          ),
          findsOneWidget,
        );
        expect(find.text('Serie eliminada'), findsOneWidget);

        await tester.tap(find.text('Deshacer'));
        await tester.pumpAndSettle();
        expect(
          controller.state.activeSession!.sets.map((set) => set.id),
          equals(['w_c1', 'w_c2', 's_1']),
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('w_c2')),
            matching: find.text('C2'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Bodyweight exercises hide kg input by default (PC/BW badge) and allow optional ballast from menu',
      (tester) async {
        final session = WorkoutSession(
          id: 'sess_bw',
          routineId: 'r_bw',
          routineName: 'Calistenia',
          startedAt: DateTime.now().subtract(const Duration(minutes: 2)),
          completedAt: null,
          notes: '',
          sets: const [
            WorkoutSetEntry(
              id: 'bw_1',
              exerciseId: 'ex_pullups',
              exerciseName: 'Dominadas',
              setNumber: 1,
              isWarmup: false,
              weightKg: 0,
              reps: 10,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
            WorkoutSetEntry(
              id: 'bw_2',
              exerciseId: 'ex_pullups',
              exerciseName: 'Dominadas',
              setNumber: 2,
              isWarmup: false,
              weightKg: 0,
              reps: 9,
              restSeconds: 90,
              completed: false,
              completedAt: null,
            ),
          ],
        );

        final repo = _InMemoryRepo(
          AppState.seeded(
            exercises: const [pullUpExercise],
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
        await tester.pumpAndSettle();

        // Default bodyweight UI: PC badge visible, no kg TextField, 1 TextField (reps) per row.
        expect(
          find.byKey(const ValueKey('bodyweight_badge_bw_1')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('bw_1')),
            matching: find.byType(TextField),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('bw_1')),
            matching: find.byType(TextField),
          ),
          findsOneWidget,
        );
        expect(find.text('PC'), findsAtLeastNWidgets(2));

        // Enable optional added weight ("Añadir lastre (kg)") from ⋮ menu.
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        expect(find.text('Añadir lastre (kg)'), findsOneWidget);
        await tester.tap(find.text('Añadir lastre (kg)'));
        await tester.pumpAndSettle();

        expect(
          controller.state.activeSession!.weightedExerciseIds,
          contains('ex_pullups'),
        );
        expect(find.text('KG'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('bw_1')),
            matching: find.byType(TextField),
          ),
          findsNWidgets(2),
        );
        expect(
          find.byKey(const ValueKey('bodyweight_badge_bw_1')),
          findsNothing,
        );

        // Revert back to bodyweight only.
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Usar solo peso corporal'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('bw_1')),
            matching: find.byType(TextField),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('bodyweight_badge_bw_1')),
          findsOneWidget,
        );
      },
    );
  });

  group('FoodScannerPage barcode detection fixes', () {
    test(
      'createFoodScannerController enables noDuplicates and standard food barcode formats',
      () {
        final scanner = createFoodScannerController();
        addTearDown(scanner.dispose);
        expect(scanner.detectionSpeed, equals(DetectionSpeed.noDuplicates));
        expect(
          scanner.formats,
          containsAll(const [
            BarcodeFormat.ean13,
            BarcodeFormat.ean8,
            BarcodeFormat.upcA,
            BarcodeFormat.upcE,
            BarcodeFormat.code128,
          ]),
        );
      },
    );

    testWidgets(
      'FoodScannerPage resets handling state after not-found/duplicate scans and navigates/pops reliably',
      (tester) async {
        const cachedProduct = FoodProduct(
          id: 'off_8412345678901',
          barcode: '8412345678901',
          name: 'Yogur Proteico',
          brand: 'TrazoDairy',
          imageUrl: '',
          caloriesPer100g: 62,
          proteinPer100g: 10.2,
          carbsPer100g: 3.8,
          fatPer100g: 0.2,
          servingQuantityG: 125,
          servingLabel: '1 envase',
        );
        final remoteCache = _FakeRemoteBarcodeCache(
          entries: const {
            '8412345678901': BarcodeCacheEntry(
              product: cachedProduct,
              source: 'openfoodfacts',
            ),
          },
        );
        final lookupCompleter = Completer<BarcodeCacheEntry?>();
        var useDelayedRemote = false;

        final offService = OpenFoodFactsService(
          client: MockClient((request) async {
            return http.Response(jsonEncode({'status': 0}), 200);
          }),
        );
        final cacheService = BarcodeCacheService(
          openFoodFacts: offService,
          remoteCache: _DelayedRemoteAdapter(
            inner: remoteCache,
            pendingLookup: () =>
                useDelayedRemote ? lookupCompleter.future : null,
          ),
        );

        final repo = _InMemoryRepo(AppState.seeded());
        final appController = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await appController.load();

        Future<void> Function(BarcodeCapture)? triggerDetect;
        BarcodeLookupResult? navigatedExtra;

        final router = GoRouter(
          initialLocation: '/scan',
          routes: [
            GoRoute(
              path: '/scan',
              builder: (_, _) => FoodScannerPage(
                scannerBuilder: (context, controller, onDetect) {
                  triggerDetect = onDetect;
                  return const SizedBox.expand(
                    child: ColoredBox(color: Colors.black),
                  );
                },
              ),
            ),
            GoRoute(
              path: AppRoutes.foodLog,
              builder: (context, state) {
                navigatedExtra = state.extra as BarcodeLookupResult?;
                return Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => context.pop(),
                      child: const Text('BACK_FROM_FOOD_LOG'),
                    ),
                  ),
                );
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => appController),
              notificationServiceProvider.overrideWithValue(
                _FakeNotificationService(),
              ),
              barcodeCacheServiceProvider.overrideWithValue(cacheService),
            ],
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

        // 1) Empty rawValue is ignored cleanly.
        await triggerDetect!(
          const BarcodeCapture(barcodes: [Barcode(rawValue: '   ')]),
        );
        await tester.pump();
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(remoteCache.lookupCount, equals(0));

        // 2) Unknown barcode recovers cleanly so user can scan again without deadlock.
        await triggerDetect!(
          const BarcodeCapture(barcodes: [Barcode(rawValue: '9999999999999')]),
        );
        await tester.pumpAndSettle();
        expect(
          find.textContaining('No hemos encontrado 9999999999999'),
          findsAtLeastNWidgets(1),
        );
        expect(find.byType(LinearProgressIndicator), findsNothing);

        // 3) Duplicate concurrent detection while lookup is in progress does not double-query.
        useDelayedRemote = true;
        final inFlight = triggerDetect!(
          const BarcodeCapture(barcodes: [Barcode(rawValue: '8412345678901')]),
        );
        await tester.pump();
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        await triggerDetect!(
          const BarcodeCapture(barcodes: [Barcode(rawValue: '8412345678901')]),
        );
        expect(
          remoteCache.lookupCount,
          equals(2),
        ); // 1 from not-found + 1 in-flight (duplicate ignored)
        lookupCompleter.complete(
          const BarcodeCacheEntry(
            product: cachedProduct,
            source: 'openfoodfacts',
          ),
        );
        await tester.pumpAndSettle();

        // Navigated cleanly to FoodLogPage with resolved product.
        expect(navigatedExtra?.product.barcode, equals('8412345678901'));
        expect(find.text('BACK_FROM_FOOD_LOG'), findsOneWidget);

        // Returning back completes the pushed future and resets scanner state cleanly.
        await tester.tap(find.text('BACK_FROM_FOOD_LOG'));
        await inFlight;
        await tester.pumpAndSettle();
        expect(find.byType(FoodScannerPage), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsNothing);
      },
    );

    testWidgets(
      'FoodScannerPage supports scanning barcode from gallery image and handles missing barcodes safely',
      (tester) async {
        const galleryProduct = FoodProduct(
          id: 'off_8412345678902',
          barcode: '8412345678902',
          name: 'Pechuga de Pavo',
          brand: 'TrazoDeli',
          imageUrl: '',
          caloriesPer100g: 89,
          proteinPer100g: 19.5,
          carbsPer100g: 1.0,
          fatPer100g: 1.3,
          servingQuantityG: 100,
          servingLabel: '100 g',
        );
        final remoteCache = _FakeRemoteBarcodeCache(
          entries: const {
            '8412345678902': BarcodeCacheEntry(
              product: galleryProduct,
              source: 'openfoodfacts',
            ),
          },
        );
        final offService = OpenFoodFactsService(
          client: MockClient((request) async {
            return http.Response(jsonEncode({'status': 0}), 200);
          }),
        );
        final cacheService = BarcodeCacheService(
          openFoodFacts: offService,
          remoteCache: remoteCache,
        );
        final appController = TrazofitController(
          repository: _InMemoryRepo(AppState.seeded()),
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await appController.load();

        var returnReadableBarcode = false;
        final fakeScanner = _FakeGalleryMobileScannerController(
          analyzeHandler: (path) async {
            if (!returnReadableBarcode) {
              return const BarcodeCapture(barcodes: []);
            }
            return const BarcodeCapture(
              barcodes: [Barcode(rawValue: '8412345678902')],
            );
          },
        );
        BarcodeLookupResult? navigatedExtra;
        final router = GoRouter(
          initialLocation: '/scan',
          routes: [
            GoRoute(
              path: '/scan',
              builder: (_, _) => FoodScannerPage(
                scannerController: fakeScanner,
                scannerBuilder: (_, _, _) => const SizedBox.expand(
                  child: ColoredBox(color: Colors.black),
                ),
                pickGalleryImageOverride: () async => '/tmp/gallery_barcode.jpg',
              ),
            ),
            GoRoute(
              path: AppRoutes.foodLog,
              builder: (context, state) {
                navigatedExtra = state.extra as BarcodeLookupResult?;
                return const Scaffold(body: Text('GALLERY_FOOD_LOG'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => appController),
              barcodeCacheServiceProvider.overrideWithValue(cacheService),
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

        // 1. Gallery image without readable barcode shows safe feedback
        await tester.tap(find.byKey(const ValueKey('scan_from_gallery_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('No se detectó un código de barras legible en la imagen seleccionada.'),
          findsAtLeastNWidgets(1),
        );
        expect(navigatedExtra, isNull);

        // 2. Gallery image with valid barcode resolves product and navigates
        returnReadableBarcode = true;
        await tester.tap(find.byKey(const ValueKey('scan_from_gallery_button')));
        await tester.pumpAndSettle();
        expect(navigatedExtra?.product.barcode, equals('8412345678902'));
        expect(find.text('GALLERY_FOOD_LOG'), findsOneWidget);
      },
    );
  });
}

class _FakeGalleryMobileScannerController extends MobileScannerController {
  _FakeGalleryMobileScannerController({required this.analyzeHandler})
    : super(autoStart: false);

  final Future<BarcodeCapture?> Function(String path) analyzeHandler;

  @override
  Future<void> pause() async {}

  @override
  Future<void> dispose() async {
    await super.dispose();
  }

  @override
  Future<BarcodeCapture?> analyzeImage(
    String path, {
    List<BarcodeFormat> formats = const [],
  }) {
    return analyzeHandler(path);
  }
}

class _DelayedRemoteAdapter implements RemoteBarcodeCache {
  _DelayedRemoteAdapter({required this.inner, required this.pendingLookup});

  final _FakeRemoteBarcodeCache inner;
  final Future<BarcodeCacheEntry?>? Function() pendingLookup;

  @override
  Future<BarcodeCacheEntry?> getByBarcode(String barcode) async {
    final pending = pendingLookup();
    if (pending != null) {
      inner.lookupCount++;
      return pending;
    }
    return inner.getByBarcode(barcode);
  }

  @override
  Future<bool> upsert(BarcodeCacheEntry entry) => inner.upsert(entry);
}
