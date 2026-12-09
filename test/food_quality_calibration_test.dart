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
  int? novaGroup,
  String? nutriscoreGrade,
  int additivesCount = 0,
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
    name: 'Producto sintético',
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
  );
}

void main() {
  const scoring = FoodQualityScoringService();

  group('FoodQualityScoringService table-driven calibration', () {
    final cases = <({
      String label,
      FoodProduct product,
      double minScore,
      double maxScore,
    })>[
      (
        label: 'Nutri-Score A + NOVA 3 + aditivo inocuo -> [8.0, 9.5]',
        product: _syntheticProduct(
          nutriscoreGrade: 'a',
          novaGroup: 3,
          additivesCount: 1,
          sugarsPer100g: 2.0,
          saltPer100g: 0.4,
          saturatedFatPer100g: 0.5,
          fiberPer100g: 4.0,
        ),
        minScore: 8.0,
        maxScore: 9.5,
      ),
      (
        label: 'Nutri-Score A + NOVA 3 + aditivo inocuo (macros desconocidos) -> [8.0, 9.5]',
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
        label: 'Nutri-Score A + NOVA 1 -> >= 9.0',
        product: _syntheticProduct(
          nutriscoreGrade: 'a',
          novaGroup: 1,
          sugarsPer100g: 1.5,
          saltPer100g: 0.1,
          saturatedFatPer100g: 0.3,
          fiberPer100g: 5.0,
        ),
        minScore: 9.0,
        maxScore: 10.0,
      ),
      (
        label: 'Nutri-Score A + NOVA 1 (sin datos opcionales) -> >= 9.0',
        product: _syntheticProduct(
          nutriscoreGrade: 'a',
          novaGroup: 1,
          fiberPer100g: 0,
        ),
        minScore: 9.0,
        maxScore: 10.0,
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
        expect(
          result.score!,
          inInclusiveRange(tc.minScore, tc.maxScore),
          reason: '${tc.label} got ${result.score}',
        );
      });
    }
  });

  group('Unknown (null) vs real zero (0.0) in sugar, salt & saturated fat', () {
    test('null sugar does NOT grant low-sugar bonus or tag while explicit 0.0 does', () {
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
      expect(zeroResult.score!, greaterThan(unknownResult.score!));
    });

    test('OpenFoodFactsService parses missing fields as null and explicit 0 as 0.0', () async {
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
                // salt_100g & saturated-fat_100g missing
              },
              'nova_group': 1,
              'nutriscore_grade': 'a',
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
    });

    test('FoodProduct JSON & IsarLocalBarcodeCache preserve backwards compatibility for null and legacy 0 values', () async {
      SharedPreferences.setMockInitialValues({});
      // 1) Legacy cached JSON without optional fields or with null fields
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

      // 2) Cache round-trip preserves mixed null & 0.0 in Isar/SharedPreferences cache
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
