import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/router/app_router.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/data/app_repository.dart';
import 'package:trazofit/core/import/hevy_csv_importer.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/notifications/notification_service.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/presentation/pages/nutrition_page.dart';
import 'package:trazofit/features/nutrition/presentation/widgets/add_meal_sheet.dart';
import 'package:trazofit/features/onboarding/presentation/pages/hevy_import_page.dart';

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

      await tester.tap(find.text('Cargar archivo CSV'));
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
  });
}
