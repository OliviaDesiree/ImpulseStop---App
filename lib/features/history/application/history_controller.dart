import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';

/// Simple, non-competitive stats for the achievements header.
@immutable
class HistoryStats {
  const HistoryStats({
    required this.total,
    required this.countByOutcome,
    required this.amountLetGo,
  });

  factory HistoryStats.from(List<PurchaseConsideration> history) {
    final counts = {for (final o in ReflectionOutcome.values) o: 0};
    var letGo = 0.0;
    for (final c in history) {
      final outcome = c.outcome;
      if (outcome == null) continue;
      counts[outcome] = counts[outcome]! + 1;
      if (outcome == ReflectionOutcome.skipped) letGo += c.price ?? 0;
    }
    return HistoryStats(
      total: history.length,
      countByOutcome: Map.unmodifiable(counts),
      amountLetGo: letGo,
    );
  }

  /// Number of reflections. Every reflection counts, whatever the outcome:
  /// pausing is the achievement, not skipping.
  final int total;
  final Map<ReflectionOutcome, int> countByOutcome;
  final double amountLetGo;
}

/// Which outcome the list is filtered to (`null` = all). Screen-local.
class HistoryFilter extends Notifier<ReflectionOutcome?> {
  @override
  ReflectionOutcome? build() => null;

  void select(ReflectionOutcome? outcome) => state = outcome;
}

final historyFilterProvider =
    NotifierProvider.autoDispose<HistoryFilter, ReflectionOutcome?>(
      HistoryFilter.new,
    );

final historyStatsProvider = Provider.autoDispose<HistoryStats>(
  (ref) => HistoryStats.from(ref.watch(historyProvider)),
);

final filteredHistoryProvider =
    Provider.autoDispose<List<PurchaseConsideration>>((ref) {
      final filter = ref.watch(historyFilterProvider);
      final all = ref.watch(historyProvider);
      return filter == null
          ? all
          : [
              for (final c in all)
                if (c.outcome == filter) c,
            ];
    });

/// Edits to stored reflections.
class HistoryActions {
  HistoryActions(this._ref);

  final Ref _ref;

  /// E.g. resolving a "decide later" item afterwards.
  Future<void> changeOutcome(
    PurchaseConsideration consideration,
    ReflectionOutcome outcome,
  ) => _ref
      .read(reflectionHistoryRepositoryProvider)
      .upsert(
        consideration.copyWith(
          outcome: outcome,
          decidedAt: _ref.read(clockProvider)(),
        ),
      );

  Future<void> delete(String id) =>
      _ref.read(reflectionHistoryRepositoryProvider).delete(id);
}

final historyActionsProvider = Provider<HistoryActions>(HistoryActions.new);
