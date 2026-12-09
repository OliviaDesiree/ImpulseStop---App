import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/services/purchase_trigger/browser_extension_trigger.dart';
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

/// The in-app demo source: the fake product page.
final simulatedCheckoutSourceProvider = Provider<SimulatedCheckoutSource>(
  (ref) => SimulatedCheckoutSource(ref.watch(purchaseTriggerHubProvider)),
);

/// The real-world source: a checkout the Chrome extension spotted and handed
/// over through the `/incoming` route. A future mobile share-sheet source
/// gets its own provider the same way; the flow is untouched either way.
final browserExtensionSourceProvider = Provider<BrowserExtensionSource>(
  (ref) => BrowserExtensionSource(ref.watch(purchaseTriggerHubProvider)),
);
