// Group G24: the settings step (`scripts/write-settings.mjs`) that writes `config/public` and `config/private`
// at deployment (DEPLOYMENT_PLAN.md section 5.2), on the emulators. Emulator only.
import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { readCoverRules, readUploadLimit } from '../functions/dist/uploads.js';
import { adminBackend, newTestEnv } from './helpers.mjs';

const SCRIPT = fileURLToPath(new URL('../scripts/write-settings.mjs', import.meta.url));
const PRELAUNCH = JSON.parse(readFileSync(new URL('../scripts/settings.prelaunch.json', import.meta.url), 'utf8'));

let env;
let db;

const run = (args, extraEnv = {}) =>
  spawnSync(process.execPath, [SCRIPT, ...args], { encoding: 'utf8', env: { ...process.env, ...extraEnv }, timeout: 30_000 });

const settingsFile = (content) => {
  const path = join(mkdtempSync(join(tmpdir(), 'g24-')), 'settings.json');
  writeFileSync(path, JSON.stringify(content));
  return path;
};

const both = async () => [(await db.doc('config/public').get()).data(), (await db.doc('config/private').get()).data()];

before(async () => {
  env = await newTestEnv();
  db = adminBackend().db;
});

after(async () => {
  await env.cleanup();
});

beforeEach(async () => {
  await env.clearFirestore();
});

test('G24 the pre-launch settings are written and read back through the functions own checks', async () => {
  const result = run([]);
  assert.equal(result.status, 0, result.stderr);
  const [pub, priv] = await both();
  assert.deepEqual(pub, PRELAUNCH.public);
  assert.deepEqual(priv, PRELAUNCH.private);
  assert.equal(await readUploadLimit(db), 157286400);
  assert.deepEqual(await readCoverRules(db), { maxBytes: 5242880, minWidthPx: 600, minHeightRatio: 1.27, maxHeightRatio: 1.56, storedMaxWidthPx: 1600 });
  assert.equal(priv.signed_url_lifetime, 900);
  assert.equal(priv.admin_management_enabled, false);
});

test('G24 fields not in the file are kept', async () => {
  await db.doc('config/private').set({ notification_unknown_after: 3600, max_upload_bytes: 1 });
  assert.equal(run([]).status, 0);
  const [, priv] = await both();
  assert.equal(priv.notification_unknown_after, 3600);
  assert.equal(priv.max_upload_bytes, 157286400);
});

test('G24 a bad settings file is refused and nothing is written', async () => {
  for (const bad of [
    { public: { ...PRELAUNCH.public, profile_required_fields: ['shoe_size'] }, private: PRELAUNCH.private },
    { public: PRELAUNCH.public, private: { ...PRELAUNCH.private, signed_url_lifetime: 7200 } },
    { public: PRELAUNCH.public, private: { ...PRELAUNCH.private, wordpress_base_url: 'http://metalformingworld.com/' } },
    { public: PRELAUNCH.public, private: { ...PRELAUNCH.private, profile_gate_enabled: 'yes' } },
    { public: PRELAUNCH.public },
  ]) {
    const result = run(['--file', settingsFile(bad)]);
    assert.equal(result.status, 2, JSON.stringify(bad));
    assert.match(result.stderr, /Nothing was written/);
  }
  const [pub, priv] = await both();
  assert.equal(pub, undefined);
  assert.equal(priv, undefined);
});

test('G24 the step refuses an unclear target', () => {
  const emulator = process.env.FIRESTORE_EMULATOR_HOST;
  const cases = [
    [['--project', 'mfw-magazine-prod', '--confirm', 'mfw-magazine-prod'], {}, /emulator variable is set/],
    [['--project', 'demo-mfw', '--confirm', 'demo-mfw'], { FIRESTORE_EMULATOR_HOST: '' }, /demo- project/],
    [['--project', 'mfw-magazine-prod'], { FIRESTORE_EMULATOR_HOST: '' }, /--confirm must repeat/],
    [[], { FIRESTORE_EMULATOR_HOST: '' }, /not on the local emulator/],
    [[], { FIRESTORE_EMULATOR_HOST: 'firestore.example.com:443' }, /not on the local emulator/],
  ];
  assert.ok(emulator);
  for (const [args, extraEnv, message] of cases) {
    const result = run(args, extraEnv);
    assert.equal(result.status, 2, args.join(' '));
    assert.match(result.stderr, message);
  }
});
