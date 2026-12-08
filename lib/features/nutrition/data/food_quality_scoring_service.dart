import '../../../core/localization/app_translations.dart';
import '../../../core/models/app_models.dart';

// FoodScoringMode is defined in app_models.dart (enum FoodScoringMode)
// Re-export here for convenience of import from nutrition feature.

enum FoodQualityTier { good, moderate, poor, unknown }

enum FoodQualityReasonKind { positive, negative, info }

class FoodQualityReason {
  const FoodQualityReason({
    required this.label,
    required this.kind,
  });

  final String label;
  final FoodQualityReasonKind kind;
}

class FoodQualityResult {
  const FoodQualityResult({
    required this.hasEnoughData,
    this.isPartialData = false,
    this.score,
    this.tier = FoodQualityTier.unknown,
    this.tags = const [],
    this.reasons = const [],
  });

  final bool hasEnoughData;
  final bool isPartialData;
  final double? score;
  final FoodQualityTier tier;
  final List<String> tags;
  final List<FoodQualityReason> reasons;
}

class FoodQualityScoringService {
  const FoodQualityScoringService();

  FoodQualityResult score(
    FoodProduct product,
    FoodScoringMode mode, {
    bool isEnglish = false,
    AppTranslations? tr,
  }) {
    final l10n =
        tr ??
        AppTranslations(
          isEnglish
              ? ExerciseCatalogLanguage.english
              : ExerciseCatalogLanguage.spanish,
        );
    final nova = product.novaGroup;
    final rawGrade = product.nutriscoreGrade?.toLowerCase().trim();
    final hasNs = rawGrade != null && rawGrade.isNotEmpty;
    final nsGrade = hasNs ? rawGrade : null;

    final hasMacroProfile =
        product.caloriesPer100g > 0 ||
        product.proteinPer100g > 0 ||
        product.carbsPer100g > 0 ||
        product.fatPer100g > 0 ||
        product.fiberPer100g > 0 ||
        (product.sugarsPer100g ?? 0) > 0 ||
        (product.saltPer100g ?? 0) > 0 ||
        (product.saturatedFatPer100g ?? 0) > 0;

    if (nova == null && !hasNs && !hasMacroProfile) {
      return const FoodQualityResult(hasEnoughData: false);
    }

    final isPartialData = nova == null || !hasNs;
    final kcal = product.caloriesPer100g;
    final protein = product.proteinPer100g;
    final sugar = product.sugarsPer100g;
    final salt = product.saltPer100g;
    final satFat = product.saturatedFatPer100g;
    final fiber = product.fiberPer100g;
    final proteinShare = kcal > 0 ? (protein * 4.0) / kcal : 0.0;

    final isCleanMacrosNoSalt =
        sugar != null && sugar <= 5.0 && satFat != null && satFat <= 4.0;
    final isCleanHighProtein =
        protein >= 14.0 &&
        sugar != null &&
        sugar <= 5.0 &&
        satFat != null &&
        satFat <= 3.5;
    final isLeanHighProtein =
        protein >= 18.0 &&
        proteinShare >= 0.45 &&
        sugar != null &&
        sugar <= 5.0 &&
        satFat != null &&
        satFat <= 3.0;
    final isUltraLeanHighProtein =
        protein >= 18.0 &&
        proteinShare >= 0.70 &&
        sugar != null &&
        sugar <= 3.0 &&
        satFat != null &&
        satFat <= 2.0;

    double base = 6.0;
    final positives = <({double weight, String label})>[];
    final negatives = <({double weight, String label})>[];
    final infos = <FoodQualityReason>[];

    double novaPenalty = 0.0;
    String? novaNegReason;
    double addPenalty = 0.0;
    String? addNegReason;
    double saltPenalty = 0.0;
    String? saltNegReason;

    // ── NOVA contribution (softened for clean high-protein foods, never penalized when missing) ──
    if (nova != null) {
      switch (nova) {
        case 1:
          base += 1.3;
          positives.add((weight: 1.3, label: l10n.foodReasonRealFood));
        case 2:
          base += 0.3;
        case 3:
          novaPenalty = isCleanHighProtein ? 0.2 : 0.3;
          novaNegReason = l10n.foodReasonProcessedNova3;
        case 4:
          if (isCleanHighProtein) {
            novaPenalty = mode == FoodScoringMode.fitness ? 0.4 : 0.7;
            novaNegReason = l10n.foodReasonUltraProcessedClean;
          } else {
            novaPenalty = 1.5;
            novaNegReason = l10n.foodReasonUltraProcessed;
          }
      }
    }

    // ── Nutri-Score contribution ──────────────────────────────────
    if (nsGrade != null) {
      var nsContrib = switch (nsGrade) {
        'a' => 2.3,
        'b' => 1.1,
        'c' => 0.0,
        'd' => -1.0,
        'e' => -2.2,
        _ => 0.0,
      };
      // In Fitness mode, minimally processed whole foods (NOVA 1–2) are not
      // penalized for calorie density in Nutri-Score (e.g. nuts, 100% PB).
      if (mode == FoodScoringMode.fitness &&
          nova != null &&
          nova <= 2 &&
          nsContrib < 0) {
        nsContrib = 0.0;
      }
      base += nsContrib;
      if (nsContrib > 0) {
        positives.add((
          weight: nsContrib,
          label: l10n.foodReasonNutriScoreGood(nsGrade.toUpperCase()),
        ));
      } else if (nsContrib < 0) {
        negatives.add((
          weight: -nsContrib,
          label: l10n.foodReasonNutriScoreLow(nsGrade.toUpperCase()),
        ));
      }
    }

    // ── Lean protein & clean base bonus ───────────────────────────
    if (isUltraLeanHighProtein) {
      base += 1.8;
      positives.add((
        weight: 1.8,
        label: l10n.foodReasonHighLeanProtein(protein.round()),
      ));
    } else if (isLeanHighProtein) {
      base += 1.5;
      positives.add((
        weight: 1.5,
        label: l10n.foodReasonHighLeanProtein(protein.round()),
      ));
    } else if (protein >= 12.0 &&
        sugar != null &&
        sugar <= 5.0 &&
        satFat != null &&
        satFat <= 3.0) {
      base += 0.9;
      positives.add((
        weight: 0.9,
        label: l10n.foodReasonHighProtein(protein.round()),
      ));
    } else if (protein >= 15.0) {
      base += 0.5;
      positives.add((
        weight: 0.5,
        label: l10n.foodReasonHighProtein(protein.round()),
      ));
    }

    // ── Additives (common benign additives not punished on clean profiles) ──
    final additives = product.additivesCount;
    if (additives > 0) {
      if (isCleanHighProtein || isCleanMacrosNoSalt) {
        if (additives == 3) {
          addPenalty = mode == FoodScoringMode.fitness ? 0.0 : 0.15;
        } else if (additives >= 4) {
          addPenalty = mode == FoodScoringMode.fitness
              ? ((additives - 3) * 0.12).clamp(0.0, 0.4)
              : ((additives - 2) * 0.15).clamp(0.0, 0.65);
        }
      } else if (additives == 1 && (nsGrade == 'a' || nsGrade == 'b')) {
        addPenalty = 0.0;
      } else {
        addPenalty = (additives * 0.25).clamp(0.0, 2.0);
      }
      if (addPenalty > 0) {
        addNegReason = l10n.foodReasonAdditives(additives);
      }
    }

    // ── Sugar (only when explicitly known, never when null) ───────
    if (sugar != null) {
      if (sugar > 20.0) {
        base -= 2.0;
        negatives.add((weight: 2.0, label: l10n.foodReasonHighSugar));
      } else if (sugar > 10.0) {
        base -= 1.0;
        negatives.add((weight: 1.0, label: l10n.foodReasonModerateSugar));
      } else if (sugar > 5.0) {
        base -= 0.3;
        negatives.add((weight: 0.3, label: l10n.foodReasonModerateSugar));
      } else if (hasMacroProfile && sugar <= 3.0) {
        base += 0.5;
        positives.add((weight: 0.5, label: l10n.foodReasonLowSugar));
      } else if (hasMacroProfile) {
        base += 0.3;
        positives.add((weight: 0.3, label: l10n.foodReasonLowSugar));
      }
    }

    // ── Salt (moderated for lean/high-protein curing without hiding the factor) ──
    if (salt != null) {
      if (isCleanHighProtein) {
        if (salt > 2.5) {
          saltPenalty = mode == FoodScoringMode.fitness ? 0.5 : 0.9;
          saltNegReason = l10n.foodReasonHighSalt;
        } else if (salt > 1.6) {
          saltPenalty = mode == FoodScoringMode.fitness ? 0.25 : 0.45;
          saltNegReason = l10n.foodReasonModerateSalt;
        } else if (salt > 1.2) {
          saltPenalty = mode == FoodScoringMode.fitness ? 0.1 : 0.2;
          saltNegReason = l10n.foodReasonModerateSalt;
        }
      } else {
        if (salt > 2.0) {
          saltPenalty = 1.5;
          saltNegReason = l10n.foodReasonHighSalt;
        } else if (salt > 1.5) {
          saltPenalty = 0.8;
          saltNegReason = l10n.foodReasonHighSalt;
        } else if (salt > 1.2) {
          saltPenalty = 0.4;
          saltNegReason = l10n.foodReasonModerateSalt;
        }
      }
    }

    // Apply combined NOVA + additives + salt with a damping cap on clean high-protein
    // profiles so correlated curing/packaging flags do not tank an otherwise lean food.
    final rawPreservationPenalty = novaPenalty + addPenalty + saltPenalty;
    double effectivePreservationPenalty = rawPreservationPenalty;
    if (isLeanHighProtein) {
      final cap = mode == FoodScoringMode.fitness ? 0.65 : 1.35;
      if (effectivePreservationPenalty > cap) {
        effectivePreservationPenalty = cap;
      }
    } else if (isCleanHighProtein) {
      final cap = mode == FoodScoringMode.fitness ? 0.9 : 1.75;
      if (effectivePreservationPenalty > cap) {
        effectivePreservationPenalty = cap;
      }
    }
    base -= effectivePreservationPenalty;
    if (novaPenalty > 0 && novaNegReason != null) {
      negatives.add((weight: novaPenalty, label: novaNegReason));
    }
    if (saltPenalty > 0 && saltNegReason != null) {
      negatives.add((weight: saltPenalty, label: saltNegReason));
    }
    if (addPenalty > 0 && addNegReason != null) {
      negatives.add((weight: addPenalty, label: addNegReason));
    }

    // ── Saturated fat (only when explicitly known) ─────────────────
    final penalizeSatFat =
        !(mode == FoodScoringMode.fitness && nova != null && nova <= 2);
    if (penalizeSatFat && satFat != null) {
      if (satFat > 10.0) {
        base -= 1.5;
        negatives.add((weight: 1.5, label: l10n.foodReasonHighSatFat));
      } else if (satFat > 5.0) {
        base -= 0.5;
        negatives.add((weight: 0.5, label: l10n.foodReasonHighSatFat));
      }
    }

    // ── Fiber bonus ───────────────────────────────────────────────
    if (fiber > 6.0) {
      base += 1.0;
      positives.add((weight: 1.0, label: l10n.foodReasonHighFiber));
    } else if (fiber > 3.0) {
      base += 0.5;
      positives.add((weight: 0.5, label: l10n.foodReasonHighFiber));
    }

    // ── Fitness-mode explicit boosts & junk guard ─────────────────
    if (mode == FoodScoringMode.fitness) {
      double fitnessBoost = 0.0;
      if (protein >= 20.0) {
        fitnessBoost += 1.3;
      } else if (protein >= 18.0 && proteinShare >= 0.45) {
        fitnessBoost += 1.2;
      } else if (protein >= 15.0) {
        fitnessBoost += 0.8;
      } else if (protein >= 10.0 && proteinShare >= 0.30) {
        fitnessBoost += 0.4;
      }

      if (proteinShare >= 0.50 || (kcal > 0 && protein / kcal >= 0.05)) {
        fitnessBoost += 0.7;
        positives.add((
          weight: 1.6,
          label: l10n.foodReasonFitnessProteinBoost,
        ));
      } else if (proteinShare >= 0.25) {
        fitnessBoost += 0.3;
      }

      if ((protein >= 12.0 &&
              sugar != null &&
              sugar <= 5.0 &&
              satFat != null &&
              satFat <= 4.0) ||
          (nova != null && nova <= 2 && protein >= 12.0)) {
        fitnessBoost += 0.5;
        positives.add((weight: 1.0, label: l10n.foodReasonFitnessCleanFuel));
      }

      base += fitnessBoost;

      if (sugar != null && sugar > 15.0 && protein < 10.0) {
        base -= 0.5;
      }
    }

    // ── Partial data notice (no artificial score crash) ───────────
    if (nova == null && !hasNs) {
      infos.add(
        FoodQualityReason(
          label: l10n.foodReasonPartialNoNovaNoNs,
          kind: FoodQualityReasonKind.info,
        ),
      );
    } else if (nova == null) {
      infos.add(
        FoodQualityReason(
          label: l10n.foodReasonPartialNoNova,
          kind: FoodQualityReasonKind.info,
        ),
      );
    } else if (!hasNs) {
      infos.add(
        FoodQualityReason(
          label: l10n.foodReasonPartialNoNs,
          kind: FoodQualityReasonKind.info,
        ),
      );
    }

    // ── Clamp and round ───────────────────────────────────────────
    final finalScore = double.parse(
      (base.clamp(1.0, 10.0)).toStringAsFixed(1),
    );

    final tier = finalScore >= 7.0
        ? FoodQualityTier.good
        : finalScore >= 4.5
        ? FoodQualityTier.moderate
        : FoodQualityTier.poor;

    final tags = _buildTags(product, nova, nsGrade, mode, isPartialData, l10n);
    final reasons = _buildReasons(positives, negatives, infos);

    return FoodQualityResult(
      hasEnoughData: true,
      isPartialData: isPartialData,
      score: finalScore,
      tier: tier,
      tags: tags,
      reasons: reasons,
    );
  }

