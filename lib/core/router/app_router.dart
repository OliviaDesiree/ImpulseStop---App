import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:impulse_stop/core/router/app_routes.dart';
import 'package:impulse_stop/core/router/app_shell.dart';
import 'package:impulse_stop/data/data_providers.dart';
import 'package:impulse_stop/features/history/presentation/history_screen.dart';
import 'package:impulse_stop/features/home/checkout/simulated_checkout_screen.dart';
import 'package:impulse_stop/features/home/presentation/home_screen.dart';
import 'package:impulse_stop/features/onboarding/presentation/onboarding_screen.dart';
import 'package:impulse_stop/features/reflection/presentation/incoming_handoff_screen.dart';
import 'package:impulse_stop/features/reflection/presentation/reflection_modal.dart';
import 'package:impulse_stop/features/settings/presentation/settings_screen.dart';
import 'package:impulse_stop/features/settings/presentation/site_rules_screen.dart';
import 'package:material_ui/material_ui.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// The app's [GoRouter].
///
/// Route map:
///   /onboarding                  OnboardingRoute (outside the shell)
///   /home                        HomeRoute       ┐
///   /home/checkout/:productId    CheckoutRoute   │ StatefulShellRoute
///   /history                     HistoryRoute    │ (bottom bar / rail)
///   /settings                    SettingsRoute   │
///   /settings/sites              SiteRulesRoute  ┘
///   /reflect/:triggerId          ReflectionRoute (modal, root navigator)
///   /incoming?item&price&...     IncomingHandoffRoute (browser extension)
///
/// Onboarding gate: until a profile exists every location redirects to
/// /onboarding; once it exists /onboarding redirects home. The router
/// re-checks whenever the profile appears or is deleted.
final routerProvider = Provider<GoRouter>((ref) {
  final profiles = ref.watch(profileRepositoryProvider);
  final onboardingGate = _StreamListenable(
    profiles.watch().map((p) => p != null).distinct(),
  );
  ref.onDispose(onboardingGate.dispose);

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: HomeRoute.path,
    refreshListenable: onboardingGate,
    debugLogDiagnostics: kDebugMode,
    redirect: (context, state) {
      final onboarded = profiles.current != null;
      final atOnboarding = state.matchedLocation == OnboardingRoute.path;
      if (!onboarded && !atOnboarding) return OnboardingRoute.path;
      if (onboarded && atOnboarding) return HomeRoute.path;
      return null;
    },
    errorBuilder: (context, state) => _NotFoundScreen(uri: state.uri),
    routes: [
      GoRoute(path: '/', redirect: (_, _) => HomeRoute.path),
      GoRoute(
        name: OnboardingRoute.routeName,
        path: OnboardingRoute.path,
        builder: (_, _) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: HomeRoute.routeName,
                path: HomeRoute.path,
                builder: (_, _) => const HomeScreen(),
                routes: [
                  GoRoute(
                    name: CheckoutRoute.routeName,
                    path: CheckoutRoute.path,
                    builder: (_, state) => SimulatedCheckoutScreen(
                      productId: CheckoutRoute.fromState(state).productId,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: HistoryRoute.routeName,
                path: HistoryRoute.path,
                builder: (_, _) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: SettingsRoute.routeName,
                path: SettingsRoute.path,
                builder: (_, _) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    name: SiteRulesRoute.routeName,
                    path: SiteRulesRoute.path,
                    builder: (_, _) => const SiteRulesScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        name: IncomingHandoffRoute.routeName,
        path: IncomingHandoffRoute.path,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) => IncomingHandoffScreen(
          handoff: IncomingHandoffRoute.fromState(state),
        ),
      ),
      GoRoute(
        name: ReflectionRoute.routeName,
        path: ReflectionRoute.path,
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (_, state) => ReflectionModalPage(
          key: state.pageKey,
          triggerId: ReflectionRoute.fromState(state).triggerId,
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Adapts a stream to the [Listenable] that `refreshListenable` expects.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen({required this.uri});

  final Uri uri;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text("We couldn't find $uri", textAlign: TextAlign.center),
            FilledButton(
              onPressed: () => context.goTo(const HomeRoute()),
              child: const Text('Go home'),
            ),
          ],
        ),
      ),
    ),
  );
}
