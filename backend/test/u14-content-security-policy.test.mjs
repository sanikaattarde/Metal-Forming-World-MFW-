// The admin panel's content security policy in firebase.json (SC-22 objectives (b) and (c), ST-22, SEC-CHK-20,
// OQ-60), and the Hosting emulator's copy of it. No emulator is needed. That the built panel needs nothing more
// is checked in admin/test/content-security-policy.test.ts.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { localHostingConfig } from '../scripts/stage-admin.mjs';

const config = JSON.parse(readFileSync(new URL('../firebase.json', import.meta.url), 'utf8'));

function policyOf({ hosting }) {
  const values = hosting.headers
    .filter((rule) => rule.source === '**')
    .flatMap((rule) => rule.headers)
    .filter(({ key }) => key === 'Content-Security-Policy')
    .map(({ value }) => value);
  assert.equal(values.length, 1);
  return Object.fromEntries(values[0].split('; ').map((directive) => directive.split(' ')).map(([name, ...sources]) => [name, sources]));
}

test('U14 every page of the panel is sent with the policy, and it allows only what the panel uses', () => {
  assert.deepEqual(policyOf(config), {
    'default-src': ["'none'"],
    'script-src': ["'self'"],
    'style-src': ["'self'"],
    'img-src': ["'self'", 'blob:', 'https://firebasestorage.googleapis.com'],
    'font-src': ["'self'"],
    'connect-src': [
      'https://identitytoolkit.googleapis.com',
      'https://securetoken.googleapis.com',
      'https://firestore.googleapis.com',
      'https://asia-south1-mfw-magazine-prod.cloudfunctions.net',
      'https://storage.googleapis.com',
    ],
    'object-src': ["'none'"],
    'base-uri': ["'none'"],
    'form-action': ["'none'"],
    'frame-ancestors': ["'none'"],
  });
});

test('U14 the deployed policy has no unsafe source, no wildcard and no local or plain-HTTP address', () => {
  const sources = Object.values(policyOf(config)).flat();
  for (const source of sources) assert.doesNotMatch(source, /unsafe|\*|^http:|^https:$|^data:|localhost|127\.0\.0\.1/, source);
});

test("U14 no other header rule replaces the policy, because the last one that matches would win", () => {
  const others = config.hosting.headers.filter((rule) => rule.source !== '**').flatMap((rule) => rule.headers);
  assert.equal(others.some(({ key }) => key.toLowerCase() === 'content-security-policy'), false);
});

test("U14 the Hosting emulator's copy adds only the emulators' addresses, and firebase.json does not change", () => {
  const before = JSON.stringify(config);
  const local = localHostingConfig(config);
  assert.equal(JSON.stringify(config), before);
  const expected = policyOf(config);
  expected['connect-src'].push('http://127.0.0.1:9099', 'http://127.0.0.1:5001', 'http://127.0.0.1:8080');
  expected['img-src'].push('http://127.0.0.1:9199');
  assert.deepEqual(policyOf(local), expected);
  assert.equal(local.hosting.predeploy, undefined);
  assert.deepEqual(local.hosting.rewrites, config.hosting.rewrites);
  assert.deepEqual(local.emulators.hosting, config.emulators.hosting);
});
