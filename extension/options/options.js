/**
 * The options page: the only place the user edits anything.
 *
 * It does two jobs beyond editing a list. First, it is where the privacy
 * model is visible: a site the user adds is not read until Chrome's own
 * permission prompt has been accepted for it, and removing the site gives
 * that access back. Second, it shows the last handoff, which is how you
 * check that detection works without opening devtools.
 */

import {
  ADAPTER_SITES,
  DEFAULT_APP_BASE_URL,
  DEFAULT_RULES,
} from '../common/defaults.js';
import {
  loadSettings,
  onSettingsChanged,
  saveAppBaseUrl,
  saveRules,
} from '../common/settings.js';
import {
  BLACKLIST,
  WHITELIST,
  makeRule,
  normalizeDomain,
} from '../common/site_rules.js';

const els = {
  appUrlForm: document.querySelector('#app-url-form'),
  appUrl: document.querySelector('#app-url'),
  appUrlStatus: document.querySelector('#app-url-status'),
  addForm: document.querySelector('#add-form'),
  addDomain: document.querySelector('#add-domain'),
  addType: document.querySelector('#add-type'),
  addStatus: document.querySelector('#add-status'),
  blacklist: document.querySelector('#blacklist'),
  whitelist: document.querySelector('#whitelist'),
  lastHandoff: document.querySelector('#last-handoff'),
  reset: document.querySelector('#reset'),
};

/**
 * The host permission pattern for a domain.
 *
 * @param {string} domain
 * @returns {string}
 */
function originFor(domain) {
  return `*://*.${domain}/*`;
}

/**
 * Whether this rule needs a host permission the user has not granted. The
 * three shops in the manifest are always permitted; whitelisted sites need
 * nothing, because the extension does not run on them.
 *
 * @param {import('../common/site_rules.js').SiteRule} rule
 * @returns {Promise<boolean>}
 */
async function needsAccess(rule) {
  if (rule.type !== BLACKLIST) return false;
  if (ADAPTER_SITES.includes(rule.domain)) return false;
  return !(await chrome.permissions.contains({
    origins: [originFor(rule.domain)],
  }));
}

/**
 * Shows a short message under a form.
 *
 * @param {HTMLElement} node
 * @param {string} message
 * @param {'info' | 'error'} [tone]
 * @returns {void}
 */
function setStatus(node, message, tone = 'info') {
  node.textContent = message;
  node.classList.toggle('error', tone === 'error');
}

/** Tells the background worker the rules changed. @returns {void} */
function requestSync() {
  void chrome.runtime.sendMessage({ type: 'syncSites' }).catch(() => {});
}

/**
 * @param {import('../common/site_rules.js').SiteRule[]} rules
 * @returns {Promise<void>}
 */
async function persist(rules) {
  await saveRules(rules);
  requestSync();
}

/**
 * One row in a rule list.
 *
 * @param {import('../common/site_rules.js').SiteRule} rule
 * @param {boolean} missingAccess
 * @returns {HTMLLIElement}
 */
function ruleRow(rule, missingAccess) {
  const row = document.createElement('li');

  const domain = document.createElement('span');
  domain.className = 'domain';
  domain.textContent = rule.domain;
  row.append(domain);

  if (missingAccess) {
    const badge = document.createElement('span');
    badge.className = 'badge';
    badge.textContent = 'Needs access';
    row.append(badge);

    const allow = document.createElement('button');
    allow.type = 'button';
    allow.className = 'ghost';
    allow.textContent = 'Allow';
    // Called straight from the click so Chrome still sees a user gesture.
    allow.addEventListener('click', () => {
      chrome.permissions
        .request({ origins: [originFor(rule.domain)] })
        .then((granted) => {
          if (granted) requestSync();
          void render();
        })
        .catch(() => {});
    });
    row.append(allow);
  }

  const remove = document.createElement('button');
  remove.type = 'button';
  remove.className = 'link';
  remove.textContent = 'Remove';
  remove.setAttribute('aria-label', `Remove ${rule.domain}`);
  remove.addEventListener('click', () => {
    void (async () => {
      const { rules } = await loadSettings();
      await persist(rules.filter((r) => r.id !== rule.id));
      // Give the access back with the rule, so a removed site is no longer
      // reachable by the extension at all.
      if (rule.type === BLACKLIST && !ADAPTER_SITES.includes(rule.domain)) {
        await chrome.permissions
          .remove({ origins: [originFor(rule.domain)] })
          .catch(() => false);
      }
      await render();
    })();
  });
  row.append(remove);

  return row;
}

