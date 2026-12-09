import 'package:flutter/foundation.dart';

/// Which list a [SiteRule] belongs to.
enum SiteRuleType {
  /// Trusted sites: ImpulseStop never steps in here (e.g. the weekly
  /// grocery shop).
  whitelist('Never interrupt'),

  /// Sites where the user wants ImpulseStop to always offer a pause, even
  /// when other heuristics wouldn't (e.g. a favourite fast-fashion shop).
  blacklist('Always offer a pause');

  const SiteRuleType(this.label);

  final String label;

  static SiteRuleType? tryParse(Object? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// A per-site rule managed in Settings. Matching is by domain suffix, so a
/// rule for `shop.example` also matches `www.shop.example`.
@immutable
class SiteRule {
  const SiteRule({required this.id, required this.domain, required this.type});

  factory SiteRule.fromJson(Map<String, Object?> json) => SiteRule(
    id: json['id']! as String,
    domain: json['domain']! as String,
    type: SiteRuleType.tryParse(json['type']) ?? SiteRuleType.blacklist,
  );

  final String id;

  /// Normalised domain, e.g. `shop.example` (see [normalizeDomain]).
  final String domain;
  final SiteRuleType type;

  /// Whether this rule applies to [merchantOrUrl] (a domain, URL or shop
  /// name as reported by a purchase trigger).
  bool matches(String? merchantOrUrl) {
    if (merchantOrUrl == null) return false;
    final candidate = normalizeDomain(merchantOrUrl);
    if (candidate.isEmpty) return false;
    return candidate == domain || candidate.endsWith('.$domain');
  }

  /// Lower-cases and strips scheme, `www.`, path and port.
  static String normalizeDomain(String input) {
    var value = input.trim().toLowerCase();
    value = value.replaceFirst(RegExp('^[a-z]+://'), '');
    value = value.replaceFirst(RegExp('^www\\.'), '');
    value = value.split(RegExp('[/:?#]')).first;
    return value;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'domain': domain,
    'type': type.name,
  };

  @override
  bool operator ==(Object other) =>
      other is SiteRule &&
      other.id == id &&
      other.domain == domain &&
      other.type == type;

  @override
  int get hashCode => Object.hash(id, domain, type);
}
