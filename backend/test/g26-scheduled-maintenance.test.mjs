// Group G26: OP-41 scheduledMaintenance, the task runner and its schedule (DEF-06, GS-Q50, INV-03, INV-17). The
// emulators have no scheduler, so the tests run the tasks and the function's handler directly. Emulator only.
import { test, before, after, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import { scheduledMaintenance } from '../functions/dist/index.js';
import { MAINTENANCE_TASKS, runMaintenance } from '../functions/dist/maintenance.js';
import { PLACEHOLDER_PENDING_WINDOW_MS } from '../functions/dist/notifications.js';
import { logTask } from '../functions/dist/safeLog.js';
import { adminBackend, clearAuthAccounts, newTestEnv, signUp } from './helpers.mjs';

const NOW = new Date('2026-11-11T10:00:00Z');

let env;
let backend;
let db;
let auth;
let reader;
let admin;

before(async () => {
  env = await newTestEnv();
  backend = adminBackend();
  ({ db, auth } = backend);
});

after(async () => {
  await env.cleanup();
});

// One piece of work for each task: a stopped deletion, a stale send and a wrong admin count.
beforeEach(async () => {
  await env.clearFirestore();
  await clearAuthAccounts();
  reader = await signUp('reader@example.test');
  admin = await signUp('admin-a@example.test');
  await db.doc(`users/${reader.uid}`).set({ user_id: reader.uid, status: 'deleting', created_at: NOW });
  await db.doc(`users/${reader.uid}/favourites/i-pub`).set({ user_id: reader.uid, issue_id: 'i-pub', created_at: NOW });
  await db.doc(`admin_roles/${admin.uid}`).set({ user_id: admin.uid, is_active: true, granted_by: 'test-seed', granted_at: NOW });
  await db.doc('admin_guard/current').set({ guard_id: 'current', active_admin_count: 5, version: 1, updated_at: NOW });
  await db.doc('notification_sends/stale').set({ send_id: 'stale', outcome: 'pending', last_attempt_at: new Date(Date.now() - PLACEHOLDER_PENDING_WINDOW_MS - 60_000) });
});

// The log lines of a run, parsed, with the raw text.
async function logged(run) {
  const chunks = [];
  const out = process.stdout.write;
  const err = process.stderr.write;
  process.stdout.write = (chunk) => chunks.push(String(chunk)) > 0;
  process.stderr.write = (chunk) => chunks.push(String(chunk)) > 0;
  let result;
  try {
    result = await run();
  } finally {
    process.stdout.write = out;
    process.stderr.write = err;
  }
  const raw = chunks.join('');
  const lines = raw.split('\n').filter((line) => line.includes('"task"')).map((line) => JSON.parse(line));
  return { result, raw, lines };
}

async function assertWorkDone() {
  assert.equal((await db.doc(`users/${reader.uid}`).get()).exists, false);
  assert.equal((await db.collection(`users/${reader.uid}/favourites`).get()).size, 0);
  assert.equal(await auth.getUser(reader.uid).catch((error) => error.code), 'auth/user-not-found');
  assert.equal((await db.doc('notification_sends/stale').get()).get('outcome'), 'unknown');
  assert.equal((await db.doc('admin_guard/current').get()).get('active_admin_count'), 1);
}

test('G26 the scheduled function runs every task that exists', async () => {
  assert.deepEqual(MAINTENANCE_TASKS.map(({ name }) => name), ['repairAdminCount', 'markStaleSends', 'finishDeletions']);
  await scheduledMaintenance.run({ scheduleTime: NOW.toISOString() });
  await assertWorkDone();
});

test('G26 a second run changes nothing', async () => {
  assert.deepEqual(await runMaintenance(backend), []);
  const guard = (await db.doc('admin_guard/current').get()).data();
  const { result, lines } = await logged(() => runMaintenance(backend));
  assert.deepEqual(result, []);
  assert.deepEqual(lines.map(({ task, counts }) => [task, counts]), [
    ['repairAdminCount', { active_admins: 1, corrected: 0, guard_missing: 0 }],
    ['markStaleSends', { marked: 0 }],
    ['finishDeletions', { finished: 0, failed: 0 }],
  ]);
  assert.deepEqual((await db.doc('admin_guard/current').get()).data(), guard);
  await assertWorkDone();
});

test('G26 two runs at the same moment do the work once and harm nothing', async () => {
  assert.deepEqual(await Promise.all([runMaintenance(backend), runMaintenance(backend)]), [[], []]);
  await assertWorkDone();
  assert.equal((await db.doc('admin_guard/current').get()).get('version'), 2);
});

for (const broken of MAINTENANCE_TASKS.map(({ name }) => name)) {
  test(`G26 a failure of ${broken} does not stop the others, and its text is not logged`, async () => {
    const ran = [];
    const tasks = MAINTENANCE_TASKS.map(({ name, run }) => ({
      name,
      run: async (given) => {
        ran.push(name);
        if (name === broken) throw new Error('secret text about reader@example.test');
        return run(given);
      },
    }));
    const { result, raw, lines } = await logged(() => runMaintenance(backend, tasks));
    assert.deepEqual(result, [broken]);
    assert.deepEqual(ran, MAINTENANCE_TASKS.map(({ name }) => name));
    assert.deepEqual(lines.map(({ outcome }) => outcome), ran.map((name) => (name === broken ? 'failed' : 'done')));
    assert.equal(lines.find(({ task }) => task === broken).severity, 'WARNING');
    assert.equal(raw.includes('secret'), false);
    assert.equal(raw.includes('example.test'), false);
  });
}

test('G26 the log holds counts only, and no identifier', async () => {
  const { raw, lines } = await logged(() => runMaintenance(backend));
  assert.deepEqual(lines.map(({ operation, task, outcome, counts }) => ({ operation, task, outcome, counts })), [
    { operation: 'scheduledMaintenance', task: 'repairAdminCount', outcome: 'done', counts: { active_admins: 1, corrected: 1, guard_missing: 0 } },
    { operation: 'scheduledMaintenance', task: 'markStaleSends', outcome: 'done', counts: { marked: 1 } },
    { operation: 'scheduledMaintenance', task: 'finishDeletions', outcome: 'done', counts: { finished: 1, failed: 0 } },
  ]);
  for (const identifier of [reader.uid, admin.uid, 'stale', '@']) assert.equal(raw.includes(identifier), false, identifier);
});

test('G26 a count that is not a whole number is dropped from the log, and a deletion that failed is a warning', async () => {
  const { lines, raw } = await logged(async () => {
    logTask({ operation: 'scheduledMaintenance', task: 't', outcome: 'done', counts: { finished: 1, failed: 2, who: 'uid-1', share: 0.5 } });
  });
  assert.deepEqual(lines[0].counts, { finished: 1, failed: 2 });
  assert.deepEqual(lines[0].refused_fields, ['share', 'who']);
  assert.equal(lines[0].severity, 'WARNING');
  assert.equal(raw.includes('uid-1'), false);
});

test('G26 the schedule: hourly in India time, no retry, one run at a time, stopped before the next one starts', () => {
  const endpoint = scheduledMaintenance.__endpoint;
  assert.equal(endpoint.scheduleTrigger.schedule, '17 * * * *');
  assert.equal(endpoint.scheduleTrigger.timeZone, 'Asia/Kolkata');
  assert.equal(endpoint.scheduleTrigger.retryConfig.retryCount, 0);
  assert.equal(endpoint.maxInstances, 1);
  assert.equal(endpoint.concurrency, 1);
  assert.ok(endpoint.timeoutSeconds < 3600);
  assert.deepEqual(endpoint.region, ['asia-south1']);
});
