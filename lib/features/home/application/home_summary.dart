import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';

/// Everything the home screen shows, computed outside the widget tree.
@immutable
class HomeSummary {
  const HomeSummary({
    required this.profile,
    required this.spentThisMonth,
    required this.letGoThisMonth,
    required this.recent,
  });

  factory HomeSummary.from(
    UserProfile profile,
    List<PurchaseConsideration> history,
    DateTime now, {
    int recentCount = 3,
  }) => HomeSummary(
    profile: profile,
    spentThisMonth: history.totalInMonth(now),
    letGoThisMonth: history.totalInMonth(
      now,
      outcome: ReflectionOutcome.skipped,
    ),
    recent: history.take(recentCount).toList(growable: false),
  );

  final UserProfile profile;
  final double spentThisMonth;

  /// Sum of prices the user chose to let go this month. Feeds the pig.
  final double letGoThisMonth;
  final List<PurchaseConsideration> recent;

  double get budget => profile.monthlyBudget;

  /// 0..1 (clamped) share of the monthly budget used.
  double get budgetProgress =>
      budget <= 0 ? 0 : (spentThisMonth / budget).clamp(0, 1);

  double get budgetLeft => (budget - spentThisMonth).clamp(0, double.infinity);

  Goal? get topGoal => profile.topGoal;
}

/// `null` only in the instant between data deletion and the onboarding
/// redirect.
final homeSummaryProvider = Provider.autoDispose<HomeSummary?>((ref) {
  final profile = ref.watch(profileProvider);
  if (profile == null) return null;
  return HomeSummary.from(
    profile,
    ref.watch(historyProvider),
    ref.watch(clockProvider)(),
  );
});
