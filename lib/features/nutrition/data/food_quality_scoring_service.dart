import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../../../core/localization/app_translations.dart';
import '../../../core/models/app_models.dart';

enum FoodQualityTier { good, moderate, poor, unknown }

enum FoodQualityReasonKind { positive, negative, info }

enum AdditiveRiskLevel { benign, low, moderate, high, unclassified }

class FoodQualityReason {
  const FoodQualityReason({
    required this.label,
    required this.kind,
  });

  final String label;
  final FoodQualityReasonKind kind;
}

class AdditiveRiskEntry {
  const AdditiveRiskEntry({
    required this.code,
    required this.nameEs,
    required this.nameEn,
    required this.riskLevel,
    required this.source,
  });

  final String code;
  final String nameEs;
  final String nameEn;
  final AdditiveRiskLevel riskLevel;
  final String source;

  factory AdditiveRiskEntry.fromJson(Map<String, dynamic> json) {
    final riskName = (json['riskLevel'] ?? 'unclassified').toString().trim();
    final risk = switch (riskName) {
      'benign' => AdditiveRiskLevel.benign,
      'low' => AdditiveRiskLevel.low,
      'moderate' => AdditiveRiskLevel.moderate,
      'high' => AdditiveRiskLevel.high,
      _ => AdditiveRiskLevel.unclassified,
    };
    return AdditiveRiskEntry(
      code: (json['code'] ?? '').toString().trim().toUpperCase(),
      nameEs: (json['nameEs'] ?? '').toString().trim(),
      nameEn: (json['nameEn'] ?? '').toString().trim(),
      riskLevel: risk,
      source: (json['source'] ?? '').toString().trim(),
    );
  }
}

class AdditiveRiskMatch {
  const AdditiveRiskMatch({
    required this.code,
    required this.riskLevel,
    required this.penalty,
    this.entry,
  });

  final String code;
  final AdditiveRiskLevel riskLevel;
  final double penalty;
  final AdditiveRiskEntry? entry;
}

class AdditivesRiskCatalog {
  AdditivesRiskCatalog(Iterable<AdditiveRiskEntry> entries)
    : _byCode = {
        for (final entry in entries) entry.code.toUpperCase(): entry,
      };

  final Map<String, AdditiveRiskEntry> _byCode;

  static const assetPath = 'assets/data/additives_risk.json';

