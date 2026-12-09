import 'package:impulse_stop/data/models/purchase_consideration.dart';
import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/data/models/spending_category.dart';

/// Shared aggregations over reflection history, so the home screen and the
/// reflection engine can never disagree about "spent this month".
extension SpendingHistory on Iterable<PurchaseConsideration> {
  Iterable<PurchaseConsideration> inMonthOf(DateTime date) => where(
    (c) => c.createdAt.year == date.year && c.createdAt.month == date.month,
  );

  /// Sum of prices for [outcome] (default: bought) in the month of [month],
  /// optionally limited to one [category]. Unknown prices count as zero.
  double totalInMonth(
    DateTime month, {
    ReflectionOutcome outcome = ReflectionOutcome.bought,
    SpendingCategory? category,
  }) {
    var total = 0.0;
    for (final c in inMonthOf(month)) {
      if (c.outcome == outcome &&
          (category == null || c.category == category)) {
        total += c.price ?? 0;
      }
    }
    return total;
  }
}
