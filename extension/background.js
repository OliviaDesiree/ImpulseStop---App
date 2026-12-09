/**
 * The service worker: the only place that applies the user's site rules and
 * the only place that opens the ImpulseStop app.
 *
 * Keeping the decision here rather than in the content script means the
 * rules live in one place, and a page is never read on a site the user has
 * whitelisted — the content script asks first and gets told "no".
 */

import { ADAPTER_SITES } from './common/defaults.js';
import { buildHandoffUrl } from './common/handoff.js';
import {
  ensureDefaults,
  loadSettings,
  recordHandoff,
  saveRules,
} from './common/settings.js';
import {
  BLACKLIST,
  WHITELIST,
  decide,
  makeRule,
  normalizeDomain,
} from './common/site_rules.js';

/** Storage key for the app tab, so a restarted worker still reuses it. */
const APP_TAB_KEY = 'appTabId';

/** Content scripts, in load order. Mirrors the manifest's static entry. */
const CONTENT_SCRIPTS = [
  'content/adapters.js',
  'content/popup.js',
  'content/detect.js',
];

chrome.runtime.onInstalled.addListener(() => {
  void (async () => {
    await ensureDefaults();
    await syncRegisteredSites();
  })();
});

chrome.runtime.onStartup.addListener(() => void syncRegisteredSites());

// The toolbar button is a shortcut to the settings; there is no browser
// action popup, because the only pop-up this extension has belongs on the
// shop's page.
chrome.action.onClicked.addListener(() => chrome.runtime.openOptionsPage());

// Rules can change from the options page; keep the registered sites in step.
chrome.storage.onChanged.addListener((changes, area) => {
  if (area === 'local' && 'rules' in changes) void syncRegisteredSites();
});

chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  handleMessage(message)
    .then(sendResponse)
    .catch((error) => {
      console.error('[ImpulseStop]', error);
      sendResponse(null);
    });
  return true; // Keeps the channel open for the async reply.
});

/**
 * @param {Record<string, unknown> | undefined} message
 * @returns {Promise<Record<string, unknown> | null>}
 */
export async function handleMessage(message) {
  switch (message?.type) {
    case 'shouldPause':
      return { pause: await shouldPause(String(message.host ?? '')) };
    case 'handoff':
      return handoff(message);
    case 'mute':
      return mute(String(message.domain ?? ''));
    case 'syncSites':
      await syncRegisteredSites();
      return { ok: true };
    default:
      return null;
  }
}

/**
 * Whether ImpulseStop should offer a pause on `host`.
 *
 * Same policy as shouldInterruptPurchase in the app
 * (lib/services/purchase_trigger/interrupt_policy.dart): whitelisted hosts
 * are left alone, everything else is offered a pause.
 *
 * @param {string} host
 * @returns {Promise<boolean>}
 */
async function shouldPause(host) {
  const { rules } = await loadSettings();
  return decide(host, rules) !== WHITELIST;
}

/**
 * Opens the reflection flow in the ImpulseStop app for a detected purchase.
 *
 * @param {Record<string, unknown>} message
 * @returns {Promise<{ ok: boolean, url?: string, error?: string }>}
 */
async function handoff(message) {
  const { appBaseUrl } = await loadSettings();
  const price = typeof message.price === 'number' ? message.price : null;
  const itemName =
    typeof message.itemName === 'string' && message.itemName.trim()
      ? message.itemName.trim()
      : null;
  const merchant = normalizeDomain(message.host) || null;

  let url;
  try {
    url = buildHandoffUrl(appBaseUrl, {
      id: crypto.randomUUID(),
      itemName,
      price,
      merchant,
    });
  } catch {
    // A bad app URL is a setup mistake, not something to fail silently on.
    await chrome.runtime.openOptionsPage();
    return { ok: false, error: 'invalid-app-url' };
  }

  await openApp(url);
  await recordHandoff({
    at: Date.now(),
    host: merchant ?? '',
    itemName,
    price,
    url,
  });
  return { ok: true, url };
}

/**
 * Shows `url` in the app's tab, reusing it when it is still open so a demo
 * does not end up with twenty tabs.
 *
 * @param {string} url
 * @returns {Promise<void>}
 */
async function openApp(url) {
  const stored = await chrome.storage.session.get(APP_TAB_KEY);
  const tabId = stored[APP_TAB_KEY];

  if (typeof tabId === 'number') {
    try {
      await chrome.tabs.update(tabId, { url, active: true });
      return;
    } catch {
      // The user closed it; fall through and open a new one.
    }
  }

  const tab = await chrome.tabs.create({ url, active: true });
  await chrome.storage.session.set({ [APP_TAB_KEY]: tab.id ?? null });
}

/**
 * Adds a whitelist rule for `domain` ("don't pause on this site").
 *
 * @param {string} domain
 * @returns {Promise<{ ok: boolean }>}
 */
async function mute(domain) {
  const rule = makeRule(domain, WHITELIST);
  if (!rule) return { ok: false };

  const { rules } = await loadSettings();
  const withoutDomain = rules.filter((r) => r.domain !== rule.domain);
  await saveRules([...withoutDomain, rule]);
  return { ok: true };
}

/**
 * Registers content scripts for sites the user added themselves.
 *
 * The manifest only covers the three shops with adapters. Anything else
 * needs an optional host permission, granted on the options page; this keeps
 * the registered set equal to "blacklisted, permitted, not already static".
 * Whitelisted sites are never registered at all, so on those the extension
 * does not run.
 *
 * @returns {Promise<void>}
 */
export async function syncRegisteredSites() {
  const { rules } = await loadSettings();

  /** @type {string[]} */
  const wanted = [];
  for (const rule of rules) {
    if (rule.type !== BLACKLIST) continue;
    if (ADAPTER_SITES.includes(rule.domain)) continue;
    const origins = [`*://*.${rule.domain}/*`];
    if (await chrome.permissions.contains({ origins })) wanted.push(rule.domain);
  }

  const registered = await chrome.scripting.getRegisteredContentScripts();
  const registeredIds = registered.map((script) => script.id);

  const stale = registeredIds.filter(
    (id) => !wanted.some((domain) => id === `site-${domain}`),
  );
  if (stale.length > 0) {
    await chrome.scripting.unregisterContentScripts({ ids: stale });
  }

  const toAdd = wanted
    .filter((domain) => !registeredIds.includes(`site-${domain}`))
    .map((domain) => ({
      id: `site-${domain}`,
      matches: [`*://*.${domain}/*`],
      js: CONTENT_SCRIPTS,
      runAt: 'document_idle',
      allFrames: false,
      persistAcrossSessions: true,
    }));
  if (toAdd.length > 0) {
    await chrome.scripting.registerContentScripts(toAdd);
  }
}
