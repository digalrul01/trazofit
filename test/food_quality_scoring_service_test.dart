import 'package:flutter_test/flutter_test.dart';
import 'package:trazofit/core/formatting/app_number_format.dart';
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

    test(
      'product with no macros, no nova and no nutriscore returns hasEnoughData: false',
      () {
        final product = _makeProduct(
          caloriesPer100g: 0,
          proteinPer100g: 0,
          carbsPer100g: 0,
          fatPer100g: 0,
          sugarsPer100g: 0,
          fiberPer100g: 0,
          saltPer100g: 0,
          saturatedFatPer100g: 0,
          novaGroup: null,
          nutriscoreGrade: null,
        );
        final result = service.score(product, FoodScoringMode.normal);
        expect(result.hasEnoughData, isFalse);
        expect(result.isPartialData, isFalse);
        expect(result.score, isNull);
        expect(result.tier, FoodQualityTier.unknown);
        expect(result.tags, isEmpty);
        expect(result.reasons, isEmpty);
      },
    );

    test(
      'partial data with macros but missing NOVA and Nutri-Score scores fairly without false tanking',
      () {
        final product = _makeProduct(
          caloriesPer100g: 120,
          proteinPer100g: 22,
          carbsPer100g: 2,
          fatPer100g: 2.5,
          sugarsPer100g: 0.5,
          fiberPer100g: 0,
          saltPer100g: 0.4,
          saturatedFatPer100g: 0.8,
          novaGroup: null,
          nutriscoreGrade: null,
        );
        final normal = service.score(product, FoodScoringMode.normal);
        final fitness = service.score(
          product,
          FoodScoringMode.fitness,
          isEnglish: true,
        );

        expect(normal.hasEnoughData, isTrue);
        expect(normal.isPartialData, isTrue);
        expect(normal.score, isNotNull);
        expect(normal.score!, greaterThanOrEqualTo(7.0));
        expect(
          normal.reasons.any((r) => r.kind == FoodQualityReasonKind.info),
          isTrue,
        );

        expect(fitness.hasEnoughData, isTrue);
        expect(fitness.isPartialData, isTrue);
        expect(fitness.score!, greaterThan(normal.score!));
        expect(
          fitness.reasons.any(
            (r) =>
                r.kind == FoodQualityReasonKind.info &&
                r.label.contains('NOVA'),
          ),
          isTrue,
        );
      },
    );

    test(
      'lean high-protein sliced turkey breast (NOVA 4, 2 benign additives) scores good in Normal and higher in Fitness',
      () {
        final turkeyNoAdditives = _makeProduct(
          caloriesPer100g: 95,
          proteinPer100g: 21,
          carbsPer100g: 1.5,
          fatPer100g: 0.8,
          saturatedFatPer100g: 0.3,
          sugarsPer100g: 0.8,
          fiberPer100g: 0,
          saltPer100g: 1.4,
          novaGroup: 4,
          nutriscoreGrade: 'b',
          additivesCount: 0,
        );
        final turkeyTwoAdditives = _makeProduct(
          caloriesPer100g: 95,
          proteinPer100g: 21,
          carbsPer100g: 1.5,
          fatPer100g: 0.8,
          saturatedFatPer100g: 0.3,
          sugarsPer100g: 0.8,
          fiberPer100g: 0,
          saltPer100g: 1.4,
          novaGroup: 4,
          nutriscoreGrade: 'b',
          additivesCount: 2,
        );

        final normalClean = service.score(
          turkeyNoAdditives,
          FoodScoringMode.normal,
        );
        final normalTwo = service.score(
          turkeyTwoAdditives,
          FoodScoringMode.normal,
        );
        final fitnessTwo = service.score(
          turkeyTwoAdditives,
          FoodScoringMode.fitness,
        );

        expect(normalTwo.score!, greaterThanOrEqualTo(6.5));
        expect(normalTwo.score!, closeTo(normalClean.score!, 0.01));
        expect(fitnessTwo.score!, greaterThan(normalTwo.score!));
        expect(fitnessTwo.score!, greaterThanOrEqualTo(8.5));
        expect(fitnessTwo.tier, FoodQualityTier.good);
        expect(
          fitnessTwo.reasons.any(
            (r) => r.kind == FoodQualityReasonKind.positive,
          ),
          isTrue,
        );
        expect(
          normalTwo.reasons.any((r) => r.label.contains('aditivo')),
          isFalse,
        );
      },
    );

    test(
      'sugary low-protein ultra-processed junk stays poor in both Normal and Fitness',
      () {
        final junk = _makeProduct(
          caloriesPer100g: 490,
          proteinPer100g: 4,
          carbsPer100g: 62,
          fatPer100g: 24,
          saturatedFatPer100g: 13,
          sugarsPer100g: 34,
          fiberPer100g: 1,
          saltPer100g: 1.8,
          novaGroup: 4,
          nutriscoreGrade: 'e',
          additivesCount: 6,
        );

        final normal = service.score(junk, FoodScoringMode.normal);
        final fitness = service.score(
          junk,
          FoodScoringMode.fitness,
          isEnglish: true,
        );

        expect(normal.score!, lessThan(4.5));
        expect(normal.tier, FoodQualityTier.poor);
        expect(fitness.score!, lessThan(4.5));
        expect(fitness.tier, FoodQualityTier.poor);
        expect(
          normal.reasons.where((r) => r.kind == FoodQualityReasonKind.negative),
          isNotEmpty,
        );
        expect(
          fitness.reasons.any((r) => r.label.contains('High sugar')),
          isTrue,
        );
      },
    );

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

    test(
      'cooked turkey breast 92% (89 kcal, 19.5g protein, 1.9g salt, NOVA 4, NS C, 5 additives) does not tank in Normal and scores good in Fitness',
      () {
        final turkey92 = _makeProduct(
          id: 'turkey-92',
          caloriesPer100g: 89,
          proteinPer100g: 19.5,
          carbsPer100g: 1.0,
          fatPer100g: 1.3,
          saturatedFatPer100g: 0.5,
          sugarsPer100g: 0.8,
          fiberPer100g: 0,
          saltPer100g: 1.9,
          novaGroup: 4,
          nutriscoreGrade: 'c',
          additivesCount: 5,
        );

        final normal = service.score(turkey92, FoodScoringMode.normal);
        final fitness = service.score(turkey92, FoodScoringMode.fitness);
        final fitnessEn = service.score(
          turkey92,
          FoodScoringMode.fitness,
          isEnglish: true,
        );

        expect(normal.score!, greaterThanOrEqualTo(6.0));
        expect(normal.score!, lessThan(8.5));
        expect(fitness.score!, greaterThan(normal.score!));
        expect(fitness.score!, greaterThanOrEqualTo(8.5));
        expect(fitness.tier, FoodQualityTier.good);

        expect(
          normal.reasons.any((r) => r.label.contains('Alta proteína magra')),
          isTrue,
        );
        expect(
          normal.reasons.any((r) => r.label.contains('impacto moderado')),
          isTrue,
        );
        expect(
          fitnessEn.reasons.any((r) => r.label.contains('High lean protein')),
          isTrue,
        );
      },
    );

    test(
      'sugary fatty protein snack (NOVA 4, NS D, 22g sugar, 10g sat fat) stays poor without lean-protein shield',
      () {
        final sugaryBar = _makeProduct(
          id: 'sugary-snack',
          caloriesPer100g: 420,
          proteinPer100g: 15,
          carbsPer100g: 42,
          fatPer100g: 18,
          saturatedFatPer100g: 10,
          sugarsPer100g: 22,
          fiberPer100g: 2,
          saltPer100g: 1.4,
          novaGroup: 4,
          nutriscoreGrade: 'd',
          additivesCount: 6,
        );

        final normal = service.score(sugaryBar, FoodScoringMode.normal);
        final fitness = service.score(sugaryBar, FoodScoringMode.fitness);

        expect(normal.score!, lessThan(4.5));
        expect(normal.tier, FoodQualityTier.poor);
        expect(fitness.score!, lessThan(4.5));
        expect(fitness.tier, FoodQualityTier.poor);
      },
    );

    test('formatServingLabel localizes OFF portion/slice labels cleanly', () {
      expect(
        formatServingLabel('1 portion (100 g)', isEnglish: false),
        '1 porción (100 g)',
      );
      expect(
        formatServingLabel('2 slices (50 g)', isEnglish: false),
        '2 lonchas (50 g)',
      );
      expect(
        formatServingLabel('1 ración (100 g)', isEnglish: true),
        '1 serving (100 g)',
      );
    });

    test('English tags used when isEnglish is true', () {
      final product = _makeProduct(novaGroup: 1, nutriscoreGrade: 'a');
      final result = service.score(product, FoodScoringMode.normal, isEnglish: true);
      expect(result.tags.any((t) => t.contains('Real food')), isTrue);
    });
  });
}
