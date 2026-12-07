import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../models/app_models.dart';

/// Shared locale-aware number, weight, volume, and hydration formatting backed
/// by `package:intl` [NumberFormat].
double _normalizeSignedZero(num value, int decimals) {
  final asDouble = value.toDouble();
  if (!asDouble.isFinite) return 0.0;
  final factor = math.pow(10, decimals < 0 ? 0 : decimals).toDouble();
  final rounded = (asDouble * factor).round() / factor;
  return rounded == 0 ? 0.0 : asDouble;
}

String formatLocaleDecimal(
  num value, {
  int decimals = 1,
  bool trimTrailingZero = false,
  bool isEnglish = false,
  bool useGrouping = false,
}) {
  final safeValue = _normalizeSignedZero(value, decimals);
  final locale = isEnglish ? 'en_US' : 'es_ES';
  if (useGrouping) {
    final formatter = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: decimals,
    );
    var out = formatter.format(safeValue);
    if (trimTrailingZero && decimals > 0) {
      final decSep = isEnglish ? '.' : ',';
      out = out.replaceFirst(RegExp('${RegExp.escape(decSep)}?0+\$'), '');
    }
    return out;
  }
  final pattern = decimals <= 0
      ? '0'
      : (trimTrailingZero
          ? '0.${'#' * decimals}'
          : '0.${'0' * decimals}');
  return NumberFormat(pattern, locale).format(safeValue);
}

/// Formats a numeric value using locale decimal separator while stripping
/// redundant trailing zeroes.
String formatCompactLocaleNumber(
  num value, {
  int decimals = 1,
  bool isEnglish = false,
}) {
  return formatLocaleDecimal(
    value,
    decimals: decimals,
    trimTrailingZero: true,
    isEnglish: isEnglish,
  );
}

/// Formats an integer with locale-appropriate thousands separators.
String formatGroupedInt(
  int value, {
  bool isEnglish = false,
}) {
  final locale = isEnglish ? 'en_US' : 'es_ES';
  return NumberFormat.decimalPattern(locale).format(value);
}

/// Formats weight in kg with localized decimal separator.
String formatWeightKg(
  double weightKg, {
  bool isEnglish = false,
  int decimals = 1,
  bool trimWhole = true,
}) {
  final numStr = formatLocaleDecimal(
    weightKg,
    decimals: decimals,
    trimTrailingZero: trimWhole,
    isEnglish: isEnglish,
  );
  return '$numStr kg';
}

/// Formats a canonical weight stored in kg using the user's preferred [WeightUnit].
String formatWeightWithUnit(
  double weightKg, {
  WeightUnit unit = WeightUnit.kg,
  bool isEnglish = false,
  int decimals = 1,
  bool trimWhole = true,
}) {
  final converted = unit.fromKg(weightKg);
  final numStr = formatLocaleDecimal(
    converted,
    decimals: decimals,
    trimTrailingZero: trimWhole,
    isEnglish: isEnglish,
  );
  return '$numStr ${unit.symbol}';
}

/// Formats a signed weight delta (e.g. `+0,4 kg`, `-0,6 kg`, `0,0 kg`),
/// ensuring zero-rounded deltas never display `-0,0`.
String formatSignedWeightDelta(
  double deltaKg, {
  WeightUnit unit = WeightUnit.kg,
  bool isEnglish = false,
  int decimals = 1,
}) {
  final converted = unit.fromKg(deltaKg);
  final safeValue = _normalizeSignedZero(converted, decimals);
  final prefix = safeValue > 0 ? '+' : '';
  final numStr = formatLocaleDecimal(
    safeValue,
    decimals: decimals,
    isEnglish: isEnglish,
  );
  return '$prefix$numStr ${unit.symbol}';
}

