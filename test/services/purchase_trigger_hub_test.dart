import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/purchase_trigger/interrupt_policy.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_hub.dart';
import 'package:impulse_stop/services/purchase_trigger/simulated_checkout_trigger.dart';

void main() {
  test('dispatch announces the trigger and completes on resolve', () async {
    final hub = PurchaseTriggerHub();
    addTearDown(hub.dispose);
    final trigger = SimulatedCheckoutTrigger(productId: 'p1', id: 't1');

    final announced = hub.triggers.first;
    final outcome = hub.dispatch(trigger);

    expect(await announced, same(trigger));
    expect(hub.find('t1'), same(trigger));

    hub.resolve('t1', ReflectionOutcome.skipped);
    expect(await outcome, ReflectionOutcome.skipped);
    expect(hub.find('t1'), isNull);
  });

  test('allows triggers with no item name, price or merchant', () async {
    final hub = PurchaseTriggerHub();
    addTearDown(hub.dispose);
    final trigger = SimulatedCheckoutTrigger(productId: 'broken');

    final outcome = hub.dispatch(trigger);
    expect(hub.find(trigger.id)?.itemName, isNull);
    hub.resolve(trigger.id, ReflectionOutcome.decideLater);
    expect(await outcome, ReflectionOutcome.decideLater);
  });

  test('does not interrupt whitelisted merchants', () async {
    const rules = [
      SiteRule(
        id: 'r',
        domain: 'groceries.example',
        type: SiteRuleType.whitelist,
      ),
    ];
    final hub = PurchaseTriggerHub(
      shouldInterrupt: (t) => shouldInterruptPurchase(t, rules),
    );
    addTearDown(hub.dispose);

    final allowed = SimulatedCheckoutTrigger(
      productId: 'p',
      merchant: 'https://www.groceries.example/cart',
    );
    expect(await hub.dispatch(allowed), isNull);
    expect(hub.find(allowed.id), isNull);

    final other = SimulatedCheckoutTrigger(
      productId: 'p',
      merchant: 'shop.example',
    );
    unawaited(hub.dispatch(other));
    expect(hub.find(other.id), isNotNull);
  });

  test('SiteRule matches subdomains and URLs but not lookalikes', () {
    const rule = SiteRule(
      id: 'r',
      domain: 'shop.example',
      type: SiteRuleType.blacklist,
    );
    expect(rule.matches('shop.example'), isTrue);
    expect(rule.matches('https://www.shop.example/item/1'), isTrue);
    expect(rule.matches('eu.shop.example'), isTrue);
    expect(rule.matches('notshop.example'), isFalse);
    expect(rule.matches(null), isFalse);
  });
}
