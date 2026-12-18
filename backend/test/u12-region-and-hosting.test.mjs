// The deployment settings that the cloud project depends on (CFG-01, CFG-02, CFG-12, DEC-004, DEC-031). No
// emulator is needed: the checks read the built functions and the configuration files.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync, existsSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { stageAdmin } from '../scripts/stage-admin.mjs';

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

test('every callable takes the CPU share of its memory, so 26 functions fit the 20 vCPU quota', async () => {
  const functions = await import('../functions/dist/index.js');
  for (const [name, fn] of Object.entries(functions)) {
    if (name === 'onUploadFinalized') continue;
    assert.equal(fn.__endpoint?.cpu, 'gcf_gen1', name);
  }
});

test('the upload check has the memory, CPU and time for a PDF at the upload limit', async () => {
  const { onUploadFinalized } = await import('../functions/dist/index.js');
  const endpoint = onUploadFinalized.__endpoint;
  assert.equal(endpoint.availableMemoryMb, 1024);
  assert.equal(endpoint.cpu, 1);
  assert.equal(endpoint.timeoutSeconds, 300);
  assert.ok(endpoint.availableMemoryMb * 1024 * 1024 > 157286400 * 2, 'room for the file and a copy of it');
});

// The emulator runs any query without an index; the cloud refuses one that needs a composite index it does not
// have (FAILED_PRECONDITION). Each entry names the query that needs it.
const COMPOSITE_INDEXES = [
  ['admin_audit', 'occurred_at DESCENDING, event_id ASCENDING', 'listAdminChanges, adminManagement.ts'],
  ['issues', 'publication_state ASCENDING, publication_date DESCENDING', 'listIssuesForAdmin with a state, issues.ts'],
  ['notification_sends', 'outcome ASCENDING, last_attempt_at ASCENDING', 'stale pending sends, notifications.ts'],
  ['notification_sends', 'outcome ASCENDING, sent_at DESCENDING', 'listNotificationSends with a filter, notifications.ts'],
  ['upload_jobs', 'issue_id ASCENDING, created_at DESCENDING', 'listUploadJobs, uploads.ts'],
  ['users', 'status ASCENDING, created_at DESCENDING', 'the registered-user list and export, registeredUsers.ts'],
];

test('every query that needs a composite index has one in firestore.indexes.json', () => {
  const { indexes } = readJson('firestore.indexes.json');
  const declared = indexes.map((i) => `${i.collectionGroup}: ${i.fields.map((f) => `${f.fieldPath} ${f.order}`).join(', ')}`);
  for (const [collection, fields, query] of COMPOSITE_INDEXES) {
    assert.ok(declared.includes(`${collection}: ${fields}`), `${query} needs ${collection}: ${fields}`);
  }
  assert.equal(indexes.length, COMPOSITE_INDEXES.length, 'no index without a query that needs it');
});

test('a functions deploy builds the code first, so the deployed code matches the source', () => {
  const { functions } = readJson('firebase.json');
  assert.equal(functions.source, 'functions');
  assert.deepEqual(functions.predeploy, ['npm --prefix "$RESOURCE_DIR" run build']);
});

test('no project is the default, so every deploy names its project', () => {
  const rc = readJson('.firebaserc');
  assert.equal(rc.projects.default, undefined);
  assert.equal(rc.projects.prod, 'mfw-magazine-prod');
});

test('Hosting serves the admin panel build as a single-page app', () => {
  const { hosting } = readJson('firebase.json');
  assert.equal(hosting.public, 'admin-dist');
  assert.deepEqual(hosting.predeploy, [
    'npm --prefix "$PROJECT_DIR/../admin" run build',
    'node "$PROJECT_DIR/scripts/stage-admin.mjs" "$PROJECT_DIR/../admin/dist" "$PROJECT_DIR/admin-dist" "$GCLOUD_PROJECT"',
  ]);
  const ignored = readFileSync(new URL('../../.gitignore', import.meta.url), 'utf8').split('\n');
  assert.ok(ignored.includes('/backend/admin-dist/'), 'the staged copy stays out of Git');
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

// A build folder as Vite writes it: index.html and a script that carries the build-time settings.
const buildFor = (settings) => {
  const dir = mkdtempSync(join(tmpdir(), 'mfw-admin-build-'));
  mkdirSync(join(dir, 'assets'));
  writeFileSync(join(dir, 'index.html'), '<!doctype html><div id="root"></div>');
  writeFileSync(join(dir, 'assets', 'index-abc.js'), `const env={BASE_URL:\`/\`${settings}};const local={projectId:\`demo-mfw\`};`);
  return dir;
};

test('staging copies a build set for the project being deployed, and replaces the old copy', () => {
  const build = buildFor(',VITE_FIREBASE_PROJECT_ID:`mfw-magazine-prod`');
  const target = mkdtempSync(join(tmpdir(), 'mfw-admin-dist-'));
  writeFileSync(join(target, 'stale.js'), 'old');
  try {
    stageAdmin(build, target, 'mfw-magazine-prod');
    assert.ok(existsSync(join(target, 'index.html')));
    assert.ok(existsSync(join(target, 'assets', 'index-abc.js')));
    assert.ok(!existsSync(join(target, 'stale.js')), 'files of an earlier build are gone');
  } finally {
    rmSync(build, { recursive: true, force: true });
    rmSync(target, { recursive: true, force: true });
  }
});

test('staging refuses a build set for no project or another project, and leaves the Hosting folder alone', () => {
  const target = mkdtempSync(join(tmpdir(), 'mfw-admin-dist-'));
  writeFileSync(join(target, 'kept.js'), 'kept');
  const emulatorBuild = buildFor('');
  const otherBuild = buildFor(",VITE_FIREBASE_PROJECT_ID:'another-project'");
  try {
    assert.throws(() => stageAdmin(emulatorBuild, target, 'mfw-magazine-prod'), /set for no project, not for mfw-magazine-prod/);
    assert.throws(() => stageAdmin(otherBuild, target, 'mfw-magazine-prod'), /set for another-project, not for mfw-magazine-prod/);
    assert.throws(() => stageAdmin(target, target, 'mfw-magazine-prod'), /no admin panel build/);
    assert.throws(() => stageAdmin(emulatorBuild, target, ''), /No project is named/);
    assert.ok(existsSync(join(target, 'kept.js')));
  } finally {
    for (const dir of [target, emulatorBuild, otherBuild]) rmSync(dir, { recursive: true, force: true });
  }
});

test('a demo project, which only the emulators serve, takes only a build with no project set', () => {
  const emulatorBuild = buildFor('');
  const prodBuild = buildFor(',VITE_FIREBASE_PROJECT_ID:"mfw-magazine-prod"');
  const target = mkdtempSync(join(tmpdir(), 'mfw-admin-dist-'));
  try {
    stageAdmin(emulatorBuild, target, 'demo-mfw');
    assert.ok(existsSync(join(target, 'index.html')));
    assert.throws(() => stageAdmin(prodBuild, target, 'demo-mfw'), /set for mfw-magazine-prod, not for demo-mfw/);
  } finally {
    for (const dir of [target, emulatorBuild, prodBuild]) rmSync(dir, { recursive: true, force: true });
  }
});
