import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:impulse_stop/app.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/local/key_value_store.dart';
import 'package:material_ui/material_ui.dart';
//hhjhh
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load on-device storage before the first frame so the router can decide
  // between onboarding and home synchronously (no splash flicker).
  final store = await SharedPreferencesStore.create();

  runApp(
    // State management: Riverpod.
    //  * Dependencies such as the ReflectionEngine, PurchaseTriggerHub and
    //    repositories are providers, so swapping the rule-based engine for a
    //    local model, or the simulated trigger for a browser extension, is a
    //    one-line change, and tests override them without mocks.
    //  * No BuildContext is needed to read state, which keeps business logic
    //    in plain Dart classes (controllers) instead of widgets: a must for
    //    the planned mobile port.
    //  * Each feature declares its own (mostly auto-disposed) providers, so
    //    state lives at the feature level rather than in one global store.
    // Chosen over `provider`, which relies on the widget tree and
    // BuildContext and offers weaker compile-time safety.
    ProviderScope(
      overrides: [keyValueStoreProvider.overrideWithValue(store)],
      child: const ImpulseStopApp(),
    ),
  );
}
