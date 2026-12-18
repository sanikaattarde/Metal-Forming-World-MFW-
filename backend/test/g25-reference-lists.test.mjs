// Group G25: the reference-list step (`scripts/write-reference-lists.mjs`) that writes `segments` and
// `notification_categories` (DATABASE_AND_DATA_MODEL.md section 4.5, CFG-13), on the emulators. Emulator only.
import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { adminBackend, newTestEnv } from './helpers.mjs';

const SCRIPT = fileURLToPath(new URL('../scripts/write-reference-lists.mjs', import.meta.url));
const PRELAUNCH = JSON.parse(readFileSync(new URL('../scripts/reference-lists.prelaunch.json', import.meta.url), 'utf8'));

let env;
let db;

const run = (args, extraEnv = {}) =>
  spawnSync(process.execPath, [SCRIPT, ...args], { encoding: 'utf8', env: { ...process.env, ...extraEnv }, timeout: 30_000 });

const listFile = (content) => {
  const path = join(mkdtempSync(join(tmpdir(), 'g25-')), 'lists.json');
  writeFileSync(path, JSON.stringify(content));
  return path;
};

const read = async (list) => Object.fromEntries((await db.collection(list).get()).docs.map((doc) => [doc.id, doc.data()]));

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

test('G25 the pre-launch lists are written in order, active, and read back', async () => {
  const result = run([]);
  assert.equal(result.status, 0, result.stderr);
  assert.deepEqual(JSON.parse(result.stdout), { project: 'demo-mfw', written: { segments: 16, notification_categories: 3 } });
  const segments = await read('segments');
  assert.equal(Object.keys(segments).length, 16);
  assert.deepEqual(segments['dies-and-molds'], { name: 'Dies & Molds', display_order: 3, is_active: true, segment_id: 'dies-and-molds' });
  assert.deepEqual(segments.packaging.display_order, 16);
  const categories = await read('notification_categories');
  assert.deepEqual(Object.keys(categories).sort(), ['event-coverage', 'industry-news', 'new-editions']);
  assert.deepEqual(categories['new-editions'], { name: 'New editions', display_order: 1, is_active: true });
  assert.equal(PRELAUNCH.segments.length, 16);
});

test('G25 documents not in the file are kept, and a second run changes nothing', async () => {
  await db.doc('segments/fx-seg-01').set({ name: 'FX-SEG-01 Test segment', segment_id: 'fx-seg-01' });
  assert.equal(run([]).status, 0);
  const first = await read('segments');
  assert.equal(run([]).status, 0);
  assert.deepEqual(await read('segments'), first);
  assert.equal(first['fx-seg-01'].name, 'FX-SEG-01 Test segment');
});

test('G25 a bad list file is refused and nothing is written', async () => {
  const one = { id: 'a', name: 'A' };
  for (const bad of [
    { segments: [one] },
    { segments: [], notification_categories: [one] },
    { segments: [{ id: 'a/b', name: 'A' }], notification_categories: [one] },
    { segments: [{ id: 'a', name: ' ' }], notification_categories: [one] },
    { segments: [one, { id: 'a', name: 'B' }], notification_categories: [one] },
    { segments: [one, { id: 'b', name: 'a' }], notification_categories: [one] },
    { segments: [one], notification_categories: [{ id: 'bad topic!', name: 'A' }] },
    [],
  ]) {
    const result = run(['--file', listFile(bad)]);
    assert.equal(result.status, 2, JSON.stringify(bad));
    assert.match(result.stderr, /Nothing was written/);
  }
  assert.deepEqual(await read('segments'), {});
  assert.deepEqual(await read('notification_categories'), {});
});

test('G25 the step refuses an unclear target', () => {
  const cases = [
    [['--project', 'mfw-magazine-prod', '--confirm', 'mfw-magazine-prod'], {}, /emulator variable is set/],
    [['--project', 'demo-mfw', '--confirm', 'demo-mfw'], { FIRESTORE_EMULATOR_HOST: '' }, /demo- project/],
    [['--project', 'mfw-magazine-prod'], { FIRESTORE_EMULATOR_HOST: '' }, /--confirm must repeat/],
    [[], { FIRESTORE_EMULATOR_HOST: '' }, /not on the local emulator/],
    [[], { FIRESTORE_EMULATOR_HOST: 'firestore.example.com:443' }, /not on the local emulator/],
  ];
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
  for (const [args, extraEnv, message] of cases) {
    const result = run(args, extraEnv);
    assert.equal(result.status, 2, args.join(' '));
    assert.match(result.stderr, message);
  }
});
