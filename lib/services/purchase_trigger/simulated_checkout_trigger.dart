import 'package:impulse_stop/core/util/ids.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger_hub.dart';

/// A [PurchaseTrigger] fired by the in-app simulated product page.
///
/// It stands in for the future browser extension during demos and user
/// tests. [productId] is source-specific detail the flow never sees.
class SimulatedCheckoutTrigger implements PurchaseTrigger {
  SimulatedCheckoutTrigger({
    required this.productId,
    this.itemName,
    this.price,
    this.merchant,
    this.categoryHint,
    String? id,
    DateTime? occurredAt,
  }) : id = id ?? newId(),
       occurredAt = occurredAt ?? DateTime.now();

  final String productId;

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

/// The simulated checkout as a trigger *source*: turns a Buy tap on the
/// fake product page into a dispatched [SimulatedCheckoutTrigger].
class SimulatedCheckoutSource {
  SimulatedCheckoutSource(this._hub);

  final PurchaseTriggerHub _hub;

  /// Fires the ImpulseStop pop-up for a fake product. Any field may be null
  /// to simulate a failed extraction.
  Future<ReflectionOutcome?> buy({
    required String productId,
    String? itemName,
    double? price,
    String? merchant,
    SpendingCategory? categoryHint,
  }) => _hub.dispatch(
    SimulatedCheckoutTrigger(
      productId: productId,
      itemName: itemName,
      price: price,
      merchant: merchant,
      categoryHint: categoryHint,
    ),
  );
}