  List<FoodQualityReason> _buildReasons(
    List<({double weight, String label})> positives,
    List<({double weight, String label})> negatives,
    List<FoodQualityReason> infos,
  ) {
    final sortedPos = [...positives]..sort((a, b) => b.weight.compareTo(a.weight));
    final sortedNeg = [...negatives]..sort((a, b) => b.weight.compareTo(a.weight));

    final seen = <String>{};
    final result = <FoodQualityReason>[];

    void addUnique(String label, FoodQualityReasonKind kind) {
      if (seen.add(label)) {
        result.add(FoodQualityReason(label: label, kind: kind));
      }
    }

    for (final p in sortedPos.take(2)) {
      addUnique(p.label, FoodQualityReasonKind.positive);
    }
    for (final n in sortedNeg.take(2)) {
      addUnique(n.label, FoodQualityReasonKind.negative);
    }
    if (result.length < 4) {
      final remaining = <({double weight, String label, FoodQualityReasonKind kind})>[
        for (final p in sortedPos.skip(2))
          (weight: p.weight, label: p.label, kind: FoodQualityReasonKind.positive),
        for (final n in sortedNeg.skip(2))
          (weight: n.weight, label: n.label, kind: FoodQualityReasonKind.negative),
      ]..sort((a, b) => b.weight.compareTo(a.weight));

      for (final item in remaining) {
        if (result.length >= 4) break;
        addUnique(item.label, item.kind);
      }
    }
    for (final info in infos) {
      if (result.length >= 4) {
        result[result.length - 1] = info;
      } else {
        result.add(info);
      }
      break;
    }
    return result;
  }

