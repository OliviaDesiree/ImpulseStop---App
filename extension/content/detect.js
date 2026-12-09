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
 * The site rules are checked before anything at all happens here: on a
 * whitelisted site no listeners are installed, no timer runs and the page is
 * never touched.
 */

(() => {
  'use strict';

  const { adapters, popup } = ImpulseStop;
  const adapter = adapters.forHost();
  const domain = location.hostname.replace(/^www\./, '').toLowerCase();

  /**
   * Whether a pause has already been offered for the page currently open.
   *
   * One flag covers both triggers on purpose. Arriving at the cart and then
   * pressing "Till kassan" is one purchase, not two, and asking twice about
   * it is exactly the nagging the design is meant to avoid. Reset on every
   * navigation, so the next product gets its own pause.
   */
  let offeredHere = false;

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
   * Offers the pause, unless one was already offered for this page.
   *
   * @returns {Promise<void>}
   */
  async function offerPause() {
    if (muted || offeredHere || popup.isOpen()) return;
    // Re-checked here as well as at startup, so a rule the user changes
    // while the tab is open takes effect without a reload.
    if (!(await pauseAllowed())) return;

    offeredHere = true;
    const product = adapters.extractProduct(adapter);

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
    // A new page means a new purchase, and possibly new rules.
    offeredHere = false;
    pausePermitted = null;
    popup.hide();
    if (adapters.isPurchasePage(adapter)) void offerPause();
  }

  /**
   * Starts watching this page.
   *
   * Nothing is installed until the site rules have been checked, so on a
   * whitelisted shop this script registers no listeners, starts no timer and
   * never reads the page — not even the label of a button the user clicks.
   *
   * @returns {Promise<void>}
   */
  async function start() {
    if (!(await pauseAllowed())) return;

    if (adapters.isPurchasePage(adapter)) void offerPause();

    document.addEventListener(
      'click',
      (event) => {
        if (adapters.isBuyControl(event.target)) void offerPause();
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
  }

  void start();
})();
