/**
 * The one piece of shared knowledge between the extension and the Flutter
 * app: the shape of the handoff URL.
 *
 *   <app base>#/incoming?item=...&price=...&merchant=...&tid=...
 *
 * The app serves hash-based routes, so everything after `#` is the route the
 * app reads; see IncomingHandoffRoute in lib/core/router/app_routes.dart,
 * which parses exactly these four parameters.
 *
 * Deliberately NOT sent:
 *  * the currency — the app formats money in the currency from the user's
 *    own profile, so a currency scraped off a shop page would only ever
 *    disagree with it;
 *  * the page URL, the full cart, or anything identifying — the app is told
 *    one item, one price and one shop domain, nothing more.
 */

/**
 * @typedef {{ id: string, itemName: string | null, price: number | null,
 *             merchant: string | null }} Handoff
 */

/**
 * Builds the URL that opens the reflection flow for a detected purchase.
 *
 * @param {string} appBaseUrl where the Flutter web build is served
 * @param {Handoff} handoff
 * @returns {string}
 * @throws {TypeError} when `appBaseUrl` is not a valid URL
 */
export function buildHandoffUrl(appBaseUrl, handoff) {
  const base = new URL(appBaseUrl);
  base.search = '';
  base.hash = '';
  // Flutter's base href always ends in a slash; without it the app is served
  // from the parent directory and the build cannot find its assets.
  if (!base.pathname.endsWith('/')) base.pathname += '/';

  const params = new URLSearchParams();
  if (handoff.itemName) params.set('item', handoff.itemName);
  if (typeof handoff.price === 'number' && Number.isFinite(handoff.price)) {
    params.set('price', String(handoff.price));
  }
  if (handoff.merchant) params.set('merchant', handoff.merchant);
  params.set('tid', handoff.id);

  return `${base.toString()}#/incoming?${params.toString()}`;
}
