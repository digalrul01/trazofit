/// Shared locale-aware number, weight, volume, and hydration formatting.
String formatLocaleDecimal(
  num value, {
  int decimals = 1,
  bool trimTrailingZero = false,
  bool isEnglish = false,
}) {
  var formatted = value.toDouble().toStringAsFixed(decimals);
  if (trimTrailingZero && decimals > 0 && formatted.contains('.')) {
    formatted = formatted.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  return isEnglish ? formatted : formatted.replaceAll('.', ',');
}

/// Formats a numeric value using locale decimal separator while stripping
/// redundant `.0` trailing zeroes.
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
