import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/core/widgets/visuals.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/purchase_consideration.dart';
import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/features/reflection/application/goal_credit.dart';
import 'package:impulse_stop/features/reflection/application/reflection_flow_controller.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// go_router [Page] that shows the reflection as a modal dialog over
/// whatever screen is underneath (home, the fake shop, history, ...).
class ReflectionModalPage extends Page<void> {
  const ReflectionModalPage({required this.triggerId, super.key});

  final String triggerId;

  @override
  Route<void> createRoute(BuildContext context) => DialogRoute<void>(
    context: context,
    settings: this,
    // Tapping outside is allowed: leaving is always fine, and is recorded
    // as "decide later". The user is never trapped in the flow.
    barrierLabel: 'Close and decide later',
    builder: (_) => ReflectionDialog(triggerId: triggerId),
  );
}

/// Full-screen on compact widths, a centred card on wider screens.
class ReflectionDialog extends StatelessWidget {
  const ReflectionDialog({required this.triggerId, super.key});

  final String triggerId;

  @override
  Widget build(BuildContext context) {
    final flow = ReflectionFlowView(triggerId: triggerId);
    if (Breakpoints.isCompact(context)) return Dialog.fullscreen(child: flow);
    return Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: Breakpoints.readableMaxWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: flow,
      ),
    );
  }
}

class ReflectionFlowView extends ConsumerWidget {
  const ReflectionFlowView({required this.triggerId, super.key});

  final String triggerId;

  void _close(BuildContext context) {
    // After a web refresh the modal may be the only route; go home then.
    if (context.canPop()) {
      context.pop();
    } else {
      context.goTo(const HomeRoute());
    }
  }

  /// Records [outcome], then — only for a let-go with a known price — asks
  /// whether to put that amount toward the top goal, before closing.
  Future<void> _decide(
    BuildContext context,
    WidgetRef ref, {
    required ReflectionFlowController controller,
    required ReflectionOutcome outcome,
    required PurchaseConsideration item,
  }) async {
    await controller.finish(outcome);
    if (!context.mounted) return;
    await _offerGoalCredit(context, ref, outcome: outcome, item: item);
    if (!context.mounted) return;
    _close(context);
  }

  Future<void> _offerGoalCredit(
    BuildContext context,
    WidgetRef ref, {
    required ReflectionOutcome outcome,
    required PurchaseConsideration item,
  }) async {
    if (outcome != ReflectionOutcome.skipped || !item.hasPrice) return;
    final profile = ref.read(profileProvider);
    final goal = profile?.topGoal;
    if (profile == null || goal == null) return;
    final price = item.price!;
    final amount = formatMoney(price, currencyCode: profile.currencyCode);

    final credit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('goal-credit-dialog'),
        title: Text('That is $amount you kept'),
        content: Text(
          'Put it toward ${goal.title}?\n\n'
          "ImpulseStop can't move real money — this records it against "
          'your goal so you can see it add up.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Not now'),
          ),
          FilledButton(
            key: const Key('goal-credit-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Add to goal'),
          ),
        ],
      ),
    );
    if (credit ?? false) {
      await ref.read(goalCreditProvider).addToTopGoal(price);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = reflectionFlowProvider(triggerId);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final step = state.currentStep;

    return PopScope<void>(
      onPopInvokedWithResult: (didPop, _) {
        // Escape, back button or barrier tap: record "decide later".
        if (didPop && !state.isDone) {
          unawaited(controller.finish(ReflectionOutcome.decideLater));
        }
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'A moment to reflect',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: const Key('reflection-close'),
                  tooltip: 'Close and decide later',
                  icon: const Icon(Icons.close),
                  onPressed: () => _close(context),
                ),
              ],
            ),
            LinearProgressIndicator(
              value: state.isLoading ? null : state.progress,
              semanticsLabel: 'Reflection progress',
            ),
            const SizedBox(height: 24),
            Flexible(
              child: SingleChildScrollView(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: step == null
                      ? const _Loading()
                      : KeyedSubtree(
                          key: ValueKey(step.id),
                          child: _StepView(
                            step: step,
                            state: state,
                            controller: controller,
                            onOutcome: (outcome) => unawaited(
                              _decide(
                                context,
                                ref,
                                controller: controller,
                                outcome: outcome,
                                item: state.item,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (step != null)
              Row(
                children: [
                  if (!state.isFirst)
                    TextButton.icon(
                      key: const Key('reflection-back'),
                      onPressed: controller.back,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back'),
                    ),
                  const Spacer(),
                  if (step is! OutcomeStep)
                    FilledButton(
                      key: const Key('reflection-continue'),
                      onPressed: controller.next,
                      child: const Text('Continue'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 48),
    child: Column(
      spacing: 16,
      children: [CircularProgressIndicator(), Text('Taking a breath…')],
    ),
  );
}

/// Renders any [ReflectionStep] generically. Adding a new step *type*
/// means adding a case here; adding or reordering steps needs no UI work.
class _StepView extends StatelessWidget {
  const _StepView({
    required this.step,
    required this.state,
    required this.controller,
    required this.onOutcome,
  });

  final ReflectionStep step;
  final ReflectionFlowState state;
  final ReflectionFlowController controller;
  final ValueChanged<ReflectionOutcome> onOutcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final header = Row(
      spacing: 12,
      children: [
        CircleAvatar(
          backgroundColor: theme.colorScheme.secondaryContainer,
          child: Icon(step.topic.icon),
        ),
        Expanded(child: Text(step.title, style: text.titleLarge)),
      ],
    );

    // TODO(design): per-topic illustrations and gentle motion.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        header,
        ...switch (step) {
          InsightStep(:final highlight, :final message) => [
            if (highlight != null)
              Text(
                highlight,
                style: text.displaySmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            Text(message, style: text.bodyLarge),
          ],
          PromptStep(
            :final id,
            :final question,
            :final suggestions,
            :final allowsFreeText,
          ) =>
            [
              Text(question, style: text.bodyLarge),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in suggestions)
                    ChoiceChip(
                      label: Text(s),
                      selected: state.choices[id] == s,
                      onSelected: (_) => controller.toggleChoice(id, s),
                    ),
                ],
              ),
              if (allowsFreeText)
                TextFormField(
                  initialValue: state.notes[id],
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'In your own words (optional)',
                  ),
                  onChanged: (v) => controller.setNote(id, v),
                ),
            ],
          final OutcomeStep outcome => [
            Text(outcome.message, style: text.bodyLarge),
            // All three options get identical styling: none is "the right
            // one".
            for (final option in outcome.options)
              FilledButton.tonalIcon(
                key: Key('outcome-${option.name}'),
                onPressed: () => onOutcome(option),
                icon: Icon(option.icon),
                label: Text(option.label),
              ),
          ],
        },
        if (step.sourceCitation != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: InkWell(
              onTap: step.sourceUrl == null
                  ? null
                  : () => launchUrl(
                      Uri.parse(step.sourceUrl!),
                      mode: LaunchMode.externalApplication,
                    ),
              child: Row(
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Source: ${step.sourceCitation!}',
                      style: text.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  if (step.sourceUrl != null)
                    Icon(
                      Icons.open_in_new,
                      size: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}