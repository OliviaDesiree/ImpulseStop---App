import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:impulse_stop/data/local/key_value_store.dart';

/// A single JSON value stored under one key, with an in-memory cache and a
/// change stream. Repositories are thin wrappers around this.
class StoredDocument<T> {
  StoredDocument({
    required this._store,
    required this._key,
    required this._decode,
    required this._encode,
    required this._fallback,
  });

  final KeyValueStore _store;
  final String _key;
  final T Function(Object? json) _decode;
  final Object? Function(T value) _encode;
  final T _fallback;

  final StreamController<T> _changes = StreamController<T>.broadcast();
  T? _cache;
  bool _loaded = false;

  /// The current value. Corrupt or missing data yields the fallback rather
  /// than crashing the app.
  T get value {
    if (!_loaded) {
      _cache = _load();
      _loaded = true;
    }
    return _cache as T;
  }

  /// Emits the current value immediately, then every change.
  Stream<T> watch() => Stream<T>.multi((controller) {
    controller.add(value);
    final subscription = _changes.stream.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = subscription.cancel;
  });

  Future<void> set(T newValue) async {
    _cache = newValue;
    _loaded = true;
    _changes.add(newValue);
    await _store.write(_key, jsonEncode(_encode(newValue)));
  }

  Future<void> clear() async {
    _cache = _fallback;
    _loaded = true;
    _changes.add(_fallback);
    await _store.remove(_key);
  }

  Future<void> dispose() => _changes.close();

  T _load() {
    final raw = _store.read(_key);
    if (raw == null) return _fallback;
    try {
      return _decode(jsonDecode(raw));
    } on Object catch (error) {
      // TODO(data): surface a "we couldn't read some saved data" notice.
      debugPrint(
        'StoredDocument($_key): failed to decode, using fallback. '
        '$error',
      );
      return _fallback;
    }
  }
}
