import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/widgets/consideration_tile.dart';
import 'package:impulse_stop/core/widgets/placeholder_slot.dart';
import 'package:impulse_stop/core/widgets/visuals.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/features/history/application/history_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Past reflections and outcomes, with a light achievements header.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(historyStatsProvider);
    final items = ref.watch(filteredHistoryProvider);
    final filter = ref.watch(historyFilterProvider);
    final currency = ref.watch(profileProvider)?.currencyCode ?? kDefaultCurrencyCode;

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                _Achievements(stats: stats, currency: currency),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: filter == null,
                      onSelected: (_) =>
                          ref.read(historyFilterProvider.notifier).select(null),
                    ),
                    for (final o in ReflectionOutcome.values)
                      ChoiceChip(
                        avatar: Icon(o.icon, size: 18),
                        label: Text(o.historyLabel),
                        selected: filter == o,
                        onSelected: (_) =>
                            ref.read(historyFilterProvider.notifier).select(o),
                      ),
                  ],
                ),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'No reflections here yet.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          for (final c in items)
                            ConsiderationTile(
                              key: ValueKey(c.id),
                              consideration: c,
                              currencyCode: currency,
                              trailing: _ItemMenu(consideration: c),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Achievements extends StatelessWidget {
  const _Achievements({required this.stats, required this.currency});

  final HistoryStats stats;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _StatTile(label: 'Pauses taken', value: '${stats.total}'),
      _StatTile(
        label: 'Let go of',
        value: formatMoney(stats.amountLetGo, currencyCode: currency),
      ),
      _StatTile(
        label: 'Deciding later',
        value: '${stats.countByOutcome[ReflectionOutcome.decideLater]}',
      ),
    ];
    return SectionCard(
      title: 'Achievements',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Wrap(spacing: 12, runSpacing: 12, children: tiles),
          // TODO(design): badges for streaks of mindful pauses. Reward the
          // act of reflecting, never only "not buying".
          const PlaceholderSlot(
            label: 'Badges coming soon',
            icon: Icons.emoji_events_outlined,
            minHeight: 80,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: text.headlineSmall),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}

enum _MenuAction { bought, skipped, delete }

class _ItemMenu extends ConsumerWidget {
  const _ItemMenu({required this.consideration});

  final PurchaseConsideration consideration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = ref.read(historyActionsProvider);
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Options',
      onSelected: (action) => unawaited(switch (action) {
        _MenuAction.bought => actions.changeOutcome(
          consideration,
          ReflectionOutcome.bought,
        ),
        _MenuAction.skipped => actions.changeOutcome(
          consideration,
          ReflectionOutcome.skipped,
        ),
        _MenuAction.delete => actions.delete(consideration.id),
      }),
      itemBuilder: (context) => [
        if (consideration.outcome != ReflectionOutcome.bought)
          const PopupMenuItem(
            value: _MenuAction.bought,
            child: Text('I bought it after all'),
          ),
        if (consideration.outcome != ReflectionOutcome.skipped)
          const PopupMenuItem(
            value: _MenuAction.skipped,
            child: Text('I let it go'),
          ),
        const PopupMenuItem(value: _MenuAction.delete, child: Text('Delete')),
      ],
    );
  }
}
