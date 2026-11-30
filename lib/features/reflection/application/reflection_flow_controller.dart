import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_providers.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine_provider.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_step.dart';

/// Turns any [PurchaseTrigger] (or none, if it was lost) into the item
/// being considered. Blank names and non-positive prices count as unknown.
PurchaseConsideration considerationFromTrigger(
  PurchaseTrigger? trigger, {
  required String id,
  required DateTime now,
}) {
  final name = trigger?.itemName?.trim();
  final price = trigger?.price;
  final merchant = trigger?.merchant?.trim();
  return PurchaseConsideration(
    id: id,
    createdAt: trigger?.occurredAt ?? now,
    itemName: (name?.isEmpty ?? true) ? null : name,
    price: (price != null && price > 0) ? price : null,
    merchant: (merchant?.isEmpty ?? true) ? null : merchant,
    // TODO(reflection): when the category is unknown, offer a light
    // "which of your categories is this?" step instead of skipping.
    category: trigger?.categoryHint,
  );
}

@immutable
class ReflectionFlowState {
  const ReflectionFlowState({
    required this.item,
    this.plan,
    this.index = 0,
    this.choices = const {},
    this.notes = const {},
    this.outcome,
  });

  /// What's being considered. Fields may be null (failed extraction).
  final PurchaseConsideration item;

  /// `null` while the engine is preparing steps.
  final ReflectionPlan? plan;
  final int index;

  /// Selected suggestion per prompt step id.
  final Map<String, String> choices;

  /// Free text per prompt step id.
  final Map<String, String> notes;

  /// Set once the user picks one of the three outcomes (or leaves).
  final ReflectionOutcome? outcome;

  bool get isLoading => plan == null;

  bool get isDone => outcome != null;

  bool get isFirst => index == 0;

  ReflectionStep? get currentStep => plan?.steps[index];

  double get progress => plan == null ? 0 : (index + 1) / plan!.length;

  ReflectionFlowState copyWith({
    ReflectionPlan? plan,
    int? index,
    Map<String, String>? choices,
    Map<String, String>? notes,
    ReflectionOutcome? outcome,
  }) => ReflectionFlowState(
    item: item,
    plan: plan ?? this.plan,
    index: index ?? this.index,
    choices: choices ?? this.choices,
    notes: notes ?? this.notes,
    outcome: outcome ?? this.outcome,
  );
}

/// Drives one reflection, identified by its trigger id.
///
/// Depends only on [PurchaseTriggerHub] and [ReflectionEngine]
/// abstractions: it has no idea which source fired the trigger.
class ReflectionFlowController extends Notifier<ReflectionFlowState> {
  ReflectionFlowController(this.triggerId);

  final String triggerId;

  @override
  ReflectionFlowState build() {
    final trigger = ref.read(purchaseTriggerHubProvider).find(triggerId);
    final item = considerationFromTrigger(
      trigger,
      id: triggerId,
      now: ref.read(clockProvider)(),
    );
    unawaited(_loadPlan(item));
    return ReflectionFlowState(item: item);
  }

  Future<void> _loadPlan(PurchaseConsideration item) async {
    final engine = ref.read(reflectionEngineProvider);
    final profile = ref.read(profileProvider);
    final history = ref.read(historyProvider);

    var steps = const <ReflectionStep>[];
    if (profile != null) {
      try {
        steps = await engine.buildSteps(
          profile: profile,
          history: history,
          item: item,
        );
      } on Object catch (error) {
        // Never block the user on an engine failure: the plan still ends
        // with the outcome step.
        debugPrint('ReflectionEngine failed: $error');
      }
    }
    if (!ref.mounted) return;
    state = state.copyWith(plan: ReflectionPlan.fromEngineSteps(steps));
  }

  void next() {
    final plan = state.plan;
    if (plan != null && state.index < plan.length - 1) {
      state = state.copyWith(index: state.index + 1);
    }
  }

  void back() {
    if (!state.isFirst) state = state.copyWith(index: state.index - 1);
  }

  /// Tapping the selected suggestion again clears it.
  void toggleChoice(String stepId, String suggestion) {
    final choices = {...state.choices};
    if (choices[stepId] == suggestion) {
      choices.remove(stepId);
    } else {
      choices[stepId] = suggestion;
    }
    state = state.copyWith(choices: choices);
  }

  void setNote(String stepId, String text) =>
      state = state.copyWith(notes: {...state.notes, stepId: text});

  /// Ends the reflection with [outcome]: records it in history and tells
  /// whichever source is waiting. Safe to call more than once; only the
  /// first call counts. Leaving the flow without choosing calls this with
  /// [ReflectionOutcome.decideLater].
  Future<void> finish(ReflectionOutcome outcome) async {
    if (state.isDone) return;
    // Capture dependencies before any async gap: the provider may be
    // disposed as soon as the modal closes.
    final history = ref.read(reflectionHistoryRepositoryProvider);
    final hub = ref.read(purchaseTriggerHubProvider);
    final now = ref.read(clockProvider)();

    final record = state.item.copyWith(
      outcome: outcome,
      decidedAt: now,
      note: _summariseAnswers(),
    );
    state = state.copyWith(outcome: outcome);
    hub.resolve(triggerId, outcome);
    await history.upsert(record);
  }

  String? _summariseAnswers() {
    final steps = state.plan?.steps.whereType<PromptStep>() ?? const [];
    final lines = [
      for (final step in steps)
        if (_answerFor(step.id) case final answer?) '${step.title}: $answer',
    ];
    return lines.isEmpty ? null : lines.join('\n');
  }

  String? _answerFor(String stepId) {
    final parts = [
      ?state.choices[stepId],
      if (state.notes[stepId]?.trim() case final note? when note.isNotEmpty)
        note,
    ];
    return parts.isEmpty ? null : parts.join(' — ');
  }
}

final reflectionFlowProvider = NotifierProvider.autoDispose
    .family<ReflectionFlowController, ReflectionFlowState, String>(
      ReflectionFlowController.new,
    );
