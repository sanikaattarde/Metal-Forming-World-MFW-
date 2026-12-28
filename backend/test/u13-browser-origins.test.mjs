// Unit tests of the browser origins that may call the functions (SC-22 objective (d), ST-22, SEC-CHK-20, OQ-60).
// Every exported callable is served over local HTTP as the platform serves it, with the production project's name.
// No call carries a sign-in token, so an operation that lets the call in answers UNAUTHENTICATED before it reads
// anything. The Functions emulator cannot show the headers, because it allows every origin itself.
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createServer, request } from 'node:http';
import { createRequire } from 'node:module';

process.env.GCLOUD_PROJECT = 'mfw-magazine-prod';
delete process.env.FUNCTIONS_EMULATOR;
delete process.env.FIREBASE_DEBUG_MODE;
const operations = await import('../functions/dist/index.js');
const { allowedOrigins } = await import('../functions/dist/callable.js');
const express = createRequire(new URL('../functions/package.json', import.meta.url))('express');

const storageOrigins = JSON.parse(readFileSync(new URL('../storage-cors.json', import.meta.url), 'utf8'))[0].origin;
const PANEL = 'https://mfw-magazine-prod.web.app';
const REFUSED_ORIGINS = [
  'https://attacker.example.test',
  'http://mfw-magazine-prod.web.app',
  'https://mfw-magazine-prod.web.app.example.test',
  'https://mfw-magazine-prod--preview-1.web.app',
  'http://127.0.0.1:5173',
  'http://localhost:5050',
  'null',
];
const callables = Object.keys(operations).filter((name) => operations[name].__endpoint.callableTrigger);

let server;

before(async () => {
  const app = express();
  app.use(express.json());
  for (const name of callables) app.all(`/${name}`, operations[name]);
  server = createServer(app);
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
});

after(() => new Promise((resolve) => server.close(resolve)));

// node:http sends exactly the headers given, also an Origin header or none.
function send(method, name, headers) {
  return new Promise((resolve, reject) => {
    const call = request({ host: '127.0.0.1', port: server.address().port, path: `/${name}`, method, headers: { 'content-type': 'application/json', ...headers } }, (reply) => {
      const chunks = [];
      reply.on('data', (chunk) => chunks.push(chunk));
      reply.on('end', () => resolve({ headers: reply.headers, text: Buffer.concat(chunks).toString() }));
    });
    call.on('error', reject);
    call.end(method === 'POST' ? JSON.stringify({ data: {} }) : undefined);
  });
}

const post = async (name, origin) => {
  const reply = await send('POST', name, origin === undefined ? {} : { origin });
  return { allowed: reply.headers['access-control-allow-origin'], error: JSON.parse(reply.text).error };
};

test('U13 the allowed origins are the two Hosting addresses of the project, the same as for uploads', () => {
  assert.deepEqual(allowedOrigins('mfw-magazine-prod', false), storageOrigins);
  assert.deepEqual(allowedOrigins(undefined, false), []);
});

test('U13 the local panel is allowed on the emulators only', () => {
  const local = allowedOrigins('demo-mfw', true);
  for (const port of [5173, 5050]) {
    for (const host of ['127.0.0.1', 'localhost']) {
      assert.ok(local.includes(`http://${host}:${port}`));
      assert.ok(!allowedOrigins('mfw-magazine-prod', false).includes(`http://${host}:${port}`));
    }
  }
});

test('U13 every export is a callable, or a trigger that no browser can call', () => {
  assert.ok(callables.length > 20);
  assert.deepEqual(Object.keys(operations).filter((name) => !callables.includes(name)).sort(), ['onUploadFinalized', 'scheduledMaintenance']);
});

for (const name of callables) {
  test(`U13 ${name}: the panel's origins and a client with no origin are let in, every other origin is refused`, async () => {
    for (const origin of storageOrigins) {
      const reply = await post(name, origin);
      assert.equal(reply.allowed, origin);
      assert.equal(reply.error.status, 'UNAUTHENTICATED');
      const preflight = await send('OPTIONS', name, { origin, 'access-control-request-method': 'POST' });
      assert.equal(preflight.headers['access-control-allow-origin'], origin);
    }

    const native = await post(name, undefined);
    assert.equal(native.allowed, undefined);
    assert.equal(native.error.status, 'UNAUTHENTICATED');

    for (const origin of REFUSED_ORIGINS) {
      const reply = await post(name, origin);
      assert.equal(reply.allowed, undefined, origin);
      assert.equal(reply.error.status, 'PERMISSION_DENIED', origin);
      assert.equal(reply.error.details.reason, 'ORIGIN_NOT_ALLOWED', origin);
      const preflight = await send('OPTIONS', name, { origin, 'access-control-request-method': 'POST' });
      assert.equal(preflight.headers['access-control-allow-origin'], undefined, origin);
    }
  });
}

test('U13 a refused origin is logged as a refused access, without the origin', async () => {
  const chunks = [];
  const err = process.stderr.write;
  const out = process.stdout.write;
  process.stderr.write = (chunk) => chunks.push(String(chunk)) > 0;
  process.stdout.write = (chunk) => chunks.push(String(chunk)) > 0;
  try {
    await post('saveCategory', 'https://attacker.example.test');
    await post('saveCategory', PANEL);
  } finally {
    process.stderr.write = err;
    process.stdout.write = out;
  }
  const lines = chunks.join('').split('\n').filter((line) => line.includes('ORIGIN_NOT_ALLOWED')).map((line) => JSON.parse(line));
  assert.equal(lines.length, 1);
  assert.equal(lines[0].event, 'access_refused');
  assert.equal(lines[0].operation, 'saveCategory');
  assert.equal(chunks.join('').includes('attacker'), false);
});