  List<String> _buildTags(
    FoodProduct product,
    int? nova,
    String? nsGrade,
    FoodScoringMode mode,
    bool isPartialData,
    AppTranslations l10n,
  ) {
    final tags = <String>[];

    if (nova != null) {
      if (nova == 1) {
        tags.add(l10n.foodQualityRealFoodTag);
      } else if (nova == 4) {
        tags.add(l10n.foodQualityUltraProcessedTag);
      } else {
        tags.add('NOVA $nova');
      }
    } else if (isPartialData) {
      tags.add(l10n.foodQualityPartialBadge);
    }

    if (tags.length >= 3) return tags;

    if (nsGrade != null && nsGrade.isNotEmpty) {
      tags.add('Nutri-Score ${nsGrade.toUpperCase()}');
    }

    if (tags.length >= 3) return tags;

    if (product.proteinPer100g >= 15) {
      tags.add(l10n.foodQualityHighProteinTag);
    }

    if (tags.length >= 3) return tags;

    if (product.additivesCount > 3) {
      tags.add(l10n.foodQualityAdditivesTag(product.additivesCount));
    }

    if (tags.length >= 3) return tags;

    final sugars = product.sugarsPer100g;
    if (sugars != null) {
      if (sugars > 10) {
        tags.add(l10n.foodQualityHighSugarTag);
      } else if (sugars >= 0 && sugars < 5) {
        tags.add(l10n.foodQualityLowSugarTag);
      }
    }

    if (tags.length >= 3) return tags;

    if (product.fiberPer100g > 3) {
      tags.add(l10n.foodQualityHighFiberTag);
    }

    if (tags.length >= 3) return tags;

    final salt = product.saltPer100g;
    if (salt != null && salt > 1.2) {
      tags.add(l10n.foodQualityHighSaltTag);
    }

    return tags.take(3).toList();
  }
}