  static final AdditivesRiskCatalog defaultCatalog = AdditivesRiskCatalog(
    const [
      AdditiveRiskEntry(
        code: 'E300',
        nameEs: 'Ácido ascórbico (Vitamina C)',
        nameEn: 'Ascorbic acid (Vitamin C)',
        riskLevel: AdditiveRiskLevel.benign,
        source: 'EFSA ANS Panel (2015), EFSA Journal 2015;13(5):4087',
      ),
      AdditiveRiskEntry(
        code: 'E330',
        nameEs: 'Ácido cítrico',
        nameEn: 'Citric acid',
        riskLevel: AdditiveRiskLevel.benign,
        source: 'SCF (1991) / Commission Regulation (EU) No 231/2012',
      ),
      AdditiveRiskEntry(
        code: 'E322',
        nameEs: 'Lecitinas',
        nameEn: 'Lecithins',
        riskLevel: AdditiveRiskLevel.benign,
        source: 'EFSA ANS Panel (2017), EFSA Journal 2017;15(4):4742',
      ),
      AdditiveRiskEntry(
        code: 'E412',
        nameEs: 'Goma guar',
        nameEn: 'Guar gum',
        riskLevel: AdditiveRiskLevel.benign,
        source: 'EFSA ANS Panel (2017), EFSA Journal 2017;15(2):4669',
      ),
      AdditiveRiskEntry(
        code: 'E415',
        nameEs: 'Goma xantana',
        nameEn: 'Xanthan gum',
        riskLevel: AdditiveRiskLevel.benign,
        source: 'EFSA ANS Panel (2017), EFSA Journal 2017;15(7):4909',
      ),
      AdditiveRiskEntry(
        code: 'E440',
        nameEs: 'Pectinas',
        nameEn: 'Pectins',
        riskLevel: AdditiveRiskLevel.benign,
        source: 'EFSA ANS Panel (2017), EFSA Journal 2017;15(7):4866',
      ),
      AdditiveRiskEntry(
        code: 'E951',
        nameEs: 'Aspartamo',
        nameEn: 'Aspartame',
        riskLevel: AdditiveRiskLevel.low,
        source: 'EFSA ANS Panel (2013), EFSA Journal 2013;11(12):3496',
      ),
      AdditiveRiskEntry(
        code: 'E102',
        nameEs: 'Tartrazina',
        nameEn: 'Tartrazine',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'Regulation (EC) No 1333/2008, Annex V',
      ),
      AdditiveRiskEntry(
        code: 'E104',
        nameEs: 'Amarillo de quinoleína',
        nameEn: 'Quinoline Yellow',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'Regulation (EC) No 1333/2008, Annex V',
      ),
      AdditiveRiskEntry(
        code: 'E110',
        nameEs: 'Amarillo ocaso FCF',
        nameEn: 'Sunset Yellow FCF',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'Regulation (EC) No 1333/2008, Annex V',
      ),
      AdditiveRiskEntry(
        code: 'E122',
        nameEs: 'Azorrubina (Carmoisina)',
        nameEn: 'Azorubine (Carmoisine)',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'Regulation (EC) No 1333/2008, Annex V',
      ),
      AdditiveRiskEntry(
        code: 'E124',
        nameEs: 'Rojo cochinilla A (Ponceau 4R)',
        nameEn: 'Ponceau 4R',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'Regulation (EC) No 1333/2008, Annex V',
      ),
      AdditiveRiskEntry(
        code: 'E129',
        nameEs: 'Rojo Allura AC',
        nameEn: 'Allura Red AC',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'Regulation (EC) No 1333/2008, Annex V',
      ),
      AdditiveRiskEntry(
        code: 'E320',
        nameEs: 'BHA (Butilhidroxianisol)',
        nameEn: 'BHA (Butylated hydroxyanisole)',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'EFSA ANS Panel (2011), EFSA Journal 2011;9(10):2392',
      ),
      AdditiveRiskEntry(
        code: 'E321',
        nameEs: 'BHT (Butilhidroxitolueno)',
        nameEn: 'BHT (Butylated hydroxytoluene)',
        riskLevel: AdditiveRiskLevel.moderate,
        source: 'EFSA ANS Panel (2012), EFSA Journal 2012;10(3):2588',
      ),
      AdditiveRiskEntry(
        code: 'E171',
        nameEs: 'Dióxido de titanio',
        nameEn: 'Titanium dioxide',
        riskLevel: AdditiveRiskLevel.high,
        source:
            'EFSA FAF Panel (2021), EFSA Journal 2021;19(5):6585 & Commission Regulation (EU) 2022/63',
      ),
      AdditiveRiskEntry(
        code: 'E250',
        nameEs: 'Nitrito sódico',
        nameEn: 'Sodium nitrite',
        riskLevel: AdditiveRiskLevel.high,
        source: 'EFSA ANS Panel (2017), EFSA Journal 2017;15(6):4786',
      ),
      AdditiveRiskEntry(
        code: 'E252',
        nameEs: 'Nitrato potásico',
        nameEn: 'Potassium nitrate',
        riskLevel: AdditiveRiskLevel.high,
        source: 'EFSA ANS Panel (2017), EFSA Journal 2017;15(6):4787',
      ),
    ],
  );

  static AdditivesRiskCatalog fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! List) {
      return AdditivesRiskCatalog(const []);
    }
    return AdditivesRiskCatalog(
      decoded
          .whereType<Map>()
          .map((item) => AdditiveRiskEntry.fromJson(Map<String, dynamic>.from(item))),
    );
  }

  static Future<AdditivesRiskCatalog> loadFromAsset([AssetBundle? bundle]) async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    return fromJsonString(raw);
  }

  List<AdditiveRiskEntry> get entries => _byCode.values.toList();

  AdditiveRiskEntry? lookup(String tagOrCode) {
    final normalized = normalizeAdditiveCode(tagOrCode);
    if (normalized.isEmpty) return null;
    final exact = _byCode[normalized];
    if (exact != null) return exact;
    final baseMatch = RegExp(r'^(E\d+)').firstMatch(normalized);
    if (baseMatch != null) {
      return _byCode[baseMatch.group(1)!];
    }
    return null;
  }

  static String normalizeAdditiveCode(String raw) {
    var clean = raw.trim().toUpperCase();
    final colonIdx = clean.indexOf(':');
    if (colonIdx >= 0 && colonIdx + 1 < clean.length) {
      clean = clean.substring(colonIdx + 1).trim();
    }
    final eMatch = RegExp(r'^(E\d+[A-Z]?)').firstMatch(clean);
    if (eMatch != null) {
      return eMatch.group(1)!;
    }
    return clean;
  }
}

