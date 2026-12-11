import 'package:flutter/foundation.dart';

import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';

/// Describes a purchase that would take the user over their monthly budget.
///
/// Distinct from a broken *commitment* (see `CommitmentViolation` in
/// services/commitments): the budget is the figure the user set for
/// themselves in onboarding and sees on the home screen, while a commitment
/// is a stricter rule they opted into on top of it. The two were once named
/// identically, which is why this one is explicit about being the budget.
@immutable
class BudgetViolation {
  const BudgetViolation({
    required this.monthlyBudget,
    required this.currentSpend,
    required this.purchasePrice,
    required this.projectedSpend,
    required this.currencyCode,
  });

  /// The user's monthly discretionary spending budget.
  final double monthlyBudget;

  /// Amount already spent this calendar month.
  final double currentSpend;

  /// Price of the purchase being considered.
  final double purchasePrice;

  /// Total spending if the user makes this purchase.
  final double projectedSpend;

  final String currencyCode;

  /// How much the purchase would put the user over budget.
  double get amountOverBudget => projectedSpend - monthlyBudget;
}

/// Checks whether a potential purchase would exceed the user's
/// monthly discretionary spending budget.
///
/// Returns [BudgetViolation] if the purchase would exceed the budget.
/// Returns null if the purchase is within budget or the required
/// information is unavailable.
BudgetViolation? evaluateBudget({
  required PurchaseTrigger trigger,
  required UserProfile profile,
  required List<PurchaseConsideration> history,
  DateTime? now,
}) {
  final budget = profile.monthlyBudget;
  final price = trigger.price;

  // A missing or invalid budget means there is no budget to enforce.
  if (budget <= 0) return null;

  // We cannot evaluate a purchase without a valid price.
  if (price == null || price <= 0) return null;

  // Only count purchases already completed in the current month.
  final currentSpend = history.totalInMonth(now ?? DateTime.now());

  final projectedSpend = currentSpend + price;

  // No violation if the purchase stays within the budget.
  if (projectedSpend <= budget) return null;

  return BudgetViolation(
    monthlyBudget: budget,
    currentSpend: currentSpend,
    purchasePrice: price,
    projectedSpend: projectedSpend,
    currencyCode: profile.currencyCode,
  );
}
