import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/core/nutrition/barcode_cache_service.dart';
import 'package:trazofit/features/nutrition/data/food_quality_scoring_service.dart';
import 'package:trazofit/features/nutrition/data/open_food_facts_service.dart';

FoodProduct _syntheticProduct({
  String name = 'Producto sintético',
  int? novaGroup,
  String? nutriscoreGrade,
  int additivesCount = 0,
  List<String> additiveTags = const [],
  List<String> categoryTags = const [],
  double caloriesPer100g = 180,
  double proteinPer100g = 8,
  double carbsPer100g = 22,
  double fatPer100g = 6,
  double fiberPer100g = 2,
  double? sugarsPer100g,
  double? saltPer100g,
  double? saturatedFatPer100g,
}) {
  return FoodProduct(
    id: 'calibration-test',
    barcode: '0000000000001',
    name: name,
    brand: 'Calibración',
    imageUrl: '',
    caloriesPer100g: caloriesPer100g,
    proteinPer100g: proteinPer100g,
    carbsPer100g: carbsPer100g,
    fatPer100g: fatPer100g,
    servingQuantityG: 100,
    servingLabel: '100 g',
    sugarsPer100g: sugarsPer100g,
    fiberPer100g: fiberPer100g,
    saltPer100g: saltPer100g,
    saturatedFatPer100g: saturatedFatPer100g,
    novaGroup: novaGroup,
    nutriscoreGrade: nutriscoreGrade,
    additivesCount: additivesCount,
    additiveTags: additiveTags,
    categoryTags: categoryTags,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const scoring = FoodQualityScoringService();

  group('FoodQualityScoringService table-driven calibration', () {
    final cases = <({
      String label,
      FoodProduct product,
      double minScore,
      double maxScore,
    })>[
      (
        label: 'Nutri-Score A + NOVA 3 + aditivo inocuo (E330) -> [8.0, 9.5]',
        product: _syntheticProduct(
          nutriscoreGrade: 'a',
          novaGroup: 3,
          additivesCount: 1,
          additiveTags: const ['en:e330'],
          sugarsPer100g: 2.0,
          saltPer100g: 0.4,
          saturatedFatPer100g: 0.5,
          fiberPer100g: 4.0,
        ),
        minScore: 8.0,
        maxScore: 9.5,
      ),
      (
        label: 'Nutri-Score A + NOVA 3 + 1 sin clasificar (macros desconocidos) -> [8.0, 9.5]',
        product: _syntheticProduct(
          nutriscoreGrade: 'a',
          novaGroup: 3,
          additivesCount: 1,
          fiberPer100g: 0,
        ),
        minScore: 8.0,
        maxScore: 9.5,
      ),
      (
        label: 'Nutri-Score A + NOVA 1 -> >= 9.0 (max 9.8)',
        product: _syntheticProduct(
          nutriscoreGrade: 'a',
          novaGroup: 1,
          sugarsPer100g: 1.5,
          saltPer100g: 0.1,
          saturatedFatPer100g: 0.3,
          fiberPer100g: 6.5,
        ),
        minScore: 9.0,
        maxScore: 9.8,
      ),
      (
        label: 'Nutri-Score A + NOVA 1 (sin datos opcionales) -> >= 9.0',
        product: _syntheticProduct(
          nutriscoreGrade: 'a',
          novaGroup: 1,
          fiberPer100g: 0,
        ),
        minScore: 9.0,
        maxScore: 9.8,
      ),
      (
        label: 'Nutri-Score D + NOVA 4 -> [2.0, 4.0]',
        product: _syntheticProduct(
          nutriscoreGrade: 'd',
          novaGroup: 4,
          additivesCount: 2,
          sugarsPer100g: 11.0,
          saltPer100g: 1.0,
          saturatedFatPer100g: 4.0,
          fiberPer100g: 1.0,
        ),
        minScore: 2.0,
        maxScore: 4.0,
      ),
      (
        label: 'Nutri-Score D + NOVA 4 (sin datos opcionales) -> [2.0, 4.0]',
        product: _syntheticProduct(
          nutriscoreGrade: 'd',
          novaGroup: 4,
          fiberPer100g: 0,
        ),
        minScore: 2.0,
        maxScore: 4.0,
      ),
      (
        label: 'Nutri-Score E + NOVA 4 -> <= 2.5',
        product: _syntheticProduct(
          nutriscoreGrade: 'e',
          novaGroup: 4,
          additivesCount: 5,
          additiveTags: const ['en:e102', 'en:e250'],
          sugarsPer100g: 25.0,
          saltPer100g: 1.8,
          saturatedFatPer100g: 12.0,
          fiberPer100g: 0.5,
        ),
        minScore: 1.0,
        maxScore: 2.5,
      ),
      (
        label: 'Nutri-Score E + NOVA 4 (sin datos opcionales) -> <= 2.5',
        product: _syntheticProduct(
          nutriscoreGrade: 'e',
          novaGroup: 4,
          fiberPer100g: 0,
        ),
        minScore: 1.0,
        maxScore: 2.5,
      ),
    ];

    for (final tc in cases) {
      test(tc.label, () {
        final result = scoring.score(tc.product, FoodScoringMode.normal);
        expect(result.hasEnoughData, isTrue);
        expect(result.score, isNotNull);
        expect(result.nutritionalComponent, isNotNull);
        expect(result.processingComponent, isNotNull);
        expect(result.additivesComponent, isNotNull);
        expect(
          result.score!,
          inInclusiveRange(tc.minScore, tc.maxScore),
          reason: '${tc.label} got ${result.score}',
        );
      });
    }
  });

  group('3-component model properties, Nutri-Score 2023 estimation, and additives catalog', () {
    test('partial data score is capped at <= 8.5 even with best partial signals', () {
      final noNovaNsA = _syntheticProduct(
        nutriscoreGrade: 'a',
        novaGroup: null,
        sugarsPer100g: 0.0,
        saltPer100g: 0.0,
        saturatedFatPer100g: 0.0,
      );
      final res = scoring.score(noNovaNsA, FoodScoringMode.normal);
      expect(res.isPartialData, isTrue);
      expect(res.score!, lessThanOrEqualTo(8.5));
      expect(res.processingComponent!.score, equals(60.0));
    });

    test('sugar, salt, saturated fat and fiber do NOT subtract numerically when official Nutri-Score is fixed', () {
      final baseline = _syntheticProduct(
        nutriscoreGrade: 'b',
        novaGroup: 2,
        sugarsPer100g: 2.0,
        saltPer100g: 0.2,
        saturatedFatPer100g: 0.5,
        fiberPer100g: 7.0,
      );
      final highWarningMacros = _syntheticProduct(
        nutriscoreGrade: 'b',
        novaGroup: 2,
        sugarsPer100g: 22.0,
        saltPer100g: 2.0,
        saturatedFatPer100g: 8.0,
        fiberPer100g: 0.0,
      );

      final resBase = scoring.score(baseline, FoodScoringMode.normal);
      final resHigh = scoring.score(highWarningMacros, FoodScoringMode.normal);

      expect(resBase.score, equals(resHigh.score));
      expect(
        resBase.reasons.any((r) => r.label.contains('Bajo en azúcar')),
        isTrue,
      );
      expect(
        resHigh.reasons.any((r) => r.label.contains('Azúcar elevado')),
        isTrue,
      );
    });

    test('Fitness mode applies both adjustments cleanly (NOVA<=2 step-up + clean protein NOVA4 floor & +0.5)', () {
      // Adjustment 1: NOVA 1 + Nutri-Score D steps up to C in Fitness mode.
      final nuts = _syntheticProduct(
        nutriscoreGrade: 'd',
        novaGroup: 1,
        caloriesPer100g: 600,
        proteinPer100g: 20,
        fatPer100g: 50,
        carbsPer100g: 15,
        sugarsPer100g: 4.0,
        saltPer100g: 0.0,
        saturatedFatPer100g: 7.0,
      );
      final nutsNormal = scoring.score(nuts, FoodScoringMode.normal);
      final nutsFitness = scoring.score(nuts, FoodScoringMode.fitness);
      expect(nutsFitness.fitnessAdjustment?.gradeSteppedUp, isTrue);
      expect(nutsFitness.nutritionalComponent?.grade, equals('c'));
      expect(nutsFitness.score!, greaterThan(nutsNormal.score!));

      // Adjustment 2: Clean protein (protein >= 25% energy, sugar <= 5g, satFat <= 3g)
      // raises NOVA 4 processing to >= 40 and adds +0.5 when Nutri-Score >= C.
      final cleanProtein = _syntheticProduct(
        nutriscoreGrade: 'c',
        novaGroup: 4,
        caloriesPer100g: 100,
        proteinPer100g: 20, // 80 kcal = 80% >= 25%
        sugarsPer100g: 1.0,
        saltPer100g: 1.4,
        saturatedFatPer100g: 0.5,
      );
      final normalClean = scoring.score(cleanProtein, FoodScoringMode.normal);
      final fitnessClean = scoring.score(cleanProtein, FoodScoringMode.fitness);
      expect(fitnessClean.fitnessAdjustment?.cleanProteinApplied, isTrue);
      expect(fitnessClean.fitnessAdjustment?.nova4FloorApplied, isTrue);
      expect(fitnessClean.processingComponent?.score, equals(40.0));
      expect(fitnessClean.fitnessAdjustment?.scoreBonus, equals(0.5));
      expect(fitnessClean.score!, greaterThan(normalClean.score!));
    });

    test('Nutri-Score 2023 estimation works for general foods and reports insufficient data for beverages/fats/cheeses', () {
      final generalHealthy = _syntheticProduct(
        novaGroup: 1,
        nutriscoreGrade: null,
        caloriesPer100g: 110,
        proteinPer100g: 15,
        carbsPer100g: 6,
        fatPer100g: 2,
        fiberPer100g: 6,
        sugarsPer100g: 1.0,
        saltPer100g: 0.1,
        saturatedFatPer100g: 0.4,
      );
      final estimatedRes = scoring.score(generalHealthy, FoodScoringMode.normal);
      expect(estimatedRes.isEstimated, isTrue);
      expect(estimatedRes.nutritionalComponent?.grade, equals('a'));
      expect(estimatedRes.isPartialData, isTrue);
      expect(estimatedRes.score!, lessThanOrEqualTo(8.5));

      for (final categoryTag in const ['en:beverages', 'en:olive-oils', 'en:cheeses']) {
        final excluded = _syntheticProduct(
          novaGroup: 2,
          nutriscoreGrade: null,
          categoryTags: [categoryTag],
          caloriesPer100g: 150,
          proteinPer100g: 5,
          sugarsPer100g: 2.0,
          saltPer100g: 0.5,
          saturatedFatPer100g: 1.5,
        );
        final res = scoring.score(excluded, FoodScoringMode.normal);
        expect(res.isEstimated, isFalse, reason: 'Excluded category $categoryTag');
        expect(res.nutritionalComponent?.hasInsufficientData, isTrue);
        expect(
          res.reasons.any((r) => r.label.contains('datos insuficientes')),
          isTrue,
        );
      }
    });

    test('assets/data/additives_risk.json loads verified EU/EFSA entries and applies exact risk penalties', () async {
      final catalog = await AdditivesRiskCatalog.loadFromAsset();
      for (final requiredCode in const [
        'E330',
        'E300',
        'E322',
        'E415',
        'E412',
        'E440',
        'E250',
        'E252',
        'E171',
        'E320',
        'E321',
        'E951',
        'E102',
        'E104',
        'E110',
        'E122',
        'E124',
        'E129',
      ]) {
        final entry = catalog.lookup(requiredCode);
        expect(entry, isNotNull, reason: 'Missing $requiredCode in JSON asset');
        expect(entry!.source, isNotEmpty);
        expect(entry.nameEs, isNotEmpty);
        expect(entry.nameEn, isNotEmpty);
      }

      final serviceFromAsset = FoodQualityScoringService(
        additivesCatalog: catalog,
      );
      final withMixedAdditives = _syntheticProduct(
        nutriscoreGrade: 'c',
        novaGroup: 4,
        additiveTags: const [
          'en:e330', // benign: 0
          'en:e951', // low: 5
          'en:e102', // moderate: 15
          'en:e250', // high: 40
          'en:e999', // unclassified: 5
        ],
      );
      final scored = serviceFromAsset.score(
        withMixedAdditives,
        FoodScoringMode.normal,
      );
      // 100 - (0 + 5 + 15 + 40 + 5) = 35
      expect(scored.additivesComponent?.score, equals(35.0));

      final overloaded = _syntheticProduct(
        nutriscoreGrade: 'e',
        novaGroup: 4,
        additiveTags: const ['en:e171', 'en:e250', 'en:e252'],
      );
      // 100 - 120 -> floored at 0
      expect(
        serviceFromAsset.score(overloaded, FoodScoringMode.normal).additivesComponent?.score,
        equals(0.0),
      );
    });
  });

  group('Unknown (null) vs real zero (0.0) in sugar, salt & saturated fat', () {
    test('null sugar does NOT grant low-sugar claim or tag while explicit 0.0 does', () {
      final unknownSugar = _syntheticProduct(
        nutriscoreGrade: 'b',
        novaGroup: 2,
        sugarsPer100g: null,
        saltPer100g: null,
        saturatedFatPer100g: null,
      );
      final realZeroSugar = _syntheticProduct(
        nutriscoreGrade: 'b',
        novaGroup: 2,
        sugarsPer100g: 0.0,
        saltPer100g: 0.0,
        saturatedFatPer100g: 0.0,
      );

      final unknownResult = scoring.score(
        unknownSugar,
        FoodScoringMode.normal,
        isEnglish: false,
      );
      final zeroResult = scoring.score(
        realZeroSugar,
        FoodScoringMode.normal,
        isEnglish: false,
      );

      expect(
        unknownResult.reasons.any((r) => r.label.toLowerCase().contains('azúcar')),
        isFalse,
      );
      expect(
        unknownResult.tags.any((t) => t.toLowerCase().contains('azúcar')),
        isFalse,
      );
      expect(
        zeroResult.reasons.any((r) => r.label.toLowerCase().contains('azúcar')),
        isTrue,
      );
    });

    test('OpenFoodFactsService parses missing fields as null, explicit 0 as 0.0, and captures additive/category tags', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 1,
            'product': {
              'code': '8411111111111',
              'product_name': 'Producto mixto',
              'nutriments': {
                'energy-kcal_100g': 150,
                'proteins_100g': 10,
                'carbohydrates_100g': 15,
                'fat_100g': 5,
                'sugars_100g': 0,
              },
              'nova_group': 1,
              'nutriscore_grade': 'a',
              'additives_tags': ['en:e300'],
              'categories_tags': ['en:yogurts'],
            },
          }),
          200,
        );
      });
      final api = OpenFoodFactsService(client: mockClient);
      final parsed = await api.findByBarcode('8411111111111');
      expect(parsed, isNotNull);
      expect(parsed!.sugarsPer100g, equals(0.0));
      expect(parsed.saltPer100g, isNull);
      expect(parsed.saturatedFatPer100g, isNull);
      expect(parsed.additiveTags, equals(['en:e300']));
      expect(parsed.categoryTags, equals(['en:yogurts']));
    });

    test('FoodProduct JSON & IsarLocalBarcodeCache preserve backwards compatibility for null and legacy 0 values', () async {
      SharedPreferences.setMockInitialValues({});
      final legacyProduct = FoodProduct.fromJson({
        'id': 'legacy-1',
        'barcode': '8422222222222',
        'name': 'Legacy Food',
        'brand': 'Brand',
        'imageUrl': '',
        'caloriesPer100g': 120,
        'proteinPer100g': 6,
        'carbsPer100g': 20,
        'fatPer100g': 2,
        'servingQuantityG': 100,
        'servingLabel': '100 g',
      });
      expect(legacyProduct.sugarsPer100g, isNull);
      expect(legacyProduct.saltPer100g, isNull);
      expect(legacyProduct.saturatedFatPer100g, isNull);
      expect(legacyProduct.additiveTags, isEmpty);
      expect(legacyProduct.categoryTags, isEmpty);

      final cache = IsarLocalBarcodeCache();
      const mixed = FoodProduct(
        id: '8433333333333',
        barcode: '8433333333333',
        name: 'Zero Sugar Unknown Salt',
        brand: 'Test',
        imageUrl: '',
        caloriesPer100g: 90,
        proteinPer100g: 12,
        carbsPer100g: 4,
        fatPer100g: 2,
        servingQuantityG: 100,
        servingLabel: '100 g',
        sugarsPer100g: 0.0,
        saltPer100g: null,
        saturatedFatPer100g: null,
      );
      await cache.save(BarcodeCacheEntry(product: mixed));
      final restored = await cache.getByBarcode('8433333333333');
      expect(restored, isNotNull);
      expect(restored!.product.sugarsPer100g, equals(0.0));
      expect(restored.product.saltPer100g, isNull);
      expect(restored.product.saturatedFatPer100g, isNull);
    });
  });
}
