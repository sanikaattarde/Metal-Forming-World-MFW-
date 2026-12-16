// The deployment settings that the cloud project depends on (CFG-01, CFG-02, CFG-12, DEC-004, DEC-031). No
// emulator is needed: the checks read the built functions and the configuration files.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const readJson = (name) => JSON.parse(readFileSync(new URL(`../${name}`, import.meta.url), 'utf8'));

test('every function runs in asia-south1, the region of the database and the bucket', async () => {
  const functions = await import('../functions/dist/index.js');
  const exported = Object.entries(functions);
  assert.ok(exported.length > 0);
  for (const [name, fn] of exported) {
    assert.deepEqual(fn.__endpoint?.region, ['asia-south1'], name);
  }
  assert.ok(functions.onUploadFinalized.__endpoint.eventTrigger, 'the upload trigger is checked as well');
});

test('no project is the default, so every deploy names its project', () => {
  const rc = readJson('.firebaserc');
  assert.equal(rc.projects.default, undefined);
  assert.equal(rc.projects.prod, 'mfw-magazine-prod');
});

test('Hosting serves the admin panel build as a single-page app', () => {
  const { hosting } = readJson('firebase.json');
  assert.equal(hosting.public, '../admin/dist');
  assert.deepEqual(hosting.rewrites, [{ source: '**', destination: '/index.html' }]);
  const headersFor = (source) => Object.fromEntries(hosting.headers.find((rule) => rule.source === source).headers.map((h) => [h.key, h.value]));
  const all = headersFor('**');
  assert.equal(all['Cache-Control'], 'no-cache');
  assert.equal(all['X-Content-Type-Options'], 'nosniff');
  assert.equal(all['X-Frame-Options'], 'DENY');
  assert.equal(all['Referrer-Policy'], 'no-referrer');
  assert.equal(headersFor('/assets/**')['Cache-Control'], 'public, max-age=31536000, immutable');
});

test("the bucket's CORS setting lets the admin panel's two Hosting addresses run a resumable upload", () => {
  const rules = readJson('storage-cors.json');
  assert.equal(rules.length, 1);
  const [rule] = rules;
  assert.deepEqual(rule.origin, ['https://mfw-magazine-prod.web.app', 'https://mfw-magazine-prod.firebaseapp.com']);
  assert.deepEqual(rule.method, ['POST', 'PUT']);
  const headers = rule.responseHeader.map((name) => name.toLowerCase());
  for (const name of ['content-type', 'content-range', 'x-goog-resumable', 'location', 'range']) {
    assert.ok(headers.includes(name), name);
  }
});
