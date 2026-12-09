import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_providers.dart';
import 'package:material_ui/material_ui.dart';

/// Listens for purchase triggers from *any* source and hands them to
/// [onTrigger] (which opens the reflection modal). Mounted once, above the
/// router, in `app.dart`.
class PurchaseTriggerListener extends ConsumerStatefulWidget {
  const PurchaseTriggerListener({
    required this.onTrigger,
    required this.child,
    super.key,
  });

  final void Function(PurchaseTrigger trigger) onTrigger;
  final Widget child;

  @override
  ConsumerState<PurchaseTriggerListener> createState() =>
      _PurchaseTriggerListenerState();
}

class _PurchaseTriggerListenerState
    extends ConsumerState<PurchaseTriggerListener> {
  StreamSubscription<PurchaseTrigger>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = ref
        .read(purchaseTriggerHubProvider)
        .triggers
        .listen((trigger) => widget.onTrigger(trigger));
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
