import '../../../core/models/app_models.dart';

// FoodScoringMode is defined in app_models.dart (enum FoodScoringMode)
// Re-export here for convenience of import from nutrition feature.

enum FoodQualityTier { good, moderate, poor, unknown }

class FoodQualityResult {
  const FoodQualityResult({
    required this.hasEnoughData,
    this.score,
    this.tier = FoodQualityTier.unknown,
    this.tags = const [],
  });

  final bool hasEnoughData;
  final double? score;
  final FoodQualityTier tier;
  final List<String> tags;
}

class FoodQualityScoringService {
  const FoodQualityScoringService();

  FoodQualityResult score(
    FoodProduct product,
    FoodScoringMode mode, {
    bool isEnglish = false,
  }) {
    final nova = product.novaGroup;
    final nsGrade = product.nutriscoreGrade?.toLowerCase().trim();

    // Require at least one quality signal
    if (nova == null && (nsGrade == null || nsGrade.isEmpty)) {
      return const FoodQualityResult(hasEnoughData: false);
    }

    double base = 5.0;

    // ── NOVA contribution ──────────────────────────────────────────
    if (nova != null) {
      switch (nova) {
        case 1:
          base += 1.0; // Unprocessed / minimally processed food bonus
        case 2:
          break; // Culinary ingredients
        case 3:
          base -= 1.5; // Processed food
        case 4:
          base -= 3.5; // Ultra-processed food heavy penalty
      }
    }

    // ── Nutri-Score contribution ──────────────────────────────────
    if (nsGrade != null && nsGrade.isNotEmpty) {
      double nsContrib = switch (nsGrade) {
        'a' => 2.0,
        'b' => 1.0,
        'c' => 0.0,
        'd' => -1.0,
        'e' => -2.0,
        _ => 0.0,
      };
      // Fitness mode softening: minimally processed foods (NOVA 1–2 like nuts,
      // oats, olive oil or 100% peanut butter) are not penalized for calorie density.
      if (mode == FoodScoringMode.fitness && nova != null && nova <= 2) {
        if (nsContrib < 0) nsContrib = 0.0;
      }
      base += nsContrib;
    }

    // ── Additives ─────────────────────────────────────────────────
    if (product.additivesCount > 0) {
      base -= (product.additivesCount * 0.3).clamp(0.0, 2.0);
    }

    // ── Sugar ─────────────────────────────────────────────────────
    final sugar = product.sugarsPer100g;
    if (sugar > 20) {
      base -= 1.5;
    } else if (sugar > 10) {
      base -= 0.5;
    }

    // ── Salt ──────────────────────────────────────────────────────
    final salt = product.saltPer100g;
    if (salt > 2.0) {
      base -= 1.5;
    } else if (salt > 1.2) {
      base -= 0.5;
    }

    // ── Saturated fat ─────────────────────────────────────────────
    final satFat = product.saturatedFatPer100g;
    // In Fitness mode, whole foods (NOVA 1–2) with natural fats are not penalized.
    final penalizeSatFat =
        !(mode == FoodScoringMode.fitness && nova != null && nova <= 2);
    if (penalizeSatFat) {
      if (satFat > 10) {
        base -= 1.5;
      } else if (satFat > 5) {
        base -= 0.5;
      }
    }

    // ── Fiber bonus ───────────────────────────────────────────────
    final fiber = product.fiberPer100g;
    if (fiber > 6) {
      base += 1.0;
    } else if (fiber > 3) {
      base += 0.5;
    }

    // ── Fitness-mode bonuses ──────────────────────────────────────
    if (mode == FoodScoringMode.fitness) {
      final protein = product.proteinPer100g;
      if (protein >= 15) {
        base += 1.0;
      }
      final kcal = product.caloriesPer100g;
      if (kcal > 0 && protein / kcal >= 0.05) {
        base += 0.5;
      }
    }

    // ── Clamp and round ───────────────────────────────────────────
    final finalScore =
        double.parse((base.clamp(1.0, 10.0)).toStringAsFixed(1));

    // ── Tier ──────────────────────────────────────────────────────
    final tier = finalScore >= 7.0
        ? FoodQualityTier.good
        : finalScore >= 4.5
            ? FoodQualityTier.moderate
            : FoodQualityTier.poor;

    // ── Tags (max 3) ──────────────────────────────────────────────
    final tags = _buildTags(product, nova, nsGrade, mode, isEnglish);

    return FoodQualityResult(
      hasEnoughData: true,
      score: finalScore,
      tier: tier,
      tags: tags,
    );
  }

  List<String> _buildTags(
    FoodProduct product,
    int? nova,
    String? nsGrade,
    FoodScoringMode mode,
    bool isEnglish,
  ) {
    final List<String> tags = [];

    // Priority 1: NOVA tag
    if (nova != null) {
      if (nova == 1) {
        tags.add(isEnglish ? 'Real food · NOVA 1' : 'Comida real · NOVA 1');
      } else if (nova == 4) {
        tags.add(
            isEnglish ? 'Ultra-processed · NOVA 4' : 'Ultraprocesado · NOVA 4');
      } else {
        tags.add('NOVA $nova');
      }
    }

    if (tags.length >= 3) return tags;

    // Priority 2: Nutri-Score
    if (nsGrade != null && nsGrade.isNotEmpty) {
      tags.add('Nutri-Score ${nsGrade.toUpperCase()}');
    }

    if (tags.length >= 3) return tags;

    // Priority 3: Fitness mode protein tag
    if (mode == FoodScoringMode.fitness && product.proteinPer100g >= 15) {
      tags.add(isEnglish ? 'High protein' : 'Alto en proteína');
    }

    if (tags.length >= 3) return tags;

    // Priority 4: Additives if notable
    if (product.additivesCount > 3) {
      tags.add(isEnglish
          ? '${product.additivesCount} additives'
          : '${product.additivesCount} aditivos');
    }

    if (tags.length >= 3) return tags;

    // Priority 5: Sugar if high
    if (product.sugarsPer100g > 10) {
      tags.add(isEnglish ? 'High sugar' : 'Alto en azúcar');
    } else if (product.sugarsPer100g < 5 && product.sugarsPer100g >= 0) {
      tags.add(isEnglish ? 'Low sugar' : 'Bajo en azúcar');
    }

    if (tags.length >= 3) return tags;

    // Priority 6: Fiber if good
    if (product.fiberPer100g > 3) {
      tags.add(isEnglish ? 'High fibre' : 'Rico en fibra');
    }

    if (tags.length >= 3) return tags;

    // Priority 7: Salt if high
    if (product.saltPer100g > 1.2) {
      tags.add(isEnglish ? 'High salt' : 'Alto en sal');
    }

    return tags.take(3).toList();
  }
}