class FoodScoreConfig {
  const FoodScoreConfig({
    this.nutritionalWeight = 0.60,
    this.processingWeight = 0.25,
    this.additivesWeight = 0.15,
    this.minScore = 1.0,
    this.maxScore = 9.8,
    this.partialDataMaxScore = 8.5,
    this.curveExponent = 1.38,
    this.nutriScorePoints = const {
      'a': 100.0,
      'b': 80.0,
      'c': 55.0,
      'd': 30.0,
      'e': 10.0,
    },
    this.insufficientNutritionalPoints = 50.0,
    this.novaPoints = const {
      1: 100.0,
      2: 85.0,
      3: 65.0,
      4: 25.0,
    },
    this.unknownNovaPoints = 60.0,
    this.benignAdditivePenalty = 0.0,
    this.lowRiskAdditivePenalty = 5.0,
    this.moderateRiskAdditivePenalty = 15.0,
    this.highRiskAdditivePenalty = 40.0,
    this.unclassifiedAdditivePenalty = 5.0,
    this.fitnessCleanProteinMinShare = 0.25,
    this.fitnessCleanProteinMaxSugarsG = 5.0,
    this.fitnessCleanProteinMaxSatFatG = 3.0,
    this.fitnessCleanProteinNova4MinScore = 40.0,
    this.fitnessCleanProteinScoreBonus = 0.5,
  });

  final double nutritionalWeight;
  final double processingWeight;
  final double additivesWeight;
  final double minScore;
  final double maxScore;
  final double partialDataMaxScore;
  final double curveExponent;
  final Map<String, double> nutriScorePoints;
  final double insufficientNutritionalPoints;
  final Map<int, double> novaPoints;
  final double unknownNovaPoints;
  final double benignAdditivePenalty;
  final double lowRiskAdditivePenalty;
  final double moderateRiskAdditivePenalty;
  final double highRiskAdditivePenalty;
  final double unclassifiedAdditivePenalty;
  final double fitnessCleanProteinMinShare;
  final double fitnessCleanProteinMaxSugarsG;
  final double fitnessCleanProteinMaxSatFatG;
  final double fitnessCleanProteinNova4MinScore;
  final double fitnessCleanProteinScoreBonus;

  double penaltyForRisk(AdditiveRiskLevel risk) => switch (risk) {
    AdditiveRiskLevel.benign => benignAdditivePenalty,
    AdditiveRiskLevel.low => lowRiskAdditivePenalty,
    AdditiveRiskLevel.moderate => moderateRiskAdditivePenalty,
    AdditiveRiskLevel.high => highRiskAdditivePenalty,
    AdditiveRiskLevel.unclassified => unclassifiedAdditivePenalty,
  };
}

class NutritionalComponent {
  const NutritionalComponent({
    required this.score,
    required this.grade,
    required this.isEstimated,
    required this.hasInsufficientData,
    this.estimatedPoints,
  });

  final double score;
  final String? grade;
  final bool isEstimated;
  final bool hasInsufficientData;
  final int? estimatedPoints;

  NutritionalComponent copyWith({
    double? score,
    String? grade,
    bool? isEstimated,
    bool? hasInsufficientData,
    int? estimatedPoints,
  }) {
    return NutritionalComponent(
      score: score ?? this.score,
      grade: grade ?? this.grade,
      isEstimated: isEstimated ?? this.isEstimated,
      hasInsufficientData: hasInsufficientData ?? this.hasInsufficientData,
      estimatedPoints: estimatedPoints ?? this.estimatedPoints,
    );
  }
}

class ProcessingComponent {
  const ProcessingComponent({
    required this.score,
    required this.novaGroup,
    required this.isUnknown,
  });

  final double score;
  final int? novaGroup;
  final bool isUnknown;

  ProcessingComponent copyWith({
    double? score,
    int? novaGroup,
    bool? isUnknown,
  }) {
    return ProcessingComponent(
      score: score ?? this.score,
      novaGroup: novaGroup ?? this.novaGroup,
      isUnknown: isUnknown ?? this.isUnknown,
    );
  }
}

class AdditivesComponent {
  const AdditivesComponent({
    required this.score,
    required this.count,
    this.matches = const [],
    this.unclassifiedCount = 0,
  });

  final double score;
  final int count;
  final List<AdditiveRiskMatch> matches;
  final int unclassifiedCount;
}

class FitnessAdjustment {
  const FitnessAdjustment({
    required this.nutritional,
    required this.processing,
    required this.scoreBonus,
    required this.gradeSteppedUp,
    required this.cleanProteinApplied,
    required this.nova4FloorApplied,
  });

  final NutritionalComponent nutritional;
  final ProcessingComponent processing;
  final double scoreBonus;
  final bool gradeSteppedUp;
  final bool cleanProteinApplied;
  final bool nova4FloorApplied;
}

class FoodQualityResult {
  const FoodQualityResult({
    required this.hasEnoughData,
    this.isPartialData = false,
    this.isEstimated = false,
    this.score,
    this.tier = FoodQualityTier.unknown,
    this.tags = const [],
    this.reasons = const [],
    this.nutritionalComponent,
    this.processingComponent,
    this.additivesComponent,
    this.fitnessAdjustment,
  });

