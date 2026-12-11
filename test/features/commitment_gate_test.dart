import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/local/key_value_store.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/repositories/local_repositories.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';
import 'package:impulse_stop/features/reflection/presentation/reflection_modal.dart';
import 'package:material_ui/material_ui.dart';

import 'test_harness.dart';

/// Lisa, with a commitment in place and a budget set far out of reach, so
/// that only the commitment gate can fire and the test cannot be confused by
/// a budget warning.
Future<InMemoryKeyValueStore> storeWithCommitment({
  double cap = 0,
  bool noBuyWeekends = false,
}) async {
  final store = await seededStore(DemoPersona.lisa);
  await LocalProfileRepository(store).save(
    DemoPersona.lisa.profile.copyWith(
      commitmentMonthlyCap: cap,
      commitmentNoBuyWeekends: noBuyWeekends,
      monthlyBudget: 100000,
    ),
  );
  return store;
}

/// Opens the fake shop, starts a reflection and walks it to the outcome step.
Future<ProviderContainer> reachOutcomeStep(
  WidgetTester tester,
  InMemoryKeyValueStore store,
) async {
  final container = await tester.pumpApp(store: store);
  await tester.tapAndSettle(find.byKey(const Key('simulate-checkout')));
  await tester.tapAndSettle(find.byKey(const Key('buy-button')));
  while (find.byKey(const Key('reflection-continue')).evaluate().isNotEmpty) {
    await tester.tapAndSettle(find.byKey(const Key('reflection-continue')));
  }
  return container;
}

/// Lisa's seeded history already contains the jacket as a *let go*, so a
/// bought entry with this name can only be the one this test made.
bool boughtTheJacket(ProviderContainer container) => container
    .read(historyProvider)
    .any(
      (c) =>
          c.outcome == ReflectionOutcome.bought &&
          c.itemName == 'Oversized denim jacket',
    );

void main() {
  group('commitment gate', () {
    // The regression test for the bug this feature shipped with: the cap was
    // stored and shown in Settings, and nothing ever asked about it.
    testWidgets('a purchase over the cap asks twice before it is recorded', (
      tester,
    ) async {
      final container = await reachOutcomeStep(
        tester,
        await storeWithCommitment(cap: 1),
      );

      await tester.tapAndSettle(find.byKey(const Key('outcome-bought')));
      expect(find.text('A moment for your commitment'), findsOneWidget);

      await tester.tapAndSettle(find.byKey(const Key('commitment-continue')));
      expect(find.text('Confirm your decision'), findsOneWidget);

      await tester.tapAndSettle(find.byKey(const Key('commitment-confirm')));
      expect(boughtTheJacket(container), isTrue);
      expect(find.byType(ReflectionDialog), findsNothing);
    });

    testWidgets('going back at the first question records nothing', (
      tester,
    ) async {
      final container = await reachOutcomeStep(
        tester,
        await storeWithCommitment(cap: 1),
      );

      await tester.tapAndSettle(find.byKey(const Key('outcome-bought')));
      await tester.tapAndSettle(find.byKey(const Key('commitment-go-back')));

      // The user is returned to the reflection, not dropped out of it.
      expect(find.byType(ReflectionDialog), findsOneWidget);
      expect(boughtTheJacket(container), isFalse);
    });

    testWidgets('keeping the commitment at the second question records '
        'nothing', (tester) async {
      final container = await reachOutcomeStep(
        tester,
        await storeWithCommitment(cap: 1),
      );

      await tester.tapAndSettle(find.byKey(const Key('outcome-bought')));
      await tester.tapAndSettle(find.byKey(const Key('commitment-continue')));
      await tester.tapAndSettle(find.byKey(const Key('commitment-keep')));

      expect(find.byType(ReflectionDialog), findsOneWidget);
      expect(boughtTheJacket(container), isFalse);
    });

    testWidgets('with no commitment set, nothing extra is asked', (
      tester,
    ) async {
      final container = await reachOutcomeStep(
        tester,
        await storeWithCommitment(),
      );

      await tester.tapAndSettle(find.byKey(const Key('outcome-bought')));

      expect(find.text('A moment for your commitment'), findsNothing);
      expect(boughtTheJacket(container), isTrue);
    });
  });
}
