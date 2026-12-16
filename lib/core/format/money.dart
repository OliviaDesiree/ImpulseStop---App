/// Minimal, dependency-free money formatting.
library;

/// The currency a profile gets when nothing else says otherwise.
///
/// ImpulseStop is built for a Swedish user base, so this is SEK. Every
/// default and fallback in the app must reference this constant rather than
/// repeating a literal, so there is exactly one place to change.
const String kDefaultCurrencyCode = 'SEK';

/// Rounds a user-chosen amount to a whole currency unit (whole kronor).
///
/// Income, budget, wage and goal amounts are entered with sliders, which emit
/// continuous doubles, and are written to storage as-is: without this a budget
/// lands on 2843.287 and every screen that shows it renders "2843.29 kr".
/// Prices deliberately do NOT go through here — a shop may genuinely charge
/// 199.50, and rounding that would misstate what the user is about to pay.
double roundToWholeUnit(double amount) => amount.roundToDouble();

/// Formats [amount] in [currencyCode], defaulting to [kDefaultCurrencyCode].
///
/// TODO(i18n): switch to `intl`'s NumberFormat.currency once the app is
/// localised; this is enough for the skeleton and the demo personas.
String formatMoney(
  double amount, {
  String currencyCode = kDefaultCurrencyCode,
}) {
  // Work in minor units (öre/cents) so floating-point dust cannot decide the
  // format: summing whole prices can yield 1049.9999999999998, which an exact
  // `amount.roundToDouble() == amount` check reads as fractional and renders
  // as "1050.00 kr".
  final minorUnits = (amount * 100).round();
  final rounded = minorUnits % 100 == 0
      ? (minorUnits ~/ 100).toString()
      : (minorUnits / 100).toStringAsFixed(2);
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
