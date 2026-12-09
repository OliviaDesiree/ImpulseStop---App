import 'package:impulse_stop/data/models/site_rule.dart';
import 'package:impulse_stop/services/purchase_trigger/purchase_trigger.dart';

/// Whether ImpulseStop should offer a pause for [trigger], given the user's
/// site rules.
///
///  * Whitelisted merchant → never interrupt.
///  * Otherwise → interrupt. Blacklisted sites are always interrupted; for
///    now that's the same as the default.
///
/// TODO(extension): once real triggers exist, add heuristics (time of day,
/// price threshold, category rank) for non-listed sites, and let the
/// blacklist override them.
bool shouldInterruptPurchase(PurchaseTrigger trigger, List<SiteRule> rules) {
  final whitelisted = rules.any(
    (r) => r.type == SiteRuleType.whitelist && r.matches(trigger.merchant),
  );
  return !whitelisted;
}