/// Formats training volume consistently (`k kg` from 1,000 kg upward).
String formatVolumeCompact(
  double volumeKg, {
  bool isEnglish = false,
}) {
  final absKg = volumeKg.abs();
  if (absKg >= 1000) {
    final valueStr = formatLocaleDecimal(
      volumeKg / 1000.0,
      decimals: 1,
      isEnglish: isEnglish,
    );
    return '${valueStr}k kg';
  }
  return '${volumeKg.round()} kg';
}

/// Formats a hydration volume stored in milliliters cleanly in liters
/// (`0,0 L`, `1,25 L`, `3,6 L` in `es`; `0.0 L`, `1.25 L`, `3.6 L` in `en`).
String formatWaterLitersNumber(int ml, {bool isEnglish = false}) {
  final locale = isEnglish ? 'en_US' : 'es_ES';
  if (ml <= 0) {
    return '${NumberFormat('0.0', locale).format(0)} L';
  }
  return '${NumberFormat('0.0#', locale).format(ml / 1000.0)} L';
}

/// Normalizes and translates common product serving labels (e.g. from Open
/// Food Facts `"1 portion (100 g)"`) so UI chips never mix English and Spanish.
String formatServingLabel(
  String rawLabel, {
  double fallbackGrams = 100,
  bool isEnglish = false,
}) {
  final trimmed = rawLabel.trim();
  if (trimmed.isEmpty) {
    final safeGrams = fallbackGrams > 0 ? fallbackGrams : 100;
    return '${formatCompactLocaleNumber(safeGrams, isEnglish: isEnglish)} g';
  }

  final replacements = isEnglish
      ? const <String, String>{
          'porciones': 'portions',
          'porción': 'portion',
          'porcion': 'portion',
          'raciones': 'servings',
          'ración': 'serving',
          'racion': 'serving',
          'lonchas': 'slices',
          'loncha': 'slice',
          'piezas': 'pieces',
          'pieza': 'piece',
          'unidades': 'units',
          'unidad': 'unit',
          'cucharadas': 'tablespoons',
          'cucharada': 'tablespoon',
          'cucharaditas': 'teaspoons',
          'cucharadita': 'teaspoon',
          'tazas': 'cups',
          'taza': 'cup',
          'botellas': 'bottles',
          'botella': 'bottle',
          'latas': 'cans',
          'lata': 'can',
          'barritas': 'bars',
          'barrita': 'bar',
          'envases': 'packs',
          'envase': 'pack',
          'bolsas': 'bags',
          'bolsa': 'bag',
          'sobres': 'sachets',
          'sobre': 'sachet',
        }
      : const <String, String>{
          'portions': 'porciones',
          'portion': 'porción',
          'servings': 'raciones',
          'serving': 'ración',
          'slices': 'lonchas',
          'slice': 'loncha',
          'pieces': 'piezas',
          'piece': 'pieza',
          'units': 'unidades',
          'unit': 'unidad',
          'tablespoons': 'cucharadas',
          'tablespoon': 'cucharada',
          'teaspoons': 'cucharaditas',
          'teaspoon': 'cucharadita',
          'cups': 'tazas',
          'cup': 'taza',
          'bottles': 'botellas',
          'bottle': 'botella',
          'cans': 'latas',
          'can': 'lata',
          'bars': 'barritas',
          'bar': 'barrita',
          'packs': 'envases',
          'pack': 'envase',
          'bags': 'bolsas',
          'bag': 'bolsa',
          'sachets': 'sobres',
          'sachet': 'sobre',
        };

  var localized = trimmed;
  for (final entry in replacements.entries) {
    localized = localized.replaceAllMapped(
      RegExp('\\b${RegExp.escape(entry.key)}\\b', caseSensitive: false),
      (match) {
        final original = match.group(0) ?? '';
        final replacement = entry.value;
        if (original.isNotEmpty &&
            original[0] == original[0].toUpperCase() &&
            original[0] != original[0].toLowerCase()) {
          return '${replacement[0].toUpperCase()}${replacement.substring(1)}';
        }
        return replacement;
      },
    );
  }
  return localized;
}
