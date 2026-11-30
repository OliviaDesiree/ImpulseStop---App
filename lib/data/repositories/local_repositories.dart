import 'package:impulse_stop/data/local/key_value_store.dart';
import 'package:impulse_stop/data/local/stored_document.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/repositories/repositories.dart';

/// On-device implementations of the repository interfaces.

class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository(KeyValueStore store)
    : _doc = StoredDocument<UserProfile?>(
        store: store,
        key: StorageKeys.profile,
        decode: (json) =>
            json == null ? null : UserProfile.fromJson(_asMap(json)),
        encode: (profile) => profile?.toJson(),
        fallback: null,
      );

  final StoredDocument<UserProfile?> _doc;

  @override
  UserProfile? get current => _doc.value;

  @override
  Stream<UserProfile?> watch() => _doc.watch();

  @override
  Future<void> save(UserProfile profile) => _doc.set(profile);

  @override
  Future<void> clear() => _doc.clear();

  Future<void> dispose() => _doc.dispose();
}

class LocalReflectionHistoryRepository implements ReflectionHistoryRepository {
  LocalReflectionHistoryRepository(KeyValueStore store)
    : _doc = StoredDocument<List<PurchaseConsideration>>(
        store: store,
        key: StorageKeys.history,
        decode: (json) => [
          for (final item in json! as List<Object?>)
            PurchaseConsideration.fromJson(_asMap(item)),
        ],
        encode: (list) => [for (final c in list) c.toJson()],
        fallback: const [],
      );

  final StoredDocument<List<PurchaseConsideration>> _doc;

  @override
  List<PurchaseConsideration> get all => _doc.value;

  @override
  Stream<List<PurchaseConsideration>> watch() => _doc.watch();

  @override
  Future<void> upsert(PurchaseConsideration consideration) => replaceAll([
    consideration,
    for (final c in all)
      if (c.id != consideration.id) c,
  ]);

  @override
  Future<void> delete(String id) => replaceAll([
    for (final c in all)
      if (c.id != id) c,
  ]);

  @override
  Future<void> replaceAll(List<PurchaseConsideration> considerations) {
    final sorted = [...considerations]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _doc.set(List.unmodifiable(sorted));
  }

  @override
  Future<void> clear() => _doc.clear();

  Future<void> dispose() => _doc.dispose();
}

class LocalSiteRuleRepository implements SiteRuleRepository {
  LocalSiteRuleRepository(KeyValueStore store)
    : _doc = StoredDocument<List<SiteRule>>(
        store: store,
        key: StorageKeys.siteRules,
        decode: (json) => [
          for (final item in json! as List<Object?>)
            SiteRule.fromJson(_asMap(item)),
        ],
        encode: (list) => [for (final r in list) r.toJson()],
        fallback: const [],
      );

  final StoredDocument<List<SiteRule>> _doc;

  @override
  List<SiteRule> get all => _doc.value;

  @override
  Stream<List<SiteRule>> watch() => _doc.watch();

  @override
  Future<void> upsert(SiteRule rule) => replaceAll([
    for (final r in all)
      if (r.id != rule.id) r,
    rule,
  ]);

  @override
  Future<void> delete(String id) => replaceAll([
    for (final r in all)
      if (r.id != id) r,
  ]);

  @override
  Future<void> replaceAll(List<SiteRule> rules) =>
      _doc.set(List.unmodifiable(rules));

  @override
  Future<void> clear() => _doc.clear();

  Future<void> dispose() => _doc.dispose();
}

Map<String, Object?> _asMap(Object? json) => json! as Map<String, Object?>;
