// Copies the admin panel's build into the Hosting folder (DEC-004, CFG-12). The Firebase command line tools
// deploy only a folder inside backend/, where firebase.json is, so the Hosting predeploy hook of firebase.json
// builds the panel in admin/ and then runs this.
//
// It refuses a build made for another project: a deploy to a real project needs a build whose
// VITE_FIREBASE_PROJECT_ID is that project (admin/.env.production), and a demo- project, which only the
// emulators serve, needs a build with no project set. A panel built for the emulators is never published.
//
// For a demo- project it also writes a Hosting configuration for the emulator, LOCAL_CONFIG, into the Hosting
// folder. It is firebase.json's Hosting entry with the emulators' own addresses added to the content security
// policy, so that firebase.json, which is what gets deployed, never names a local address (OQ-60).
//
// Usage: node scripts/stage-admin.mjs <build folder> <Hosting folder> <project id>
import { cpSync, existsSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const PROJECT_SETTING = /VITE_FIREBASE_PROJECT_ID:\s*[`'"]([^`'"]*)[`'"]/g;

// Written for the emulators only. Its name is hidden, so the "ignore" of firebase.json would also keep it out of
// a deploy.
export const LOCAL_CONFIG = '.firebase.local.json';

// What the panel calls and shows from the emulators: Auth, the functions and Firestore, and covers from Storage.
const LOCAL_SOURCES = { 'connect-src': ['auth', 'functions', 'firestore'], 'img-src': ['storage'] };

export function localHostingConfig({ hosting, emulators }) {
  const address = (name) => `http://${emulators[name].host}:${emulators[name].port}`;
  const widen = (policy) =>
    policy
      .split('; ')
      .map((directive) => [directive, ...(LOCAL_SOURCES[directive.split(' ')[0]] ?? []).map(address)].join(' '))
      .join('; ');
  const { predeploy, ...rest } = hosting;
  return {
    hosting: {
      ...rest,
      public: '.',
      headers: hosting.headers.map((rule) => ({
        ...rule,
        headers: rule.headers.map((header) => (header.key === 'Content-Security-Policy' ? { ...header, value: widen(header.value) } : header)),
      })),
    },
    emulators: { hosting: emulators.hosting, ui: emulators.ui, singleProjectMode: true },
  };
}

export function projectsNamedIn(build) {
  const assets = join(build, 'assets');
  const scripts = existsSync(assets) ? readdirSync(assets).filter((name) => name.endsWith('.js')) : [];
  const named = new Set();
  for (const name of scripts) {
    for (const match of readFileSync(join(assets, name), 'utf8').matchAll(PROJECT_SETTING)) named.add(match[1]);
  }
  return [...named];
}

export function stageAdmin(build, target, project) {
  if (!project) throw new Error('No project is named, so the build cannot be checked.');
  if (!existsSync(join(build, 'index.html'))) {
    throw new Error(`There is no admin panel build in ${build}. Run npm run build in admin/ first.`);
  }
  const named = projectsNamedIn(build);
  const expected = project.startsWith('demo-') ? [] : [project];
  if (named.length !== expected.length || named.some((id) => id !== project)) {
    const found = named.length ? named.join(', ') : 'no project';
    throw new Error(`The admin panel build is set for ${found}, not for ${project}. Check admin/.env.production and build again.`);
  }
  rmSync(target, { recursive: true, force: true });
  cpSync(build, target, { recursive: true });
  if (project.startsWith('demo-')) {
    const config = JSON.parse(readFileSync(new URL('../firebase.json', import.meta.url), 'utf8'));
    writeFileSync(join(target, LOCAL_CONFIG), `${JSON.stringify(localHostingConfig(config), null, 2)}\n`);
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [build, target, project] = process.argv.slice(2);
  try {
    stageAdmin(build, target, project);
    console.log(`Staged the admin panel for ${project} in ${target}.`);
  } catch (error) {
    console.error(error.message);
    process.exit(1);
  }
}
