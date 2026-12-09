import 'package:impulse_stop/data/models/spending_category.dart';

/// "A purchase is about to happen."
///
/// This is the only thing the reflection flow knows about where a purchase
/// came from. Concrete sources:
///  * [SimulatedCheckoutTrigger] — the in-app fake product page (today).
///  * BrowserExtensionTrigger — future: a checkout detected in the browser.
///  * Mobile share-sheet / accessibility triggers — future.
///
/// Every field except [id] and [occurredAt] may be `null`: extraction from
/// real shop pages fails regularly, and the flow must still work.
abstract interface class PurchaseTrigger {
  /// Unique per trigger; used to route to and resolve the reflection.
  String get id;

  DateTime get occurredAt;

  String? get itemName;

  double? get price;

  /// Shop name or domain, e.g. `quickthreads.example`.
  String? get merchant;

  /// Best guess at a category, if the source has one.
  SpendingCategory? get categoryHint;
}
