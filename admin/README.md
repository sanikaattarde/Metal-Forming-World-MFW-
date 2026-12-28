# MFW admin panel

The web admin panel (DEC-004, AGREED): a React single-page app in TypeScript (DEC-025), built with Vite as a static site for Firebase Hosting. It holds no secret. Every privileged operation is checked again on the backend (TD-14, SEC-CHK-06), so the panel's own checks only decide what it shows.

The panel was first built on the spike branches `spike/sa-admin-skeleton` and `spike/sa-admin-content`. Their notes (`admin/NOTES.md`, `admin/NOTES-B5.md` on those branches) hold the browser checks and the deliberate-break results; "the admin spike notes" in a comment points there.

## Set-up

1. Node.js 22 or later, and the backend set-up of [`backend/README.md`](../backend/README.md), because the tests run against the backend's emulators and functions.
2. From this folder: `npm ci --ignore-scripts`.

## Running and testing

| Command | What it does |
|---|---|
| `npm test` | Builds `backend/functions`, starts the Auth, Functions and Firestore emulators with `backend/firebase.json`, and runs every test in `test/` |
| `npm run test:smoke` | The smoke test for QG-09, with no emulator |
| `npm run build` | The type check and the static build into `dist/` |
| `npm run dev` | The dev server on `127.0.0.1:5173`. With no project configuration it talks to the local emulators, which must be running |

## Configuration

`.env.example` names the web configuration of a Firebase project (CFG-01): `VITE_FIREBASE_API_KEY`, `VITE_FIREBASE_AUTH_DOMAIN`, `VITE_FIREBASE_PROJECT_ID` and, optionally, `VITE_FIREBASE_APP_ID`. Copy it to `.env.test` or `.env.production` (ignored by Git) and build with `vite build --mode test` or `vite build`. Set all three or none: a partial configuration, or a `demo-` project name, stops the panel with a notice. With none, the panel works only from `127.0.0.1` or `localhost` against the emulators, and shows a notice anywhere else. No project exists until ENV-TEST is created (OQ-40).

## Screens

| Screen | File | Task |
|---|---|---|
| SCR-W-01 Admin sign-in | `src/SignInPage.tsx`, `src/signIn.ts` | MOD12-P1-T01, MOD12-P2-T01 |
| Issues list | `src/IssuesPage.tsx` | MOD12-P2-T03 |
| Issue details: create, edit, publish and unpublish | `src/IssueEditor.tsx` | MOD12-P2-T03 |
| SCR-W-04 Issue file: upload a PDF and follow its check | `src/IssueFileSection.tsx`, `src/upload.ts` | MOD12-P2-T02 |
| Issue categories: add, rename, reorder and delete | `src/CategoriesPage.tsx` | MOD12-P2-T03 |
| SCR-W-06 News controls: hide or show a post, mark it as breaking | `src/NewsPage.tsx` | MOD12-P2-T04 |
| SCR-W-07 Send notification | `src/SendNotificationPage.tsx` | MOD12-P2-T05 |
| SCR-W-08 Send log, with retry | `src/SendLogPage.tsx` | MOD12-P2-T05 |
| SCR-W-09 Registered readers and CSV export (PROVISIONAL) | `src/RegisteredUsersPage.tsx` | MOD12-P2-T06 |

## What the panel does on sign-in

