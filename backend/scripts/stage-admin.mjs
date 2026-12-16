// Copies the admin panel's build into the Hosting folder (DEC-004, CFG-12). The Firebase command line tools
// deploy only a folder inside backend/, where firebase.json is, so the Hosting predeploy hook of firebase.json
// builds the panel in admin/ and then runs this.
//
// It refuses a build made for another project: a deploy to a real project needs a build whose
// VITE_FIREBASE_PROJECT_ID is that project (admin/.env.production), and a demo- project, which only the
// emulators serve, needs a build with no project set. A panel built for the emulators is never published.
//
// Usage: node scripts/stage-admin.mjs <build folder> <Hosting folder> <project id>
import { cpSync, existsSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const PROJECT_SETTING = /VITE_FIREBASE_PROJECT_ID:\s*[`'"]([^`'"]*)[`'"]/g;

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
