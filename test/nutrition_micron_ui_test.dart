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
  FakeNutritionController(super.initialState);

  @override
  FoodMacroTotals foodTotalsForDay(DateTime date) {
    return const FoodMacroTotals(
      calories: 1450,
      proteinG: 110,
      carbsG: 160,
      fatG: 45,
    );
  }

  @override
  List<FoodLogEntry> foodLogsForDay(DateTime date) {
    return [];
  }

  @override
  int waterForDay(DateTime date) {
    return 1250;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('NutritionPage renders compact Foodvisor/FoodNoms header',
      (tester) async {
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
          supportedLocales: [
            Locale('es'),
            Locale('en'),
          ],
          home: NutritionPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify protagonist calories & remaining label (2200 - 1450 = 750 kcal restantes)
    expect(find.text('Calorías'), findsWidgets);
    expect(find.text('750 kcal restantes'), findsOneWidget);
    expect(find.text('Déficit'), findsNothing);

    // Verify 4 compact macro/water rings in a row
    expect(find.text('Proteína'), findsOneWidget);
    expect(find.text('Carbos'), findsOneWidget);
    expect(find.text('Grasas'), findsOneWidget);
    expect(find.text('Agua'), findsOneWidget);
    expect(find.text('110g'), findsOneWidget);
    expect(find.text('160g'), findsOneWidget);
    expect(find.text('45g'), findsOneWidget);
    expect(find.text('1,25 L'), findsOneWidget);

    // Verify compact water quick buttons in liters (ES decimal comma)
    expect(find.text('+0,25 L'), findsOneWidget);
    expect(find.text('+0,5 L'), findsOneWidget);
    expect(find.text('1,25 L / 2,5 L'), findsOneWidget);
  });

  testWidgets('FoodLogEditorPage renders header stepper, grams badge and 3 Bento cards',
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
      servingLabel: '1 filete (150g)',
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
          supportedLocales: [
            Locale('es'),
            Locale('en'),
          ],
          home: FoodLogEditorPage(
            product: product,
            initialMealType: MealType.lunch,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify header product name
    expect(find.text('Pechuga de Pollo'), findsOneWidget);

    // Verify stepper and grams badge
    expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    expect(find.text('150'), findsOneWidget);

    // Verify Macronutrients section
    expect(find.text('Macronutrientes'), findsOneWidget);
    expect(find.text('Proteína'), findsOneWidget);
    expect(find.text('Carbohidratos'), findsOneWidget);
    expect(find.text('Grasas'), findsOneWidget);

    // Verify bottom action button
    expect(find.text('Añadir a Comida'), findsOneWidget);
  });
}
