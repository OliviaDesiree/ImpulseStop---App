/**
 * Notices that a purchase is about to happen, and offers the pause.
 *
 * Two moments count as "about to buy":
 *  1. Landing on a cart or checkout page.
 *  2. Pressing a buy or add-to-cart control.
 *
 * The click is only *observed*. The listener is registered as passive, so
 * this script structurally cannot call preventDefault — the purchase always
 * goes through and ImpulseStop offers the pause alongside it. That is the
 * design the preliminary review asked for: no blocking, no auto-clicking,
 * lean on the return and cancellation window instead.
 *
 * The site rules are checked *before* anything is read from the page, so on
 * a site the user whitelisted this script never touches the DOM at all.
 */

(() => {
  'use strict';

  const { adapters, popup } = ImpulseStop;
  const adapter = adapters.forHost();
  const domain = location.hostname.replace(/^www\./, '').toLowerCase();

  /** Keys we have already offered a pause for, so one item asks once. */
  const offered = new Set();

  /** Cached answer from the background worker for this page. */
  let pausePermitted = null;

  /** Set when the user says "don't pause here"; stops this page immediately. */
  let muted = false;

  let currentUrl = location.href;

  /**
   * Sends a message to the background worker.
   *
   * Returns null instead of throwing when the extension was reloaded or
   * disabled mid-session, which would otherwise log an uncaught error on the
   * shop's page.
   *
   * @param {Record<string, unknown>} message
   * @returns {Promise<Record<string, unknown> | null>}
   */
  async function ask(message) {
    try {
      return (await chrome.runtime.sendMessage(message)) ?? null;
    } catch {
      return null;
    }
  }

  /**
   * Whether the user's rules allow a pause here. Asked once per page load.
   *
   * @returns {Promise<boolean>}
   */
  async function pauseAllowed() {
    if (muted) return false;
    pausePermitted ??= ask({ type: 'shouldPause', host: location.hostname });
    const verdict = await pausePermitted;
    return verdict?.pause === true;
  }

  /**
   * Identifies what the pause was offered for, so arriving at the cart and
   * then pressing checkout does not ask twice about the same thing.
   *
   * @param {'page' | 'control'} trigger
   * @param {{ itemName: string | null, price: number | null }} product
   * @returns {string}
   */
  function keyFor(trigger, product) {
    return trigger === 'page'
      ? `page:${location.pathname}`
      : `item:${product.itemName ?? ''}:${product.price ?? ''}`;
  }

  /**
   * Offers the pause, unless the rules forbid it or we already asked about
   * this item.
   *
   * @param {'page' | 'control'} trigger
   * @returns {Promise<void>}
   */
  async function offerPause(trigger) {
    if (muted || popup.isOpen()) return;
    if (!(await pauseAllowed())) return;

    const product = adapters.extractProduct(adapter);
    const key = keyFor(trigger, product);
    if (offered.has(key)) return;
    offered.add(key);

    popup.show({
      itemName: product.itemName,
      price: product.price,
      currency: product.currency,
      domain,
      onReflect: () => {
        void ask({
          type: 'handoff',
          host: location.hostname,
          itemName: product.itemName,
          price: product.price,
          currency: product.currency,
        });
      },
      onDismiss: () => {},
      onMute: () => {
        muted = true;
        void ask({ type: 'mute', domain });
      },
    });
  }

  /** Re-checks after a client-side navigation. @returns {void} */
  function onLocationChange() {
    if (location.href === currentUrl) return;
    currentUrl = location.href;
    // A new page means new rules and a new item.
    offered.clear();
    pausePermitted = null;
    popup.hide();
    if (adapters.isPurchasePage(adapter)) void offerPause('page');
  }

  if (adapters.isPurchasePage(adapter)) void offerPause('page');

  document.addEventListener(
    'click',
    (event) => {
      if (adapters.isBuyControl(event.target)) void offerPause('control');
    },
    // capture: see the click even if the shop stops propagation.
    // passive: makes preventDefault a no-op, so this can never block a buy.
    { capture: true, passive: true },
  );

  window.addEventListener('popstate', onLocationChange);
  window.addEventListener('hashchange', onLocationChange);
  // Shops that navigate with history.pushState fire no event, so poll the
  // URL. One string comparison per second is cheaper than observing the DOM.
  setInterval(onLocationChange, 1000);
})();
