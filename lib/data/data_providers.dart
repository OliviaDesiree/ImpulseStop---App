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

/// Reactive views on the repositories, shared by features that only read.
final profileStreamProvider = StreamProvider<UserProfile?>(
  (ref) => ref.watch(profileRepositoryProvider).watch(),
);

final historyStreamProvider = StreamProvider<List<PurchaseConsideration>>(
  (ref) => ref.watch(reflectionHistoryRepositoryProvider).watch(),
);

final siteRulesStreamProvider = StreamProvider<List<SiteRule>>(
  (ref) => ref.watch(siteRuleRepositoryProvider).watch(),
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