/**
 * @param {HTMLUListElement} list
 * @param {import('../common/site_rules.js').SiteRule[]} rules
 * @returns {Promise<void>}
 */
async function renderList(list, rules) {
  list.replaceChildren();
  if (rules.length === 0) {
    const empty = document.createElement('li');
    empty.className = 'empty';
    empty.textContent = 'Nothing here yet';
    list.append(empty);
    return;
  }
  for (const rule of rules) {
    list.append(ruleRow(rule, await needsAccess(rule)));
  }
}

/**
 * Formats the diagnostic line for the most recent handoff.
 *
 * @param {import('../common/settings.js').HandoffRecord | null} record
 * @returns {string}
 */
function describeHandoff(record) {
  if (!record) return 'No pause has been opened yet.';
  const when = new Intl.DateTimeFormat('sv-SE', {
    dateStyle: 'short',
    timeStyle: 'short',
  }).format(new Date(record.at));
  const item = record.itemName ?? 'item not detected';
  const price = record.price === null ? 'no price' : `${record.price}`;
  return `${when} — ${record.host} — ${item} (${price})`;
}

/** Redraws the page from storage. @returns {Promise<void>} */
async function render() {
  const settings = await loadSettings();
  if (document.activeElement !== els.appUrl) {
    els.appUrl.value = settings.appBaseUrl;
  }
  await renderList(
    els.blacklist,
    settings.rules.filter((r) => r.type === BLACKLIST),
  );
  await renderList(
    els.whitelist,
    settings.rules.filter((r) => r.type === WHITELIST),
  );
  els.lastHandoff.textContent = describeHandoff(settings.lastHandoff);
}

els.appUrlForm.addEventListener('submit', (event) => {
  event.preventDefault();
  void (async () => {
    try {
      const saved = await saveAppBaseUrl(els.appUrl.value);
      setStatus(els.appUrlStatus, `Saved. Pauses will open ${saved}`);
    } catch (error) {
      setStatus(els.appUrlStatus, String(error.message), 'error');
    }
  })();
});

els.addForm.addEventListener('submit', (event) => {
  event.preventDefault();

  const domain = normalizeDomain(els.addDomain.value);
  const type = els.addType.value === WHITELIST ? WHITELIST : BLACKLIST;
  const rule = makeRule(domain, type);
  if (!rule) {
    setStatus(els.addStatus, 'Enter a site address, like hm.com', 'error');
    return;
  }

  // chrome.permissions.request has to be called from the gesture itself, so
  // it goes first and the storage work happens in the callback.
  const wantsAccess = type === BLACKLIST && !ADAPTER_SITES.includes(domain);
  const permission = wantsAccess
    ? chrome.permissions.request({ origins: [originFor(domain)] })
    : Promise.resolve(true);

  permission
    .catch(() => false)
    .then(async (granted) => {
      const { rules } = await loadSettings();
      await persist([...rules.filter((r) => r.domain !== domain), rule]);
      els.addDomain.value = '';
      setStatus(
        els.addStatus,
        granted
          ? `Added ${domain}`
          : `Added ${domain}, but ImpulseStop cannot run there until you ` +
              'allow access.',
        granted ? 'info' : 'error',
      );
      await render();
    });
});

els.reset.addEventListener('click', () => {
  void (async () => {
    const confirmed = globalThis.confirm(
      'Reset the site rules and the app address to their defaults?',
    );
    if (!confirmed) return;

    const { rules } = await loadSettings();
    const origins = rules
      .filter((r) => r.type === BLACKLIST && !ADAPTER_SITES.includes(r.domain))
      .map((r) => originFor(r.domain));

    await chrome.storage.local.clear();
    await chrome.storage.local.set({
      rules: DEFAULT_RULES,
      appBaseUrl: DEFAULT_APP_BASE_URL,
    });
    if (origins.length > 0) {
      await chrome.permissions.remove({ origins }).catch(() => false);
    }
    requestSync();
    setStatus(els.appUrlStatus, 'Settings reset.');
    await render();
  })();
});

onSettingsChanged(() => void render());
chrome.permissions.onAdded.addListener(() => void render());
chrome.permissions.onRemoved.addListener(() => void render());

void render();
