// The built panel needs nothing that its content security policy forbids (SC-22 objective (c), OQ-60). The policy is
// the one in backend/firebase.json. A browser enforces it; here the build and the panel's calls are checked against it.
import { readFileSync } from 'node:fs';
import { beforeAll, expect, test, vi } from 'vitest';
import { build } from 'vite';

// Every request gets a made-up reply, and nothing leaves the test. The Firebase SDK keeps the `fetch` that it finds
// when it is loaded, so this one is put in place before the import of the panel's services.
const called = vi.hoisted(() => {
  const origins = new Set<string>();
  const token = `e30.${btoa(JSON.stringify({ exp: 4102444800, iat: 1, sub: 'u1' })).replace(/=+$/, '')}.x`;
  const replies: Record<string, unknown> = {
    'identitytoolkit.googleapis.com': { idToken: token, refreshToken: 'r', expiresIn: '3600', localId: 'u1', users: [{ localId: 'u1', email: 'admin@example.test' }] },
    'securetoken.googleapis.com': { access_token: token, refresh_token: 'r', expires_in: '3600', user_id: 'u1' },
    'firestore.googleapis.com': [],
  };
  globalThis.fetch = async (input) => {
    const url = new URL(input instanceof Request ? input.url : String(input));
    origins.add(url.origin);
    return new Response(JSON.stringify(replies[url.host] ?? { result: { ok: true } }), { status: 200, headers: { 'content-type': 'application/json' } });
  };
  return origins;
});

const { projectBackend, servicesFor } = await import('../src/services');

const { hosting } = JSON.parse(readFileSync(new URL('../../backend/firebase.json', import.meta.url), 'utf8')) as {
  hosting: { headers: { source: string; headers: { key: string; value: string }[] }[] };
};
const policy = hosting.headers.flatMap((rule) => rule.headers).find(({ key }) => key === 'Content-Security-Policy')!.value;
const sources = (directive: string): string[] => policy.split('; ').map((part) => part.split(' ')).find(([name]) => name === directive)!.slice(1);

let html = '';
const scripts: string[] = [];
const styles: string[] = [];

beforeAll(async () => {
  const result = await build({ root: new URL('..', import.meta.url).pathname, mode: 'emulators', logLevel: 'silent', build: { write: false } });
  const { output } = (Array.isArray(result) ? result[0] : result) as { output: { fileName: string; code?: string; source?: unknown }[] };
  for (const file of output) {
    if (file.fileName.endsWith('.js')) scripts.push(String(file.code));
    else if (file.fileName.endsWith('.css')) styles.push(String(file.source));
    else if (file.fileName === 'index.html') html = String(file.source);
  }
}, 60_000);

test('the page has no inline script, style or event handler, and loads its files from its own address', () => {
  const page = html.replace(/<!--[\s\S]*?-->/g, '');
  const scriptTags = page.match(/<script\b[^>]*>[^<]*/g) ?? [];
  expect(scriptTags).toHaveLength(1);
  expect(scriptTags[0]).toMatch(/ src="\/assets\/[^"]+\.js">$/);
  expect(page).not.toMatch(/<style|\sstyle=|\son\w+=|<base|<iframe|<object|<embed/i);
  const links = [...page.matchAll(/(?:href|src)="([^"]*)"/g)].map((match) => match[1]);
  expect(links.length).toBeGreaterThan(3);
  for (const link of links) expect(link).toMatch(/^\/[^/]/);
});

test('the styles load only the fonts of the panel', () => {
  expect(styles).toHaveLength(1);
  const urls = [...styles[0].matchAll(/url\(([^)]*)\)/g)].map((match) => match[1]);
  expect(urls.length).toBeGreaterThan(0);
  for (const url of urls) expect(url).toMatch(/^\/fonts\//);
  expect(styles[0]).not.toMatch(/@import/);
});

test('the scripts run no code made from text', () => {
  expect(scripts.length).toBeGreaterThan(0);
  for (const script of scripts) expect(script).not.toMatch(/\beval\(|new Function\b|importScripts/);
});

test('signing in, a server operation, a public read and a new token reach only addresses the policy allows', async () => {
  const backend = projectBackend({ apiKey: 'fake', authDomain: 'mfw-magazine-prod.firebaseapp.com', projectId: 'mfw-magazine-prod' }, 'policy-check');
  const services = servicesFor(backend);
  await services.signIn('admin@example.test', 'not-a-real-password');
  await backend.auth.currentUser!.getIdToken(true);
  await services.call('getMyAdminRole', {});
  await services.read.segments();

  // The upload address is a signed link of the file store, made by the server (backend/functions/src/signedLinks.ts).
  expect([...called, 'https://storage.googleapis.com'].sort()).toEqual([...sources('connect-src')].sort());
});
