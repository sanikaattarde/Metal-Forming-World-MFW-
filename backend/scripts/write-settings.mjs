// Writes the deploy-time settings `config/public` and `config/private` (DATABASE_AND_DATA_MODEL.md, APP_CONFIG;
// DEPLOYMENT_PLAN.md section 5.2) from a settings file, then reads them back through the functions' own checks.
// Run by a developer, never deployed, holding no key (SC-19). The values are not secret.
//
//   Run:     node scripts/write-settings.mjs [--file <settings.json>] [--project <id> --confirm <id>]
//
// Where it writes:
//   - With no --project, only to the local Firestore emulator named in FIRESTORE_EMULATOR_HOST.
//   - With --project <id> --confirm <id>, to that real project, with the developer's own Application
//     Default Credentials under role-based access (NFR-SEC-012). The emulator variable must not be set.
//
// Only the fields in the file are written. Other fields of the two documents are kept.
import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
import { parseArgs } from 'node:util';

const LOCAL = /^(127\.0\.0\.1|localhost|\[::1\]):\d+$/;
const EMULATOR_PROJECT = 'demo-mfw';
const DEFAULT_FILE = new URL('./settings.prelaunch.json', import.meta.url);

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

let settings;
try {
  settings = JSON.parse(readFileSync(values.file ?? DEFAULT_FILE, 'utf8'));
} catch (error) {
  fail(2, `Refused: the settings file could not be read (${error.code ?? error.name}). Nothing was written.`);
}
const isMap = (v) => typeof v === 'object' && v !== null && !Array.isArray(v);
if (!isMap(settings) || !isMap(settings.public) || !isMap(settings.private)) {
  fail(2, 'Refused: the settings file needs a "public" and a "private" object. Nothing was written.');
}

// The checks are the functions' own, from the compiled functions folder: `npm --prefix functions run build` first.
const requireFromFunctions = createRequire(new URL('../functions/package.json', import.meta.url));
const { deleteApp, initializeApp } = requireFromFunctions('firebase-admin/app');
const { getFirestore } = requireFromFunctions('firebase-admin/firestore');
const { parsePublicConfig } = await import('../functions/dist/profile.js');
const { isUsableLifetime } = await import('../functions/dist/signedLinks.js');
const { readCoverRules, readUploadLimit } = await import('../functions/dist/uploads.js');
const { checkBaseUrl } = await import('../functions/dist/wordpress.js');

// Checked before anything is written, so a bad file changes nothing.
const problems = [];
try {
  parsePublicConfig(settings.public);
} catch (error) {
  problems.push(error.message);
}
const p = settings.private;
if ('profile_gate_enabled' in p && typeof p.profile_gate_enabled !== 'boolean') problems.push('profile_gate_enabled is not true or false');
if ('signed_url_lifetime' in p && !isUsableLifetime(p.signed_url_lifetime)) problems.push('signed_url_lifetime is not a usable number of seconds');
if ('wordpress_base_url' in p && checkBaseUrl(p.wordpress_base_url, { allowLoopbackHttp: false }) === null) problems.push('wordpress_base_url is not a usable https address');
if ('admin_management_enabled' in p && typeof p.admin_management_enabled !== 'boolean') problems.push('admin_management_enabled is not true or false');
if (problems.length > 0) fail(2, `Refused: ${problems.join('; ')}. Nothing was written.`);

const app = initializeApp({ projectId }, 'write-settings');
const db = getFirestore(app);

// The exit status is set, not forced, so that the app closes its connections before the process ends.
try {
  const batch = db.batch();
  batch.set(db.doc('config/public'), settings.public, { merge: true });
  batch.set(db.doc('config/private'), settings.private, { merge: true });
  await batch.commit();

  // Read back as the functions read them. A failure here means the written values are not usable.
  parsePublicConfig((await db.doc('config/public').get()).data());
  const checked = ['config/public'];
  if ('max_upload_bytes' in p) checked.push(`max_upload_bytes ${await readUploadLimit(db)}`);
  if ('cover_rules' in p) {
    await readCoverRules(db);
    checked.push('cover_rules');
  }
  console.log(JSON.stringify({ project: projectId, written: { public: Object.keys(settings.public), private: Object.keys(p) }, checked }));
} catch (error) {
  console.error(`The step failed: ${error.code ?? error.message}.`);
  process.exitCode = 3;
} finally {
  await deleteApp(app);
}
