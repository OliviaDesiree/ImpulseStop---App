import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/format/money.dart';
import 'package:impulse_stop/core/layout/breakpoints.dart';
import 'package:impulse_stop/core/widgets/category_ranking_list.dart';
import 'package:impulse_stop/core/widgets/labeled_slider.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';
import 'package:impulse_stop/features/onboarding/application/onboarding_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Multi-step onboarding with progress and back navigation.
///
/// Shown on first launch (the router's onboarding gate). Finishing saves the
/// profile, which releases the gate and sends the user home.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final total = OnboardingStep.values.length;

    return Scaffold(
      appBar: AppBar(
        leading: draft.isFirst
            ? null
            : IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: controller.back,
              ),
        automaticallyImplyLeading: false,
        title: Text('Step ${draft.stepIndex + 1} of $total'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: draft.progress,
            semanticsLabel: 'Onboarding progress',
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ConstrainedContent(
                maxWidth: Breakpoints.readableMaxWidth,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    key: ValueKey(draft.step),
                    child: _StepBody(step: draft.step),
                  ),
                ),
              ),
            ),
            ConstrainedContent(
              maxWidth: Breakpoints.readableMaxWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  children: [
                    if (!draft.isFirst) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: controller.back,
                          child: const Text('Back'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: FilledButton(
                        key: const Key('onboarding-next'),
                        onPressed: draft.isLast
                            ? () => unawaited(controller.finish())
                            : controller.next,
                        child: Text(draft.isLast ? "Let's go" : 'Continue'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepBody extends ConsumerWidget {
  const _StepBody({required this.step});

  final OnboardingStep step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingControllerProvider);
    final c = ref.read(onboardingControllerProvider.notifier);
    String money(double v) => formatMoney(v, currencyCode: draft.currencyCode);

    // TODO(design): illustrations per step; friendlier copy from the UX team.
    return switch (step) {
      OnboardingStep.welcome => _Scroll(
        title: 'Welcome to ImpulseStop',
        intro:
            "ImpulseStop never blocks a purchase. When you're about to buy "
            'something, it offers a short pause to reflect. Everything you '
            'enter stays on this device.',
        children: [
          TextFormField(
            initialValue: draft.name,
            decoration: const InputDecoration(
              labelText: 'What should we call you? (optional)',
            ),
            onChanged: c.setName,
          ),
          const SizedBox(height: 32),
          Text(
            'Or explore with a demo persona',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          for (final persona in DemoPersona.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  key: Key('persona-${persona.name}'),
                  leading: CircleAvatar(child: Text(persona.displayName[0])),
                  title: Text(persona.displayName),
                  subtitle: Text(persona.tagline),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => unawaited(c.usePersona(persona)),
                ),
              ),
            ),
        ],
      ),
      OnboardingStep.income => _Scroll(
        title: 'Your monthly income',
        intro: 'A rough number is fine. You can change it any time.',
        children: [
          LabeledSlider(
            label: 'Income',
            value: draft.monthlyIncome,
            min: 0,
            max: 60000,
            divisions: 120, // 500 kr steps
            format: money,
            onChanged: c.setIncome,
          ),
        ],
      ),
      OnboardingStep.budget => _Scroll(
        title: 'Your monthly budget',
        intro:
            "How much would you like to allow yourself for things you don't "
            'strictly need?',
        children: [
          LabeledSlider(
            label: 'Monthly budget',
            value: draft.monthlyBudget,
            min: 0,
            max: draft.monthlyIncome > 0 ? draft.monthlyIncome : 1000,
            format: money,
            onChanged: c.setBudget,
            helper: draft.monthlyIncome > 0
                ? 'About ${(draft.monthlyBudget / draft.monthlyIncome * 100).round()}% of your income.'
                : null,
          ),
        ],
      ),
      OnboardingStep.categories => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Header(
            title: 'What are your main spending priorities?',
            intro: 'Drag to put what matters most to you at the top.',
          ),
          Expanded(
            child: CategoryRankingList(
              ranking: draft.ranking,
              onReorder: c.setRanking,
            ),
          ),
        ],
      ),
      OnboardingStep.goal => _Scroll(
        title: "What's something you're saving for?",
        intro:
            'ImpulseStop may gently remind you of it. Leave it empty to skip '
            'for now.',
        children: [
          TextFormField(
            key: const Key('goal-title'),
            initialValue: draft.goalTitle,
            decoration: const InputDecoration(
              labelText: 'Goal',
              hintText: 'e.g. A trip with friends',
            ),
            onChanged: c.setGoalTitle,
          ),
          const SizedBox(height: 24),
          LabeledSlider(
            label: 'Target amount',
            value: draft.goalTarget,
            min: 500,
            max: 100000,
            divisions: 199, // ~500 kr steps
            format: money,
            onChanged: c.setGoalTarget,
          ),
        ],
      ),
      OnboardingStep.wage => _Scroll(
        title: 'Your hourly wage',
        intro:
            'Used to show things like "this is about 3 hours of work". '
            "Leave it at zero if it doesn't apply to you.",
        children: [
          LabeledSlider(
            label: 'Per hour',
            value: draft.hourlyWage,
            min: 0,
            max: 800,
            divisions: 160, // 5 kr steps
            format: (v) => v == 0 ? 'Not applicable' : '${money(v)}/h',
            onChanged: c.setHourlyWage,
          ),
        ],
      ),
      OnboardingStep.coachTone => _Scroll(
        title: 'Choose your AI coach style',
        intro:
            'How would you like your AI coach to guide you when you pause '
            'before a purchase?',
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'calm', label: Text('Calm')),
              ButtonSegment(value: 'direct', label: Text('Direct')),
              ButtonSegment(
                value: 'sciencebased',
                label: Text('Science-based'),
              ),
            ],
            selected: {draft.coachTone},
            onSelectionChanged: (selection) => c.setCoachTone(selection.first),
          ),
          const SizedBox(height: 16),
          Text(
            switch (draft.coachTone) {
              'direct' =>
                'Concise, practical questions focused on budget, utility, and trade-offs.',
              'sciencebased' =>
                'Research-backed guidance grounded in behavioral science and mindful decision-making.',
              _ =>
                'Warm, supportive, and non-judgmental reflection without guilt or pressure.',
            },
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    };
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.intro});

  final String title;
  final String intro;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(intro, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}

class _Scroll extends StatelessWidget {
  const _Scroll({
    required this.title,
    required this.intro,
    required this.children,
  });

  final String title;
  final String intro;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(title: title, intro: intro),
        ...children,
      ],
    ),
  );
}