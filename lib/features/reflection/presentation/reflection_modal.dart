import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/core/widgets/visuals.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/features/reflection/application/reflection_flow_controller.dart';
import 'package:impulse_stop/features/reflection/presentation/budget_override_dialog.dart';
import 'package:impulse_stop/features/reflection/presentation/commitment_dialog.dart';
import 'package:impulse_stop/services/budget/budget_evaluator.dart';
import 'package:impulse_stop/services/commitments/commitment_policy.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_providers.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';
import 'package:impulse_stop/services/reinforcement/encouragement.dart';
import 'package:impulse_stop/services/reinforcement/encouragement_providers.dart';
import 'package:material_ui/material_ui.dart';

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
    if (Breakpoints.isCompact(context)) {
      return Dialog.fullscreen(child: flow);
    }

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = reflectionFlowProvider(triggerId);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final step = state.currentStep;

    // Letting go and postponing each earn a moment of reinforcement before
    // the flow closes (MINDSPACE: Ego). A completed purchase gets none:
    // any remark on it would be the guilt framing the preliminary design
    // review told us to avoid.
    final decided = state.outcome;
    if (decided != null && decided != ReflectionOutcome.bought) {
      return _Celebration(outcome: decided, onDone: () => _close(context));
    }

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
                            onOutcome: (outcome) {
                              unawaited(() async {
                                if (outcome ==
                                    ReflectionOutcome.bought) {
                                  final mayProceed = await _mayProceed(
                                    context,
                                    ref,
                                    triggerId,
                                  );
                                  if (!mayProceed) return;
                                }

                                await controller.finish(outcome);

                                // Only a purchase closes the flow here; the
                                // other two outcomes hand over to the
                                // celebration, which closes itself.
                                if (context.mounted &&
                                    outcome == ReflectionOutcome.bought) {
                                  _close(context);
                                }
                              }());
                            },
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

/// Runs the gates a completed purchase has to pass, and reports whether it
/// may go ahead.
///
/// At most one dialog is ever shown, and a broken commitment takes
/// precedence over a budget warning. The commitment is a rule the user opted
/// into deliberately, so it is the stronger signal; and stacking a budget
/// dialog on top of an override they have just given would be nagging rather
/// than inviting reflection, which is the opposite of what the flow is for.
///
/// Missing data never blocks a purchase: if there is no profile or the
/// trigger has been lost, the user is let through.
Future<bool> _mayProceed(
  BuildContext context,
  WidgetRef ref,
  String triggerId,
) async {
  final profile = ref.read(profileProvider);
  final trigger = ref.read(purchaseTriggerHubProvider).find(triggerId);
  if (profile == null || trigger == null) return true;

  final history = ref.read(historyProvider);

  final commitment = evaluateCommitment(
    trigger: trigger,
    profile: profile,
    history: history,
  );
  if (commitment != CommitmentViolation.none) {
    return confirmCommitmentOverride(context, commitment);
  }

  final budget = evaluateBudget(
    trigger: trigger,
    profile: profile,
    history: history,
    now: ref.read(clockProvider)(),
  );
  if (budget != null) {
    return confirmBudgetOverride(context, budget);
  }

  return true;
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Column(
          spacing: 16,
          children: [
            CircularProgressIndicator(),
            Text('Taking a breath…'),
          ],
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
      ],
    );
  }
}

/// Shown in place of the flow once the user has let a purchase go or parked
/// it, before the modal closes.
///
/// The reinforcing surface of the "Positive Reinforcement" finding: the
/// decision is named as something the user did well, and the user leaves on
/// that note rather than on an empty screen.
class _Celebration extends ConsumerWidget {
  const _Celebration({required this.outcome, required this.onDone});

  final ReflectionOutcome outcome;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surface = outcome == ReflectionOutcome.skipped
        ? EncouragementSurface.afterLettingGo
        : EncouragementSurface.afterPostponing;
    final encouragement = ref.watch(resolvedEncouragementProvider(surface));
    final theme = Theme.of(context);
    final text = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Center(
            child: CircleAvatar(
              radius: 28,
              backgroundColor: theme.colorScheme.tertiaryContainer,
              child: Icon(outcome.icon),
            ),
          ),
          if (encouragement?.highlight case final highlight?)
            Text(
              highlight,
              textAlign: TextAlign.center,
              style: text.headlineMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          Text(
            // The fallback covers the instant before onboarding data exists;
            // the user is never left looking at a blank celebration.
            encouragement?.message ??
                'That was yours to decide, and you decided it.',
            key: const Key('celebration-message'),
            textAlign: TextAlign.center,
            style: text.bodyLarge,
          ),
          FilledButton(
            key: const Key('celebration-done'),
            onPressed: onDone,
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
