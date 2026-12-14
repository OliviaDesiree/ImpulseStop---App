/**
 * Per-site detection adapters.
 *
 * Content scripts cannot be ES modules, so the three content scripts share
 * one `ImpulseStop` global in their isolated world. Nothing here touches the
 * page's own JavaScript.
 *
 * WHAT THIS FILE IS ALLOWED TO READ
 * Structured product data only: JSON-LD, microdata, Open Graph meta tags,
 * and the product heading. It never reads inputs, textareas, contenteditable
 * nodes or anything inside a form, so payment and address fields are out of
 * reach by construction. Adding a selector that reads `.value` would break
 * that promise — don't.
 *
 * ADDING A SITE
 * Append one object to `SITES`. Everything is optional: an adapter that only
 * names its host already inherits the generic behaviour below.
 */

var ImpulseStop = ImpulseStop || {};

ImpulseStop.adapters = (() => {
  'use strict';

  /** URL paths that mean "a purchase is about to happen", in sv and en. */
  const GENERIC_PURCHASE_PATH =
    /(^|\/)(cart|checkout|kassa|varukorg|basket|bag|order|betalning)(\/|$)/i;

  /** Text on controls that start or confirm a purchase, in sv and en. */
  const GENERIC_BUY_TEXT =
    /\b(lägg i (varu)?korg(en)?|lägg till i varukorgen|köp nu|köp|till kassan|gå till kassan|slutför köp|add to (cart|basket|bag)|buy now|proceed to checkout|place your order)\b/i;

  /** Elements that count as a control rather than body text. */
  const CONTROL_SELECTOR =
    'button, [role="button"], input[type="submit"], input[type="button"], a';

  /**
   * Reads a price out of human text such as "1 299 kr", "1.299,00 kr",
   * "499:-" or "499.00".
   *
   * Swedish shops use both `,` and `.` as separators, so the separator that
   * comes last decides which one is decimal.
   *
   * @param {unknown} raw
   * @returns {number | null}
   */
  function parsePrice(raw) {
    if (raw === null || raw === undefined) return null;
    if (typeof raw === 'number') {
      return Number.isFinite(raw) && raw > 0 ? raw : null;
    }
    let text = String(raw)
      .replace(/[   ]/g, ' ')
      .replace(/(kr|sek|:-|€|\$|£)/gi, ' ');
    text = text.replace(/[^0-9.,\s-]/g, ' ');
    const match = text.match(/\d[\d\s.,]*/);
    if (!match) return null;

    let digits = match[0].replace(/\s/g, '').replace(/[.,]$/, '');
    const lastComma = digits.lastIndexOf(',');
    const lastDot = digits.lastIndexOf('.');

    if (lastComma >= 0 && lastDot >= 0) {
      digits =
        lastComma > lastDot
          ? digits.replace(/\./g, '').replace(',', '.')
          : digits.replace(/,/g, '');
    } else if (lastComma >= 0) {
      const decimals = digits.length - lastComma - 1;
      digits =
        decimals > 0 && decimals <= 2
          ? digits.replace(',', '.')
          : digits.replace(/,/g, '');
    } else if (lastDot >= 0 && /^\d{1,3}(\.\d{3})+$/.test(digits)) {
      digits = digits.replace(/\./g, '');
    }

    const value = Number.parseFloat(digits);
    return Number.isFinite(value) && value > 0 ? value : null;
  }

  /**
   * Every JSON-LD object on the page, with `@graph` containers flattened.
   *
   * @returns {Record<string, unknown>[]}
   */
  function jsonLdNodes() {
    /** @type {Record<string, unknown>[]} */
    const found = [];
    const scripts = document.querySelectorAll(
      'script[type="application/ld+json"]',
    );
    for (const script of scripts) {
      let parsed;
      try {
        parsed = JSON.parse(script.textContent ?? '');
      } catch {
        continue; // Malformed JSON-LD is common; skip it quietly.
      }
      const queue = Array.isArray(parsed) ? [...parsed] : [parsed];
      while (queue.length > 0) {
        const node = queue.pop();
        if (!node || typeof node !== 'object') continue;
        if (Array.isArray(node['@graph'])) queue.push(...node['@graph']);
        found.push(node);
      }
    }
    return found;
  }

  /**
   * Whether a JSON-LD node carries `@type` (case-insensitive).
   *
   * @param {Record<string, unknown>} node
   * @param {string} wanted
   * @returns {boolean}
   */
  function hasType(node, wanted) {
    const type = node['@type'];
    const types = Array.isArray(type) ? type : [type];
    return types.some((t) => String(t).toLowerCase() === wanted);
  }

  /**
   * The first JSON-LD node that describes a product.
   *
   * A plain `Product` wins. Failing that, a `ProductGroup` is flattened:
   * the group carries the name and the price sits on the first variant
   * that has an offer. Zalando and other fashion shops publish this shape
   * because one garment has many sizes, and without handling it the page
   * yields no name and no price — which leaves the reflection with nothing
   * concrete to say.
   *
   * @returns {Record<string, unknown> | null}
   */
  function jsonLdProduct() {
    const nodes = jsonLdNodes();

    const product = nodes.find((node) => hasType(node, 'product'));
    if (product) return product;

    const group = nodes.find((node) => hasType(node, 'productgroup'));
    if (!group) return null;

    const variants = Array.isArray(group.hasVariant) ? group.hasVariant : [];
    const priced = variants.find((variant) => variant && variant.offers);
    return {
      ...group,
      name: group.name ?? priced?.name ?? null,
      offers: group.offers ?? priced?.offers ?? null,
    };
  }

  /**
   * @param {string} selector
   * @returns {string | null}
   */
  function metaContent(selector) {
    const node = document.querySelector(selector);
    const value = node?.getAttribute('content');
    return value?.trim() ? value.trim() : null;
  }

  /**
   * Trimmed, collapsed text of the first match, or null.
   *
   * @param {string | undefined} selector
   * @returns {string | null}
   */
  function textOf(selector) {
    if (!selector) return null;
    const node = document.querySelector(selector);
    const text = node?.textContent?.replace(/\s+/g, ' ').trim();
    return text ? text : null;
  }

  /** Text that looks like an amount of money rather than prose. */
  const CURRENCY_TEXT = /(kr|sek|:-|€|\$|£)/i;

  /**
   * The first price-looking text inside `selector`.
   *
   * Cart and checkout pages carry no product markup — no JSON-LD, no
   * Open Graph, often no `h1` — so the amount has to be read off the page.
   * Class names are hashed per deploy on most shops, so this scans a
   * container the site names instead, and takes the first short string that
   * reads as money. Short is the filter that matters: "650.00 SEK" counts,
   * "Free shipping on orders over 229 kr" does not.
   *
   * Element nesting is not assumed, so a page rewritten by a translator
   * (which wraps text nodes in extra elements) still works.
   *
   * @param {string | undefined} selector
   * @returns {number | null}
   */
  function firstPriceIn(selector) {
    if (!selector) return null;
    const scope = document.querySelector(selector);
    if (!scope) return null;

    for (const element of scope.querySelectorAll('*')) {
      const text = element.textContent?.replace(/\s+/g, ' ').trim();
      if (!text || text.length > 30) continue;
      if (!CURRENCY_TEXT.test(text)) continue;
      const value = parsePrice(text);
      if (value !== null) return value;
    }
    return null;
  }

  /**
   * Best-effort product name and price. Every field may come back null —
   * extraction from real shops fails regularly and the app is built for it.
   *
   * @param {{ nameSelector?: string, priceSelector?: string,
   *            scopeSelector?: string }} [hints]
   * @returns {{ itemName: string | null, price: number | null,
   *             currency: string | null }}
   */
  function extractProduct(hints = {}) {
    const product = jsonLdProduct();
    /** @type {Record<string, unknown> | null} */
    let offer = null;
    if (product) {
      const offers = product.offers;
      offer = Array.isArray(offers) ? (offers[0] ?? null) : (offers ?? null);
    }

    const itemName =
      (typeof product?.name === 'string' ? product.name.trim() : null) ||
      textOf(hints.nameSelector) ||
      metaContent('meta[property="og:title"]') ||
      textOf('h1') ||
      null;

    const price =
      parsePrice(offer?.price) ??
      parsePrice(offer?.lowPrice) ??
      parsePrice(textOf(hints.priceSelector)) ??
      parsePrice(metaContent('meta[property="product:price:amount"]')) ??
      parsePrice(metaContent('meta[itemprop="price"]')) ??
      parsePrice(
        document.querySelector('[itemprop="price"]')?.getAttribute('content'),
      ) ??
      // Last resort, for cart and checkout pages that carry no markup.
      firstPriceIn(hints.scopeSelector) ??
      null;

    const currency =
      (typeof offer?.priceCurrency === 'string' ? offer.priceCurrency : null) ||
      metaContent('meta[property="product:price:currency"]') ||
      null;

    return {
      itemName: itemName ? itemName.slice(0, 120) : null,
      price,
      currency,
    };
  }

  /**
   * Per-site adapters.
   *
   * `nameSelector` / `priceSelector` are only hints used when the page has no
   * usable structured data. Verify them against the live site before the
   * demo — shops change their markup often, which is exactly why structured
   * data is tried first.
   */
  const SITES = [
    {
      id: 'zalando',
      host: 'zalando.se',
      // Product pages ship JSON-LD (as a ProductGroup) and need no
      // selectors. The cart carries no markup at all, so it is scoped by
      // the one stable hook on the page: Zalando's class names are hashed
      // per deploy, but `cart-layout` is a test id and survives them.
      purchasePath: /(^|\/)(cart|checkout)(\/|$)/i,
      scopeSelector: '[data-testid="cart-layout"]',
      nameSelector: '[data-testid="cart-layout"] h3',
    },
    {
      id: 'amazon',
      host: 'amazon.se',
      purchasePath: /(^|\/)(gp\/cart|cart|gp\/buy|checkout)(\/|$)/i,
      nameSelector: '#productTitle',
      priceSelector: '.a-price .a-offscreen',
    },
    {
      id: 'elgiganten',
      host: 'elgiganten.se',
      purchasePath: /(^|\/)(cart|kassa|checkout|varukorg)(\/|$)/i,
    },
  ];

  const GENERIC = {
    id: 'generic',
    host: '*',
    purchasePath: GENERIC_PURCHASE_PATH,
  };

  /**
   * Whether `host` is covered by `adapterHost`, matching subdomains the same
   * way the site rules do.
   *
   * @param {string} host
   * @param {string} adapterHost
   * @returns {boolean}
   */
  function hostMatches(host, adapterHost) {
    const bare = host.replace(/^www\./, '');
    return bare === adapterHost || bare.endsWith(`.${adapterHost}`);
  }

  /**
   * The adapter for a host, falling back to the generic one.
   *
   * @param {string} [host]
   * @returns {typeof GENERIC}
   */
  function forHost(host = location.hostname) {
    const bare = String(host).toLowerCase();
    return SITES.find((site) => hostMatches(bare, site.host)) ?? GENERIC;
  }

  /**
   * Whether the current URL is a cart or checkout page for this adapter.
   *
   * @param {typeof GENERIC} adapter
   * @param {string} [url]
   * @returns {boolean}
   */
  function isPurchasePage(adapter, url = location.pathname + location.search) {
    return (adapter.purchasePath ?? GENERIC_PURCHASE_PATH).test(url);
  }

  /**
   * Whether `node` is a control that starts or confirms a purchase.
   *
   * Used to *observe* a click, never to block it: ImpulseStop lets the click
   * through and offers the pause alongside it.
   *
   * @param {EventTarget | null} node
   * @returns {boolean}
   */
  function isBuyControl(node) {
    if (!(node instanceof Element)) return false;
    const control = node.closest(CONTROL_SELECTOR);
    if (!control) return false;

    const label = [
      control.textContent ?? '',
      control.getAttribute('aria-label') ?? '',
      control.getAttribute('title') ?? '',
      control.getAttribute('value') ?? '',
    ]
      .join(' ')
      .replace(/\s+/g, ' ')
      .trim();

    // Long strings are page copy that happens to sit inside a link, not a
    // button label.
    if (!label || label.length > 60) return false;
    return GENERIC_BUY_TEXT.test(label);
  }

  return {
    forHost,
    isPurchasePage,
    isBuyControl,
    extractProduct,
    parsePrice,
  };
})();
