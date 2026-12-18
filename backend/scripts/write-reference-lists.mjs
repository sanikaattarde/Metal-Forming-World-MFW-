// Writes the reference lists `segments` (INDUSTRY_SEGMENT, DATABASE_AND_DATA_MODEL.md section 4.5) and
// `notification_categories` (CFG-13) from a list file, then reads them back. Run by a developer, never deployed,
// holding no key (SC-19). The values are not secret.
//
//   Run:     node scripts/write-reference-lists.mjs [--file <lists.json>] [--project <id> --confirm <id>]
//
// Where it writes:
//   - With no --project, only to the local Firestore emulator named in FIRESTORE_EMULATOR_HOST.
//   - With --project <id> --confirm <id>, to that real project, with the developer's own Application
//     Default Credentials under role-based access (NFR-SEC-012). The emulator variable must not be set.
//
// Each entry becomes one document, named by its "id", with `name`, `display_order` (its place in the file,
// from 1) and `is_active` true. A segment also gets `segment_id`. Documents not in the file are left alone.
import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
import { parseArgs } from 'node:util';

const LOCAL = /^(127\.0\.0\.1|localhost|\[::1\]):\d+$/;
const EMULATOR_PROJECT = 'demo-mfw';
const DEFAULT_FILE = new URL('./reference-lists.prelaunch.json', import.meta.url);
const LISTS = ['segments', 'notification_categories'];

const fail = (code, message) => {
  console.error(message);
  process.exit(code);
};

let values;
try {
  ({ values } = parseArgs({
    options: { file: { type: 'string' }, project: { type: 'string' }, confirm: { type: 'string' } },
    strict: true,
    allowPositionals: false,
  }));
} catch (error) {
  fail(2, `Usage error: ${error.message}`);
}

const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;
let projectId;
if (values.project === undefined) {
  if (!firestoreHost || !LOCAL.test(firestoreHost)) fail(2, 'Refused: not on the local emulator, and no --project was given. Nothing was written.');
  projectId = EMULATOR_PROJECT;
} else {
  if (firestoreHost) fail(2, 'Refused: the emulator variable is set, so --project is ambiguous. Nothing was written.');
  if (values.project.startsWith('demo-')) fail(2, 'Refused: a demo- project is for the emulators only.');
  if (values.confirm !== values.project) fail(2, 'Refused: --confirm must repeat the --project identifier.');
  projectId = values.project;
}

let lists;
try {
  lists = JSON.parse(readFileSync(values.file ?? DEFAULT_FILE, 'utf8'));
} catch (error) {
  fail(2, `Refused: the list file could not be read (${error.code ?? error.name}). Nothing was written.`);
}

// The checks are the functions' own, from the compiled functions folder: `npm --prefix functions run build` first.
const requireFromFunctions = createRequire(new URL('../functions/package.json', import.meta.url));
const { deleteApp, initializeApp } = requireFromFunctions('firebase-admin/app');
const { getFirestore } = requireFromFunctions('firebase-admin/firestore');
const { isDocumentId } = await import('../functions/dist/validation.js');
const { topicFor } = await import('../functions/dist/pushSender.js');

// Checked before anything is written, so a bad file changes nothing.
const problems = [];
const isMap = (v) => typeof v === 'object' && v !== null && !Array.isArray(v);
if (!isMap(lists)) problems.push('the file is not an object');
for (const list of LISTS) {
  const entries = isMap(lists) ? lists[list] : undefined;
  if (!Array.isArray(entries) || entries.length === 0) {
    problems.push(`${list} is not a list with at least one entry`);
    continue;
  }
  const ids = new Set();
  const names = new Set();
  entries.forEach((entry, index) => {
    const where = `${list}[${index}]`;
    if (!isMap(entry) || !isDocumentId(entry.id)) return problems.push(`${where} has no usable id`);
    if (list === 'notification_categories' && topicFor(entry.id) === null) problems.push(`${where} id is not a usable topic name`);
    if (typeof entry.name !== 'string' || entry.name.trim() === '') problems.push(`${where} has no name`);
    if (ids.has(entry.id)) problems.push(`${where} repeats the id ${entry.id}`);
    const name = typeof entry.name === 'string' ? entry.name.trim().toLowerCase() : '';
    if (name !== '' && names.has(name)) problems.push(`${where} repeats a name`);
    ids.add(entry.id);
    names.add(name);
  });
}
if (problems.length > 0) fail(2, `Refused: ${problems.join('; ')}. Nothing was written.`);

const app = initializeApp({ projectId }, 'write-reference-lists');
const db = getFirestore(app);

// The exit status is set, not forced, so that the app closes its connections before the process ends.
try {
  const batch = db.batch();
  for (const list of LISTS) {
    lists[list].forEach((entry, index) => {
      const fields = { name: entry.name.trim(), display_order: index + 1, is_active: true };
      if (list === 'segments') fields.segment_id = entry.id;
      batch.set(db.collection(list).doc(entry.id), fields);
    });
  }
  await batch.commit();

  // Read back: every entry is there, active and in order.
  const checked = {};
  for (const list of LISTS) {
    const snaps = await db.getAll(...lists[list].map((entry) => db.collection(list).doc(entry.id)));
    snaps.forEach((snap, index) => {
      if (!snap.exists || snap.get('is_active') !== true || snap.get('display_order') !== index + 1) {
        throw new Error(`${list}/${snap.id} did not read back`);
      }
    });
    checked[list] = snaps.length;
  }
  console.log(JSON.stringify({ project: projectId, written: checked }));
} catch (error) {
  console.error(`The step failed: ${error.code ?? error.message}.`);
  process.exitCode = 3;
} finally {
  await deleteApp(app);
}
