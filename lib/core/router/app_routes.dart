import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Typed, named routes.
///
/// Each route is a small value class: its constructor takes the route's
/// parameters with real Dart types, and `fromState` parses them back out of
/// a [GoRouterState]. Navigation goes through [AppNavigation] so call sites
/// never assemble path strings or parameter maps by hand.
///
/// This gives the same guarantees as `go_router_builder` without adding a
/// build_runner/codegen step to a student project. If the team later wants
/// codegen, each class maps 1:1 onto a `GoRouteData` subclass.
///
/// This file deliberately imports no feature code, so features can navigate
/// without creating a dependency cycle with the router configuration.
sealed class AppRoute {
  const AppRoute();

  /// The go_router route name.
  String get name;

  Map<String, String> get pathParameters => const {};

  Map<String, String> get queryParameters => const {};
}

/// First-launch onboarding. The router redirects here until a profile exists.
final class OnboardingRoute extends AppRoute {
  const OnboardingRoute();

  static const routeName = 'onboarding';
  static const path = '/onboarding';

  @override
  String get name => routeName;
}

final class HomeRoute extends AppRoute {
  const HomeRoute();

  static const routeName = 'home';
  static const path = '/home';

  @override
  String get name => routeName;
}

/// Simulated product page (child of home). Stands in for a real shop page
/// until the browser extension exists.
final class CheckoutRoute extends AppRoute {
  const CheckoutRoute({required this.productId});

  factory CheckoutRoute.fromState(GoRouterState state) =>
      CheckoutRoute(productId: state.pathParameters[_productId] ?? '');

  static const routeName = 'checkout';
  static const _productId = 'productId';

  /// Relative path: nested under [HomeRoute].
  static const path = 'checkout/:$_productId';

  final String productId;

  @override
  String get name => routeName;

  @override
  Map<String, String> get pathParameters => {_productId: productId};
}

final class HistoryRoute extends AppRoute {
  const HistoryRoute();

  static const routeName = 'history';
  static const path = '/history';

  @override
  String get name => routeName;
}

final class SettingsRoute extends AppRoute {
  const SettingsRoute();

  static const routeName = 'settings';
  static const path = '/settings';

  @override
  String get name => routeName;
}

/// Site whitelist/blacklist management (child of settings).
final class SiteRulesRoute extends AppRoute {
  const SiteRulesRoute();

  static const routeName = 'siteRules';

  /// Relative path: nested under [SettingsRoute].
  static const path = 'sites';

  @override
  String get name => routeName;
}

/// The reflection flow, opened as a modal over whatever is underneath.
///
/// It only carries the id of a pending purchase trigger. The flow looks the
/// trigger up through the `PurchaseTriggerHub`, so it never knows (or cares)
/// whether it came from the simulated checkout, a browser extension or a
/// mobile share sheet. If the trigger can't be found (e.g. after a web page
/// refresh), the flow still runs with an "unknown item".
final class ReflectionRoute extends AppRoute {
  const ReflectionRoute({required this.triggerId});

  factory ReflectionRoute.fromState(GoRouterState state) =>
      ReflectionRoute(triggerId: state.pathParameters[_triggerId] ?? '');

  static const routeName = 'reflection';
  static const _triggerId = 'triggerId';
  static const path = '/reflect/:$_triggerId';

  final String triggerId;

  @override
  String get name => routeName;

  @override
  Map<String, String> get pathParameters => {_triggerId: triggerId};
}

/// Entry point for a purchase the Chrome extension detected.
///
/// The extension opens `<app>#/incoming?item=...&price=...&merchant=...`
/// plus a `tid`; see `extension/common/handoff.js`, which builds exactly
/// these four parameters and nothing else. All of them are optional except
/// `tid`: extraction from real shop pages fails regularly, and a pause with
/// no item name is still worth offering.
///
/// The route hands the purchase to the `PurchaseTriggerHub` and steps aside,
/// so from the reflection flow's point of view it is indistinguishable from
/// the in-app simulated checkout.
final class IncomingHandoffRoute extends AppRoute {
  const IncomingHandoffRoute({
    this.itemName,
    this.price,
    this.merchant,
    this.sourceId = '',
  });

  /// Parses the handoff parameters. Anything unusable is dropped rather than
  /// guessed at: a malformed price becomes "no price", never 0.
  factory IncomingHandoffRoute.fromUri(Uri uri) {
    final query = uri.queryParameters;
    return IncomingHandoffRoute(
      itemName: _clean(query[_item]),
      price: _parsePrice(query[_price]),
      merchant: _clean(query[_merchant]),
      sourceId: query[_sourceId]?.trim() ?? '',
    );
  }

  factory IncomingHandoffRoute.fromState(GoRouterState state) =>
      IncomingHandoffRoute.fromUri(state.uri);

  static const routeName = 'incoming';
  static const path = '/incoming';
  static const _item = 'item';
  static const _price = 'price';
  static const _merchant = 'merchant';
  static const _sourceId = 'tid';

  final String? itemName;
  final double? price;
  final String? merchant;

  /// The extension's own id for this detection, used to ignore a handoff
  /// that arrives twice (a reload, a restored tab, the back button).
  final String sourceId;

  @override
  String get name => routeName;

  @override
  Map<String, String> get queryParameters => {
    if (itemName != null) _item: itemName!,
    if (price != null) _price: '$price',
    if (merchant != null) _merchant: merchant!,
    if (sourceId.isNotEmpty) _sourceId: sourceId,
  };

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// Accepts the shapes a shop page yields: `1299`, `1299.50`, `1 299,50`.
  static double? _parsePrice(String? raw) {
    if (raw == null) return null;
    final cleaned = raw
        .replaceAll(RegExp(r'[\s\u00a0]'), '')
        .replaceAll(',', '.');
    final value = double.tryParse(cleaned);
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }
}

/// Typed navigation helpers on [BuildContext].
extension AppNavigation on BuildContext {
  void goTo(AppRoute route) => goNamed(
    route.name,
    pathParameters: route.pathParameters,
    queryParameters: route.queryParameters,
  );

  Future<T?> pushTo<T extends Object?>(AppRoute route) => pushNamed<T>(
    route.name,
    pathParameters: route.pathParameters,
    queryParameters: route.queryParameters,
  );
}

/// Typed navigation helpers on [GoRouter], for code that lives above the
/// router's navigator (e.g. the purchase trigger listener).
extension AppRouterNavigation on GoRouter {
  Future<T?> pushTo<T extends Object?>(AppRoute route) => pushNamed<T>(
    route.name,
    pathParameters: route.pathParameters,
    queryParameters: route.queryParameters,
  );
}
