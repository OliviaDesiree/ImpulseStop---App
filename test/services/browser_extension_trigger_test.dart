import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/purchase_trigger/browser_extension_trigger.dart';
import 'package:impulse_stop/services/purchase_trigger/interrupt_policy.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_hub.dart';

/// The URL the Chrome extension opens, as built by
/// `extension/common/handoff.js`. Kept verbatim so a change on either side
/// shows up as a failing test rather than a silent no-op at the demo.
Uri handoffUri(String query) => Uri.parse('/incoming?$query');

void main() {
  group('IncomingHandoffRoute', () {
    test('reads what the extension sends', () {
      final route = IncomingHandoffRoute.fromUri(
        handoffUri(
          'item=Trenchcoat+oversized&price=1299&merchant=zalando.se&tid=abc',
        ),
      );

      expect(route.itemName, 'Trenchcoat oversized');
      expect(route.price, 1299);
      expect(route.merchant, 'zalando.se');
      expect(route.sourceId, 'abc');
    });

    test('survives a handoff where extraction found nothing', () {
      final route = IncomingHandoffRoute.fromUri(
        handoffUri('merchant=amazon.se&tid=abc'),
      );

      expect(route.itemName, isNull);
      expect(route.price, isNull);
      expect(route.merchant, 'amazon.se');
      expect(route.sourceId, 'abc');
    });

    test('accepts the number shapes a shop page yields', () {
      double? priceOf(String raw) =>
          IncomingHandoffRoute.fromUri(handoffUri('price=$raw')).price;

      expect(priceOf('1299'), 1299);
      expect(priceOf('3490.5'), 3490.5);
      expect(priceOf('1%20299%2C50'), 1299.5);
    });

    test('drops a price it cannot trust rather than guessing', () {
      double? priceOf(String raw) =>
          IncomingHandoffRoute.fromUri(handoffUri('price=$raw')).price;

      expect(priceOf(''), isNull);
      expect(priceOf('kr'), isNull);
      expect(priceOf('0'), isNull);
      expect(priceOf('-5'), isNull);
    });

    test('round-trips through its query parameters', () {
      const route = IncomingHandoffRoute(
        itemName: 'Kaffe & te',
        price: 99,
        merchant: 'shop.se',
        sourceId: 'abc',
      );
      final parsed = IncomingHandoffRoute.fromUri(
        Uri(path: '/incoming', queryParameters: route.queryParameters),
      );

      expect(parsed.itemName, 'Kaffe & te');
      expect(parsed.price, 99);
      expect(parsed.merchant, 'shop.se');
      expect(parsed.sourceId, 'abc');
    });
  });

  group('BrowserExtensionSource', () {
    test('announces the handoff as a purchase trigger', () async {
      final hub = PurchaseTriggerHub();
      addTearDown(hub.dispose);
      final source = BrowserExtensionSource(hub);

      final announced = hub.triggers.first;
      unawaited(
        source.handoff(
          sourceId: 'tid-1',
          itemName: 'Trenchcoat',
          price: 1299,
          merchant: 'zalando.se',
        ),
      );

      final trigger = await announced;
      expect(trigger, isA<BrowserExtensionTrigger>());
      expect(trigger.itemName, 'Trenchcoat');
      expect(trigger.price, 1299);
      expect(trigger.merchant, 'zalando.se');
      expect((trigger as BrowserExtensionTrigger).sourceId, 'tid-1');
    });

    test('ignores the same handoff arriving twice', () async {
      final hub = PurchaseTriggerHub();
      addTearDown(hub.dispose);
      final source = BrowserExtensionSource(hub);
      final announced = <PurchaseTrigger>[];
      final subscription = hub.triggers.listen(announced.add);
      addTearDown(subscription.cancel);

      unawaited(source.handoff(sourceId: 'tid-1', itemName: 'Trenchcoat'));
      final repeat = await source.handoff(
        sourceId: 'tid-1',
        itemName: 'Trenchcoat',
      );
      await Future<void>.delayed(Duration.zero);

      expect(repeat, isNull, reason: 'a reload must not start a second flow');
      expect(announced, hasLength(1));
    });

    test('treats a handoff with no id as new every time', () async {
      final hub = PurchaseTriggerHub();
      addTearDown(hub.dispose);
      final source = BrowserExtensionSource(hub);
      final announced = <PurchaseTrigger>[];
      final subscription = hub.triggers.listen(announced.add);
      addTearDown(subscription.cancel);

      unawaited(source.handoff(sourceId: '', itemName: 'Trenchcoat'));
      unawaited(source.handoff(sourceId: '', itemName: 'Trenchcoat'));
      await Future<void>.delayed(Duration.zero);

      expect(announced, hasLength(2));
    });

    test('does not interrupt on a whitelisted shop', () async {
      const rules = [
        SiteRule(
          id: 'r',
          domain: 'apotea.se',
          type: SiteRuleType.whitelist,
        ),
      ];
      final hub = PurchaseTriggerHub(
        shouldInterrupt: (trigger) => shouldInterruptPurchase(trigger, rules),
      );
      addTearDown(hub.dispose);
      final source = BrowserExtensionSource(hub);
      final announced = <PurchaseTrigger>[];
      final subscription = hub.triggers.listen(announced.add);
      addTearDown(subscription.cancel);

      final whitelisted = await source.handoff(
        sourceId: 'tid-1',
        merchant: 'apotea.se',
      );
      unawaited(source.handoff(sourceId: 'tid-2', merchant: 'zalando.se'));
      await Future<void>.delayed(Duration.zero);

      expect(whitelisted, isNull);
      expect(announced, hasLength(1));
      expect(announced.single.merchant, 'zalando.se');
    });
  });
}
