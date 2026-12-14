import 'package:flutter/foundation.dart';

import 'package:impulse_stop/data/models/models.dart';

/// The facts about one purchase that the reflection backend is allowed to
/// see, all of them computed here on the device.
///
/// The split is deliberate and is the privacy contract of this feature:
///
///  * **Dart calculates, the model writes.** Every figure below is already
///    worked out. The model never divides a price by a wage, and never has
///    to: it receives "this is 4.0 hours of work" rather than the wage and
///    the price. That removes the only arithmetic it could get wrong, which
///    matters because a feature like this trades entirely on being
///    believable.
///  * **Raw personal figures never leave the device.** The user's name, age,
///    monthly income, hourly wage, monthly budget and purchase history stay
///    here. What travels is derived and non-identifying: a count of hours, a
///    percentage, a goal title the user chose themselves.
///
/// This mirrors the contract already used by the reinforcement feature, so
/// both AI surfaces in ImpulseStop answer the design review the same way.
@immutable
class ReflectionFacts {
  const ReflectionFacts({
    required this.currencyCode,
    this.itemName,
    this.merchant,
    this.categoryLabel,
    this.price,
    this.hoursOfWork,
    this.budgetSharePercent,
    this.categorySpentThisMonth,
    this.goalTitle,
    this.goalWhy,
    this.goalProgressPercent,
    this.goalRemaining,
    this.goalShareOfRemainingPercent,
  });

  /// Derives the facts for [item] from the user's profile and history.
  ///
  /// Every field is optional because extraction from a shop page can fail
  /// and because a user may have no wage (e.g. retired), no budget or no
  /// goal. Each figure is simply omitted when the data behind it is missing,
  /// so the payload shrinks instead of carrying nulls or guesses.
  factory ReflectionFacts.from({
    required UserProfile profile,
    required List<PurchaseConsideration> history,
    required PurchaseConsideration item,
    required DateTime now,
  }) {
    final price = item.price;
    final goal = profile.topGoal;
    final category = item.category;

    final spentThisMonth = category == null
        ? null
        : history.totalInMonth(now, category: category);

    return ReflectionFacts(
      currencyCode: profile.currencyCode,
      itemName: _nonEmpty(item.itemName),
      merchant: _nonEmpty(item.merchant),
      categoryLabel: category?.label,
      price: price,
      hoursOfWork: (price != null && profile.hasHourlyWage)
          ? double.parse((price / profile.hourlyWage).toStringAsFixed(1))
          : null,
      budgetSharePercent: (price != null && profile.monthlyBudget > 0)
          ? (price / profile.monthlyBudget * 100).round()
          : null,
      categorySpentThisMonth: spentThisMonth?.round(),
      goalTitle: goal == null ? null : _nonEmpty(goal.title),
      goalWhy: goal == null ? null : _nonEmpty(goal.why),
      goalProgressPercent: goal == null ? null : (goal.progress * 100).round(),
      goalRemaining: goal?.remaining.round(),
      goalShareOfRemainingPercent:
          (goal != null && price != null && goal.remaining > 0)
          ? (price / goal.remaining * 100).round()
          : null,
    );
  }

  /// Currency of every amount below, so the model words them correctly.
  final String currencyCode;

  // --- The purchase in front of the user --------------------------------
  final String? itemName;
  final String? merchant;
  final String? categoryLabel;
  final double? price;

  // --- Derived context, already calculated ------------------------------

  /// What the purchase costs in hours of the user's work. Not the wage.
  final double? hoursOfWork;

  /// The purchase as a share of the monthly budget. Not the budget.
  final int? budgetSharePercent;

  /// Spent in this category so far this month. Not the history.
  final int? categorySpentThisMonth;

  /// The user's top goal, in their own words.
  final String? goalTitle;
  final String? goalWhy;
  final int? goalProgressPercent;
  final int? goalRemaining;

  /// The purchase as a share of what is still to save for the goal.
  final int? goalShareOfRemainingPercent;

  /// The complete set of facts that leaves the device.
  ///
  /// Anything absent here stays on the device by design — in particular
  /// [UserProfile.name], [UserProfile.age], [UserProfile.monthlyIncome],
  /// [UserProfile.hourlyWage], [UserProfile.monthlyBudget] and the
  /// purchase history.
  Map<String, Object?> toJson() => {
    'currencyCode': currencyCode,
    if (itemName != null) 'itemName': itemName,
    if (merchant != null) 'merchant': merchant,
    if (categoryLabel != null) 'category': categoryLabel,
    if (price != null) 'amount': price,
    if (hoursOfWork != null) 'hoursOfWork': hoursOfWork,
    if (budgetSharePercent != null) 'budgetSharePercent': budgetSharePercent,
    if (categorySpentThisMonth != null)
      'categorySpentThisMonth': categorySpentThisMonth,
    if (goalTitle != null) 'goalTitle': goalTitle,
    if (goalWhy != null) 'goalWhy': goalWhy,
    if (goalProgressPercent != null)
      'goalProgressPercent': goalProgressPercent,
    if (goalRemaining != null) 'goalRemaining': goalRemaining,
    if (goalShareOfRemainingPercent != null)
      'goalShareOfRemainingPercent': goalShareOfRemainingPercent,
  };

  /// Every number the model is allowed to repeat back to us.
  ///
  /// A reflection that says "you're 80% of the way to Japan" when the real
  /// figure is 23% does more damage than a clumsy sentence ever could, so
  /// anything quoting a figure we did not supply is rejected.
  Set<String> get allowedNumbers => {
    for (final value in [
      price,
      hoursOfWork,
      budgetSharePercent?.toDouble(),
      categorySpentThisMonth?.toDouble(),
      goalProgressPercent?.toDouble(),
      goalRemaining?.toDouble(),
      goalShareOfRemainingPercent?.toDouble(),
    ])
      if (value != null) ...numberForms(value),
  };

  /// The written forms one figure may legitimately take, so rounding in the
  /// copy is not mistaken for invention.
  static Set<String> numberForms(double value) => {
    normaliseNumber('${value.round()}'),
    normaliseNumber(value.toStringAsFixed(1)),
    normaliseNumber('$value'),
  };

  static String normaliseNumber(String raw) {
    final value = double.tryParse(raw.replaceAll(',', '.'));
    if (value == null) return raw;
    return value == value.roundToDouble()
        ? '${value.round()}'
        : value.toStringAsFixed(1);
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
