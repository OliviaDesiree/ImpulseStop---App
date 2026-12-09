/**
 * Pure-logic tests for the extension. No build step and no dependencies:
 *
 *   node --test extension/test/
 *
 * Only the parts that can be wrong silently are covered — rule matching,
 * the handoff URL and price parsing. The DOM and the Chrome APIs are left
 * to manual testing on the live shops, which is where they actually break.
 */

import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';

import { buildHandoffUrl } from '../common/handoff.js';
import {
  UNKNOWN,
  WHITELIST,
  BLACKLIST,
  decide,
  makeRule,
  normalizeDomain,
  ruleMatches,
} from '../common/site_rules.js';

/**
 * Content scripts are classic scripts rather than modules, so they are
 * evaluated here the same way Chrome evaluates them.
 */
const adapters = new Function(
  readFileSync(new URL('../content/adapters.js', import.meta.url), 'utf8') +
    ';return ImpulseStop.adapters;',
)();

test('normalizeDomain strips scheme, www, port and path', () => {
  assert.equal(normalizeDomain('https://WWW.Zalando.se/cart?x=1'), 'zalando.se');
  assert.equal(normalizeDomain('  Amazon.se  '), 'amazon.se');
  assert.equal(normalizeDomain('localhost:5555'), 'localhost');
  assert.equal(normalizeDomain(null), '');
});

test('rules match subdomains but not lookalike domains', () => {
  const rule = { id: '1', domain: 'shop.example', type: BLACKLIST };
  assert.equal(ruleMatches(rule, 'shop.example'), true);
  assert.equal(ruleMatches(rule, 'https://www.shop.example/item/1'), true);
  assert.equal(ruleMatches(rule, 'eu.shop.example'), true);
  assert.equal(ruleMatches(rule, 'notshop.example'), false);
});

test('a whitelist entry wins over a blacklist entry', () => {
  const rules = [
    { id: '1', domain: 'a.example', type: BLACKLIST },
    { id: '2', domain: 'a.example', type: WHITELIST },
  ];
  assert.equal(decide('a.example', rules), WHITELIST);
  assert.equal(decide('b.example', rules), UNKNOWN);
});

test('makeRule rejects anything that is not a domain', () => {
  assert.equal(makeRule('hm', BLACKLIST), null);
  assert.equal(makeRule('', BLACKLIST), null);
  assert.equal(makeRule('https://hm.com/en/', BLACKLIST).domain, 'hm.com');
});

test('the handoff URL carries only the four agreed parameters', () => {
  const url = buildHandoffUrl('https://example.github.io/ImpulseStop---App/', {
    id: 'abc',
    itemName: 'Kaffe & te',
    price: 1299,
    merchant: 'zalando.se',
  });
  const parsed = new URL(url);
  const route = new URLSearchParams(parsed.hash.split('?')[1]);

  assert.equal(parsed.hash.startsWith('#/incoming?'), true);
  assert.deepEqual([...route.keys()].sort(), [
    'item',
    'merchant',
    'price',
    'tid',
  ]);
  assert.equal(route.get('item'), 'Kaffe & te');
  assert.equal(route.get('price'), '1299');
});

test('the handoff URL keeps the base path slash Flutter needs', () => {
  const url = buildHandoffUrl('https://example.github.io/App', { id: 'x' });
  assert.equal(url, 'https://example.github.io/App/#/incoming?tid=x');
});

test('a missing item or price is left out, not sent as empty', () => {
  const url = buildHandoffUrl('http://localhost:5555', {
    id: 'x',
    itemName: null,
    price: null,
    merchant: 'amazon.se',
  });
  assert.equal(url.includes('item='), false);
  assert.equal(url.includes('price='), false);
});

test('prices are read in the shapes Swedish shops print them', () => {
  const cases = [
    ['1 299 kr', 1299],
    ['1.299,00 kr', 1299],
    ['499:-', 499],
    ['3 490,50 kr', 3490.5],
    ['1,299.00', 1299],
    ['12 995 kr', 12995],
  ];
  for (const [input, expected] of cases) {
    assert.equal(adapters.parsePrice(input), expected, `parsing ${input}`);
  }
});

test('nothing usable parses to null rather than zero', () => {
  for (const input of ['', 'Köpvillkor', '0 kr', null, undefined]) {
    assert.equal(adapters.parsePrice(input), null);
  }
});

test('cart and checkout paths are recognised per site', () => {
  const amazon = adapters.forHost('www.amazon.se');
  assert.equal(amazon.id, 'amazon');
  assert.equal(adapters.isPurchasePage(amazon, '/gp/cart/view.html'), true);
  assert.equal(adapters.isPurchasePage(amazon, '/dp/B0CHX1W1XY'), false);

  const other = adapters.forHost('boozt.com');
  assert.equal(other.id, 'generic');
  assert.equal(adapters.isPurchasePage(other, '/se/sv/kassa'), true);
});
