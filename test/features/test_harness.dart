import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/app.dart';
import 'package:impulse_stop/core/util/clock.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/local/key_value_store.dart';
import 'package:impulse_stop/data/repositories/local_repositories.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';
import 'package:material_ui/material_ui.dart';

final testNow = DateTime(2026, 11, 20, 15);

/// Phone-like width, matching the ~400px layout requirement.
const compactSize = Size(400, 860);

/// Desktop/web window.
const wideSize = Size(1280, 860);

/// An in-memory store, optionally pre-loaded with a demo persona so the
/// app starts past onboarding.
Future<InMemoryKeyValueStore> seededStore([DemoPersona? persona]) async {
  final store = InMemoryKeyValueStore();
  if (persona != null) {
    await LocalReflectionHistoryRepository(store)
        .replaceAll(persona.historyAsOf(testNow));
    await LocalSiteRuleRepository(store).replaceAll(persona.siteRules);
    await LocalProfileRepository(store).save(persona.profile);
  }
  return store;
}

extension AppTester on WidgetTester {
  Future<ProviderContainer> pumpApp({
    KeyValueStore? store,
    Size size = compactSize,
  }) async {
    view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(view.reset);

    await pumpWidget(
      ProviderScope(
        overrides: [
          keyValueStoreProvider.overrideWithValue(
            store ?? InMemoryKeyValueStore(),
          ),
          clockProvider.overrideWithValue(() => testNow),
        ],
        child: const ImpulseStopApp(),
      ),
    );
    await pumpAndSettle();
    return ProviderScope.containerOf(element(find.byType(ImpulseStopApp)));
  }

  Future<void> tapAndSettle(Finder finder) async {
    await ensureVisible(finder);
    await pumpAndSettle();
    await tap(finder);
    await pumpAndSettle();
  }
}
