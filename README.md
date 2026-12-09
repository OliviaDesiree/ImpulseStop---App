# ImpulseStop

A mindful-spending app that **interrupts impulse purchases with a short
reflection instead of blocking them**. Built for the *Interaction Design and
AI* course.

This repository is the app **skeleton**: navigation, state wiring, data
layer and the reflection engine seam are real; screen content is mostly
placeholder (look for `TODO(...)` comments).

## Running it

Requires Flutter **3.47+** (Dart 3.13+). From the repo root:

```sh
flutter pub get
```

**Desktop**

```sh
flutter run -d macos     # needs Xcode
flutter run -d windows   # needs Visual Studio with "Desktop development with C++"
flutter run -d linux     # needs clang, cmake, ninja, GTK 3 dev headers
```

**Web**

```sh
flutter run -d chrome --no-web-resources-cdn
flutter build web --no-web-resources-cdn   # output in build/web
```

`--no-web-resources-cdn` bundles CanvasKit with the app instead of fetching
it from Google's CDN (see *Privacy* below).

**Checks**

```sh
flutter analyze
flutter test
```

## Demoing

- On the first onboarding screen, pick **Lisa** (20, student, fast fashion,
  travel goal) or **Bert** (65, retired, electronics, environmental goal) to
  skip onboarding. You can switch later in *Settings → Demo personas*.
- *Home → Simulate a checkout* opens a fake shop page. **Buy now** fires the
  ImpulseStop pop-up, standing in for the future browser extension. The
  product chips include a whitelisted shop (no pause) and an "unreadable
  listing" with no name or price (graceful degradation).

## The browser extension

`extension/` holds a Chrome extension that spots a checkout on a real shop
and opens the reflection flow at `/incoming`, so the pause can be
demonstrated on zalando.se rather than on a fake product page. It contains
no reflection logic and cannot block a purchase. See
[extension/README.md](extension/README.md) for installing, demoing and its
permission model.

## Architecture

```
lib/
  main.dart, app.dart        bootstrap, ProviderScope, MaterialApp.router
  core/                      theme, responsive layout, typed routes, shared widgets
  data/                      models, repositories (abstract + local), persistence, seed personas
  services/
    reflection_engine/       ReflectionEngine + RuleBasedReflectionEngine (+ local-model seam)
    purchase_trigger/        PurchaseTrigger + hub + simulated and extension sources
extension/                   Chrome extension: the real-world purchase trigger
  features/<name>/
    application/             controllers and pure logic (no widgets)
    presentation/            screens and widgets
```

- **Purchase triggers → reflection.** Any source (the simulated checkout,
  the Chrome extension, later a mobile share sheet) dispatches a
  `PurchaseTrigger` to the `PurchaseTriggerHub` and awaits the outcome. The
  app pushes the reflection modal route with only the trigger id. The flow
  looks the trigger up in the hub and never knows where it came from. Item
  name, price, merchant and category may all be missing.
- **Reflection as data.** `ReflectionEngine.buildSteps(profile, history,
  item)` returns a list of sealed `ReflectionStep`s (insight or open prompt).
  The UI renders them generically, and `ReflectionPlan` always appends one
  `OutcomeStep`: **bought / let go / decide later**. Closing the modal counts
  as "decide later", so the user is never forced to choose.
- **AI seam.** `RuleBasedReflectionEngine` (default) is deterministic and
  offline: hours of work (or budget share if there's no wage), month-to-date
  category spend, top goal, and two open questions.
  `LocalModelReflectionEngine` is a documented stub. Swap it in
  `reflectionEngineProvider`. `ReflectionCopyGuidelines` encodes the "no
  guilt, no yes/no questions" rules and is enforced by tests.
- **State: Riverpod.** Dependencies (engine, trigger hub, repositories) are
  providers, so they can be swapped in one place and overridden in tests.
  Each feature owns its own controllers. Repositories are the source of
  truth; features derive state from them.
- **Persistence: shared_preferences** with JSON (works on web, desktop and
  mobile with no codegen). Hidden behind `KeyValueStore` and repository
  interfaces.
- **Routing: go_router** with named routes and typed route classes
  (`CheckoutRoute(productId: …)`, no codegen). Onboarding gates the app:
  no profile means `/onboarding`.
- **Responsive.** No fixed widths; content is capped with max-widths. Bottom
  navigation bar below 600 px, navigation rail above. The reflection modal
  is full-screen on compact widths. Widget tests run at 400 px and 1280 px.
- Uses `package:material_ui` (Material is no longer bundled in the Flutter
  framework as of 3.44).

## Privacy

All user data stays on the device; the app code makes no network calls.
On **web**, the Flutter engine itself can still request fonts (Roboto and
Noto fallbacks) from Google Fonts unless fonts are bundled. Bundling a font
and configuring the engine's font fallback is an open TODO if strict
offline web is required.
