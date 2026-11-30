import 'package:shared_preferences/shared_preferences.dart';

/// Persistence choice: **shared_preferences** (storing JSON strings).
///
/// Why not Hive?
///  * Our data is tiny (one profile, a few hundred reflections, a handful of
///    site rules), so a key-value store with JSON is plenty.
///  * shared_preferences is a first-party Flutter package that works on
///    web (localStorage), macOS, Windows, Linux, and later iOS/Android, with
///    zero native setup and no codegen/type adapters.
///  * Hive's original package is no longer actively maintained, and its
///    adapters would add a build_runner step for the whole team.
///
/// Everything stays on-device: no network calls are made by this layer.
/// If data grows (e.g. years of history), swap the implementation behind
/// [KeyValueStore] or the repositories without touching features.
abstract interface class KeyValueStore {
  /// Synchronous read from the in-memory cache.
  String? read(String key);

  Future<void> write(String key, String value);

  Future<void> remove(String key);
}

/// Central list of storage keys. Bump the version prefix on breaking
/// schema changes and add a migration.
abstract final class StorageKeys {
  static const _prefix = 'impulse_stop.v1';
  static const profile = '$_prefix.profile';
  static const history = '$_prefix.history';
  static const siteRules = '$_prefix.siteRules';

  static const all = {profile, history, siteRules};
}

/// [KeyValueStore] backed by [SharedPreferencesWithCache]: reads are
/// synchronous from cache (which lets the router decide on onboarding
/// without a loading screen), writes are persisted asynchronously.
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore._(this._prefs);

  static Future<SharedPreferencesStore> create() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: StorageKeys.all,
      ),
    );
    return SharedPreferencesStore._(prefs);
  }

  final SharedPreferencesWithCache _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

/// In-memory [KeyValueStore] for tests and previews.
class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initial])
    : _values = {...?initial};

  final Map<String, String> _values;

  @override
  String? read(String key) => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> remove(String key) async => _values.remove(key);
}
