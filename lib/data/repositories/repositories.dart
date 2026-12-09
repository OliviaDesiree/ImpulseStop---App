import 'package:impulse_stop/data/models/models.dart';

/// Repository interfaces. Features depend on these, never on the local
/// implementations, so storage can change (or gain an encrypted variant)
/// without touching UI or state code.
///
/// Reads are synchronous (served from an in-memory cache) and `watch()`
/// streams emit the current value first, then every change. Repositories
/// are the single source of truth; feature state is derived from them.

abstract interface class ProfileRepository {
  /// `null` until onboarding is completed (or after the user deletes data).
  UserProfile? get current;

  Stream<UserProfile?> watch();

  Future<void> save(UserProfile profile);

  Future<void> clear();
}

abstract interface class ReflectionHistoryRepository {
  /// All considerations, newest first.
  List<PurchaseConsideration> get all;

  Stream<List<PurchaseConsideration>> watch();

  /// Inserts or replaces by id.
  Future<void> upsert(PurchaseConsideration consideration);

  Future<void> delete(String id);

  Future<void> replaceAll(List<PurchaseConsideration> considerations);

  Future<void> clear();
}

abstract interface class SiteRuleRepository {
  List<SiteRule> get all;

  Stream<List<SiteRule>> watch();

  /// Inserts or replaces by id.
  Future<void> upsert(SiteRule rule);

  Future<void> delete(String id);

  Future<void> replaceAll(List<SiteRule> rules);

  Future<void> clear();
}