- **One message for every refusal** (SEC-CHK-17): a wrong password, an unknown address, a disabled account and an account without the admin role cannot be told apart. Only an unreachable provider has a message of its own.
- **The role check** calls OP-14 `getMyAdminRole`: an account is admitted only if the role exists, is active and the email is verified (OQ-20's working position). A refused account is signed out.
- **The session ends when access is lost**: when any server operation refuses the account as no longer an admin, and when the panel comes back into focus and OP-14 says so.
- **Sessions live in memory only**, so a reload signs the admin out and nothing about the account is kept in browser storage (`CODING_STANDARDS.md` §15).

## The content security policy

`backend/firebase.json` sends a policy that lets the panel run scripts, styles and fonts only from its own address, call only the Google addresses it uses, and be framed by nobody (SC-22, OQ-60, PROPOSED). So no inline script or `<style>` tag, no script from another site, and a new address needs a change to the policy. `test/content-security-policy.test.ts` compares the build and the panel's calls with it. The functions answer a browser only from the panel's own addresses (`backend/README.md`, "Browser access").

## The content screens

- **Every write goes through a server operation** (OP-15 to OP-18, OP-21, OP-22) in `src/data.ts`; the public reads of categories and segments use the same Firestore reads as the app, which the rules allow to anyone.
- **A retry sends the same request identifier**, so a lost reply never makes a second issue or category.
- **An edit carries the record version the screen showed**; a stale screen is told to reload (`STALE_RECORD`).
- **Publishing needs an accepted file** (`NO_ACCEPTED_FILE`). The issue-file section uploads one: OP-19 gives a job and a signed resumable-upload address, `src/upload.ts` sends the file in 8 MB pieces (a PLACEHOLDER) and resumes from the last byte the store holds after a break, and the screen asks OP-20 every 2 seconds until OP-40 accepts or deletes the file, with the reason. Upload again after a break continues the same job. A replacement keeps the current file until the new one is accepted (GS-Q45). A cover waits for OQ-22, and the size limit is the server's (CFG-05, OQ-30).
- **The server's own message never reaches the screen**: `src/describeError.ts` maps each reason to the panel's wording, and names fields by their labels, never by the value typed.
- **Every page asks the server through `src/pageRequest.ts`**: `usePageRequest` for what a page loads and does, `usePagedList` for a list read a page at a time. They hold what is loading or busy, the alert and the status, access that has ended, and answers that come too late. A page says what to ask for and what to show.
- **The panel shares no code with the functions.** The names, reasons and limits it holds a copy of are listed in `backend/functions/src/adminContract.ts`, and the backend's U15 test compares the two. A new operation, reason or limit is changed there and here together. So that Node can read them, `src/data.ts`, `src/describeError.ts` and `src/adminApi.ts` import nothing but types.

The news-controls screen lists MFW's posts through OP-24 and sets each post's control through OP-23. Marking a post as breaking sends no notification by itself: each post has a Notify readers link to the send screen with the post linked.

The send screen sends to one active notification category through OP-25, opening a published issue, a news post or nothing. The form is checked before anything is sent, and a review step asks once more, because a send cannot be taken back. A refusal keeps the request identifier, since it wrote nothing; a push failure leaves a failed record in the log, so the next send is a new one. The send log (OP-27) lists sends newest first, filters by outcome, and offers Retry for a failed or unknown send (OP-26); nothing retries on its own (INV-17). Its columns wait for OQ-19 (PROVISIONAL).

The readers screen lists the registered readers with their profile fields through OP-31 and exports them through OP-32. The CSV is built on the server with formula cells neutralised (SEC-CHK-12) and handed to the admin as a UTF-8 file; nothing is kept in the browser. It is PROVISIONAL: who may see it is OQ-51, the fields wait for OQ-01, and whether it is the "subscriber list" is OQ-31.

## Known limits

- **The look is PROVISIONAL.** The panel uses MFW's logo and the website's fonts and colours (`DESIGN_TOKENS.md` section 8a), with a side menu, a dashboard, cover cards and a two-column editor, chosen on 15 November 2026 without drawn designs (MOD16-P1-T04). MFW approves it at M2 (OQ-63). The message wording waits for OQ-20.
- **The OQ-20 measures are not built**: password rules, a second factor, session expiry and recent sign-in.
- **Hosting.** The panel is deployed to https://mfw-magazine-prod.web.app (16 December 2026; CFG-12). The `hosting` entry of `backend/firebase.json` serves a copy of `dist/` as a single-page app (`Documentation/DEPLOYMENT_PLAN.md` section 7.5): its predeploy hook runs `npm run build` here, with the settings of `.env.production`, and `backend/scripts/stage-admin.mjs` copies the build into `backend/admin-dist/` after checking that it is set for the project being deployed. To try it on the Hosting emulator, build with `npx vite build --mode emulators`, which reads no `.env.production`, run `node scripts/stage-admin.mjs ../admin/dist admin-dist demo-mfw` in `backend/`, start the other emulators, then `firebase emulators:start --only hosting --config admin-dist/.firebase.local.json --project demo-mfw`, which serves it at `http://127.0.0.1:5050`. That configuration is written by the staging script: the same headers, with the emulators' addresses added to the content security policy. With the plain `firebase.json` the browser blocks the panel's calls to the emulators. The panel calls the functions in asia-south1 (`FUNCTIONS_REGION` in `src/services.ts`). The bucket CORS setting for uploads is `backend/storage-cors.json` (MOD14-P2-T03). It must allow the panel's origin to send `Content-Range`, `Content-Type` and `x-goog-resumable`, and to read `Location` and `Range`.
- **The resumable upload is not verified against a real bucket.** The emulators cannot sign, so their upload address cannot be reached, and a file cannot be uploaded from a panel served locally. The sending is tested against a scripted store (`test/upload.test.ts`).
