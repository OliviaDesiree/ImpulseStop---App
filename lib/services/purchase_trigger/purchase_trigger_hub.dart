import 'dart:async';

import 'package:impulse_stop/data/models/reflection_outcome.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';

/// Decides whether ImpulseStop should step in for a given trigger.
typedef InterruptPolicy = bool Function(PurchaseTrigger trigger);

/// The meeting point between trigger *sources* and the reflection *flow*.
///
/// Sources call [dispatch] and await the outcome. The app listens to
/// [triggers] and opens the reflection flow, which looks the trigger up by
/// id with [find] and reports back with [resolve]. Neither side knows about
/// the other, so new sources plug in without touching the flow.
class PurchaseTriggerHub {
  PurchaseTriggerHub({InterruptPolicy? shouldInterrupt})
    : _shouldInterrupt = shouldInterrupt ?? _always;

  static bool _always(PurchaseTrigger _) => true;

  final InterruptPolicy _shouldInterrupt;
  final StreamController<PurchaseTrigger> _triggers =
      StreamController<PurchaseTrigger>.broadcast();
  final Map<String, (PurchaseTrigger, Completer<ReflectionOutcome?>)> _pending =
      {};

  /// Triggers that need a reflection, in arrival order.
  Stream<PurchaseTrigger> get triggers => _triggers.stream;

  /// Announces that a purchase is about to happen.
  ///
  /// Completes with the user's [ReflectionOutcome], or `null` when the
  /// policy decided not to interrupt (e.g. a whitelisted site), in which
  /// case the source should simply let the purchase proceed.
  Future<ReflectionOutcome?> dispatch(PurchaseTrigger trigger) {
    if (!_shouldInterrupt(trigger)) return Future.value();
    final existing = _pending[trigger.id];
    if (existing != null) return existing.$2.future;

    final completer = Completer<ReflectionOutcome?>();
    _pending[trigger.id] = (trigger, completer);
    _triggers.add(trigger);
    return completer.future;
  }

  /// The pending trigger with [id], or `null` if it is unknown or already
  /// resolved (e.g. after a web page refresh).
  PurchaseTrigger? find(String id) => _pending[id]?.$1;

  /// Reports how the reflection for [id] ended. Unknown ids are ignored.
  void resolve(String id, ReflectionOutcome outcome) {
    final entry = _pending.remove(id);
    if (entry != null && !entry.$2.isCompleted) entry.$2.complete(outcome);
  }

  Future<void> dispose() async {
    for (final (_, completer) in _pending.values) {
      if (!completer.isCompleted) {
        completer.complete(ReflectionOutcome.decideLater);
      }
    }
    _pending.clear();
    await _triggers.close();
  }
}
