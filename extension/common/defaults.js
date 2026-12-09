/**
 * Shipped defaults. All of them are editable on the options page; nothing
 * here is fetched from a server.
 */

import { BLACKLIST, WHITELIST } from './site_rules.js';

/**
 * Where the extension hands off to. Must match wherever the Flutter web
 * build is actually deployed — change it on the options page rather than
 * here if the deployment moves.
 */
export const DEFAULT_APP_BASE_URL =
  'https://oliviadesiree.github.io/ImpulseStop---App/';

/**
 * Shops with a detection adapter. These are the only hosts in the manifest's
 * static `content_scripts.matches`; any other domain the user adds needs an
 * optional host permission, requested on the options page.
 */
export const ADAPTER_SITES = ['zalando.se', 'amazon.se', 'elgiganten.se'];

/**
 * Starting rules: pause on the three shops we can read, stay quiet on the
 * everyday essentials. The whitelist entries are examples of intent as much
 * as working rules — they only take effect once the user grants access to
 * those sites.
 */
export const DEFAULT_RULES = [
  { id: 'default-zalando', domain: 'zalando.se', type: BLACKLIST },
  { id: 'default-amazon', domain: 'amazon.se', type: BLACKLIST },
  { id: 'default-elgiganten', domain: 'elgiganten.se', type: BLACKLIST },
  { id: 'default-apotea', domain: 'apotea.se', type: WHITELIST },
  { id: 'default-ica', domain: 'ica.se', type: WHITELIST },
  { id: 'default-coop', domain: 'coop.se', type: WHITELIST },
  { id: 'default-sj', domain: 'sj.se', type: WHITELIST },
  { id: 'default-vasttrafik', domain: 'vasttrafik.se', type: WHITELIST },
];
