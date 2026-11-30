import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/services/purchase_trigger/interrupt_policy.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_hub.dart';
import 'package:impulse_stop/services/purchase_trigger/simulated_checkout_trigger.dart';

final purchaseTriggerHubProvider = Provider<PurchaseTriggerHub>((ref) {
  final hub = PurchaseTriggerHub(
    shouldInterrupt: (trigger) => shouldInterruptPurchase(
      trigger,
      ref.read(siteRuleRepositoryProvider).all,
    ),
  );
  ref.onDispose(hub.dispose);
  return hub;
});

/// The in-app demo source. Future sources (browser extension bridge,
/// mobile share sheet) get their own providers that dispatch to the hub.
final simulatedCheckoutSourceProvider = Provider<SimulatedCheckoutSource>(
  (ref) => SimulatedCheckoutSource(ref.watch(purchaseTriggerHubProvider)),
);
