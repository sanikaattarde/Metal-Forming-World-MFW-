// Unit tests of what the server and the admin panel have agreed (functions/src/adminContract.ts). The two are built and
// deployed apart and share no code, so each holds a copy: the operations' names, the reasons they refuse with, the
// limits and the reasons a file is refused. Here the server's code, the panel's own files and the stand-in server of
// the panel's tests are compared with the contract. No emulator is needed; Node reads the panel's files with the types
// taken off, so data.ts, describeError.ts and adminApi.ts import nothing but types.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { ADMIN_OPERATIONS, ADMIN_REASONS, PLACEHOLDER_NOTIFICATION_LIMITS } from '../functions/dist/adminContract.js';
import { COVER_CONTENT_TYPES } from '../functions/dist/coverCheck.js';
import { PLACEHOLDER_MAX_PAGE_SIZE } from '../functions/dist/issues.js';
import { OPERATION_CLASSES } from '../functions/dist/rateLimits.js';
import { PDF_CONTENT_TYPE } from '../functions/dist/uploads.js';
import { SITE_MAX_PER_PAGE } from '../functions/dist/wordpress.js';
import { endsAccess } from '../../admin/src/adminApi.ts';
import * as panel from '../../admin/src/data.ts';
import { COVER_REJECTIONS, REASON_TEXTS, REJECTIONS } from '../../admin/src/describeError.ts';

const SERVER = new URL('../functions/src/', import.meta.url);
const PANEL = new URL('../../admin/src/', import.meta.url);

const read = (folder, name) => readFileSync(new URL(name, folder), 'utf8').replace(/^\s*\/\/.*$/gm, '');
const sorted = (names) => [...new Set(names)].sort();
const quoted = (text) => [...text.matchAll(/'(\w+)'/g)].map((match) => match[1]);

