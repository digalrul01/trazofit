import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/core/models/app_models.dart';
import 'package:trazofit/features/nutrition/data/food_quality_scoring_service.dart';

FoodProduct _makeProduct({
  String id = 'test',
  int? novaGroup,
  String? nutriscoreGrade,
  int? nutriscoreScore,
  int additivesCount = 0,
  double caloriesPer100g = 200,
  double proteinPer100g = 10,
  double fatPer100g = 10,
  double carbsPer100g = 20,
  double sugarsPer100g = 5,
  double fiberPer100g = 2,
  double saltPer100g = 0.5,
  double saturatedFatPer100g = 2,
}) {
  return FoodProduct(
    id: id,
    barcode: id,
    name: id,
    brand: '',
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
    nutriscoreScore: nutriscoreScore,
    additivesCount: additivesCount,
  );
}

void main() {
  const service = FoodQualityScoringService();

  group('FoodQualityScoringService', () {
    test('healthy NOVA 1 + Nutri-Score A scores high (≥7) in Normal mode', () {
      final product = _makeProduct(
        novaGroup: 1,
        nutriscoreGrade: 'a',
        sugarsPer100g: 2,
        saltPer100g: 0.1,
        saturatedFatPer100g: 0.5,
        fiberPer100g: 7,
        additivesCount: 0,
      );
      final result = service.score(product, FoodScoringMode.normal);
      expect(result.hasEnoughData, isTrue);
      expect(result.score, isNotNull);
      expect(result.score!, greaterThanOrEqualTo(7.0));
      expect(result.tier, FoodQualityTier.good);
      // Should have NOVA real food tag
      expect(result.tags.any((t) => t.contains('NOVA 1')), isTrue);
    });

    test('ultra-processed NOVA 4 + Nutri-Score E scores poor (<4.5) in Normal mode', () {
      final product = _makeProduct(
        novaGroup: 4,
        nutriscoreGrade: 'e',
        sugarsPer100g: 25,
        saltPer100g: 2.5,
        saturatedFatPer100g: 12,
        fiberPer100g: 0.5,
        additivesCount: 8,
      );
      final result = service.score(product, FoodScoringMode.normal);
      expect(result.hasEnoughData, isTrue);
      expect(result.score!, lessThan(4.5));
      expect(result.tier, FoodQualityTier.poor);
      expect(result.tags.any((t) => t.contains('NOVA 4')), isTrue);
    });

    test('100% peanut butter scores moderate in Normal mode but good in Fitness mode', () {
      // NOVA 1, Nutri-Score D (high fat), high protein, 0 additives
      final peanutButter = _makeProduct(
        id: 'peanut-butter',
        novaGroup: 1,
        nutriscoreGrade: 'd',
        caloriesPer100g: 600,
        proteinPer100g: 25,
        fatPer100g: 50,
        carbsPer100g: 15,
        sugarsPer100g: 5,
        fiberPer100g: 5,
        saltPer100g: 0.3,
        saturatedFatPer100g: 10,
        additivesCount: 0,
      );

      final normalResult = service.score(peanutButter, FoodScoringMode.normal);
      final fitnessResult = service.score(peanutButter, FoodScoringMode.fitness);

      expect(normalResult.hasEnoughData, isTrue);
      expect(fitnessResult.hasEnoughData, isTrue);
      // Normal mode: NOVA 1 no penalty, Nutri-Score D = -1, saturated fat 10g = -0.5
      // Fitness mode: NOVA 1 so Nutri-Score D capped at -0.5; protein 25g ≥ 15 → +1
      expect(normalResult.score!, lessThan(fitnessResult.score!));
      expect(fitnessResult.score!, greaterThanOrEqualTo(7.0));
      // Fitness mode should contain protein tag
      expect(
          fitnessResult.tags.any((t) =>
              t.toLowerCase().contains('protein') ||
              t.toLowerCase().contains('proteína')),
          isTrue);
    });

    test('product with no nova and no nutriscore returns hasEnoughData: false', () {
      final product = _makeProduct(novaGroup: null, nutriscoreGrade: null);
      final result = service.score(product, FoodScoringMode.normal);
      expect(result.hasEnoughData, isFalse);
      expect(result.score, isNull);
      expect(result.tier, FoodQualityTier.unknown);
      expect(result.tags, isEmpty);
    });

    test('score is clamped between 1.0 and 10.0', () {
      // Worst possible product
      final worst = _makeProduct(
        novaGroup: 4,
        nutriscoreGrade: 'e',
        sugarsPer100g: 50,
        saltPer100g: 5,
        saturatedFatPer100g: 20,
        fiberPer100g: 0,
        additivesCount: 20,
      );
      final worstResult = service.score(worst, FoodScoringMode.normal);
      expect(worstResult.score!, greaterThanOrEqualTo(1.0));

      // Best possible product
      final best = _makeProduct(
        novaGroup: 1,
        nutriscoreGrade: 'a',
        sugarsPer100g: 0,
        saltPer100g: 0,
        saturatedFatPer100g: 0,
        fiberPer100g: 10,
        additivesCount: 0,
        proteinPer100g: 25,
        caloriesPer100g: 100,
      );
      final bestResult = service.score(best, FoodScoringMode.fitness);
      expect(bestResult.score!, lessThanOrEqualTo(10.0));
    });

    test('tags contain at most 3 items', () {
      final product = _makeProduct(
        novaGroup: 3,
        nutriscoreGrade: 'c',
        additivesCount: 6,
        sugarsPer100g: 15,
        saltPer100g: 1.5,
        fiberPer100g: 4,
      );
      final result = service.score(product, FoodScoringMode.normal);
      expect(result.tags.length, lessThanOrEqualTo(3));
    });

    test('English tags used when isEnglish is true', () {
      final product = _makeProduct(novaGroup: 1, nutriscoreGrade: 'a');
      final result = service.score(product, FoodScoringMode.normal, isEnglish: true);
      expect(result.tags.any((t) => t.contains('Real food')), isTrue);
    });
  });
}
