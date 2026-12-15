import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/data/models/models.dart';
import 'package:impulse_stop/data/seed/demo_personas.dart';
import 'package:impulse_stop/features/history/presentation/history_screen.dart';
import 'package:impulse_stop/features/home/checkout/simulated_checkout_screen.dart';
import 'package:impulse_stop/features/home/presentation/home_screen.dart';
import 'package:impulse_stop/features/onboarding/presentation/onboarding_screen.dart';
import 'package:impulse_stop/features/reflection/presentation/reflection_modal.dart';
import 'package:impulse_stop/features/settings/presentation/settings_screen.dart';
import 'package:impulse_stop/features/settings/presentation/site_rules_screen.dart';
import 'package:impulse_stop/services/reflection_engine/reflection_engine_provider.dart';
import 'package:material_ui/material_ui.dart';

import 'test_harness.dart';

void main() {
  group('onboarding gate', () {
    testWidgets('first launch shows onboarding, with progress and back', (
      tester,
    ) async {
      await tester.pumpApp();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('Step 1 of 7'), findsOneWidget);

      await tester.tapAndSettle(find.byKey(const Key('onboarding-next')));
      expect(find.text('Step 2 of 7'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget, reason: 'income slider');

      await tester.tapAndSettle(find.byTooltip('Back'));
      expect(find.text('Step 1 of 7'), findsOneWidget);
    });

    testWidgets('completing onboarding lands on home and persists', (
      tester,
    ) async {
      final container = await tester.pumpApp();

      await tester.enterText(find.byType(TextFormField), 'Sam');
      for (var i = 0; i < 4; i++) {
        await tester.tapAndSettle(find.byKey(const Key('onboarding-next')));
      }
      await tester.enterText(find.byKey(const Key('goal-title')), 'A bike');
      await tester.tapAndSettle(find.byKey(const Key('onboarding-next')));

      // Hourly wage, then the AI coach style, which is now the last step.
      await tester.tapAndSettle(find.byKey(const Key('onboarding-next')));
      expect(find.text('Choose your AI coach style'), findsOneWidget);
      await tester.tapAndSettle(find.text('Direct'));

      expect(find.text("Let's go"), findsOneWidget);
      await tester.tapAndSettle(find.byKey(const Key('onboarding-next')));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Hi, Sam'), findsOneWidget);
      final profile = container.read(profileRepositoryProvider).current!;
      expect(profile.topGoal?.title, 'A bike');
      expect(container.read(coachToneProvider), 'direct');
    });

    testWidgets('a demo persona skips onboarding', (tester) async {
      await tester.pumpApp();
      await tester.tapAndSettle(find.byKey(const Key('persona-bert')));
      expect(find.text('Hi, Bert'), findsOneWidget);
    });

    testWidgets('returning users go straight to home', (tester) async {
      await tester.pumpApp(store: await seededStore(DemoPersona.lisa));
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.text('Hi, Lisa'), findsOneWidget);
      expect(find.byKey(const Key('saving-pig-slot')), findsOneWidget);
    });

    testWidgets('deleting all data returns to onboarding', (tester) async {
      await tester.pumpApp(store: await seededStore(DemoPersona.lisa));
      await tester.tapAndSettle(find.text('Settings'));
      await tester.tapAndSettle(find.byKey(const Key('delete-everything')));
      await tester.tapAndSettle(find.byKey(const Key('confirm-dialog-ok')));

      expect(find.byType(OnboardingScreen), findsOneWidget);
    });
  });

  group('shell navigation', () {
    for (final (label, size) in [
      ('compact', compactSize),
      ('wide', wideSize),
    ]) {
      testWidgets('tabs reach every top-level screen ($label)', (tester) async {
        await tester.pumpApp(
          store: await seededStore(DemoPersona.bert),
          size: size,
        );
        expect(
          find.byType(size == compactSize ? NavigationBar : NavigationRail),
          findsOneWidget,
        );

        await tester.tapAndSettle(find.text('History'));
        expect(find.byType(HistoryScreen), findsOneWidget);

        await tester.tapAndSettle(find.text('Settings'));
        expect(find.byType(SettingsScreen), findsOneWidget);

        await tester.tapAndSettle(find.text('Whitelist and blacklist'));
        expect(find.byType(SiteRulesScreen), findsOneWidget);
        expect(find.text('pharmacy.example'), findsOneWidget);

        await tester.tapAndSettle(find.text('Home'));
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'no overflow');
      });
    }
  });

  group('simulated checkout → reflection modal', () {
    Future<void> openCheckout(
      WidgetTester tester, {
      Size size = compactSize,
    }) async {
      await tester.pumpApp(
        store: await seededStore(DemoPersona.lisa),
        size: size,
      );
      await tester.tapAndSettle(find.byKey(const Key('simulate-checkout')));
      expect(find.byType(SimulatedCheckoutScreen), findsOneWidget);
    }

    testWidgets('Buy opens the reflection over the shop and ends in an '
        'outcome', (tester) async {
      await openCheckout(tester);
      await tester.tapAndSettle(find.byKey(const Key('buy-button')));

      expect(find.byType(ReflectionDialog), findsOneWidget);
      // Shop page is still underneath the modal.
      expect(
        find.byType(SimulatedCheckoutScreen, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.textContaining('Oversized denim jacket'), findsWidgets);

      // Step through however many steps the engine produced.
      while (find
          .byKey(const Key('reflection-continue'))
          .evaluate()
          .isNotEmpty) {
        await tester.tapAndSettle(find.byKey(const Key('reflection-continue')));
      }
      expect(find.text('Where did you land?'), findsOneWidget);
      for (final o in ReflectionOutcome.values) {
        expect(find.byKey(Key('outcome-${o.name}')), findsOneWidget);
      }

      await tester.tapAndSettle(find.byKey(const Key('outcome-skipped')));

      // Letting go offers to put the amount toward the top goal.
      expect(find.byKey(const Key('goal-credit-dialog')), findsOneWidget);
      await tester.tapAndSettle(find.text('Not now'));

      expect(find.byType(ReflectionDialog), findsNothing);
      expect(find.byType(SimulatedCheckoutScreen), findsOneWidget);
      expect(find.text('Okay, nothing was bought.'), findsOneWidget);

      await tester.tapAndSettle(find.text('History'));
      expect(find.text('Let go'), findsWidgets);
    });

    testWidgets('letting go can be added to the top goal', (tester) async {
      await openCheckout(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SimulatedCheckoutScreen)),
      );
      final before = container.read(profileProvider)!.topGoal!;

      await tester.tapAndSettle(find.byKey(const Key('buy-button')));
      while (find
          .byKey(const Key('reflection-continue'))
          .evaluate()
          .isNotEmpty) {
        await tester.tapAndSettle(find.byKey(const Key('reflection-continue')));
      }
      await tester.tapAndSettle(find.byKey(const Key('outcome-skipped')));
      await tester.tapAndSettle(find.byKey(const Key('goal-credit-confirm')));

      final after = container.read(profileProvider)!.topGoal!;
      expect(after.savedAmount, before.savedAmount + 649);
      expect(after.id, before.id, reason: 'top goal must not be reordered');

      // The home card reflects it without a reload.
      await tester.tapAndSettle(find.text('Home'));
      expect(find.textContaining('4549 kr'), findsWidgets);
    });

    testWidgets('buying never offers a goal credit', (tester) async {
      await openCheckout(tester);
      await tester.tapAndSettle(find.byKey(const Key('buy-button')));
      while (find
          .byKey(const Key('reflection-continue'))
          .evaluate()
          .isNotEmpty) {
        await tester.tapAndSettle(find.byKey(const Key('reflection-continue')));
      }
      await tester.tapAndSettle(find.byKey(const Key('outcome-bought')));

      expect(find.byKey(const Key('goal-credit-dialog')), findsNothing);
      expect(find.byType(ReflectionDialog), findsNothing);
    });

    testWidgets('closing the modal records "decide later"', (tester) async {
      await openCheckout(tester, size: wideSize);
      await tester.tapAndSettle(find.byKey(const Key('buy-button')));
      await tester.tapAndSettle(find.byKey(const Key('reflection-close')));

      expect(find.byType(ReflectionDialog), findsNothing);
      expect(
        find.text("Saved for later. You'll find it in your history."),
        findsOneWidget,
      );
    });

    testWidgets('an unreadable listing still gets a gentle reflection', (
      tester,
    ) async {
      await openCheckout(tester);
      await tester.tapAndSettle(find.text('Unreadable listing'));
      await tester.tapAndSettle(find.byKey(const Key('buy-button')));

      expect(find.textContaining("couldn't read the details"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('whitelisted sites are not interrupted', (tester) async {
      await openCheckout(tester);
      await tester.tapAndSettle(find.text('Statistics textbook'));
      await tester.tapAndSettle(find.byKey(const Key('buy-button')));

      expect(find.byType(ReflectionDialog), findsNothing);
      expect(find.textContaining('Whitelisted site'), findsOneWidget);
    });
  });
}