// Why OP-40 refuses a file, from the types that list it on the server.
const listed = (file, type) => quoted(new RegExp(`export type ${type} =([^;]*);`).exec(read(SERVER, file))[1]);
const UPLOAD_REJECTIONS = [...read(SERVER, 'uploadOutcomes.ts').matchAll(/^  (\w+): \{ onJob: true/gm)].map((match) => match[1]);
const COVER_DETAILS = listed('coverCheck.ts', 'CoverDetail');
const PDF_ONLY = ['NOT_A_PDF', 'PDF_PROTECTED'];

// ---- The server's code ----

// Every top-level declaration of the functions, with the reasons written in it and the declarations it uses.
const declared = new Map();
for (const file of readdirSync(SERVER)) {
  const text = read(SERVER, file);
  const from = new Map();
  for (const [, names, source] of text.matchAll(/^import \{([^}]*)\} from '\.\/([\w]+)\.js';/gm)) {
    for (const name of names.match(/\w+/g)) from.set(name, `${source}.ts`);
  }
  const starts = [...text.matchAll(/^(?:export )?(?:async )?(?:function|const|class|interface|type) (?:\{ call: )?(\w+)/gm)];
  const own = new Set(starts.map((start) => start[1]));
  starts.forEach((start, i) => {
    const body = text.slice(start.index + start[0].length, starts[i + 1]?.index);
    const words = body.replace(/'[^'\n]*'/g, '').match(/\w+/g) ?? [];
    declared.set(`${file} ${start[1]}`, {
      reasons: [...body.matchAll(/(?:reason: |refuse\()'(\w+)'/g)].map((match) => match[1]),
      uses: words.flatMap((word) => (own.has(word) ? [`${file} ${word}`] : from.has(word) ? [`${from.get(word)} ${word}`] : [])),
    });
  });
}

// The reasons an operation can reach, through everything it uses.
function reachable(operation) {
  const found = [];
  const waiting = [...declared.keys()].filter((key) => key.endsWith(` ${operation}`));
  const seen = new Set(waiting);
  assert.equal(waiting.length, 1, operation);
  for (const key of waiting) {
    const { reasons, uses } = declared.get(key) ?? { reasons: [], uses: [] };
    found.push(...reasons);
    for (const next of uses) if (!seen.has(next)) waiting.push((seen.add(next), next));
  }
  return sorted(found);
}

const READER_OPERATIONS = ['getIssueFile', 'requestAccountDeletion', 'saveProfile'];

test('U15 the contract lists every callable operation that is not a reader\'s', () => {
  // G18 compares the rate classes with the operations that are exported.
  assert.deepEqual(sorted([...Object.keys(ADMIN_OPERATIONS), ...READER_OPERATIONS]), sorted(Object.keys(OPERATION_CLASSES)));
});

// OP-35 and OP-37 are one function with a switch, so what it can reach is compared with the two together.
const SHARED = { addAdmin: ['addAdmin', 'removeAdmin'], removeAdmin: ['addAdmin', 'removeAdmin'] };

for (const operation of Object.keys(ADMIN_OPERATIONS)) {
  test(`U15 ${operation}: the contract gives the reasons that its code can refuse with`, () => {
    const contract = (SHARED[operation] ?? [operation]).flatMap((name) => ADMIN_OPERATIONS[name]);
    assert.deepEqual(reachable(operation), sorted(contract));
  });
}

test('U15 each reason travels with the code of the contract, and belongs to an operation', () => {
  for (const file of readdirSync(SERVER)) {
    for (const [, code, reason] of read(SERVER, file).matchAll(/new HttpsError\('([\w-]+)',[^;]*?reason: '(\w+)'/g)) {
      if (reason in ADMIN_REASONS) assert.equal(code, ADMIN_REASONS[reason], `${reason} in ${file}`);
    }
  }
  assert.deepEqual(sorted(Object.values(ADMIN_OPERATIONS).flat()), sorted(Object.keys(ADMIN_REASONS)));
});

// ---- The panel ----

// The first argument of each call through `api` or `call`: one name, or two with a condition.
const asked = sorted(
  readdirSync(PANEL)
    .filter((file) => /\.tsx?$/.test(file))
    .flatMap((file) => [...read(PANEL, file).matchAll(/\b(?:api|call)\(([^,]*'\w+'[^,]*),/g)].flatMap((match) => quoted(match[1]))),
);

test('U15 every operation the panel calls exists', () => {
  assert.ok(asked.length > 20, `${asked.length} operations found in the panel`);
  assert.deepEqual(asked.filter((name) => !(name in ADMIN_OPERATIONS)), []);
});

test('U15 every reason the panel can get has a text or ends the session, and no text is for a reason that cannot come', () => {
  const canCome = sorted(asked.flatMap((name) => ADMIN_OPERATIONS[name]));
  const ends = canCome.filter((reason) => endsAccess({ code: `functions/${ADMIN_REASONS[reason]}`, details: { reason } }));
  assert.deepEqual(ends, ['ACCOUNT_CLOSED', 'EMAIL_NOT_VERIFIED', 'ORIGIN_NOT_ALLOWED']);
  assert.deepEqual(sorted([...Object.keys(REASON_TEXTS), ...ends]), canCome);
  assert.equal(Object.keys(REASON_TEXTS).length + ends.length, canCome.length, 'a reason that ends the session has no text');
  for (const [reason, text] of Object.entries(REASON_TEXTS)) assert.ok(text, reason);
});

test('U15 every reason a file can be refused for has a text, for a PDF and for a cover, and there is no other text', () => {
  const both = UPLOAD_REJECTIONS.filter((reason) => reason !== 'COVER_INVALID');
  assert.deepEqual(sorted(Object.keys(REJECTIONS)), sorted(both));
  assert.deepEqual(sorted(Object.keys(COVER_REJECTIONS)), sorted([...both.filter((reason) => !PDF_ONLY.includes(reason)), ...COVER_DETAILS]));
});

test('U15 the limits and file types agree, and the panel asks for no longer page than the server gives', () => {
  assert.equal(panel.PLACEHOLDER_MAX_TITLE_LENGTH, PLACEHOLDER_NOTIFICATION_LIMITS.title);
  assert.equal(panel.PLACEHOLDER_MAX_BODY_LENGTH, PLACEHOLDER_NOTIFICATION_LIMITS.body);
  assert.equal(panel.PDF_TYPE, PDF_CONTENT_TYPE);
  assert.deepEqual(panel.COVER_TYPES, COVER_CONTENT_TYPES);
  for (const size of [panel.PLACEHOLDER_ISSUES_PER_PAGE, panel.PLACEHOLDER_SENDS_PER_PAGE, panel.PLACEHOLDER_READERS_PER_PAGE]) {
    assert.ok(size <= PLACEHOLDER_MAX_PAGE_SIZE, String(size));
  }
  assert.ok(panel.PLACEHOLDER_POSTS_PER_PAGE <= SITE_MAX_PER_PAGE);
});

// ---- The stand-in server of the panel's tests ----

test('U15 the stand-in server answers the operations of the panel, and refuses only as the contract says', () => {
  const text = read(new URL('../../admin/test/', import.meta.url), 'fakeServer.ts');
  const parts = text.slice(text.indexOf('switch (name) {'), text.indexOf('default:')).split(/case '(\w+)':/).slice(1);
  const answered = [];
  let names = [];
  for (let i = 0; i < parts.length; i += 2) {
    names.push(parts[i]);
    if (parts[i + 1].trim() === '') continue; // the next case shares this one's code
    for (const [, code, given, inDetails] of parts[i + 1].matchAll(/serverError\('([\w-]+)'(?:, '(\w+)')?\)(?:, \{ details: \{ reason: '(\w+)')?/g)) {
      const reason = given ?? inDetails;
      if (!reason) continue;
      assert.ok(names.some((name) => ADMIN_OPERATIONS[name]?.includes(reason)), `${reason} from ${names}`);
      assert.equal(code, ADMIN_REASONS[reason], reason);
    }
    answered.push(...names);
    names = [];
  }
  // The role check has a stand-in of its own (admin/test/fakes.ts).
  assert.deepEqual(sorted([...answered, 'getMyAdminRole']), asked);
});
