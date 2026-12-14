import 'package:flutter/foundation.dart';

import 'package:impulse_stop/data/models/reflection_outcome.dart';

/// What a step is about. Lets the UI pick an icon/illustration without the
/// engine knowing anything about widgets.
enum ReflectionTopic { pause, workTime, budget, categorySpend, goal, feelings }

/// One screen of the reflection flow, expressed as data.
///
/// The UI renders steps generically (switching on the sealed subtype), so
/// the number, order and wording of steps are entirely decided by the
/// [ReflectionEngine] — no hardcoded screens.
@immutable
sealed class ReflectionStep {
  const ReflectionStep({
    required this.id,
    required this.title,
    required this.topic,
    this.sourceCitation,
    this.sourceUrl,
  });

  /// Stable identifier, e.g. `work-time`. Used for answers and analytics.
  final String id;
  final String title;
  final ReflectionTopic topic;

  /// Optional behavioral science reference shown at the bottom of the step.
  final String? sourceCitation;
  final String? sourceUrl;
}

/// A gentle piece of context to look at. Nothing to answer.
final class InsightStep extends ReflectionStep {
  const InsightStep({
    required super.id,
    required super.title,
    required super.topic,
    required this.message,
    this.highlight,
    super.sourceCitation,
    super.sourceUrl,
  });

  final String message;

  /// Optional short, prominent figure, e.g. "≈ 4.5 hours".
  final String? highlight;
}

/// An open question. Never a yes/no question: it offers suggestions the
/// user can tap and/or free text. Answering is always optional.
final class PromptStep extends ReflectionStep {
  const PromptStep({
    required super.id,
    required super.title,
    required super.topic,
    required this.question,
    this.suggestions = const [],
    this.allowsFreeText = true,
    super.sourceCitation,
    super.sourceUrl,
  });

  final String question;
  final List<String> suggestions;
  final bool allowsFreeText;
}

/// The closing step. Engines never create this; [ReflectionPlan] appends
/// it so every reflection ends with the same three equal options.
final class OutcomeStep extends ReflectionStep {
  const OutcomeStep()
    : super(
        id: 'outcome',
        title: 'Where did you land?',
        topic: ReflectionTopic.pause,
      );

  String get message =>
      'Any of these is a good answer. You can always change your mind later.';

  List<ReflectionOutcome> get options => ReflectionOutcome.values;
}

/// The ordered steps for one reflection, guaranteed to end with exactly one
/// [OutcomeStep] regardless of what the engine returned.
@immutable
class ReflectionPlan {
  ReflectionPlan.fromEngineSteps(Iterable<ReflectionStep> engineSteps)
    : steps = List.unmodifiable([
        ...engineSteps.where((s) => s is! OutcomeStep),
        const OutcomeStep(),
      ]);

  final List<ReflectionStep> steps;

  int get length => steps.length;
}
