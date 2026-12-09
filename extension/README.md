# ImpulseStop browser extension

The real-world trigger for ImpulseStop. It does one job: notice that a
purchase is about to happen on a real shop, offer a small pause, and hand
the purchase over to the ImpulseStop app.

It contains **no reflection logic, no AI, no scoring and no user data**
beyond the site rules. All the thinking happens in the Flutter app.

## What it does not do

By design, and because the preliminary design review asked for it:

- It **never blocks a purchase**. The click listener is registered as
  passive, so `preventDefault` is a no-op — the extension structurally
  cannot stop a checkout, only offer a pause alongside it.
- It never auto-clicks, hides or disables anything on the page.
- It makes **no network requests at all**: no analytics, no remote config,
  no model calls. The only thing it opens is the ImpulseStop app.
- It reads product data only (JSON-LD, microdata, Open Graph, the product
  heading). It never reads inputs, textareas or form contents, so payment
  and address fields are out of reach by construction.

## Installing it

1. Open `chrome://extensions` and turn on **Developer mode**.
2. **Load unpacked** → select this `extension/` folder.
3. Click the ImpulseStop icon to open the settings.
4. Set **Where the pause opens** to wherever the app is served.

## Pointing it at the app

**Local build** (the default, and what works with no setup):

```sh
flutter run -d chrome --web-port=5555 --no-web-resources-cdn
```

The extension ships pointing at `http://localhost:5555`, so this needs no
configuration at all.

**Hosted build**:

```sh
flutter build web --no-web-resources-cdn --base-href /ImpulseStop---App/
```

Publish `build/web`, then paste that address into the settings. Note that
GitHub Pages has to be enabled in the repository's settings first, which
needs the repository owner — worth sorting out well before the demo.

Either way the address is a setting, so you can switch between a local and
a published build during the demo without reloading the extension.

## Demoing it

1. Open the app once and finish onboarding — a handoff that arrives before
   a profile exists lands on the onboarding screen instead (see
   *Limitations*). Pick **Lisa** for fashion or **Bert** for electronics.
2. Make sure the app is running or published at the address in the
   extension's settings.
3. Go to zalando.se, amazon.se or elgiganten.se.
4. Either open a cart or checkout page, or press a buy / add-to-cart
   button. The purchase goes through as normal and the pause appears in the
   bottom-right corner.
5. **Take a moment** opens the app's reflection flow with the item and
   price filled in. **Don't pause here** adds the shop to the whitelist, on
   the spot — that is the whitelist/blacklist idea from the review feedback,
   demonstrated rather than described.

## How detection works

Two moments count as "about to buy":

1. **Arriving at a cart or checkout page**, matched per site by URL pattern.
2. **Pressing a buy control**, matched by its label in Swedish and English.

Item and price come from structured data first (JSON-LD → microdata → Open
Graph → the `h1`), with per-site selectors only as a hint. When a shop
changes its markup, the result is a pause with no item name rather than no
pause at all — the app is built to handle every field being missing.

The site rules are checked **before anything is installed**, so on a
whitelisted site the content script registers no listeners, starts no timer
and never reads the page — not even the label of a button you click.

## Permissions, and why each one is needed

| Permission | Why |
| --- | --- |
| `storage` | The site rules and the app address. Local, never synced to a Google account. |
| `scripting` | Registering a content script for a shop the user adds themselves. |
| `*://*.zalando.se/*`, `*://*.amazon.se/*`, `*://*.elgiganten.se/*` | The three shops with adapters, declared in the manifest. |
| `optional_host_permissions` | Nothing is granted up front. A shop the user adds is marked *Needs access* until they accept Chrome's own prompt, and removing the shop hands that access back. |

There is deliberately no `tabs` permission: the extension opens and reuses
the app's tab without being able to read what is in any other tab.

## Adding a shop

Two steps:

1. Add the domain on the options page and accept the permission prompt.
   The generic detector (URL patterns plus structured data) often works
   without any code.
2. If it does not, append one object to `SITES` in `content/adapters.js`
   with a `purchasePath` pattern and, if needed, `nameSelector` /
   `priceSelector` hints. Everything is optional; anything you leave out
   falls back to the generic behaviour.

## Files

```
manifest.json          Manifest V3, least-privilege permissions
background.js          Applies the site rules; builds the handoff; owns the app tab
common/site_rules.js   Domain matching, identical in behaviour to SiteRule in the app
common/defaults.js     Shipped rules and the default app address
common/settings.js     chrome.storage wrapper
common/handoff.js      The URL contract with the Flutter app
content/adapters.js    Per-site detection and extraction
content/popup.js       The pause card (closed shadow DOM, inline styles)
content/detect.js      Watches for the pre-purchase moment
options/               Settings page
test/                  node --test, no dependencies
```

## Tests

```sh
node --test extension/test/*.test.js
```

Covers domain matching, the handoff URL contract and price parsing. The DOM
and Chrome APIs are left to manual testing on the live shops, which is where
they actually break.

## Limitations

Worth naming in the CDR rather than discovering on stage:

- **Selectors need verifying.** The adapters were written against how these
  shops are generally built, not against a live page on the day. Walk
  through each shop once before the demo; if an item name is missing, the
  pause still appears, just without it.
- **Cart pages have no single item.** On a multi-item cart the pause shows
  "This purchase" with no price.
- **Rules live in two places.** The extension has its own list, and the app
  has one in *Settings → Sites*. They do not sync; the extension's list is
  what decides whether a pause appears in the browser.
- **Currency.** The app formats money using the currency in the user's
  profile, so set the demo profile to SEK when demoing Swedish shops.
- **Onboarding gate.** A handoff that arrives before a profile exists is
  redirected to onboarding and dropped.
- **Desktop Chrome only.** Manifest V3 extensions cannot inject into mobile
  Safari or Chrome; a mobile trigger needs a Safari web extension or an
  Android accessibility service. This is a platform constraint, not a
  framework choice.
- **Not published.** Loaded unpacked for the demo; publishing to the Chrome
  Web Store would require a developer account and review.
