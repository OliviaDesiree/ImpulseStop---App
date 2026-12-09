/**
 * Everything the extension stores, in one place.
 *
 * Storage holds three things and nothing else: the site rules, the URL of
 * the ImpulseStop web app, and a one-entry record of the last handoff (so
 * the options page can show that detection is working). No browsing history,
 * no page content, no purchase history — that all lives in the app, on the
 * user's device.
 *
 * `chrome.storage.local` is used rather than `sync` on purpose: the rules are
 * personal and should not travel to other machines via a Google account.
 */

import { DEFAULT_APP_BASE_URL, DEFAULT_RULES } from './defaults.js';

const RULES_KEY = 'rules';
const APP_BASE_URL_KEY = 'appBaseUrl';
const LAST_HANDOFF_KEY = 'lastHandoff';

/**
 * @typedef {import('./site_rules.js').SiteRule} SiteRule
 * @typedef {{ at: number, host: string, itemName: string | null,
 *             price: number | null, url: string }} HandoffRecord
 * @typedef {{ rules: SiteRule[], appBaseUrl: string,
 *             lastHandoff: HandoffRecord | null }} Settings
 */

/**
 * Current settings, falling back to the shipped defaults for anything
 * missing or corrupt.
 *
 * @returns {Promise<Settings>}
 */
export async function loadSettings() {
  const stored = await chrome.storage.local.get([
    RULES_KEY,
    APP_BASE_URL_KEY,
    LAST_HANDOFF_KEY,
  ]);
  const baseUrl = stored[APP_BASE_URL_KEY];
  return {
    rules: Array.isArray(stored[RULES_KEY]) ? stored[RULES_KEY] : DEFAULT_RULES,
    appBaseUrl:
      typeof baseUrl === 'string' && baseUrl.trim()
        ? baseUrl
        : DEFAULT_APP_BASE_URL,
    lastHandoff: stored[LAST_HANDOFF_KEY] ?? null,
  };
}

/**
 * Writes the defaults on first install without touching anything the user
 * has already changed.
 *
 * @returns {Promise<void>}
 */
export async function ensureDefaults() {
  const stored = await chrome.storage.local.get([RULES_KEY, APP_BASE_URL_KEY]);
  /** @type {Record<string, unknown>} */
  const patch = {};
  if (!Array.isArray(stored[RULES_KEY])) patch[RULES_KEY] = DEFAULT_RULES;
  if (typeof stored[APP_BASE_URL_KEY] !== 'string') {
    patch[APP_BASE_URL_KEY] = DEFAULT_APP_BASE_URL;
  }
  if (Object.keys(patch).length > 0) await chrome.storage.local.set(patch);
}

/**
 * @param {SiteRule[]} rules
 * @returns {Promise<void>}
 */
export async function saveRules(rules) {
  await chrome.storage.local.set({ [RULES_KEY]: rules });
}

/**
 * Validates and stores the app URL.
 *
 * @param {string} url
 * @returns {Promise<string>} the stored value
 * @throws {Error} when the URL is not a usable http(s) address
 */
export async function saveAppBaseUrl(url) {
  const trimmed = String(url ?? '').trim();
  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch {
    throw new Error('That is not a complete URL — include https://');
  }
  if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') {
    throw new Error('The app URL must start with https:// or http://');
  }
  await chrome.storage.local.set({ [APP_BASE_URL_KEY]: trimmed });
  return trimmed;
}

/**
 * Remembers the most recent handoff, overwriting the previous one. Kept to a
 * single entry on purpose: it is a diagnostic, not a log of what the user
 * shops for.
 *
 * @param {HandoffRecord} record
 * @returns {Promise<void>}
 */
export async function recordHandoff(record) {
  await chrome.storage.local.set({ [LAST_HANDOFF_KEY]: record });
}

/**
 * Calls `listener` whenever the stored settings change, so an open options
 * page stays in step with the background worker.
 *
 * @param {() => void} listener
 * @returns {void}
 */
export function onSettingsChanged(listener) {
  chrome.storage.onChanged.addListener((changes, area) => {
    if (area !== 'local') return;
    const touched = [RULES_KEY, APP_BASE_URL_KEY, LAST_HANDOFF_KEY].some(
      (key) => key in changes,
    );
    if (touched) listener();
  });
}
