import 'package:impulse_stop/data/models/purchase_consideration.dart';
import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/data/models/spending_category.dart';

/// Shared aggregations over reflection history, so the home screen and the
/// reflection engine can never disagree about "spent this month".
extension SpendingHistory on Iterable<PurchaseConsideration> {
  /// The date a consideration counts against.
  ///
  /// Money is spent when the user decides, not when they started thinking:
  /// a 'decide later' from 28 November that becomes 'bought' on 3 December
  /// belongs to December. Falls back to [PurchaseConsideration.createdAt] for
  /// unresolved reflections and for records saved before [decidedAt] existed.
  Iterable<PurchaseConsideration> inMonthOf(DateTime date) => where((c) {
    final on = c.decidedAt ?? c.createdAt;
    return on.year == date.year && on.month == date.month;
  });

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
