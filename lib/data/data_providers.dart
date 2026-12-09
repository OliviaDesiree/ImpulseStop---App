import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:impulse_stop/data/local/key_value_store.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/repositories/local_repositories.dart';
import 'package:impulse_stop/data/repositories/repositories.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';

/// Data-layer dependencies. These are *dependencies*, not app state: each
/// feature derives its own state from the repositories it needs.

/// Overridden in `main.dart` (shared_preferences) and in tests (in-memory).
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw UnimplementedError(
    'keyValueStoreProvider must be overridden in ProviderScope.',
  ),
);

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final repo = LocalProfileRepository(ref.watch(keyValueStoreProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

final reflectionHistoryRepositoryProvider =
    Provider<ReflectionHistoryRepository>((ref) {
      final repo = LocalReflectionHistoryRepository(
        ref.watch(keyValueStoreProvider),
      );
      ref.onDispose(repo.dispose);
      return repo;
    });

final siteRuleRepositoryProvider = Provider<SiteRuleRepository>((ref) {
  final repo = LocalSiteRuleRepository(ref.watch(keyValueStoreProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

/// Live, read-only views on the repositories.
///
/// They start from the repository's synchronous cache (no loading flash)
/// and follow its change stream. Features derive their own state from
/// these; nothing here is mutable app state.
abstract class _RepositoryView<T> extends Notifier<T> {
  T currentValue();

  Stream<T> changes();

  @override
  T build() {
    final subscription = changes().listen((value) => state = value);
    ref.onDispose(subscription.cancel);
    return currentValue();
  }
}

class _ProfileView extends _RepositoryView<UserProfile?> {
  @override
  UserProfile? currentValue() => ref.watch(profileRepositoryProvider).current;

  @override
  Stream<UserProfile?> changes() =>
      ref.watch(profileRepositoryProvider).watch();
}

class _HistoryView extends _RepositoryView<List<PurchaseConsideration>> {
  @override
  List<PurchaseConsideration> currentValue() =>
      ref.watch(reflectionHistoryRepositoryProvider).all;

  @override
  Stream<List<PurchaseConsideration>> changes() =>
      ref.watch(reflectionHistoryRepositoryProvider).watch();
}

class _SiteRulesView extends _RepositoryView<List<SiteRule>> {
  @override
  List<SiteRule> currentValue() => ref.watch(siteRuleRepositoryProvider).all;

  @override
  Stream<List<SiteRule>> changes() =>
      ref.watch(siteRuleRepositoryProvider).watch();
}

/// The stored profile, or `null` before onboarding.
final profileProvider = NotifierProvider<_ProfileView, UserProfile?>(
  _ProfileView.new,
);

/// All reflections, newest first.
final historyProvider =
    NotifierProvider<_HistoryView, List<PurchaseConsideration>>(
      _HistoryView.new,
    );

final siteRulesProvider = NotifierProvider<_SiteRulesView, List<SiteRule>>(
  _SiteRulesView.new,
);

/// Cross-repository operations: loading a demo persona and wiping all data.
class LocalDataService {
  LocalDataService(this._ref);

  final Ref _ref;

  Future<void> loadPersona(DemoPersona persona, DateTime now) async {
    await _ref
        .read(reflectionHistoryRepositoryProvider)
        .replaceAll(persona.historyAsOf(now));
    await _ref.read(siteRuleRepositoryProvider).replaceAll(persona.siteRules);
    // Saved last: a profile appearing is what releases the onboarding gate.
    await _ref.read(profileRepositoryProvider).save(persona.profile);
  }

  /// Deletes everything ImpulseStop has stored on this device. The router
  /// then sends the user back to onboarding.
  Future<void> deleteEverything() async {
    await _ref.read(reflectionHistoryRepositoryProvider).clear();
    await _ref.read(siteRuleRepositoryProvider).clear();
    await _ref.read(profileRepositoryProvider).clear();
  }
}

final localDataServiceProvider = Provider<LocalDataService>(
  LocalDataService.new,
);
