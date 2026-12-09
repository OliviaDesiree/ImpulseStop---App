import 'package:impulse_stop/data/models/purchase_consideration.dart';
import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/data/models/user_profile.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';

enum CommitmentViolation {
  none,
  monthlyCap,
  noBuyWeekend,
  monthlyCapAndWeekend,
}

CommitmentViolation evaluateCommitment({
  required PurchaseTrigger trigger,
  required UserProfile profile,
  required List<PurchaseConsideration> history,
}) {
  final now = trigger.occurredAt;

  // A whitelist should always remain trusted.
  // This is handled by the existing interrupt policy before this function.

  final isWeekend = now.weekday == DateTime.saturday ||
      now.weekday == DateTime.sunday;

  final weekendViolation =
      profile.commitmentNoBuyWeekends && isWeekend;

  final cap = profile.commitmentMonthlyCap;

  var monthlySpend = 0.0;

  for (final purchase in history) {
    if (purchase.outcome != ReflectionOutcome.bought) continue;

    final date = purchase.decidedAt ?? purchase.createdAt;

    if (date.year == now.year && date.month == now.month) {
      monthlySpend += purchase.price ?? 0;
    }
  }

  final capViolation = cap > 0 &&
      trigger.price != null &&
      monthlySpend + trigger.price! > cap;

  if (capViolation && weekendViolation) {
    return CommitmentViolation.monthlyCapAndWeekend;
  }

  if (capViolation) return CommitmentViolation.monthlyCap;
  if (weekendViolation) return CommitmentViolation.noBuyWeekend;

  return CommitmentViolation.none;
}

String commitmentMessage(CommitmentViolation violation) {
  switch (violation) {
    case CommitmentViolation.monthlyCap:
      return 'This purchase would take you over your monthly commitment.';
    case CommitmentViolation.noBuyWeekend:
      return 'You made a commitment to take weekends off from shopping.';
    case CommitmentViolation.monthlyCapAndWeekend:
      return 'This purchase conflicts with both of your commitments.';
    case CommitmentViolation.none:
      return '';
  }
}