  final bool hasEnoughData;
  final bool isPartialData;
  final bool isEstimated;
  final double? score;
  final FoodQualityTier tier;
  final List<String> tags;
  final List<FoodQualityReason> reasons;
  final NutritionalComponent? nutritionalComponent;
  final ProcessingComponent? processingComponent;
  final AdditivesComponent? additivesComponent;
  final FitnessAdjustment? fitnessAdjustment;
}

class FoodQualityScoringService {
  const FoodQualityScoringService({
    this.config = const FoodScoreConfig(),
    AdditivesRiskCatalog? additivesCatalog,
  }) : _additivesCatalog = additivesCatalog;

  final FoodScoreConfig config;
  final AdditivesRiskCatalog? _additivesCatalog;

  AdditivesRiskCatalog get _catalog =>
      _additivesCatalog ?? AdditivesRiskCatalog.defaultCatalog;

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

    final hasOfficialNs = _normalizeGrade(product.nutriscoreGrade) != null;
    final hasNova = product.novaGroup != null &&
        product.novaGroup! >= 1 &&
        product.novaGroup! <= 4;

    if (!hasNova && !hasOfficialNs && !_hasMacroProfile(product)) {
      return const FoodQualityResult(hasEnoughData: false);
    }

    final baseNutrition = evaluateNutritionalComponent(product, config);
    final baseProcessing = evaluateProcessingComponent(product, config);
    final additives = evaluateAdditivesComponent(product, config, _catalog);
    final fitness = evaluateFitnessAdjustment(
      product: product,
      mode: mode,
      nutritional: baseNutrition,
      processing: baseProcessing,
      config: config,
    );

    final effectiveNutrition = fitness.nutritional;
    final effectiveProcessing = fitness.processing;
    final isPartialData =
        baseProcessing.isUnknown ||
        !hasOfficialNs ||
        baseNutrition.hasInsufficientData;

    final weightedPercent =
        (config.nutritionalWeight * effectiveNutrition.score) +
        (config.processingWeight * effectiveProcessing.score) +
        (config.additivesWeight * additives.score);

    final normalizedRatio = (weightedPercent / 100.0).clamp(0.0, 1.0);
    final curvedScore =
        config.minScore +
        (config.maxScore - config.minScore) *
            pow(normalizedRatio, config.curveExponent).toDouble();

    final withBonus = curvedScore + fitness.scoreBonus;
    final capped = isPartialData
        ? min(withBonus, config.partialDataMaxScore)
        : withBonus;
    final finalScore = double.parse(
      capped.clamp(config.minScore, config.maxScore).toStringAsFixed(1),
    );

    final tier = finalScore >= 7.0
        ? FoodQualityTier.good
        : finalScore >= 4.5
        ? FoodQualityTier.moderate
        : FoodQualityTier.poor;

    final reasons = _buildReasons(
      product: product,
      mode: mode,
      baseNutrition: baseNutrition,
      effectiveNutrition: effectiveNutrition,
      processing: effectiveProcessing,
      additives: additives,
      fitness: fitness,
      isPartialData: isPartialData,
      l10n: l10n,
    );

    final tags = _buildTags(
      product: product,
      nutrition: effectiveNutrition,
      processing: effectiveProcessing,
      additives: additives,
      isPartialData: isPartialData,
      l10n: l10n,
    );

