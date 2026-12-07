import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/presentation/pages/food_tracking_pages.dart';
import 'package:trazofit/features/nutrition/presentation/pages/nutrition_page.dart';

class FakeNutritionController extends StateNotifier<AppState>
    implements TrazofitController {
  FakeNutritionController(
    super.initialState, {
    this.totals = const FoodMacroTotals(
      calories: 1450,
      proteinG: 110,
      carbsG: 160,
      fatG: 45,
    ),
    this.waterMl = 1250,
  });

  final FoodMacroTotals totals;
  final int waterMl;

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) => totals;

  @override
  List<FoodLogEntry> foodLogsForDay(DateTime date) {
    return [];
  }

  @override
  int waterForDay(DateTime date) => waterMl;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('NutritionPage renders readable calorie, macro and water cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState.seeded().copyWith(
      nutritionGoal: const NutritionGoal(
        calories: 2200,
        proteinG: 160,
        carbsG: 220,
        fatG: 70,
        waterMl: 2500,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith((ref) {
            return FakeNutritionController(state);
          }),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('es'), Locale('en')],
          home: NutritionPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify protagonist calories and remaining amount (2200 - 1450 = 750).
    expect(find.text('Calorías'), findsWidgets);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('nutrition_calorie_delta')))
          .data,
      '750',
    );
    expect(find.text('kcal restantes'), findsOneWidget);
    expect(tester.widget<AppBar>(find.byType(AppBar)).actions ?? [], isEmpty);
    expect(find.text('Déficit'), findsNothing);

    // Macros use compact circular rings; water lives in a separate card.
    expect(find.byKey(const ValueKey('nutrition_calorie_ring')), findsOneWidget);
    expect(find.text('Proteína'), findsOneWidget);
    expect(find.text('Carbos'), findsOneWidget);
    expect(find.text('Grasas'), findsOneWidget);
    expect(find.text('Agua'), findsOneWidget);
    expect(find.text('110 g'), findsOneWidget);
    expect(find.text('160 g'), findsOneWidget);
    expect(find.text('45 g'), findsOneWidget);

    expect(find.byKey(const ValueKey('water_intake_card')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('nutrition_macro_card')),
        matching: find.byKey(const ValueKey('water_intake_card')),
      ),
      findsNothing,
    );

    // Verify water quick buttons in liters (ES decimal comma).
    expect(find.text('+0,25 L'), findsOneWidget);
    expect(find.text('+0,5 L'), findsOneWidget);
    expect(find.text('1,25 L / 2,5 L'), findsOneWidget);
  });

  testWidgets('zero calorie and macro values remain explicit inside circular rings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = AppState.seeded().copyWith(
      nutritionGoal: const NutritionGoal(
        calories: 2200,
        proteinG: 160,
        carbsG: 220,
        fatG: 70,
        waterMl: 2500,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith((ref) {
            return FakeNutritionController(
              state,
              totals: const FoodMacroTotals(
                calories: 0,
                proteinG: 0,
                carbsG: 0,
                fatG: 0,
              ),
              waterMl: 0,
            );
          }),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('es'), Locale('en')],
          home: NutritionPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final calories = tester.widget<RichText>(
      find.byKey(const ValueKey('nutrition_calories_total')),
    );
    expect(calories.text.toPlainText(), '0 / 2.200 kcal');
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('nutrition_calorie_delta')))
          .data,
      '2.200',
    );
    expect(find.text('kcal restantes'), findsOneWidget);
    expect(find.text('0 g'), findsNWidgets(3));
    expect(find.byKey(const ValueKey('water_intake_card')), findsOneWidget);
    expect(find.text('0,0 L / 2,5 L'), findsOneWidget);

    final calorieRing = find.byKey(const ValueKey('nutrition_calorie_ring'));
    expect(calorieRing, findsOneWidget);
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.descendant(
              of: calorieRing,
              matching: find.byType(CircularProgressIndicator),
            ),
          )
          .value,
      0,
    );

    for (final macro in ['protein', 'carbs', 'fat']) {
      final ring = find.byKey(ValueKey('macro_progress_$macro'));
      expect(ring, findsOneWidget);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.descendant(
                of: ring,
                matching: find.byType(CircularProgressIndicator),
              ),
            )
            .value,
        0,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'nutrition action chips open the shared add food sheet on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) {
              return FakeNutritionController(AppState.seeded());
            }),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('es'), Locale('en')],
            home: NutritionPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('nutrition_action_scan')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nutrition_action_scan')));
      await tester.pumpAndSettle();
      expect(find.text('Añadir a:'), findsOneWidget);
      expect(find.byTooltip('Escanear código de barras'), findsOneWidget);
      expect(find.byType(TabBar), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('nutrition_action_my_meals')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nutrition_action_my_meals')));
      await tester.pumpAndSettle();
      expect(find.text('Añadir a:'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TabBar),
          matching: find.text('Mis Comidas'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'FoodLogEditorPage renders header stepper, grams badge and 3 Bento cards',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const product = FoodProduct(
        id: 'test_food_1',
        barcode: '1234567890123',
        name: 'Pechuga de Pollo',
        brand: 'Granja',
        imageUrl: '',
        caloriesPer100g: 165,
        proteinPer100g: 31,
        carbsPer100g: 0,
        fatPer100g: 3.6,
        servingQuantityG: 150,
        servingLabel: '1 portion (150 g)',
      );

      final state = AppState.seeded();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            trazofitControllerProvider.overrideWith((ref) {
              return FakeNutritionController(state);
            }),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: [
              AppTranslations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: [Locale('es'), Locale('en')],
            home: FoodLogEditorPage(
              product: product,
              initialMealType: MealType.lunch,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify header product name and localized serving chip (no English "portion" in ES)
      expect(find.text('Pechuga de Pollo'), findsOneWidget);
      expect(find.text('1 porción (150 g)'), findsOneWidget);
      expect(find.textContaining('portion'), findsNothing);

      // Verify stepper and grams badge
      expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);
      expect(find.text('150'), findsOneWidget);

      // Verify Macronutrients section
      expect(find.text('Macronutrientes'), findsOneWidget);
      expect(find.text('Proteína'), findsOneWidget);
      expect(find.text('Carbohidratos'), findsOneWidget);
      expect(find.text('Grasas'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(find.text('31,0'), findsOneWidget);
      expect(find.text('3,6'), findsOneWidget);

      // The expanded editor remains scrollable; saving is covered by controller tests.
    },
  );

  testWidgets('Nutrition quick actions wrap without horizontal clipping on 360dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final state = AppState.seeded();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          trazofitControllerProvider.overrideWith((ref) {
            return FakeNutritionController(state);
          }),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppTranslations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('es'), Locale('en')],
          home: NutritionPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ratePill = find.byKey(const ValueKey('nutrition_action_rate'));
    await tester.scrollUntilVisible(
      ratePill,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final rateBox = tester.getRect(ratePill);
    expect(rateBox.left, greaterThanOrEqualTo(0));
    expect(rateBox.right, lessThanOrEqualTo(360));
    expect(find.text('Valorar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
