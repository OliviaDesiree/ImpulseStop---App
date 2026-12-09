/**
 * The pause pop-up.
 *
 * Constraints it has to satisfy, from the preliminary design review:
 *  * Never blocks the page. It is a small corner card, not a modal, it does
 *    not cover the buy button, and it never takes focus or stops a click.
 *  * No guilt and no yes/no question (see copy_guidelines.dart for the rules
 *    the reflection prompts are held to; COPY below follows the same ones).
 *  * The host page cannot reach it: it lives in a closed shadow root with its
 *    own styles, so the shop's CSS cannot restyle or hide it.
 *
 * It contains no reflection logic. Pressing the primary button hands off to
 * the ImpulseStop app, which is where all the thinking happens.
 */

var ImpulseStop = ImpulseStop || {};

ImpulseStop.popup = (() => {
  'use strict';

  /**
   * Every user-visible string, in one place so the wording can be reviewed
   * against the copy guidelines without reading the DOM code.
   */
  const COPY = {
    title: 'A pause, if you want one.',
    unknownItem: 'This purchase',
    reflect: 'Take a moment',
    dismiss: 'Not now',
    mute: (domain) => `Don't pause on ${domain}`,
    close: 'Dismiss',
    region: 'ImpulseStop',
  };

  const CSS = `
    :host { all: initial; }
    * { box-sizing: border-box; margin: 0; padding: 0; }

    .card {
      --sage: #7bae9e;
      --peach: #f2b5a0;
      --surface: #fffdfb;
      --ink: #2f3a37;
      --ink-soft: #5d6b66;
      --line: rgba(47, 58, 55, 0.12);

      width: 304px;
      padding: 16px;
      border: 1px solid var(--line);
      border-radius: 18px;
      background: var(--surface);
      box-shadow: 0 10px 30px rgba(31, 41, 38, 0.16);
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto,
        'Helvetica Neue', Arial, sans-serif;
      font-size: 14px;
      line-height: 1.45;
      color: var(--ink);
      text-align: left;
      animation: rise 220ms ease-out;
    }

    @media (prefers-color-scheme: dark) {
      .card {
        --surface: #22282a;
        --ink: #eef2f0;
        --ink-soft: #b3c0bb;
        --line: rgba(238, 242, 240, 0.16);
        box-shadow: 0 10px 30px rgba(0, 0, 0, 0.45);
      }
    }

    @keyframes rise {
      from { opacity: 0; transform: translateY(8px); }
      to   { opacity: 1; transform: translateY(0); }
    }
    @media (prefers-reduced-motion: reduce) {
      .card { animation: none; }
    }

    .head { display: flex; gap: 10px; align-items: flex-start; }
    .mark { flex: 0 0 auto; line-height: 0; }
    .copy { flex: 1 1 auto; min-width: 0; }
    .title { font-size: 15px; font-weight: 600; }
    .item {
      margin-top: 2px;
      color: var(--ink-soft);
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    .price { margin-top: 1px; font-weight: 600; }

    .close {
      flex: 0 0 auto;
      width: 24px; height: 24px;
      border: 0; border-radius: 50%;
      background: transparent;
      color: var(--ink-soft);
      font-size: 17px; line-height: 1;
      cursor: pointer;
    }
    .close:hover { background: var(--line); }

    .actions { display: flex; gap: 8px; margin-top: 14px; }
    button.action {
      flex: 1 1 auto;
      padding: 9px 12px;
      border-radius: 999px;
      border: 1px solid transparent;
      font: inherit; font-weight: 600;
      cursor: pointer;
    }
    .primary { background: var(--sage); color: #0f1f1b; }
    .primary:hover { filter: brightness(1.05); }
    .ghost {
      background: transparent;
      border-color: var(--line);
      color: var(--ink);
    }
    .ghost:hover { background: var(--line); }

    .mute {
      display: block;
      margin-top: 10px;
      border: 0; padding: 0;
      background: none;
      color: var(--ink-soft);
      font: inherit; font-size: 12px;
      text-decoration: underline;
      cursor: pointer;
    }

    :focus-visible { outline: 2px solid var(--sage); outline-offset: 2px; }
  `;

  /** Original piggy-bank mark, drawn inline so the pop-up needs no assets. */
  const MARK = `
    <svg viewBox="0 0 32 32" width="32" height="32" aria-hidden="true"
         focusable="false">
      <path d="M6.2 5.2 L13.4 9.4 L10.2 14.2 Z" fill="#e79c86"/>
      <path d="M25.8 5.2 L18.6 9.4 L21.8 14.2 Z" fill="#e79c86"/>
      <circle cx="16" cy="18" r="10.6" fill="#f2b5a0"/>
      <rect x="11.4" y="9.1" width="9.2" height="2.3" rx="1.15" fill="#7bae9e"/>
      <circle cx="11.9" cy="16" r="1.1" fill="#6b4c43"/>
      <circle cx="20.1" cy="16" r="1.1" fill="#6b4c43"/>
      <ellipse cx="16" cy="21.6" rx="5.4" ry="3.7" fill="#e79c86"/>
      <ellipse cx="14.2" cy="21.6" rx="0.95" ry="1.2" fill="#fffdfb"/>
      <ellipse cx="17.8" cy="21.6" rx="0.95" ry="1.2" fill="#fffdfb"/>
    </svg>
  `;

  /** @type {HTMLElement | null} */
  let hostElement = null;
  /** @type {ShadowRoot | null} */
  let root = null;

  /**
   * The short form Swedish shops print, e.g. "kr" rather than "SEK".
   *
   * @param {string | null} currency
   * @returns {string}
   */
  function currencySuffix(currency) {
    const code = String(currency || 'SEK').toUpperCase();
    const short = { SEK: 'kr', NOK: 'kr', DKK: 'kr', EUR: '\u20ac', USD: '$', GBP: '\u00a3' };
    return short[code] ?? code;
  }

  /**
   * Formats an amount the Swedish way, e.g. "1 299 kr" or "3 490,50 kr".
   * Returns null when extraction found no price, in which case the line is
   * left out rather than shown as a guess.
   *
   * @param {number | null} price
   * @param {string | null} currency
   * @returns {string | null}
   */
  function formatPrice(price, currency) {
    if (price === null || price === undefined) return null;
    const decimals = price % 1 === 0 ? 0 : 2;
    const amount = new Intl.NumberFormat('sv-SE', {
      minimumFractionDigits: decimals,
      maximumFractionDigits: decimals,
    }).format(price);
    return `${amount} ${currencySuffix(currency)}`;
  }

  /**
   * Shows the pop-up, replacing any card already on screen.
   *
   * @param {{
   *   itemName: string | null,
   *   price: number | null,
   *   currency: string | null,
   *   domain: string,
   *   onReflect: () => void,
   *   onDismiss: () => void,
   *   onMute: () => void,
   * }} options
   * @returns {void}
   */
  function show(options) {
    hide();

    hostElement = document.createElement('impulsestop-pause');
    // Inline and !important so a shop's global CSS cannot move or hide the
    // card. `all: initial` comes first, then the properties we rely on.
    hostElement.setAttribute(
      'style',
      [
        'all: initial',
        'position: fixed !important',
        'inset: auto 16px 16px auto !important',
        'z-index: 2147483647 !important',
        'display: block !important',
        'width: auto !important',
        'height: auto !important',
        'max-width: calc(100vw - 32px) !important',
        'pointer-events: auto !important',
      ].join(';'),
    );

    root = hostElement.attachShadow({ mode: 'closed' });
    const style = document.createElement('style');
    style.textContent = CSS;

    const card = document.createElement('div');
    card.className = 'card';
    card.setAttribute('role', 'region');
    card.setAttribute('aria-label', COPY.region);
    card.innerHTML = `
      <div class="head">
        <span class="mark">${MARK}</span>
        <div class="copy">
          <p class="title"></p>
          <p class="item"></p>
          <p class="price"></p>
        </div>
        <button class="close" type="button"></button>
      </div>
      <div class="actions">
        <button class="action primary" type="button"></button>
        <button class="action ghost" type="button"></button>
      </div>
      <button class="mute" type="button"></button>
    `;

    // Text is assigned rather than interpolated, so a product name from the
    // page can never be treated as markup.
    const title = card.querySelector('.title');
    const item = card.querySelector('.item');
    const price = card.querySelector('.price');
    const close = card.querySelector('.close');
    const primary = card.querySelector('.primary');
    const ghost = card.querySelector('.ghost');
    const mute = card.querySelector('.mute');

    title.textContent = COPY.title;
    item.textContent = options.itemName?.trim() || COPY.unknownItem;
    const priceText = formatPrice(options.price, options.currency);
    if (priceText) {
      price.textContent = priceText;
    } else {
      price.remove();
    }
    close.textContent = '×';
    close.setAttribute('aria-label', COPY.close);
    primary.textContent = COPY.reflect;
    ghost.textContent = COPY.dismiss;
    mute.textContent = COPY.mute(options.domain);

    primary.addEventListener('click', () => {
      hide();
      options.onReflect();
    });
    const dismiss = () => {
      hide();
      options.onDismiss();
    };
    ghost.addEventListener('click', dismiss);
    close.addEventListener('click', dismiss);
    mute.addEventListener('click', () => {
      hide();
      options.onMute();
    });

    // Esc closes the card, but only while focus is inside it: the shop's own
    // Esc handling must keep working.
    card.addEventListener('keydown', (event) => {
      if (event.key === 'Escape') dismiss();
    });

    root.append(style, card);
    // documentElement rather than body: some shops replace body on
    // navigation, which would take the card with it.
    document.documentElement.append(hostElement);
  }

  /** @returns {void} */
  function hide() {
    hostElement?.remove();
    hostElement = null;
    root = null;
  }

  /** @returns {boolean} */
  function isOpen() {
    return hostElement !== null;
  }

  return { show, hide, isOpen };
})();
