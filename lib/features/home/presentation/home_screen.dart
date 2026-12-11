import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/core/theme/app_theme.dart';
import 'package:impulse_stop/core/widgets/consideration_tile.dart';
import 'package:impulse_stop/core/widgets/placeholder_slot.dart';
import 'package:impulse_stop/features/home/application/home_summary.dart';
import 'package:impulse_stop/features/home/checkout/demo_products.dart';
import 'package:impulse_stop/features/reinforcement/presentation/encouragement_card.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(homeSummaryProvider);
    if (summary == null) return const SizedBox.shrink();
    String money(double v) =>
        formatMoney(v, currencyCode: summary.profile.currencyCode);

    return Scaffold(
      appBar: AppBar(title: Text('Hi, ${summary.profile.name}')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                // First thing read on opening the app: what the user's
                // restraint has added up to, before what they have spent.
                const EncouragementCard(),
                _TwoUp(
                  first: _BudgetCard(summary: summary, money: money),
                  second: _SavingsCard(summary: summary, money: money),
                ),
                // TODO(design): animated Saving Pig that fills up with the
                // amounts the user chose to let go of this month.
                PlaceholderSlot(
                  key: const Key('saving-pig-slot'),
                  icon: Icons.savings_outlined,
                  color: AppPalette.peach,
                  minHeight: 160,
                  label:
                      'Saving Pig\n'
                      '${money(summary.letGoThisMonth)} let go this month',
                ),
                SectionCard(
                  title: 'Recent reflections',
                  trailing: TextButton(
                    onPressed: () => context.goTo(const HistoryRoute()),
                    child: const Text('See all'),
                  ),
                  child: summary.recent.isEmpty
                      ? const Text(
                          'Nothing here yet. Your reflections will show up '
                          'here.',
                        )
                      : Column(
                          children: [
                            for (final c in summary.recent)
                              ConsiderationTile(
                                consideration: c,
                                currencyCode: summary.profile.currencyCode,
                              ),
                          ],
                        ),
                ),
                _DemoToolsCard(
                  onSimulate: () => context.goTo(
                    CheckoutRoute(
                      productId: DemoProducts.suggestedFor(summary.profile).id,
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

/// Side by side on wide screens, stacked on narrow ones.
class _TwoUp extends StatelessWidget {
  const _TwoUp({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < Breakpoints.medium) {
        return Column(spacing: 16, children: [first, second]);
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        ),
      );
    },
  );
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.summary, required this.money});

  final HomeSummary summary;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // TODO(design): richer chart (per category, per week).
    return SectionCard(
      title: 'This month',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${money(summary.spentThisMonth)} of ${money(summary.budget)}',
            style: text.headlineSmall,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: summary.budgetProgress,
            minHeight: 10,
            borderRadius: BorderRadius.circular(AppRadii.small),
            semanticsLabel: 'Spending versus budget',
          ),
          const SizedBox(height: 8),
          Text('${money(summary.budgetLeft)} left', style: text.bodyMedium),
        ],
      ),
    );
  }
}

class _SavingsCard extends StatelessWidget {
  const _SavingsCard({required this.summary, required this.money});

  final HomeSummary summary;
  final String Function(double) money;

  @override
  Widget build(BuildContext context) {
    final goal = summary.topGoal;
    final text = Theme.of(context).textTheme;
    return SectionCard(
      title: 'Saving for',
      child: goal == null
          ? const Text('No goal yet. You can add one in Settings.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goal.title, style: text.titleLarge),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: goal.progress,
                  minHeight: 10,
                  color: Theme.of(context).colorScheme.tertiary,
                  borderRadius: BorderRadius.circular(AppRadii.small),
                  semanticsLabel: 'Savings progress',
                ),
                const SizedBox(height: 8),
                Text(
                  '${money(goal.savedAmount)} of ${money(goal.targetAmount)}',
                  style: text.bodyMedium,
                ),
              ],
            ),
    );
  }
}

class _DemoToolsCard extends StatelessWidget {
  const _DemoToolsCard({required this.onSimulate});

  final VoidCallback onSimulate;

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Demo tools',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Until the browser extension exists, use a fake shop page to see '
          'the ImpulseStop pause.',
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          key: const Key('simulate-checkout'),
          onPressed: onSimulate,
          icon: const Icon(Icons.bug_report_outlined),
          label: const Text('Simulate a checkout'),
        ),
      ],
    ),
  );
}
