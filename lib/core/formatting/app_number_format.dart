import 'package:intl/intl.dart';

/// Shared locale-aware number, weight, volume, and hydration formatting backed
/// by `package:intl` [NumberFormat].
String formatLocaleDecimal(
  num value, {
  int decimals = 1,
  bool trimTrailingZero = false,
  bool isEnglish = false,
  bool useGrouping = false,
}) {
  final locale = isEnglish ? 'en_US' : 'es_ES';
  if (useGrouping) {
    final formatter = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: decimals,
    );
    var out = formatter.format(value);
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
  return NumberFormat(pattern, locale).format(value);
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
