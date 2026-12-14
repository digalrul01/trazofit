import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/app.dart';
import 'package:trazofit/app/config/app_config.dart';
import 'package:trazofit/app/router/app_router.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/export/data_export_service.dart';
import 'package:trazofit/core/import/hevy_csv_importer.dart';
import 'package:trazofit/core/import/import_file_service.dart';
import 'package:trazofit/core/import/incoming_csv_service.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/core/providers/app_providers.dart';
import 'package:trazofit/core/reports/monthly_report_logic.dart';
import 'package:trazofit/features/history/presentation/pages/history_page.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/presentation/pages/nutrition_page.dart';
import 'package:trazofit/features/nutrition/presentation/widgets/add_meal_sheet.dart';
import 'package:trazofit/features/onboarding/presentation/pages/hevy_import_page.dart';
import 'package:trazofit/features/profile/presentation/pages/profile_page.dart';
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

  const oatsProduct = FoodProduct(
    id: 'p_oats',
    barcode: '8400001',
    name: 'Porridge proteico',
    brand: 'TrazoFit',
    imageUrl: '',
    caloriesPer100g: 420,
    proteinPer100g: 32,
    carbsPer100g: 48,
    fatPer100g: 9,
    servingQuantityG: 100,
    servingLabel: '1 bol',
  );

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

  group('Saved meals & repeat previous meal', () {
    test(
        'saveFoodLogAsCustomMeal saves template without duplicates, and repeatPreviousMeal duplicates prior day meal',
        () async {
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      final yesterdayBreakfast = FoodLogEntry(
        id: 'log_yday',
        product: oatsProduct,
        loggedAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 8, 30),
        mealType: MealType.breakfast,
        quantityGrams: 100,
        servings: 1,
        calories: 420,
        proteinG: 32,
        carbsG: 48,
        fatG: 9,
      );

      final repo = _InMemoryRepo(
        AppState.seeded().copyWith(
          customMeals: const [],
          foodLogs: [yesterdayBreakfast],
        ),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      addTearDown(controller.dispose);
      await controller.load();

      // Save yesterday's breakfast as custom meal template
      final saved1 =
          await controller.saveFoodLogAsCustomMeal(yesterdayBreakfast);
      final saved2 =
          await controller.saveFoodLogAsCustomMeal(yesterdayBreakfast);
      expect(saved1.id, equals(saved2.id));
      expect(controller.state.customMeals.length, equals(1));
      expect(controller.state.customMeals.single.name, equals('Porridge proteico'));
      expect(repo.stored.customMeals.length, equals(1));

      // Repeat previous breakfast onto today with 1.5x portion
      final addedCount = await controller.repeatPreviousMeal(
        mealType: MealType.breakfast,
        targetDate: now,
        portionMultiplier: 1.5,
      );
      expect(addedCount, equals(1));

      final todayKey = dateKey(now);
      final todayBreakfast = controller.state.foodLogs
          .where((e) => e.day == todayKey && e.mealType == MealType.breakfast)
          .toList();
      expect(todayBreakfast.length, equals(1));
      expect(todayBreakfast.single.calories, closeTo(630, 0.01));
      expect(todayBreakfast.single.proteinG, closeTo(48, 0.01));
    });

    testWidgets(
        'NutritionPage & AddMealBottomSheet support saving meal template and repeating from yesterday',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      final yesterdaySnack = FoodLogEntry(
        id: 'log_snack_yday',
        product: oatsProduct,
        loggedAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 17),
        mealType: MealType.snacks,
        quantityGrams: 100,
        servings: 1,
        calories: 420,
        proteinG: 32,
        carbsG: 48,
        fatG: 9,
      );
      const chickenProduct = FoodProduct(
        id: 'p_chicken',
        barcode: '',
        name: 'Pollo con arroz',
        brand: 'TrazoFit',
        imageUrl: '',
        caloriesPer100g: 204,
        proteinPer100g: 17.6,
        carbsPer100g: 24.8,
        fatPer100g: 3.2,
        servingQuantityG: 250,
        servingLabel: '1 plato',
      );
      final todayLunch = FoodLogEntry(
        id: 'log_lunch_today',
        product: chickenProduct,
        loggedAt: DateTime(now.year, now.month, now.day, 14),
        mealType: MealType.lunch,
        quantityGrams: 250,
        servings: 1,
        calories: 510,
        proteinG: 44,
        carbsG: 62,
        fatG: 8,
      );

      final repo = _InMemoryRepo(
        AppState.seeded().copyWith(
          customMeals: const [],
          foodLogs: [yesterdaySnack, todayLunch],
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
            home: const NutritionPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Expand today's lunch and save it to Mis Comidas
      await tester.scrollUntilVisible(
        find.text('Comida'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Comida'));
      await tester.pumpAndSettle();
      expect(find.text('Pollo con arroz'), findsAtLeastNWidgets(1));
      await tester.tap(find.byIcon(Icons.bookmark_add_outlined).first);
      await tester.pumpAndSettle();
      expect(controller.state.customMeals.length, equals(1));
      expect(
        controller.state.customMeals.single.name,
        equals('Pollo con arroz'),
      );

      // Open AddMealBottomSheet on Snacks -> sees Repetir de ayer + saved meal
      await tester.scrollUntilVisible(
        find.text('Merienda'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Merienda'));
      await tester.pumpAndSettle();

      expect(find.byType(AddMealBottomSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AddMealBottomSheet),
          matching: find.text('Repetir de ayer'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AddMealBottomSheet),
          matching: find.text('Pollo con arroz'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Repetir'));
      await tester.pumpAndSettle();

      final todayKey = dateKey(now);
      expect(
        controller.state.foodLogs
            .where((e) => e.day == todayKey && e.mealType == MealType.snacks)
            .length,
        equals(1),
      );
    });
  });

  group('Hevy CSV import & optional onboarding step', () {
    test('parseHevyWorkoutsCsv groups workouts, marks warmups and skips duplicates',
        () {
      const csv = '''
title,start_time,end_time,description,exercise_title,set_index,set_type,weight_kg,reps
Push Day,1 Dec 2026 18:00,1 Dec 2026 18:50,Fuerte,"Barbell Bench Press",0,warmup,40,12
Push Day,1 Dec 2026 18:00,1 Dec 2026 18:50,Fuerte,"Barbell Bench Press",1,normal,80,8
Push Day,1 Dec 2026 18:00,1 Dec 2026 18:50,Fuerte,"Barbell Bench Press",2,normal,80,8
Pull Day,29 Nov 2026 17:00,29 Nov 2026 17:45,,"Barbell Row",0,normal,70,10
''';

      var seq = 0;
      final preview = parseHevyWorkoutsCsv(
        rawCsv: csv,
        exercises: const [benchExercise],
        existingSessions: const [],
        generateId: () => 'id_${++seq}',
      );

      expect(preview.newSessions.length, equals(2));
      expect(preview.duplicateSessionsCount, equals(0));
      expect(preview.totalSetsToImport, equals(4));

      final pushSession =
          preview.newSessions.firstWhere((s) => s.routineName == 'Push Day');
      expect(pushSession.sets.length, equals(3));
      expect(pushSession.sets[0].isWarmup, isTrue);
      expect(pushSession.sets[0].exerciseId, equals('ex_bench'));
      expect(pushSession.sets[1].isWarmup, isFalse);
      expect(pushSession.sets[1].weightKg, equals(80));
      expect(pushSession.sets[1].reps, equals(8));

      // Re-parsing with existing Push Day skips Push Day as duplicate and keeps only Pull Day
      final deduped = parseHevyWorkoutsCsv(
        rawCsv: csv,
        exercises: const [benchExercise],
        existingSessions: [pushSession],
        generateId: () => 'id_${++seq}',
      );
      expect(deduped.newSessions.length, equals(1));
      expect(deduped.newSessions.single.routineName, equals('Pull Day'));
      expect(deduped.duplicateSessionsCount, equals(1));
    });

    testWidgets(
        'HevyImportPage allows frictionless Skip and imports CSV avoiding duplicates',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise])
            .copyWith(completedSessions: const []),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      // 1. Test Skip navigation when launched from onboarding
      final router = GoRouter(
        initialLocation: AppRoutes.hevyImport,
        routes: [
          GoRoute(
            path: AppRoutes.hevyImport,
            builder: (_, _) => const HevyImportPage(fromOnboarding: true),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('HOME_SCREEN')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('¿Vienes de Hevy?'), findsAtLeastNWidgets(1));
      expect(find.text('Omitir'), findsAtLeastNWidgets(1));
      await tester.tap(find.text('Omitir').first);
      await tester.pumpAndSettle();
      expect(find.text('HOME_SCREEN'), findsOneWidget);

      // 2. Test CSV load + preview + confirm import in standalone page
      const sampleHevyCsv = '''
title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps
Empuje A,1 Dec 2026 18:00,1 Dec 2026 18:45,Barbell Bench Press,0,warmup,40,10
Empuje A,1 Dec 2026 18:00,1 Dec 2026 18:45,Barbell Bench Press,1,normal,85,6
''';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: HevyImportPage(
              onPickCsvText: () async => sampleHevyCsv,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify centered single-line aligned bottom bar buttons without overflow.
      final skipBtnRect = tester.getRect(find.byType(OutlinedButton).last);
      final confirmBtnRect = tester.getRect(find.byType(FilledButton).last);
      expect(skipBtnRect.height, equals(48.0));
      expect(confirmBtnRect.height, equals(48.0));
      expect((skipBtnRect.center.dy - confirmBtnRect.center.dy).abs(), lessThan(1.0));
      final confirmLabel = tester.widget<Text>(find.text('Confirmar importación'));
      expect(confirmLabel.maxLines, equals(1));
      expect(confirmLabel.softWrap, isFalse);

      await tester.tap(find.text('Cargar archivo (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(
        find.text('1 entrenos · 2 series listas (0 duplicados omitidos)'),
        findsOneWidget,
      );

      await tester.tap(find.text('Confirmar importación'));
      await tester.pumpAndSettle();
      expect(controller.state.completedSessions.length, equals(1));
      expect(
        controller.state.completedSessions.single.routineName,
        equals('Empuje A'),
      );
      expect(
        controller.state.completedSessions.single.sets.first.isWarmup,
        isTrue,
      );
    });

    test(
        'normalizeCsvText, decodeCsvBytes and readCsvFileSafely strip UTF-8 BOM and normalize CRLF',
        () async {
      const crlfWithBom =
          '\uFEFFtitle,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps\r\n'
          'Torso A,1 Dec 2026 18:00,1 Dec 2026 18:40,Barbell Bench Press,0,normal,82.5,8\r\n'
          'Torso A,1 Dec 2026 18:00,1 Dec 2026 18:40,Barbell Bench Press,1,normal,82.5,8\r\n';

      final rawBytes = <int>[0xEF, 0xBB, 0xBF, ...utf8.encode(crlfWithBom.substring(1))];
      final decoded = decodeCsvBytes(rawBytes);
      expect(decoded.startsWith('title,'), isTrue);
      expect(decoded.contains('\r'), isFalse);

      final tmpDir = await Directory.systemTemp.createTemp('trazofit_csv_test');
      addTearDown(() async {
        if (await tmpDir.exists()) {
          await tmpDir.delete(recursive: true);
        }
      });
      final csvFile = File('${tmpDir.path}/workout_data.csv');
      await csvFile.writeAsBytes(rawBytes);
      final fileText = await readCsvFileSafely(csvFile);
      expect(fileText, equals(decoded));

      var seq = 0;
      final preview = parseHevyWorkoutsCsv(
        rawCsv: crlfWithBom,
        exercises: const [benchExercise],
        existingSessions: const [],
        generateId: () => 'bom_${++seq}',
      );
      expect(preview.newSessions.length, equals(1));
      expect(preview.newSessions.single.routineName, equals('Torso A'));
      expect(preview.totalSetsToImport, equals(2));
      expect(preview.newSessions.single.sets.first.weightKg, equals(82.5));
    });

    test('IncomingCsvController consumes initial Android CSV payload cleanly',
        () async {
      const bomCsv =
          '\uFEFFtitle,start_time,exercise_title,set_index,set_type,weight_kg,reps\r\n'
          'Full Body,2 Dec 2026 10:00,Barbell Bench Press,0,normal,75,10\r\n';
      const channel = MethodChannel(IncomingCsvController.channelName);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'consumeInitialCsv') {
          return {'csv': bomCsv, 'filename': 'workout_data.csv'};
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final incomingController = IncomingCsvController(autoInit: false);
      addTearDown(incomingController.dispose);
      await incomingController.init();

      expect(incomingController.state, isNotNull);
      expect(incomingController.state!.filename, equals('workout_data.csv'));
      expect(incomingController.state!.csvContent.startsWith('title,'), isTrue);
      expect(incomingController.state!.csvContent.contains('\r'), isFalse);
    });

    testWidgets(
        'HevyImportPage auto-analyzes incoming BOM+CRLF CSV, shows filename badge, and keeps Skip intact',
        (tester) async {
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const incomingBomCsv =
          '\uFEFFtitle,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps\r\n'
          'Pierna Fuerza,2 Dec 2026 09:00,2 Dec 2026 09:50,Barbell Squat,0,warmup,60,8\r\n'
          'Pierna Fuerza,2 Dec 2026 09:00,2 Dec 2026 09:50,Barbell Squat,1,normal,120,5\r\n';

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise])
            .copyWith(completedSessions: const []),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      final incomingController = IncomingCsvController(autoInit: false)
        ..receiveCsv(incomingBomCsv, filename: 'workout_data.csv');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
            incomingCsvProvider.overrideWith((ref) => incomingController),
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
            home: const HevyImportPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Archivo recibido: workout_data.csv'), findsOneWidget);
      expect(
        find.text('1 entrenos · 2 series listas (0 duplicados omitidos)'),
        findsOneWidget,
      );
      expect(find.text('Omitir'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('Confirmar importación'));
      await tester.pumpAndSettle();

      expect(controller.state.completedSessions.length, equals(1));
      expect(
        controller.state.completedSessions.single.routineName,
        equals('Pierna Fuerza'),
      );
      expect(incomingController.state, isNull);
    });

    testWidgets(
        'TrazofitApp opens cold CSV preview and updates it with warm CSV',
        (tester) async {
      tester.view.physicalSize = const Size(960, 2000);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const coldCsv =
          '\uFEFFtitle,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps\r\n'
          'Cold Start Day,2 Dec 2026 11:00,2 Dec 2026 11:40,Barbell Bench Press,0,normal,90,6\r\n';
      const warmCsv =
          'title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps\n'
          'Warm Intent Day,2 Dec 2026 12:00,2 Dec 2026 12:35,Barbell Squat,0,normal,110,5\n';

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise]).copyWith(
          completedSessions: const [],
        ),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      final incomingController = IncomingCsvController(autoInit: false)
        ..receiveCsv(coldCsv, filename: 'workout_data.csv');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(const AppConfig.fromEnvironment()),
            trazofitControllerProvider.overrideWith((ref) => controller),
            incomingCsvProvider.overrideWith((ref) => incomingController),
            dismissedMonthlyReportsProvider.overrideWith(
              (ref) => DismissedMonthlyReportsNotifier(loadFromPrefs: false),
            ),
          ],
          child: const TrazofitApp(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(HevyImportPage), findsOneWidget);
      expect(find.text('Archivo recibido: workout_data.csv'), findsOneWidget);
      expect(
        find.text('1 entrenos · 1 series listas (0 duplicados omitidos)'),
        findsOneWidget,
      );
      expect(incomingController.state, isNull);

      incomingController.receiveCsv(warmCsv, filename: 'second_export.csv');
      await tester.pumpAndSettle();
      expect(find.text('Archivo recibido: second_export.csv'), findsOneWidget);
      expect(incomingController.state, isNull);

      await tester.tap(find.text('Confirmar importación'));
      await tester.pumpAndSettle();
      expect(find.byType(HevyImportPage), findsNothing);
      expect(controller.state.completedSessions.length, equals(1));
      expect(
        controller.state.completedSessions.single.routineName,
        equals('Warm Intent Day'),
      );
    });

    test(
        'parseJsonImportPreview supports full TrazoFit backups, workout lists and rejects invalid JSON',
        () {
      final baseState = AppState.seeded(exercises: const [benchExercise]).copyWith(
        routines: [
          Routine(
            id: 'r1',
            name: 'Push A',
            notes: '',
            isTemplate: false,
            exercises: const [],
            updatedAt: DateTime(2026, 12, 1, 18),
          ),
        ],
        completedSessions: [
          WorkoutSession(
            id: 's1',
            routineId: 'r1',
            routineName: 'Push A',
            startedAt: DateTime(2026, 12, 1, 18),
            completedAt: DateTime(2026, 12, 1, 18, 45),
            notes: '',
            sets: [
              WorkoutSetEntry(
                id: 'set1',
                exerciseId: 'ex_bench',
                exerciseName: 'Barbell Bench Press',
                setNumber: 1,
                isWarmup: false,
                weightKg: 80,
                reps: 8,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 12, 1, 18, 15),
              ),
            ],
          ),
        ],
      );

      final backupJson = buildFullBackupJson(baseState);
      final backupPreview = parseJsonImportPreview(
        rawJson: '\uFEFF$backupJson',
        exercises: const [benchExercise],
        existingSessions: const [],
        generateId: () => 'id_1',
      );
      expect(backupPreview.kind, equals(JsonImportKind.fullBackup));
      expect(backupPreview.routinesCount, equals(1));
      expect(backupPreview.sessionsCount, equals(1));
      expect(backupPreview.hasSessionsToImport, isTrue);

      final workoutListJson = jsonEncode([
        {
          'routineName': 'Push A',
          'startedAt': '2026-12-01T18:00:00',
          'completedAt': '2026-12-01T18:45:00',
          'sets': [
            {
              'id': 'set1',
              'exerciseId': 'ex_bench',
              'exerciseName': 'Barbell Bench Press',
              'setNumber': 1,
              'isWarmup': false,
              'weightKg': 80,
              'reps': 8,
              'restSeconds': 90,
              'completed': true,
              'completedAt': '2026-12-01T18:15:00',
            },
          ],
        },
        {
          'title': 'Pull B',
          'start_time': '2026-12-02 19:00:00',
          'sets': [
            {
              'exerciseName': 'Barbell Bench Press',
              'weightKg': 70,
              'reps': 10,
            },
          ],
        },
      ]);
      var seq = 0;
      final listPreview = parseJsonImportPreview(
        rawJson: workoutListJson,
        exercises: const [benchExercise],
        existingSessions: baseState.completedSessions,
        generateId: () => 'json_${++seq}',
      );
      expect(listPreview.kind, equals(JsonImportKind.workoutSessions));
      expect(listPreview.duplicateSessionsCount, equals(1));
      expect(listPreview.newSessions.length, equals(1));
      expect(listPreview.newSessions.single.routineName, equals('Pull B'));

      expect(
        () => parseJsonImportPreview(
          rawJson: '{not valid json',
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'x',
        ),
        throwsFormatException,
      );
      expect(
        () => parseJsonImportPreview(
          rawJson: '{"unknown": true}',
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'x',
        ),
        throwsFormatException,
      );
    });

    testWidgets(
        'HevyImportPage native picker handles .csv, .json backup, cancel, empty file and invalid errors (ES & EN)',
        (tester) async {
      const validCsv =
          'title,start_time,exercise_title,set_index,set_type,weight_kg,reps\n'
          'Torso B,2 Dec 2026 18:00,Barbell Bench Press,0,normal,85,6\n';
      final backupSourceState =
          AppState.seeded(exercises: const [benchExercise]).copyWith(
        completedSessions: [
          WorkoutSession(
            id: 'bak_s1',
            routineId: 'r_bak',
            routineName: 'Backup Fuerza',
            startedAt: DateTime(2026, 12, 1, 17),
            completedAt: DateTime(2026, 12, 1, 17, 50),
            notes: '',
            sets: [
              WorkoutSetEntry(
                id: 'bak_set1',
                exerciseId: 'ex_bench',
                exerciseName: 'Barbell Bench Press',
                setNumber: 1,
                isWarmup: false,
                weightKg: 90,
                reps: 5,
                restSeconds: 90,
                completed: true,
                completedAt: DateTime(2026, 12, 1, 17, 10),
              ),
            ],
          ),
        ],
      );
      final validBackupJson = buildFullBackupJson(backupSourceState);

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise]).copyWith(
          completedSessions: const [],
        ),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      PickedImportFile? nextPickedFile;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
            importFilePickerProvider.overrideWithValue(
              ({List<String> allowedExtensions = const ['csv', 'json']}) async =>
                  nextPickedFile,
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('es'),
            localizationsDelegates: const [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('es'), Locale('en')],
            home: const HevyImportPage(key: ValueKey('es_import_page')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Cancellation produces no error and keeps page usable.
      nextPickedFile = null;
      await tester.tap(find.text('Cargar archivo (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(find.text('El archivo seleccionado está vacío.'), findsNothing);
      expect(find.textContaining('Archivo recibido:'), findsNothing);

      // 2) Empty file produces clear ES error message.
      nextPickedFile = const PickedImportFile(
        filename: 'vacio.csv',
        content: '   \n',
        extension: 'csv',
      );
      await tester.tap(find.text('Cargar archivo (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(find.text('El archivo seleccionado está vacío.'), findsAtLeastNWidgets(1));

      // 3) Invalid CSV produces clear ES format error.
      nextPickedFile = const PickedImportFile(
        filename: 'malo.csv',
        content: 'col_a,col_b\n1,2\n',
        extension: 'csv',
      );
      await tester.tap(find.text('Cargar archivo (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Formato CSV no válido. Comprueba que incluya columnas de ejercicio de Hevy y filas de series.',
        ),
        findsAtLeastNWidgets(1),
      );

      // 4) Invalid JSON produces clear ES format error.
      nextPickedFile = const PickedImportFile(
        filename: 'roto.json',
        content: '{"foo": 123}',
        extension: 'json',
      );
      await tester.tap(find.text('Cargar archivo (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'JSON no válido. Comprueba que sea una copia de seguridad de TrazoFit o una lista de entrenamientos.',
        ),
        findsAtLeastNWidgets(1),
      );

      // 5) Valid CSV displays preview without errors.
      nextPickedFile = const PickedImportFile(
        filename: 'hevy.csv',
        content: validCsv,
        extension: 'csv',
      );
      await tester.tap(find.text('Cargar archivo (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(find.text('Archivo recibido: hevy.csv'), findsOneWidget);
      expect(
        find.text('1 entrenos · 1 series listas (0 duplicados omitidos)'),
        findsOneWidget,
      );

      // 6) Valid JSON backup displays summary preview and restores cleanly on confirm.
      nextPickedFile = PickedImportFile(
        filename: 'trazofit_backup.json',
        content: validBackupJson,
        extension: 'json',
      );
      await tester.tap(find.text('Cargar archivo (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(find.text('Archivo recibido: trazofit_backup.json'), findsOneWidget);
      expect(find.text('Copia JSON de TrazoFit lista'), findsOneWidget);

      await tester.tap(find.text('Confirmar importación'));
      await tester.pumpAndSettle();
      expect(controller.state.completedSessions.length, equals(1));
      expect(
        controller.state.completedSessions.single.routineName,
        equals('Backup Fuerza'),
      );
    });

    testWidgets(
        'HevyImportPage renders English native picker labels and invalid JSON error',
        (tester) async {
      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise]).copyWith(
          deviceLanguage: ExerciseCatalogLanguage.english,
          completedSessions: const [],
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
            appTranslationsProvider.overrideWithValue(
              const AppTranslations(ExerciseCatalogLanguage.english),
            ),
            importFilePickerProvider.overrideWithValue(
              ({List<String> allowedExtensions = const ['csv', 'json']}) async =>
                  const PickedImportFile(
                filename: 'broken.json',
                content: 'not-json',
                extension: 'json',
              ),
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
            home: const HevyImportPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Load file (.csv / .json)'), findsOneWidget);
      expect(find.text('Skip'), findsNWidgets(2));
      await tester.tap(find.text('Load file (.csv / .json)'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Invalid JSON file. Make sure it is a TrazoFit backup or workout history JSON.',
        ),
        findsAtLeastNWidgets(1),
      );
    });

    testWidgets('ProfilePage JSON backup dialog picks and restores a .json file',
        (tester) async {
      final repo = _InMemoryRepo(AppState.seeded());
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      final backupPayload = buildFullBackupJson(
        AppState.seeded().copyWith(
          routines: [
            Routine(
              id: 'restored_r1',
              name: 'Rutina Restaurada',
              notes: '',
              isTemplate: false,
              exercises: const [],
              updatedAt: DateTime(2026, 12, 2, 10),
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) => controller),
            importFilePickerProvider.overrideWithValue(
              ({List<String> allowedExtensions = const ['csv', 'json']}) async =>
                  PickedImportFile(
                filename: 'backup.json',
                content: backupPayload,
                extension: 'json',
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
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
        find.text('Importar copia de seguridad (JSON)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.text('Importar copia de seguridad (JSON)'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Importar copia de seguridad (JSON)'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cargar archivo (.json)'));
      await tester.pumpAndSettle();
      expect(find.text('Archivo recibido: backup.json'), findsOneWidget);

      await tester.tap(find.text('Restaurar datos'));
      await tester.pumpAndSettle();
      expect(controller.state.routines.any((r) => r.id == 'restored_r1'), isTrue);
    });

    test(
        'importHevyWorkoutSessions creates reusable routines grouped by name without duplicating on reimport',
        () async {
      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise]).copyWith(
          routines: const [],
          completedSessions: const [],
        ),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      const hevyCsv = '''
title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps
Empuje Pro,15 Nov 2026 18:00,15 Nov 2026 18:45,Barbell Bench Press,0,normal,75,8
Empuje Pro,1 Dec 2026 18:00,1 Dec 2026 18:50,Barbell Bench Press,0,warmup,40,12
Empuje Pro,1 Dec 2026 18:00,1 Dec 2026 18:50,Barbell Bench Press,1,normal,80,8
Empuje Pro,1 Dec 2026 18:00,1 Dec 2026 18:50,Barbell Bench Press,2,normal,80,10
Tirón A,2 Dec 2026 17:00,2 Dec 2026 17:45,Barbell Row,0,normal,70,10
''';

      var seq = 0;
      final preview = parseHevyWorkoutsCsv(
        rawCsv: hevyCsv,
        exercises: const [benchExercise],
        existingSessions: const [],
        generateId: () => 'imp_${++seq}',
      );

      final count =
          await controller.importHevyWorkoutSessions(preview.newSessions);
      expect(count, equals(3));
      expect(controller.state.completedSessions.length, equals(3));

      // Two distinct routines created ("Empuje Pro" from newest Dec 1 session + "Tirón A")
      expect(controller.state.routines.length, equals(2));
      final pushRoutine = controller.state.routines
          .firstWhere((r) => r.name == 'Empuje Pro');
      expect(pushRoutine.exercises.length, equals(1));
      expect(pushRoutine.exercises.single.exerciseId, equals('ex_bench'));
      expect(pushRoutine.exercises.single.warmupSets, equals(1));
      expect(pushRoutine.exercises.single.workingSets, equals(2));
      expect(pushRoutine.exercises.single.targetRepsMin, equals(8));
      expect(pushRoutine.exercises.single.targetRepsMax, equals(10));

      // Imported sessions are linked cleanly to their created Routine ID
      for (final s in controller.state.completedSessions
          .where((s) => s.routineName == 'Empuje Pro')) {
        expect(s.routineId, equals(pushRoutine.id));
      }

      // Importing another newer Empuje Pro session + duplicate check must NOT duplicate routine
      final followUpSession = WorkoutSession(
        id: 'imp_new_1',
        routineId: 'hevy_import',
        routineName: 'Empuje Pro',
        startedAt: DateTime(2026, 12, 3, 18),
        completedAt: DateTime(2026, 12, 3, 18, 45),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'imp_set_1',
            exerciseId: 'ex_bench',
            exerciseName: 'Barbell Bench Press',
            setNumber: 1,
            isWarmup: false,
            weightKg: 82.5,
            reps: 8,
            restSeconds: 90,
            completed: true,
            completedAt: DateTime(2026, 12, 3, 18, 20),
          ),
          WorkoutSetEntry(
            id: 'imp_set_2',
            exerciseId: 'ex_bench',
            exerciseName: 'Barbell Bench Press',
            setNumber: 2,
            isWarmup: false,
            weightKg: 82.5,
            reps: 8,
            restSeconds: 90,
            completed: true,
            completedAt: DateTime(2026, 12, 3, 18, 25),
          ),
          WorkoutSetEntry(
            id: 'imp_set_3',
            exerciseId: 'ex_bench',
            exerciseName: 'Barbell Bench Press',
            setNumber: 3,
            isWarmup: false,
            weightKg: 82.5,
            reps: 8,
            restSeconds: 90,
            completed: true,
            completedAt: DateTime(2026, 12, 3, 18, 30),
          ),
        ],
      );

      final secondCount =
          await controller.importHevyWorkoutSessions([followUpSession]);
      expect(secondCount, equals(1));
      expect(
        controller.state.routines.where((r) => r.name == 'Empuje Pro').length,
        equals(1),
      );
      expect(
        controller.state.routines
            .firstWhere((r) => r.name == 'Empuje Pro')
            .exercises
            .single
            .workingSets,
        equals(3),
      );
      expect(repo.stored.routines.length, equals(2));
    });

    test(
        'deleteHevyImportedSessions deletes only Hevy sessions, preserves manual workouts and user routines, and allows clean re-import',
        () async {
      final userRoutinePierna = Routine(
        id: 'r_pierna_1',
        name: 'Pierna 1',
        notes: '',
        isTemplate: false,
        exercises: const [],
        updatedAt: DateTime(2026, 11, 1, 10),
      );
      final userRoutineTorso1 = Routine(
        id: 'r_torso_1',
        name: 'Torso 1',
        notes: '',
        isTemplate: false,
        exercises: const [],
        updatedAt: DateTime(2026, 11, 2, 10),
      );
      final manualSession = WorkoutSession(
        id: 'manual_session_1',
        routineId: 'r_pierna_1',
        routineName: 'Pierna 1',
        startedAt: DateTime(2026, 11, 20, 18),
        completedAt: DateTime(2026, 11, 20, 18, 50),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'm_set_1',
            exerciseId: 'ex_bench',
            exerciseName: 'Press de banca con barra',
            setNumber: 1,
            isWarmup: false,
            weightKg: 80,
            reps: 8,
            restSeconds: 90,
            completed: true,
            completedAt: DateTime(2026, 11, 20, 18, 15),
          ),
        ],
      );

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise]).copyWith(
          routines: [userRoutinePierna, userRoutineTorso1],
          completedSessions: [manualSession],
        ),
      );
      final controller = TrazofitController(
        repository: repo,
        notifications: _FakeNotificationService(),
        supabaseClient: null,
        authRedirectUrl: 'trazofit://auth',
      );
      await controller.load();

      const hevyCsv = '''
title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps
Hevy Push,1 Dec 2026 18:00,1 Dec 2026 18:45,Barbell Bench Press,0,normal,85,8
Hevy Legs,2 Dec 2026 18:00,2 Dec 2026 18:50,Barbell Bench Press,0,normal,90,6
''';

      var seq = 0;
      final preview = parseHevyWorkoutsCsv(
        rawCsv: hevyCsv,
        exercises: const [benchExercise],
        existingSessions: controller.state.completedSessions,
        generateId: () => 'csv_${++seq}',
      );
      expect(preview.newSessions.every((s) => s.id.startsWith('hevy_')), isTrue);

      await controller.importHevyWorkoutSessions(preview.newSessions);
      expect(controller.state.completedSessions.length, equals(3));
      expect(controller.hevyImportedSessionsCount, equals(2));

      // Before deletion, re-parsing the same CSV detects 2 duplicates
      final dupCheck = parseHevyWorkoutsCsv(
        rawCsv: hevyCsv,
        exercises: const [benchExercise],
        existingSessions: controller.state.completedSessions,
        generateId: () => 'dup_${++seq}',
      );
      expect(dupCheck.newSessions, isEmpty);
      expect(dupCheck.duplicateSessionsCount, equals(2));

      // Delete only Hevy imported sessions
      final deletedCount = await controller.deleteHevyImportedSessions();
      expect(deletedCount, equals(2));
      expect(controller.hevyImportedSessionsCount, equals(0));
      expect(
        controller.state.completedSessions.map((s) => s.id).toList(),
        equals(['manual_session_1']),
      );
      // User routines Pierna 1 & Torso 1 remain completely intact
      expect(
        controller.state.routines.any((r) => r.name == 'Pierna 1'),
        isTrue,
      );
      expect(
        controller.state.routines.any((r) => r.name == 'Torso 1'),
        isTrue,
      );

      // Re-importing the exact same CSV now detects 2 fresh sessions cleanly
      final reimportPreview = parseHevyWorkoutsCsv(
        rawCsv: hevyCsv,
        exercises: const [benchExercise],
        existingSessions: controller.state.completedSessions,
        generateId: () => 're_${++seq}',
      );
      expect(reimportPreview.newSessions.length, equals(2));
      expect(reimportPreview.duplicateSessionsCount, equals(0));

      // Single-session delete removes manual session safely
      final singleOk = await controller.deleteWorkoutSession('manual_session_1');
      expect(singleOk, isTrue);
      expect(controller.state.completedSessions, isEmpty);
    });

    testWidgets(
        'HistoryPage & HevyImportPage allow deleting Hevy imports with confirmation and single-session delete',
        (tester) async {
      final userRoutine = Routine(
        id: 'r_torso_2',
        name: 'Torso 2',
        notes: '',
        isTemplate: false,
        exercises: const [],
        updatedAt: DateTime(2026, 11, 20, 10),
      );
      final manualSession = WorkoutSession(
        id: 'manual_torso_2',
        routineId: 'r_torso_2',
        routineName: 'Torso 2',
        startedAt: DateTime(2026, 12, 1, 18),
        completedAt: DateTime(2026, 12, 1, 18, 45),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'ms1',
            exerciseId: 'ex_bench',
            exerciseName: 'Press de banca con barra',
            setNumber: 1,
            isWarmup: false,
            weightKg: 80,
            reps: 8,
            restSeconds: 90,
            completed: true,
            completedAt: DateTime(2026, 12, 1, 18, 15),
          ),
        ],
      );
      final hevySession = WorkoutSession(
        id: 'hevy_old_1',
        routineId: 'hevy_import',
        routineName: 'Hevy Push Old',
        startedAt: DateTime(2026, 11, 25, 18),
        completedAt: DateTime(2026, 11, 25, 18, 45),
        notes: '',
        sets: [
          WorkoutSetEntry(
            id: 'hs1',
            exerciseId: 'ex_bench',
            exerciseName: 'Barbell Bench Press',
            setNumber: 1,
            isWarmup: false,
            weightKg: 75,
            reps: 8,
            restSeconds: 90,
            completed: true,
            completedAt: DateTime(2026, 11, 25, 18, 20),
          ),
        ],
      );

      final repo = _InMemoryRepo(
        AppState.seeded(exercises: const [benchExercise]).copyWith(
          routines: [userRoutine],
          completedSessions: [manualSession, hevySession],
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
            home: const HistoryPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The bottom "Borrar importaciones de Hevy" button below "Tus sesiones"
      // was removed; deleting Hevy imports stays available from the top menu.
      expect(
        find.byKey(const ValueKey('history_delete_hevy_btn')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('history_more_menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Borrar importaciones de Hevy'));
      await tester.pumpAndSettle();
      expect(find.text('¿Borrar sesiones importadas de Hevy?'), findsOneWidget);

      await tester.tap(find.text('Borrar importaciones'));
      await tester.pumpAndSettle();

      expect(controller.state.completedSessions.length, equals(1));
      expect(
        controller.state.completedSessions.single.id,
        equals('manual_torso_2'),
      );
      expect(
        controller.state.routines.any((r) => r.name == 'Torso 2'),
        isTrue,
      );
      expect(
        find.text('Se eliminaron 1 sesión importada de Hevy.'),
        findsOneWidget,
      );

      // Single-session delete on remaining manual workout
      final singleDeleteFinder = find.byKey(
        const ValueKey('delete_history_session_manual_torso_2'),
      );
      final verticalScrollable = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      await tester.scrollUntilVisible(
        singleDeleteFinder,
        250,
        scrollable: verticalScrollable.first,
      );
      await tester.ensureVisible(singleDeleteFinder);
      await tester.pumpAndSettle();
      await tester.tap(singleDeleteFinder);
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar sesión del historial?'), findsOneWidget);
      await tester.tap(find.text('Eliminar sesión'));
      await tester.pumpAndSettle();
      expect(controller.state.completedSessions, isEmpty);
    });

    test(
      'parseHevyWorkoutsCsv handles decimal reps, unit-suffixed weights and accented headers',
      () {
        const csv =
            'title,start_time,end_time,exercise_title,set_index,set_type,Peso (kg),Repetición\n'
            'Torso A,2026-11-15 18:00,2026-11-15 18:50,Barbell Bench Press,1,normal,"80,5 kg",10.0\n'
            'Torso A,2026-11-15 18:00,2026-11-15 18:50,Barbell Bench Press,2,normal,80,8\n';

        var seq = 0;
        final preview = parseHevyWorkoutsCsv(
          rawCsv: csv,
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'id_${++seq}',
        );

        expect(preview.newSessions.length, equals(1));
        final session = preview.newSessions.single;
        expect(session.sets.length, equals(2));
        expect(session.sets[0].weightKg, equals(80.5));
        expect(session.sets[0].reps, equals(10));
        expect(session.totalVolume, equals(80.5 * 10 + 80 * 8));
      },
    );

    test(
      'parseHevyWorkoutsCsv parses semicolon Spanish CSV, decimal commas, US Dec/AM-PM dates and lbs with non-zero sets & volume',
      () {
        const esSemicolonCsv = '''
Título;Fecha de inicio;Fecha de fin;Ejercicio;Serie;Tipo de serie;Peso (kg);Repeticiones
Torso Fuerza;1 dic. 2026, 18:00;1 dic. 2026, 19:00;Bench Press (Barbell);0;normal;82,5;8
Torso Fuerza;1 dic. 2026, 18:00;1 dic. 2026, 19:00;Bench Press (Barbell);1;normal;85,0;6
''';
        var seq = 0;
        final esPreview = parseHevyWorkoutsCsv(
          rawCsv: esSemicolonCsv,
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'es_${++seq}',
        );
        expect(esPreview.newSessions.length, equals(1));
        final esSession = esPreview.newSessions.single;
        expect(esSession.startedAt.year, equals(2026));
        expect(esSession.startedAt.month, equals(12));
        expect(esSession.startedAt.day, equals(1));
        expect(esSession.totalSets, equals(2));
        expect(esSession.sets.every((s) => s.weightKg > 0 && s.reps > 0), isTrue);
        expect(esSession.totalVolume, greaterThan(0));
        expect(esSession.totalVolume, closeTo(82.5 * 8 + 85.0 * 6, 0.1));

        const enLbsCsv = '''
title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,weight_lbs,reps
Push Day,"Dec 1, 2026, 6:00 PM","Dec 1, 2026, 7:00 PM",Incline Dumbbell Press,0,normal,0,100,10
Push Day,"Dec 1, 2026, 6:00 PM","Dec 1, 2026, 7:00 PM",Incline Dumbbell Press,1,normal,,100,8
''';
        final enPreview = parseHevyWorkoutsCsv(
          rawCsv: enLbsCsv,
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'en_${++seq}',
        );
        expect(enPreview.newSessions.length, equals(1));
        final enSession = enPreview.newSessions.single;
        expect(enSession.startedAt.hour, equals(18));
        expect(enSession.totalSets, equals(2));
        expect(enSession.sets[0].weightKg, closeTo(45.4, 0.2));
        expect(enSession.totalVolume, greaterThan(800));
      },
    );

    test(
      'Hevy CSV volume preserves decimal load, includes completed warmups and skips unchecked sets',
      () {
        const csv = '''
title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps,completed
Push,2026-12-01 18:00,2026-12-01 19:00,Barbell Bench Press,1,normal,80.25,4,true
Push,2026-12-01 18:00,2026-12-01 19:00,Barbell Bench Press,2,warmup,30.25,10,true
Push,2026-12-01 18:00,2026-12-01 19:00,Barbell Bench Press,3,normal,100.55,4,false
''';
        final preview = parseHevyWorkoutsCsv(
          rawCsv: csv,
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'volume_csv',
        );

        final session = preview.newSessions.single;
        expect(session.sets.first.weightKg, equals(80.25));
        expect(session.sets.last.completed, isFalse);
        expect(session.totalVolume, equals(80.25 * 4 + 30.25 * 10));
      },
    );

    test(
      'parseJsonImportPreview handles nested Hevy exercises/sets (kg, lbs, warmup) and decodeCsvBytes handles UTF-16LE BOM',
      () {
        final hevyJson = jsonEncode({
          'workouts': [
            {
              'title': 'Upper Body Hevy JSON',
              'start_time': '2026-11-20T18:00:00Z',
              'end_time': '2026-11-20T19:00:00Z',
              'exercises': [
                {
                  'title': 'Barbell Bench Press',
                  'sets': [
                    {'type': 'warmup', 'weight_kg': 40, 'reps': 10},
                    {'type': 'normal', 'weight_kg': 82.53, 'reps': 8},
                    {'type': 'normal', 'weight_lbs': 200, 'reps': 6},
                  ],
                },
              ],
            },
          ],
        });

        var seq = 0;
        final preview = parseJsonImportPreview(
          rawJson: hevyJson,
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'json_nested_${++seq}',
        );

        expect(preview.kind, equals(JsonImportKind.workoutSessions));
        expect(preview.sessionsCount, equals(1));
        final session = preview.newSessions.single;
        expect(session.id, startsWith('hevy_'));
        expect(session.sets.length, equals(3));
        expect(session.sets[0].isWarmup, isTrue);
        expect(session.sets[0].weightKg, equals(40.0));
        expect(session.sets[0].reps, equals(10));
        expect(session.sets[1].isWarmup, isFalse);
        expect(session.sets[1].weightKg, equals(82.53));
        expect(session.sets[2].weightKg, closeTo(90.7, 0.2));
        expect(session.totalVolume, greaterThan(1500));

        const utf16CsvText =
            'title,start_time,hora_de_finalizacion,exercise_title,set_index,set_type,weight_kg,reps\n'
            'Torso UTF16,2026-11-21 18:00,2026-11-21 18:55,Barbell Bench Press,0,normal,75,8\n';
        final utf16LeBytes = <int>[0xFF, 0xFE];
        for (final unit in utf16CsvText.codeUnits) {
          utf16LeBytes
            ..add(unit & 0xFF)
            ..add((unit >> 8) & 0xFF);
        }
        final decoded = decodeCsvBytes(utf16LeBytes);
        final utf16Preview = parseHevyWorkoutsCsv(
          rawCsv: decoded,
          exercises: const [benchExercise],
          existingSessions: const [],
          generateId: () => 'utf16_${++seq}',
        );
        expect(utf16Preview.newSessions.length, equals(1));
        expect(utf16Preview.totalSetsToImport, equals(1));
        expect(utf16Preview.newSessions.single.totalVolume, equals(600.0));
      },
    );

    testWidgets(
      'HevyImportPage persists imported nested JSON sets and non-zero volume through controller reload',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final repo = SharedPrefsAppRepository();
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await tester.runAsync(() async {
          await repo.save(
            AppState.seeded(exercises: const [benchExercise]).copyWith(
              completedSessions: const [],
            ),
          );
          await controller.load();
        });

        final nestedHevyJson = jsonEncode({
          'workouts': [
            {
              'title': 'Push Persist',
              'start_time': '2026-11-22T17:30:00Z',
              'end_time': '2026-11-22T18:30:00Z',
              'exercises': [
                {
                  'exercise_title': 'Barbell Bench Press',
                  'sets': [
                    {'type': 'normal', 'weight_kg': 80, 'reps': 10},
                    {'type': 'normal', 'weight_kg': 85, 'reps': 8},
                  ],
                },
              ],
            },
          ],
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trazofitControllerProvider.overrideWith((ref) => controller),
              importFilePickerProvider.overrideWithValue(
                ({List<String> allowedExtensions = const ['csv', 'json']}) async =>
                    PickedImportFile(
                  filename: 'hevy_workouts.json',
                  content: nestedHevyJson,
                  extension: 'json',
                ),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: const HevyImportPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cargar archivo (.csv / .json)'));
        await tester.pumpAndSettle();

        expect(
          find.text('1 entrenos · 2 series listas (0 duplicados omitidos)'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Confirmar importación'));
        await tester.tap(find.text('Confirmar importación'));
        await tester.pumpAndSettle();

        expect(controller.state.completedSessions.length, equals(1));
        expect(
          controller.state.completedSessions.single.totalVolume,
          equals(80.0 * 10 + 85.0 * 8),
        );

        // Verify persistence after reloading from repository.
        final reloaded = await tester.runAsync(() => repo.load());
        expect(reloaded, isNotNull);
        expect(reloaded!.completedSessions.length, equals(1));
        expect(reloaded.completedSessions.single.sets.length, equals(2));
        expect(reloaded.completedSessions.single.totalVolume, equals(1480.0));
      },
    );

    test(
      'parseJsonImportPreview groups flat row-per-set Hevy JSON (weights, reps, duration_seconds) with non-zero sets & volume',
      () {
        final flatRowsJson = jsonEncode([
          {
            'title': 'Pierna + Cardio',
            'start_time': '1 dic 2026, 14:06',
            'end_time': '1 dic 2026, 14:55',
            'exercise_title': 'Sentadilla (Barra)',
            'set_index': 0,
            'set_type': 'normal',
            'weight_kg': '20.53',
            'reps': '6',
          },
          {
            'title': 'Pierna + Cardio',
            'start_time': '1 dic 2026, 14:06',
            'end_time': '1 dic 2026, 14:55',
            'exercise_title': 'Sentadilla (Barra)',
            'set_index': 1,
            'set_type': 'normal',
            'weight_kg': '40.25',
            'reps': '8',
            'completed': false,
          },
          {
            'title': 'Pierna + Cardio',
            'start_time': '1 dic 2026, 14:06',
            'end_time': '1 dic 2026, 14:55',
            'exercise_title': 'Bicicleta de Aire',
            'set_index': 0,
            'set_type': 'normal',
            'duration_seconds': '270',
            'distance_km': '1.2',
          },
        ]);

        const squatCatalog = Exercise(
          id: 'ex_squat',
          name: 'Barbell Squat',
          nameTranslations: {'es': 'Sentadilla con barra'},
          muscleGroup: MuscleGroup.legs,
          type: ExerciseType.strength,
          description: '',
          equipment: 'Barra',
          instructions: [],
          commonMistakes: [],
          mediaLabel: '',
          imageAsset: '',
          primaryMuscles: ['quads', 'glutes'],
        );

        var seq = 0;
        final preview = parseJsonImportPreview(
          rawJson: flatRowsJson,
          exercises: const [benchExercise, squatCatalog],
          existingSessions: const [],
          generateId: () => 'flat_${++seq}',
        );

        expect(preview.kind, equals(JsonImportKind.workoutSessions));
        expect(preview.sessionsCount, equals(1));
        expect(preview.totalSetsToImport, equals(3));

        final session = preview.newSessions.single;
        expect(session.routineName, equals('Pierna + Cardio'));
        expect(session.startedAt.year, equals(2026));
        expect(session.startedAt.month, equals(12));
        expect(session.startedAt.day, equals(1));
        expect(session.startedAt.hour, equals(14));
        expect(session.startedAt.minute, equals(6));
        expect(session.sets.length, equals(3));
        expect(session.sets[0].exerciseId, equals('ex_squat'));
        expect(session.sets[0].reps, equals(6));
        expect(session.sets[0].weightKg, equals(20.53));
        expect(session.sets[1].weightKg, equals(40.25));
        expect(session.sets[1].completed, isFalse);
        expect(session.sets[1].reps, equals(8));
        expect(session.sets[2].exerciseName, equals('Bicicleta de Aire'));
        expect(session.sets[2].durationSeconds, equals(270));
        expect(session.sets[2].distanceKm, equals(1.2));
        expect(session.totalVolume, equals(20.53 * 6));

        final metrics = computeWorkoutSummaryMetrics(session);
        expect(metrics.totalVolumeKg, equals(20.53 * 6));
        expect(metrics.completedSetsCount, equals(2));
        expect(metrics.exercisesCount, equals(2));
        expect(formatExerciseBestSet(metrics.exercises[1]), equals('4 min'));
      },
    );

    testWidgets(
      'TrazofitApp opens HevyImportPage directly from flat JSON file without staying on Inicio (ES & EN)',
      (tester) async {
        tester.view.physicalSize = const Size(960, 2000);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final flatJsonPayload = jsonEncode([
          {
            'title': 'Pierna Hevy',
            'start_time': '1 dic 2026, 14:06',
            'end_time': '1 dic 2026, 14:55',
            'exercise_title': 'Sentadilla (Barra)',
            'set_index': 0,
            'set_type': 'normal',
            'weight_kg': '20',
            'reps': '6',
          },
          {
            'title': 'Pierna Hevy',
            'start_time': '1 dic 2026, 14:06',
            'end_time': '1 dic 2026, 14:55',
            'exercise_title': 'Bicicleta de Aire',
            'set_index': 0,
            'set_type': 'normal',
            'duration_seconds': '270',
          },
        ]);

        final baseState = AppState.seeded(exercises: const [benchExercise])
            .copyWith(completedSessions: const []);
        final repo = _InMemoryRepo(baseState);
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        final incomingController = IncomingCsvController(autoInit: false)
          ..receiveCsv(flatJsonPayload, filename: 'hevy_export.json');

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(
                const AppConfig.fromEnvironment(),
              ),
              trazofitControllerProvider.overrideWith((ref) => controller),
              incomingCsvProvider.overrideWith((ref) => incomingController),
              dismissedMonthlyReportsProvider.overrideWith(
                (ref) => DismissedMonthlyReportsNotifier(loadFromPrefs: false),
              ),
            ],
            child: const TrazofitApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HevyImportPage), findsOneWidget);
        expect(find.text('Archivo recibido: hevy_export.json'), findsOneWidget);
        expect(
          find.text('1 entrenos · 2 series listas (0 duplicados omitidos)'),
          findsOneWidget,
        );
        expect(incomingController.state, isNull);

        await tester.tap(find.text('Confirmar importación'));
        await tester.pumpAndSettle();

        expect(find.byType(HevyImportPage), findsNothing);
        expect(controller.state.completedSessions.length, equals(1));
        expect(controller.state.completedSessions.single.totalVolume, 120.0);
        expect(
          controller.state.exercises.any(
            (e) =>
                e.name == 'Bicicleta de Aire' && e.type == ExerciseType.cardio,
          ),
          isTrue,
        );

        // Switch app language to EN and deliver another warm JSON file while on Home.
        await controller.setAppLanguage(ExerciseCatalogLanguage.english);
        await tester.pumpAndSettle();

        final enJsonPayload = jsonEncode([
          {
            'title': 'Upper EN',
            'start_time': '2 Dec 2026 10:00',
            'end_time': '2 Dec 2026 10:45',
            'exercise_title': 'Barbell Bench Press',
            'set_index': 0,
            'set_type': 'normal',
            'weight_lbs': '135',
            'reps': '8',
          },
        ]);
        incomingController.receiveCsv(enJsonPayload, filename: 'upper.json');
        await tester.pumpAndSettle();

        expect(find.byType(HevyImportPage), findsOneWidget);
        expect(find.text('File received: upper.json'), findsOneWidget);
        expect(
          find.text('1 workouts · 1 sets ready (0 duplicates skipped)'),
          findsOneWidget,
        );
      },
    );

    test(
      'parseHevyWorkoutsCsvAsync & importHevyWorkoutSessions process 800-row CSV off main isolate and cap bloated routine creation',
      () async {
        // Build an 800-set CSV spanning 14 distinct historical routine names
        // plus generic "Workout" titles to verify isolate parsing & routine cap.
        final csvBuffer = StringBuffer(
          'title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps\n',
        );
        for (var i = 0; i < 800; i++) {
          final sessionIdx = i ~/ 5;
          final day = 1 + (sessionIdx % 28);
          final month = 1 + (sessionIdx ~/ 28) % 11;
          final routineIdx = sessionIdx % 14;
          final title = routineIdx == 13 ? 'Workout' : 'Rutina $routineIdx';
          final startStr =
              '2026-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')} 18:00';
          final endStr =
              '2026-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')} 18:45';
          csvBuffer.writeln(
            '$title,$startStr,$endStr,Barbell Bench Press,${i % 5},normal,80,8',
          );
        }
        final largeCsv = csvBuffer.toString();
        expect(largeCsv.length, greaterThan(12000));

        final preview = await parseHevyWorkoutsCsvAsync(
          rawCsv: largeCsv,
          exercises: const [benchExercise],
          existingSessions: const [],
        );
        expect(preview.totalSetsToImport, equals(800));
        expect(preview.newSessions.length, greaterThan(100));
        expect(
          preview.newSessions.every((s) => s.totalVolume > 0),
          isTrue,
        );

        final repo = _InMemoryRepo(
          AppState.seeded(exercises: const [benchExercise]).copyWith(
            routines: const [],
            completedSessions: const [],
          ),
        );
        final controller = TrazofitController(
          repository: repo,
          notifications: _FakeNotificationService(),
          supabaseClient: null,
          authRedirectUrl: 'trazofit://auth',
        );
        await controller.load();

        await controller.importHevyWorkoutSessions(preview.newSessions);
        final importedSetsTotal = controller.state.completedSessions.fold<int>(
          0,
          (sum, s) => sum + s.sets.length,
        );
        expect(importedSetsTotal, equals(800));
        // Caps bloated multi-month historical routine creation cleanly.
        expect(controller.state.routines.length, lessThanOrEqualTo(6));
        expect(
          controller.state.routines.any((r) => r.name == 'Workout'),
          isFalse,
        );
      },
    );

    testWidgets(
      'HevyImportPage keeps multi-line large CSV out of TextField and imports cleanly without freeze',
      (tester) async {
        tester.view.physicalSize = const Size(960, 2000);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final csvBuffer = StringBuffer(
          'title,start_time,end_time,exercise_title,set_index,set_type,weight_kg,reps\n',
        );
        for (var i = 0; i < 120; i++) {
          final sessionIdx = i ~/ 4;
          final day = 1 + (sessionIdx % 28);
          final dStr = '2026-11-${day.toString().padLeft(2, '0')}';
          csvBuffer.writeln(
            'Torso Lote,$dStr 18:00,$dStr 18:45,Barbell Bench Press,${i % 4},normal,80,8',
          );
        }
        final multiLineCsv = csvBuffer.toString();

        final repo = _InMemoryRepo(
          AppState.seeded(exercises: const [benchExercise]).copyWith(
            routines: const [],
            completedSessions: const [],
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
              importFilePickerProvider.overrideWithValue(
                ({List<String> allowedExtensions = const ['csv', 'json']}) async =>
                    PickedImportFile(
                  filename: 'workout_data.csv',
                  content: multiLineCsv,
                  extension: 'csv',
                ),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('es'),
              localizationsDelegates: const [
                AppTranslations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('es'), Locale('en')],
              home: const HevyImportPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cargar archivo (.csv / .json)'));
        await tester.pumpAndSettle();

        expect(find.text('Archivo recibido: workout_data.csv'), findsOneWidget);
        expect(
          find.textContaining('120 series listas (0 duplicados omitidos)'),
          findsOneWidget,
        );
        expect(find.textContaining('preparadas en memoria'), findsOneWidget);
        // TextField stays empty rather than choking layout on huge raw CSV lines.
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.controller?.text, isEmpty);

        await tester.ensureVisible(find.text('Confirmar importación'));
        await tester.tap(find.text('Confirmar importación'));
        await tester.pumpAndSettle();

        final importedSetsTotal = controller.state.completedSessions.fold<int>(
          0,
          (sum, s) => sum + s.sets.length,
        );
        expect(importedSetsTotal, equals(120));
      },
    );
  });
}