    return FoodQualityResult(
      hasEnoughData: true,
      isPartialData: isPartialData,
      isEstimated: baseNutrition.isEstimated,
      score: finalScore,
      tier: tier,
      tags: tags,
      reasons: reasons,
      nutritionalComponent: effectiveNutrition,
      processingComponent: effectiveProcessing,
      additivesComponent: additives,
      fitnessAdjustment: fitness,
    );
  }

  static NutritionalComponent evaluateNutritionalComponent(
    FoodProduct product,
    FoodScoreConfig config,
  ) {
    final officialGrade = _normalizeGrade(product.nutriscoreGrade);
    if (officialGrade != null) {
      return NutritionalComponent(
        score: config.nutriScorePoints[officialGrade]!,
        grade: officialGrade,
        isEstimated: false,
        hasInsufficientData: false,
      );
    }

    final estimated = estimateNutriScore2023(product);
    if (estimated == null) {
      return NutritionalComponent(
        score: config.insufficientNutritionalPoints,
        grade: null,
        isEstimated: false,
        hasInsufficientData: true,
      );
    }

    return NutritionalComponent(
      score: config.nutriScorePoints[estimated.grade]!,
      grade: estimated.grade,
      isEstimated: true,
      hasInsufficientData: false,
      estimatedPoints: estimated.points,
    );
  }

  static ProcessingComponent evaluateProcessingComponent(
    FoodProduct product,
    FoodScoreConfig config,
  ) {
    final nova = product.novaGroup;
    final points = nova == null ? null : config.novaPoints[nova];
    if (points == null) {
      return ProcessingComponent(
        score: config.unknownNovaPoints,
        novaGroup: null,
        isUnknown: true,
      );
    }
    return ProcessingComponent(
      score: points,
      novaGroup: nova,
      isUnknown: false,
    );
  }

  static AdditivesComponent evaluateAdditivesComponent(
    FoodProduct product,
    FoodScoreConfig config,
    AdditivesRiskCatalog catalog,
  ) {
    final matches = <AdditiveRiskMatch>[];
    var totalPenalty = 0.0;
    var unclassified = 0;

    for (final rawTag in product.additiveTags) {
      final entry = catalog.lookup(rawTag);
      final risk = entry?.riskLevel ?? AdditiveRiskLevel.unclassified;
      if (risk == AdditiveRiskLevel.unclassified) {
        unclassified++;
      }
      final penalty = config.penaltyForRisk(risk);
      totalPenalty += penalty;
      matches.add(
        AdditiveRiskMatch(
          code: entry?.code ?? AdditivesRiskCatalog.normalizeAdditiveCode(rawTag),
          riskLevel: risk,
          penalty: penalty,
          entry: entry,
        ),
      );
    }

    final extraCount = max(0, product.additivesCount - product.additiveTags.length);
    if (extraCount > 0) {
      unclassified += extraCount;
      totalPenalty += extraCount * config.unclassifiedAdditivePenalty;
    }

    final totalCount = max(product.additivesCount, matches.length);
    final score = max(0.0, 100.0 - totalPenalty);
    return AdditivesComponent(
      score: score,
      count: totalCount,
      matches: matches,
      unclassifiedCount: unclassified,
    );
  }

  static FitnessAdjustment evaluateFitnessAdjustment({
    required FoodProduct product,
    required FoodScoringMode mode,
    required NutritionalComponent nutritional,
    required ProcessingComponent processing,
    required FoodScoreConfig config,
  }) {
    if (mode != FoodScoringMode.fitness) {
      return FitnessAdjustment(
        nutritional: nutritional,
        processing: processing,
        scoreBonus: 0.0,
        gradeSteppedUp: false,
        cleanProteinApplied: false,
        nova4FloorApplied: false,
      );
    }

    var nextNutrition = nutritional;
    var nextProcessing = processing;
    var gradeSteppedUp = false;

    // Adjustment (1): NOVA <= 2 with Nutri-Score C or D steps up one grade.
    final grade = nutritional.grade;
    if (!processing.isUnknown &&
        processing.novaGroup != null &&
        processing.novaGroup! <= 2 &&
        (grade == 'c' || grade == 'd')) {
      final upgradedGrade = grade == 'd' ? 'c' : 'b';
      nextNutrition = nutritional.copyWith(
        grade: upgradedGrade,
        score: config.nutriScorePoints[upgradedGrade]!,
      );
      gradeSteppedUp = true;
    }

    // Adjustment (2): Clean high-protein profile
    // (protein >= 25% of energy, sugars <= 5g, saturated fat <= 3g).
    final cleanProtein = isCleanProteinProfile(product, config);
    var nova4FloorApplied = false;
    var bonus = 0.0;

    if (cleanProtein) {
      if (processing.novaGroup == 4 &&
          processing.score < config.fitnessCleanProteinNova4MinScore) {
        nextProcessing = processing.copyWith(
          score: config.fitnessCleanProteinNova4MinScore,
        );
        nova4FloorApplied = true;
      }
      final effectiveGrade = nextNutrition.grade;
      if (effectiveGrade == 'a' ||
          effectiveGrade == 'b' ||
          effectiveGrade == 'c') {
        bonus = config.fitnessCleanProteinScoreBonus;
      }
    }

    return FitnessAdjustment(
      nutritional: nextNutrition,
      processing: nextProcessing,
      scoreBonus: bonus,
      gradeSteppedUp: gradeSteppedUp,
      cleanProteinApplied: cleanProtein,
      nova4FloorApplied: nova4FloorApplied,
    );
  }

  static bool isCleanProteinProfile(
    FoodProduct product, [
    FoodScoreConfig config = const FoodScoreConfig(),
  ]) {
    final kcal = product.caloriesPer100g;
    final sugars = product.sugarsPer100g;
    final satFat = product.saturatedFatPer100g;
    if (kcal <= 0 || sugars == null || satFat == null) {
      return false;
    }
    final proteinShare = (product.proteinPer100g * 4.0) / kcal;
    return proteinShare >= config.fitnessCleanProteinMinShare &&
        sugars <= config.fitnessCleanProteinMaxSugarsG &&
        satFat <= config.fitnessCleanProteinMaxSatFatG;
  }

  /// Estimates the 2023 Nutri-Score for general foods (per 100 g), treating
  /// fruit/vegetables/legumes as 0 points when unknown. Returns `null`
  /// ("datos insuficientes") for beverages, added fats/oils, cheeses, or
  /// when sugars/salt/saturated fat are unknown (`null`).
  static ({String grade, int points})? estimateNutriScore2023(
    FoodProduct product,
  ) {
    if (_isExcludedFromGeneralNutriScore(product)) {
      return null;
    }
    final sugars = product.sugarsPer100g;
    final satFat = product.saturatedFatPer100g;
    final salt = product.saltPer100g;
    if (sugars == null || satFat == null || salt == null) {
      return null;
    }

    final energyKj = product.caloriesPer100g * 4.184;
    final energyPts = _pointsFromUpperBounds(
      energyKj,
      const [335, 670, 1005, 1340, 1675, 2010, 2345, 2680, 3015, 3350],
    );
    final sugarsPts = _pointsFromUpperBounds(
      sugars,
      const [
        3.4,
        6.8,
        10.0,
        14.0,
        17.0,
        20.0,
        24.0,
        27.0,
        31.0,
        34.0,
        37.0,
        41.0,
        44.0,
        48.0,
        51.0,
      ],
    );
    final satFatPts = _pointsFromUpperBounds(
      satFat,
      const [1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0],
    );
    final saltPts = _pointsFromUpperBounds(
      salt,
      const [
        0.2,
        0.4,
        0.6,
        0.8,
        1.0,
        1.2,
        1.5,
        1.7,
        1.9,
        2.1,
        2.4,
        2.6,
        2.8,
        3.1,
        3.3,
        3.5,
        3.7,
        4.0,
        4.2,
        4.4,
      ],
    );

    final negativePoints = energyPts + sugarsPts + satFatPts + saltPts;
    const fruitVegLegumePoints = 0; // Per spec: 0 when unknown.
    final fiberPts = _pointsFromUpperBounds(
      product.fiberPer100g,
      const [3.0, 4.9, 6.9, 8.9, 10.9],
    );
    final proteinPts = _pointsFromUpperBounds(
      product.proteinPer100g,
      const [2.4, 3.6, 4.8, 6.0, 7.2, 8.4, 9.6],
    );

    // 2023 rule: if N >= 11, protein points cannot be subtracted.
    final positivePoints = negativePoints >= 11
        ? fruitVegLegumePoints + fiberPts
        : fruitVegLegumePoints + fiberPts + proteinPts;

    final totalScore = negativePoints - positivePoints;
    final grade = totalScore <= 0
        ? 'a'
        : totalScore <= 2
        ? 'b'
        : totalScore <= 10
        ? 'c'
        : totalScore <= 18
        ? 'd'
        : 'e';
    return (grade: grade, points: totalScore);
  }

  static int _pointsFromUpperBounds(double value, List<double> upperBounds) {
    for (var i = 0; i < upperBounds.length; i++) {
      if (value <= upperBounds[i]) {
        return i;
      }
    }
    return upperBounds.length;
  }

  static bool _isExcludedFromGeneralNutriScore(FoodProduct product) {
    for (final rawTag in product.categoryTags) {
      final tag = rawTag.trim().toLowerCase();
      if (_excludedCategoryFragments.any(tag.contains)) {
        return true;
      }
    }
    final label = product.servingLabel.trim().toLowerCase();
    if (RegExp(r'\bml\b').hasMatch(label) && product.categoryTags.isEmpty) {
      // Explicit liquid serving unit without general-food category context.
      return product.name.toLowerCase().contains('leche') ||
          product.name.toLowerCase().contains('milk') ||
          product.name.toLowerCase().contains('zumo') ||
          product.name.toLowerCase().contains('juice') ||
          product.name.toLowerCase().contains('refresco') ||
          product.name.toLowerCase().contains('soda') ||
          product.name.toLowerCase().contains('bebida') ||
          product.name.toLowerCase().contains('drink');
    }
    return false;
  }

  static const _excludedCategoryFragments = <String>[
    'beverages',
    'drinks',
    'waters',
    'sodas',
    'fruit-juices',
    'juices',
    'teas',
    'coffees',
    'plant-based-beverages',
    'milk',
    'bebidas',
    'fats',
    'oils',
    'vegetable-oils',
    'olive-oils',
    'butter',
    'margarine',
    'aceites',
    'grasas',
    'mantequilla',
    'cheeses',
    'quesos',
    'cheese',
  ];

  static String? _normalizeGrade(String? grade) {
    final g = grade?.toLowerCase().trim();
    if (g == null || g.isEmpty) return null;
    if (const {'a', 'b', 'c', 'd', 'e'}.contains(g)) {
      return g;
    }
    return null;
  }

  static bool _hasMacroProfile(FoodProduct product) {
    return product.caloriesPer100g > 0 ||
        product.proteinPer100g > 0 ||
        product.carbsPer100g > 0 ||
        product.fatPer100g > 0 ||
        product.fiberPer100g > 0 ||
        (product.sugarsPer100g ?? 0) > 0 ||
        (product.saltPer100g ?? 0) > 0 ||
        (product.saturatedFatPer100g ?? 0) > 0;
  }

  /// Generates independent positive, negative-to-watch, and informational
  /// reasons using Regulation (EC) No 1924/2006 nutrition claim thresholds.
  /// Never subtracts points numerically for sugar, salt, saturated fat, or fiber.
  List<FoodQualityReason> _buildReasons({
    required FoodProduct product,
    required FoodScoringMode mode,
    required NutritionalComponent baseNutrition,
    required NutritionalComponent effectiveNutrition,
    required ProcessingComponent processing,
    required AdditivesComponent additives,
    required FitnessAdjustment fitness,
    required bool isPartialData,
    required AppTranslations l10n,
  }) {
    final positives = <({double weight, String label})>[];
    final negatives = <({double weight, String label})>[];
    final infos = <FoodQualityReason>[];

    final effectiveGrade = effectiveNutrition.grade;
    if (effectiveGrade != null) {
      if (effectiveGrade == 'a' || effectiveGrade == 'b') {
        positives.add((
          weight: effectiveGrade == 'a' ? 2.5 : 1.5,
          label: baseNutrition.isEstimated
              ? l10n.foodReasonNutriScoreEstimatedGrade(
                  effectiveGrade.toUpperCase(),
                )
              : l10n.foodReasonNutriScoreGood(effectiveGrade.toUpperCase()),
        ));
      } else if (effectiveGrade == 'd' || effectiveGrade == 'e') {
        negatives.add((
          weight: effectiveGrade == 'e' ? 2.5 : 1.5,
          label: l10n.foodReasonNutriScoreLow(effectiveGrade.toUpperCase()),
        ));
      }
    }

    // NOVA reasons
    final cleanProteinProfile =
        fitness.cleanProteinApplied || isCleanProteinProfile(product, config);
    switch (processing.novaGroup) {
      case 1:
        positives.add((weight: 2.0, label: l10n.foodReasonRealFood));
      case 3:
        negatives.add((weight: 0.9, label: l10n.foodReasonProcessedNova3));
      case 4:
        negatives.add((
          weight: cleanProteinProfile ? 1.1 : 2.0,
          label: cleanProteinProfile
              ? l10n.foodReasonUltraProcessedClean
              : l10n.foodReasonUltraProcessed,
        ));
    }

    // Regulation (EC) No 1924/2006 thresholds for claims/reasons
    final kcal = product.caloriesPer100g;
    final protein = product.proteinPer100g;
    final proteinShare = kcal > 0 ? (protein * 4.0) / kcal : 0.0;
    final sugar = product.sugarsPer100g;
    final salt = product.saltPer100g;
    final satFat = product.saturatedFatPer100g;
    final fiber = product.fiberPer100g;

    if (cleanProteinProfile) {
      positives.add((
        weight: 1.8,
        label: l10n.foodReasonHighLeanProtein(protein.round()),
      ));
    } else if (kcal > 0 && proteinShare >= 0.20) {
      positives.add((
        weight: 1.2,
        label: l10n.foodReasonHighProtein(protein.round()),
      ));
    }

    if (mode == FoodScoringMode.fitness && fitness.scoreBonus > 0) {
      positives.add((weight: 1.9, label: l10n.foodReasonFitnessProteinBoost));
      positives.add((weight: 1.6, label: l10n.foodReasonFitnessCleanFuel));
    } else if (mode == FoodScoringMode.fitness && fitness.gradeSteppedUp) {
      positives.add((weight: 1.4, label: l10n.foodReasonFitnessCleanFuel));
    }

    if (sugar != null) {
      if (_hasMacroProfile(product) && sugar <= 5.0) {
        positives.add((weight: 0.9, label: l10n.foodReasonLowSugar));
      } else if (sugar > 15.0) {
        negatives.add((weight: 2.1, label: l10n.foodReasonHighSugar));
      } else if (sugar > 5.0) {
        negatives.add((weight: 1.0, label: l10n.foodReasonModerateSugar));
      }
    }

    // Reg. (EC) 1924/2006 High fibre: >= 6 g/100 g or >= 3 g/100 kcal
    if (fiber >= 6.0 || (kcal > 0 && (fiber * 100.0 / kcal) >= 3.0)) {
      positives.add((weight: 1.1, label: l10n.foodReasonHighFiber));
    }

    if (salt != null) {
      if (salt > 1.5) {
        negatives.add((weight: 1.6, label: l10n.foodReasonHighSalt));
      } else if (salt > 1.2) {
        negatives.add((weight: 0.9, label: l10n.foodReasonModerateSalt));
      }
    }

    if (satFat != null && satFat > 5.0) {
      final suppressForWholeFoodFitness =
          mode == FoodScoringMode.fitness &&
          processing.novaGroup != null &&
          processing.novaGroup! <= 2;
      if (!suppressForWholeFoodFitness) {
        negatives.add((weight: 1.3, label: l10n.foodReasonHighSatFat));
      }
    }

    if (additives.score < 100.0 && additives.count > 0) {
      negatives.add((
        weight: ((100.0 - additives.score) / 25.0).clamp(0.4, 2.2),
        label: l10n.foodReasonAdditives(additives.count),
      ));
    }

    // Partial / estimated notices
    if (processing.isUnknown && baseNutrition.hasInsufficientData) {
      infos.add(
        FoodQualityReason(
          label: l10n.foodReasonPartialNoNovaNoNs,
          kind: FoodQualityReasonKind.info,
        ),
      );
    } else if (processing.isUnknown) {
      infos.add(
        FoodQualityReason(
          label: l10n.foodReasonPartialNoNova,
          kind: FoodQualityReasonKind.info,
        ),
      );
    } else if (baseNutrition.hasInsufficientData) {
      infos.add(
        FoodQualityReason(
          label: l10n.foodReasonNutriScoreEstimatedInsufficient,
          kind: FoodQualityReasonKind.info,
        ),
      );
    } else if (isPartialData && baseNutrition.isEstimated && effectiveGrade != null) {
      infos.add(
        FoodQualityReason(
          label: l10n.foodReasonNutriScoreEstimatedGrade(
            effectiveGrade.toUpperCase(),
          ),
          kind: FoodQualityReasonKind.info,
        ),
      );
    }

    final sortedPos = [...positives]
      ..sort((a, b) => b.weight.compareTo(a.weight));
    final sortedNeg = [...negatives]
      ..sort((a, b) => b.weight.compareTo(a.weight));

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
      final remaining =
          <({double weight, String label, FoodQualityReasonKind kind})>[
            for (final p in sortedPos.skip(2))
              (
                weight: p.weight,
                label: p.label,
                kind: FoodQualityReasonKind.positive,
              ),
            for (final n in sortedNeg.skip(2))
              (
                weight: n.weight,
                label: n.label,
                kind: FoodQualityReasonKind.negative,
              ),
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

  List<String> _buildTags({
    required FoodProduct product,
    required NutritionalComponent nutrition,
    required ProcessingComponent processing,
    required AdditivesComponent additives,
    required bool isPartialData,
    required AppTranslations l10n,
  }) {
    final tags = <String>[];

    if (processing.novaGroup != null) {
      if (processing.novaGroup == 1) {
        tags.add(l10n.foodQualityRealFoodTag);
      } else if (processing.novaGroup == 4) {
        tags.add(l10n.foodQualityUltraProcessedTag);
      } else {
        tags.add('NOVA ${processing.novaGroup}');
      }
    } else if (isPartialData) {
      tags.add(l10n.foodQualityPartialBadge);
    }

    if (tags.length >= 3) return tags;

    if (nutrition.grade != null && nutrition.grade!.isNotEmpty) {
      tags.add('Nutri-Score ${nutrition.grade!.toUpperCase()}');
    }

    if (tags.length >= 3) return tags;

    final kcal = product.caloriesPer100g;
    final proteinShare = kcal > 0 ? (product.proteinPer100g * 4.0) / kcal : 0.0;
    if ((kcal > 0 && proteinShare >= 0.20) || product.proteinPer100g >= 15) {
      tags.add(l10n.foodQualityHighProteinTag);
    }

    if (tags.length >= 3) return tags;

    if (additives.count > 3) {
      tags.add(l10n.foodQualityAdditivesTag(additives.count));
    }

    if (tags.length >= 3) return tags;

    final sugars = product.sugarsPer100g;
    if (sugars != null) {
      if (sugars > 10) {
        tags.add(l10n.foodQualityHighSugarTag);
      } else if (sugars >= 0 && sugars <= 5 && _hasMacroProfile(product)) {
        tags.add(l10n.foodQualityLowSugarTag);
      }
    }

    if (tags.length >= 3) return tags;

    if (product.fiberPer100g >= 6 ||
        (kcal > 0 && (product.fiberPer100g * 100.0 / kcal) >= 3.0)) {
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
