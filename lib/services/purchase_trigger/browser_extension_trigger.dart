import 'dart:collection';

import 'package:impulse_stop/core/util/ids.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_hub.dart';

/// A [PurchaseTrigger] handed over by the Chrome extension (see
/// `extension/`), which detected a checkout on a real shop.
///
/// The reflection flow cannot tell this apart from
/// [SimulatedCheckoutTrigger], which is the point: the in-app demo and the
/// real browser trigger run exactly the same flow.
class BrowserExtensionTrigger implements PurchaseTrigger {
  BrowserExtensionTrigger({
    required this.sourceId,
    this.itemName,
    this.price,
    this.merchant,
    this.categoryHint,
    String? id,
    DateTime? occurredAt,
  }) : id = id ?? newId(),
       occurredAt = occurredAt ?? DateTime.now();

  /// The extension's own id for this detection (`tid` in the handoff URL).
  ///
  /// Source-specific detail the flow never sees; [BrowserExtensionSource]
  /// uses it to recognise the same handoff arriving twice.
  final String sourceId;

  @override
  final String id;

  @override
  final DateTime occurredAt;

  @override
  final String? itemName;

  @override
  final double? price;

  @override
  final String? merchant;

  @override
  final SpendingCategory? categoryHint;
}

/// The browser extension as a trigger *source*.
///
/// The extension opens the app at `/incoming?...`; that route parses the
/// parameters and calls [handoff], which puts the purchase on the same hub
/// the simulated checkout uses.
class BrowserExtensionSource {
  BrowserExtensionSource(this._hub);

  /// How many handoff ids to remember. The browser can re-open the same URL
  /// (a reload, a restored tab, the back button), and each of those would
  /// otherwise start a second reflection for a purchase already handled.
  static const int _remembered = 50;

  final PurchaseTriggerHub _hub;
  final Queue<String> _seen = Queue<String>();

  /// Announces a purchase the extension detected.
  ///
  /// Completes with the user's outcome, or `null` when the handoff was a
  /// repeat or the user's site rules said not to interrupt.
  Future<ReflectionOutcome?> handoff({
    required String sourceId,
    String? itemName,
    double? price,
    String? merchant,
    SpendingCategory? categoryHint,
  }) {
    if (!_isNew(sourceId)) return Future<ReflectionOutcome?>.value();
    return _hub.dispatch(
      BrowserExtensionTrigger(
        sourceId: sourceId,
        itemName: itemName,
        price: price,
        merchant: merchant,
        categoryHint: categoryHint,
      ),
    );
  }

  /// Records [sourceId] and reports whether it had not been seen before. An
  /// empty id carries no identity, so it is always treated as new.
  bool _isNew(String sourceId) {
    if (sourceId.isEmpty) return true;
    if (_seen.contains(sourceId)) return false;
    _seen.addLast(sourceId);
    if (_seen.length > _remembered) _seen.removeFirst();
    return true;
  }
}
