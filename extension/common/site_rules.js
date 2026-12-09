/**
 * Whitelist / blacklist rules for shop domains.
 *
 * Behaviour is deliberately identical to `SiteRule` in the Flutter app
 * (lib/data/models/site_rule.dart): same normalisation, same domain-suffix
 * matching, same precedence. A domain the user types means the same thing
 * in the extension and in the app, which is the whole point of keeping the
 * two in step.
 *
 * @typedef {'whitelist' | 'blacklist'} RuleType
 * @typedef {{ id: string, domain: string, type: RuleType }} SiteRule
 */

/** Trusted site: ImpulseStop never steps in (groceries, pharmacy, transit). */
export const WHITELIST = 'whitelist';

/** Site the user wants to be paused on. */
export const BLACKLIST = 'blacklist';

/** No rule covers this domain. */
export const UNKNOWN = 'unknown';

/**
 * Lower-cases and strips scheme, `www.`, path, port, query and fragment.
 *
 * @param {unknown} input a domain, URL or host
 * @returns {string} the bare domain, or '' when nothing usable was given
 */
export function normalizeDomain(input) {
  let value = String(input ?? '').trim().toLowerCase();
  value = value.replace(/^[a-z]+:\/\//, '');
  value = value.replace(/^www\./, '');
  value = value.split(/[/:?#]/)[0];
  return value;
}

/**
 * Whether `rule` applies to `hostOrUrl`. Matching is by domain suffix, so a
 * rule for `shop.example` also covers `www.shop.example` and
 * `eu.shop.example`, but not `notshop.example`.
 *
 * @param {SiteRule} rule
 * @param {unknown} hostOrUrl
 * @returns {boolean}
 */
export function ruleMatches(rule, hostOrUrl) {
  const candidate = normalizeDomain(hostOrUrl);
  if (!candidate || !rule || !rule.domain) return false;
  return candidate === rule.domain || candidate.endsWith(`.${rule.domain}`);
}

/**
 * The verdict for a host, given the user's rules.
 *
 * A whitelist entry always wins: if the user said "never interrupt me here",
 * a stale blacklist entry must not override that.
 *
 * @param {unknown} hostOrUrl
 * @param {SiteRule[]} rules
 * @returns {RuleType | typeof UNKNOWN}
 */
export function decide(hostOrUrl, rules) {
  const list = Array.isArray(rules) ? rules : [];
  if (!normalizeDomain(hostOrUrl)) return UNKNOWN;
  if (list.some((r) => r.type === WHITELIST && ruleMatches(r, hostOrUrl))) {
    return WHITELIST;
  }
  if (list.some((r) => r.type === BLACKLIST && ruleMatches(r, hostOrUrl))) {
    return BLACKLIST;
  }
  return UNKNOWN;
}

/**
 * Builds a rule, normalising the domain so storage never holds a URL.
 *
 * @param {string} domain
 * @param {RuleType} type
 * @returns {SiteRule | null} null when `domain` is not usable
 */
export function makeRule(domain, type) {
  const normalized = normalizeDomain(domain);
  if (!normalized || !normalized.includes('.')) return null;
  return { id: crypto.randomUUID(), domain: normalized, type };
}
