/// Minimal, dependency-free money formatting.
///
/// TODO(i18n): switch to `intl`'s NumberFormat.currency once the app is
/// localised; this is enough for the skeleton and the demo personas.
String formatMoney(double amount, {String currencyCode = 'EUR'}) {
  final rounded = amount.roundToDouble() == amount
      ? amount.toStringAsFixed(0)
      : amount.toStringAsFixed(2);
  return switch (currencyCode) {
    'EUR' => '€$rounded',
    'USD' => '\$$rounded',
    'GBP' => '£$rounded',
    // Swedish writes the unit after the amount: "269 kr", not "kr 269".
    'SEK' => '$rounded kr',
    _ => '$currencyCode $rounded',
  };
}

/// Formats a duration expressed in hours, e.g. "45 minutes", "1.5 hours".
String formatHours(double hours) {
  if (hours < 1) {
    final minutes = (hours * 60).round().clamp(1, 59);
    return '$minutes minutes';
  }
  final rounded = (hours * 2).round() / 2; // nearest half hour
  final text = rounded == rounded.roundToDouble()
      ? rounded.toStringAsFixed(0)
      : rounded.toStringAsFixed(1);
  return rounded == 1 ? '1 hour' : '$text hours';
}
