import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/app/theme/app_theme.dart';
import 'package:trazofit/core/localization/app_translations.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/home/presentation/controllers/app_controller.dart';
import 'package:trazofit/features/nutrition/presentation/widgets/food_quality_card.dart';

class _FakeScoringController extends StateNotifier<AppState>
    implements TrazofitController {
  _FakeScoringController(super.initialState);

  @override
  Future<void> setFoodScoringMode(FoodScoringMode mode) async {
    state = state.copyWith(foodScoringMode: mode);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

FoodProduct _buildProduct({
  required String name,
  required double calories,
  required double protein,
  required double carbs,
  required double fat,
  double sugars = 1,
  double fiber = 0,
  double salt = 0.5,
  double satFat = 0.5,
  int? novaGroup,
  String? nutriscoreGrade,
  int additivesCount = 0,
}) {
  return FoodProduct(
    id: 'test-id',
    barcode: 'test-id',
    name: name,
    brand: 'Test',
    imageUrl: '',
    caloriesPer100g: calories,
    proteinPer100g: protein,
    carbsPer100g: carbs,
    fatPer100g: fat,
    servingQuantityG: 100,
    servingLabel: '100 g',
    sugarsPer100g: sugars,
    fiberPer100g: fiber,
    saltPer100g: salt,
    saturatedFatPer100g: satFat,
    novaGroup: novaGroup,
    nutriscoreGrade: nutriscoreGrade,
    additivesCount: additivesCount,
  );
}

Widget _wrapCard({
  required FoodProduct product,
  required Locale locale,
  required ThemeData theme,
  FoodScoringMode mode = FoodScoringMode.normal,
}) {
  final state = AppState.seeded().copyWith(foodScoringMode: mode);
  return ProviderScope(
    overrides: [
      trazofitControllerProvider.overrideWith(
        (_) => _FakeScoringController(state),
      ),
    ],
    child: MaterialApp(
      locale: locale,
      theme: theme,
      localizationsDelegates: const [
        AppTranslations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es'), Locale('en')],
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: FoodQualityCard(product: product),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'FoodQualityCard renders reasons in Spanish and updates when switching Normal -> Fitness',
    (tester) async {
      final turkey = _buildProduct(
        name: 'Pechuga de pavo 95%',
        calories: 95,
        protein: 21,
        carbs: 1.5,
        fat: 0.8,
        sugars: 0.8,
        salt: 1.4,
        satFat: 0.3,
        novaGroup: 4,
        nutriscoreGrade: 'b',
        additivesCount: 2,
      );

      await tester.pumpWidget(
        _wrapCard(
          product: turkey,
          locale: const Locale('es'),
          theme: AppTheme.light(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Por qué esta nota'), findsOneWidget);
      expect(find.textContaining('Alta proteína magra'), findsOneWidget);
      expect(find.text('Fitness'), findsOneWidget);

      await tester.tap(find.text('Fitness'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Extra Fitness'), findsWidgets);
    },
  );

  testWidgets(
    'FoodQualityCard renders partial-data badge and English reasons cleanly in dark theme',
    (tester) async {
      final partialChicken = _buildProduct(
        name: 'Grilled Chicken Breast',
        calories: 120,
        protein: 24,
        carbs: 0,
        fat: 2.2,
        sugars: 0,
        salt: 0.3,
        satFat: 0.6,
        novaGroup: null,
        nutriscoreGrade: null,
      );

      await tester.pumpWidget(
        _wrapCard(
          product: partialChicken,
          locale: const Locale('en'),
          theme: AppTheme.dark(),
          mode: FoodScoringMode.fitness,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Why this score'), findsOneWidget);
      expect(find.text('Partial data'), findsWidgets);
      expect(
        find.byKey(const ValueKey('food_quality_components_breakdown')),
        findsOneWidget,
      );
      expect(find.textContaining('Nutrition (60%)'), findsOneWidget);
      expect(find.textContaining('Processing (25%)'), findsOneWidget);
      expect(find.textContaining('Additives (15%)'), findsOneWidget);
      expect(
        find.textContaining('Partial data: NOVA group not reported'),
        findsOneWidget,
      );
      expect(
        find.text('Fitness boost: high protein density'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'FoodQualityCard evaluates 92% cooked turkey breast (NOVA 4, NS C, 1.9g salt) fairly and shows clear Spanish reasons',
    (tester) async {
      final turkey92 = _buildProduct(
        name: 'Pechuga de pavo cocida 92%',
        calories: 89,
        protein: 19.5,
        carbs: 1.0,
        fat: 1.3,
        sugars: 0.8,
        salt: 1.9,
        satFat: 0.5,
        novaGroup: 4,
        nutriscoreGrade: 'c',
        additivesCount: 5,
      );

      await tester.pumpWidget(
        _wrapCard(
          product: turkey92,
          locale: const Locale('es'),
          theme: AppTheme.light(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Por qué esta nota'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('food_quality_components_breakdown')),
        findsOneWidget,
      );
      expect(find.text('Nutrición (60%)'), findsOneWidget);
      expect(find.text('Procesado (25%)'), findsOneWidget);
      expect(find.text('Aditivos (15%)'), findsOneWidget);
      expect(find.textContaining('Alta proteína magra'), findsOneWidget);
      expect(find.textContaining('impacto moderado'), findsOneWidget);

      await tester.tap(find.text('Fitness'));
      await tester.pumpAndSettle();

      expect(find.text('Calidad media'), findsOneWidget);
      expect(find.textContaining('Extra Fitness'), findsWidgets);
    },
  );
}
