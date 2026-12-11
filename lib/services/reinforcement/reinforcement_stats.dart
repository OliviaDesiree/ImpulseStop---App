import 'package:flutter/foundation.dart';

import 'package:impulse_stop/data/models/models.dart';

/// Aggregations over reflection history, shaped for positive reinforcement.
///
/// Implements the "Positive Reinforcement" research finding (MINDSPACE: Ego):
/// restraint is reported as a strength the user is building, never as
/// deprivation.
///
/// Every figure the user is shown is computed here, in Dart. Nothing in this
/// file comes from a language model: an AI source is handed these numbers and
/// may only choose the wording around them. That keeps the one feature whose
/// entire purpose is credibility from ever quoting an invented total.
extension ReinforcementHistory on Iterable<PurchaseConsideration> {
  /// Reflections the user decided to let go, in the month of [month].
  Iterable<PurchaseConsideration> letGoInMonth(DateTime month) =>
      inMonthOf(month).where((c) => c.outcome == ReflectionOutcome.skipped);

  /// Reflections the user postponed, in the month of [month].
  ///
  /// Kept apart from [letGoInMonth] deliberately: a postponed item may still
  /// be bought once the user has slept on it, so it is never counted as an
  /// avoided purchase. Over-claiming here would make the app a liar.
  Iterable<PurchaseConsideration> postponedInMonth(DateTime month) =>
      inMonthOf(month).where((c) => c.outcome == ReflectionOutcome.decideLater);
}

/// The date a decision counts against, matching [SpendingHistory.inMonthOf].
DateTime _decidedOn(PurchaseConsideration c) => c.decidedAt ?? c.createdAt;

/// How many of the most recent decided reflections ended in letting go.
///
/// Only [ReflectionOutcome.bought] ends a run. A
/// [ReflectionOutcome.decideLater] is neutral: it neither extends nor breaks
/// the streak, because postponing is one of the three outcomes the app
/// actively offers, and penalising it would contradict the research the
/// reflection flow is built on.
///
/// Counted over reflections rather than calendar days on purpose. A
/// day-based streak would reward a user for not opening a shop at all,
/// which is inactivity, not self-mastery.
int letGoStreakOf(Iterable<PurchaseConsideration> history) {
  final decided = history.where((c) => c.outcome != null).toList()
    ..sort((a, b) => _decidedOn(b).compareTo(_decidedOn(a)));

  var streak = 0;
  for (final consideration in decided) {
    final outcome = consideration.outcome;
    if (outcome == ReflectionOutcome.bought) break;
    if (outcome == ReflectionOutcome.skipped) streak++;
    // decideLater: neutral, keep looking further back.
  }
  return streak;
}

/// The facts behind one reinforcing message.
@immutable
class ReinforcementStats {
  const ReinforcementStats({
    required this.name,
    required this.letGoThisMonth,
    required this.postponedThisMonth,
    required this.amountLetGoThisMonth,
    required this.letGoStreak,
    required this.currencyCode,
    required this.hourlyWage,
    this.goal,
  });

  factory ReinforcementStats.from({
    required UserProfile profile,
    required List<PurchaseConsideration> history,
    required DateTime now,
  }) => ReinforcementStats(
    name: profile.name.trim(),
    letGoThisMonth: history.letGoInMonth(now).length,
    postponedThisMonth: history.postponedInMonth(now).length,
    amountLetGoThisMonth: history.totalInMonth(
      now,
      outcome: ReflectionOutcome.skipped,
    ),
    letGoStreak: letGoStreakOf(history),
    currencyCode: profile.currencyCode,
    hourlyWage: profile.hourlyWage,
    goal: profile.topGoal,
  );

  /// The user's name, for on-device template copy only. Deliberately never
  /// sent to an off-device model.
  final String name;

  final int letGoThisMonth;

  /// Postponements this month. Never added to [letGoThisMonth].
  final int postponedThisMonth;

  /// Sum of prices let go this month. Unknown prices count as zero, so this
  /// can be 0 while [letGoThisMonth] is not.
  final double amountLetGoThisMonth;

  final int letGoStreak;
  final String currencyCode;
  final double hourlyWage;

  /// The user's top goal, or `null` if they have not set one.
  final Goal? goal;

  bool get hasName => name.isNotEmpty;

  /// The earliest point at which there is anything honest to celebrate.
  bool get hasLetGoThisMonth => letGoThisMonth > 0;

  bool get hasPostponedThisMonth => postponedThisMonth > 0;

  /// A run worth naming out loud. One is an event; two is a pattern.
  bool get hasStreak => letGoStreak >= 2;

  bool get isFirstThisMonth => letGoThisMonth == 1;

  /// False when every let-go item had an unreadable price.
  bool get hasAmount => amountLetGoThisMonth > 0;

  bool get hasHourlyWage => hourlyWage > 0;

  /// Hours of work this month's restraint represents, or `null` when the
  /// user has no hourly wage (the Bert persona is retired).
  ///
  /// Answers the preliminary-review feedback asking for feedback in hours
  /// worked rather than money alone.
  double? get hoursLetGo =>
      hasHourlyWage && hasAmount ? amountLetGoThisMonth / hourlyWage : null;

  /// What this month's restraint is worth against the amount still to go on
  /// the goal, in the range 0..1. `null` when there is no goal, the goal is
  /// already complete, or no prices were readable.
  ///
  /// Measured against [Goal.remaining] rather than added to
  /// [Goal.savedAmount] because ImpulseStop does not move any money. Telling
  /// the user their savings had grown would be false.
  double? get shareOfGoalRemaining {
    final remaining = goal?.remaining;
    if (remaining == null || remaining <= 0 || !hasAmount) return null;
    return (amountLetGoThisMonth / remaining).clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) =>
      other is ReinforcementStats &&
      other.name == name &&
      other.letGoThisMonth == letGoThisMonth &&
      other.postponedThisMonth == postponedThisMonth &&
      other.amountLetGoThisMonth == amountLetGoThisMonth &&
      other.letGoStreak == letGoStreak &&
      other.currencyCode == currencyCode &&
      other.hourlyWage == hourlyWage &&
      other.goal == goal;

  @override
  int get hashCode => Object.hash(
    name,
    letGoThisMonth,
    postponedThisMonth,
    amountLetGoThisMonth,
    letGoStreak,
    currencyCode,
    hourlyWage,
    goal,
  );
}
