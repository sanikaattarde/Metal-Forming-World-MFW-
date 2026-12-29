# Deployment Plan: Metal Forming World (MFW) Mobile Application

## 1. Document Control

| Field | Detail |
|---|---|
| Document | Deployment Plan |
| File | `Documentation/DEPLOYMENT_PLAN.md` |
| Phase | 4 — Testing, Release and Risk Management (document 34) |
| Version | 0.6 |
| Status | Draft for review. Not approved. **The architecture is not approved (DEC-003, DEC-004).** Component-specific steps are BLOCKED. Nothing has been deployed. |
| Date | 8 November 2026 |
| Approval required | Both developers. MFW for environments and costs (DEC-023). |

**Change history**

| Version | Date | Change |
|---|---|---|
| 0.1 | 23 October 2026 | Initial draft |
| 0.2 | 23 October 2026 | Remediation edits, see `CHANGELOG.md`. Backup steps marked as proposed additions. First-admin step named. Planned names replaced by the existing documents. |
| 0.3 | 25 October 2026 | Tracking edit, see `CHANGELOG.md`. The related-documents row for `CLOUD_INFRASTRUCTURE_AND_COSTS.md` now says it exists as a draft. No environment, configuration item or step changed. |
| 0.4 | 5 November 2026 | The related-documents row for `CLOUD_INFRASTRUCTURE_AND_COSTS.md` no longer gives version 0.1 of 25 October 2026, because that document is at a later version. It says the draft exists, and the README index gives its version. No environment, configuration item or step changed. |
| 0.5 | 5 November 2026 | The header of the related-documents table reads "Status", with no date. No requirement, scope item, decision or status label changed. |
| 0.6 | 8 November 2026 | MFW's clarifications, reported by YG on 8 November 2026 and not filed. Section 4 notes that cloud access is promised for next week and points to `CLOUD_ACCESS_SETUP_CHECKLIST.md`. CFG-03 records the website MFW shared, and stays OPEN (OQ-39). CFG-04 records the working position that the app shows the website's categories, as YG reports, and stays OPEN. Section 7.6 records the public read-only check of that day. No environment, step or status label changed, and nothing has been deployed. |
| 0.7 | 14 November 2026 | CFG-05 records the setting and the OQ-30 working position (157,286,400 bytes, inclusive). CFG-16 is added for the cover rules of the OQ-22 working position (MOD12-P2-T02). Both values are PROVISIONAL. |

### 1.1 Related documents

| Document | Status |
|---|---|
| `MFW_Statement_of_Work.pdf` (S2) "Proposed technical architecture", "Responsibilities", "Handover" | Exists, issued, unsigned. The architecture is a proposal. |
| `DECISION_LOG.md` | Exists (draft). DEC-003, DEC-004, DEC-020, DEC-021, DEC-023. |
| `CI_CD_AND_QUALITY_GATES.md`, `BACKUP_AND_RECOVERY.md`, `APP_STORE_RELEASE_CHECKLIST.md`, `MAINTENANCE_AND_HANDOVER.md` | Exist (draft) |
| `API_AND_MODULE_CONTRACTS.md`, `TESTING_STRATEGY.md` | Exist (draft) |
| `SYSTEM_ARCHITECTURE.md` | Exists on `main` (draft). |
| `CLOUD_INFRASTRUCTURE_AND_COSTS.md` | Exists (draft; the README index gives its version). Candidates and a parameterised cost model. No provider is chosen (DEC-003). It changes no environment or configuration item. |

Status labels follow RS §1.2. **PROPOSED** marks a development-team proposal.

## 2. Purpose, Scope and Status

This plan covers how the backend services, file storage, authentication, push notifications, admin panel, WordPress connection, monitoring and mobile apps will be deployed and verified. It also covers rollback and who is responsible for what.

This plan contains no credentials, resource names, project identifiers, URLs or infrastructure settings, because none has been decided or supplied. Every such item is OPEN in Section 12.

## 3. Architecture Status

| Component | S2 proposal | Status |
|---|---|---|
| Mobile apps | Flutter, one codebase | CONFIRMED (DEC-002) |
| Accounts | Firebase Authentication | PROVISIONAL (DEC-003) |
| Database | Cloud Firestore | PROVISIONAL (DEC-003) |
| File storage | Cloud Storage for Firebase | PROVISIONAL (DEC-003) |
| Server logic | Cloud Functions | PROVISIONAL (DEC-003) |
| Push | Firebase Cloud Messaging, through Apple's push service on iOS | Delivery through the platform push services is CONFIRMED (RS INT-PUSH-001). The provider is PROVISIONAL. |
| Admin panel | React web app on Firebase Hosting | PROVISIONAL (DEC-004) |
| News | WordPress REST API on MFW's site | CONFIRMED (RS INT-WP-001). Retrieval path: DEC-021. |
| Monitoring | Firebase Crashlytics and Analytics | Crash reporting and basic usage events are CONFIRMED (RS NFR-OBS-001, NFR-OBS-002). The provider is PROVISIONAL. |

S2 states that Cloud Storage and Cloud Functions need Firebase's pay-as-you-go plan, billed to MFW at actual use. This applies only if DEC-003 confirms Firebase.

## 4. Environments

PROPOSED (DEC-023). Needs MFW's approval, because a second cloud project may add cost billed to MFW. Update of 16 December 2026: MFW declines a test project because of its cost (reported by Sanika Attarde, not filed; OQ-40). Two environments are used: ENV-LOCAL, and ENV-PROD, which is tested before launch under section 4.1.

| Environment | Purpose | Owner of the account | Data | Status |
|---|---|---|---|---|
| ENV-LOCAL | Development on the developers' machines, with emulators, simulators and fakes | Developers | Synthetic fixtures | PLANNED |
| ENV-TEST | Integration, end-to-end and acceptance testing | MFW, as a separate non-production project | Synthetic fixtures only (DEC-024) | NOT CREATED. MFW declines it (OQ-40). Its checks run in ENV-PROD before launch (section 4.1) |
| ENV-PROD | The live service | MFW (S2 Responsibilities) | Before launch, synthetic test data only, wiped before MFW enters content (section 4.1). Then real readers and content | CREATED as `mfw-magazine-prod` (CFG-01). Set up from 16 December 2026: the access rules, the indexes and the admin panel are deployed, and the functions on 18 December 2026 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` sections 2.2 to 2.4) |

If MFW provides only one project, the team and MFW must agree in writing how testing avoids production data before T-01.4. Risk R17 applies.

Update of 8 November 2026: MFW says cloud access will be provided next week (reported by YG, not filed). No environment is created before then, and none in a personal account or another project. The questions to ask and the steps for that day are in `CLOUD_ACCESS_SETUP_CHECKLIST.md`.

Update of 16 December 2026: MFW's production project `mfw-magazine-prod` exists, on the Blaze plan, with its database and bucket in asia-south1 and both developers as Editors (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.1). There is no ENV-TEST project yet (OQ-40).

Second update of 16 December 2026: MFW provides this one project only (OQ-40). Section 4.1 is the development team's proposal for testing in it, which MFW is asked to agree in writing (R17).

### 4.1 Testing in the Production Project Before Launch

PROPOSED on 16 December 2026 by Sanika Attarde (WS-A), as the contingency of R17. MFW is asked to agree it in writing. Until MFW does, deploys go ahead, because the access rules, the admin panel and the functions hold no data, but no test account or test file is made. Update of 16 December 2026: MFW and Yuvraj Gaykhe agree it (reported by Sanika Attarde on 16 December 2026, not filed), so test accounts and test files may be made under the steps below. A copy of MFW's agreement is filed when one exists.

1. Before launch, `mfw-magazine-prod` holds test data only: no real reader, no MFW content and none of MFW's sample PDFs (DEC-024).
2. The test data is the synthetic set of `TEST_DATA_AND_FIXTURES.md`: fixture accounts, fixture PDFs and fixture catalogue records.
3. Each test account and each uploaded file is listed in the test evidence when it is made, by fixture ID, never with a password.
4. The first test admin account is made by OP-42 and any other in the admin panel, and all are removed in step 6. MFW's first admin is then made by OP-42, on MFW's written request (CFG-14).
5. The checks of the ENV-TEST column of section 6 run here before launch, and their results are recorded.
6. The launch wipe, before MFW enters content (section 8, step 7): every test account is deleted from Authentication, and every Firestore document and Storage object made by the tests is deleted. The configuration of section 5.2 stays. The counts before and after are recorded, the other developer checks the project and signs the record, and MFW is told.
7. After the wipe, tests in this project follow the ENV-PROD column of section 6 only.

Test accounts made so far (step 3): FX-USR-08, the first test admin, on 18 December 2026 by OP-42 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.5). Update of 18 December 2026: the smoke checks of section 6 made the reader FX-USR-01 (deleted again by SM-12), the category FX-CAT-01, the issue FX-ISS-01 with FX-PDF-01 and a synthetic cover (unpublished), the segment FX-SEG-01, the notification category FX-NCAT-01 and one test notification. All but FX-USR-01 remain until the wipe (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.6), except FX-SEG-01 and FX-NCAT-01, deleted on 19 December 2026 when the website's lists were loaded (section 2.7 there). SM-10's forced crashes, on Android and on an iPhone, are Crashlytics issues, closed at the wipe (sections 2.8 and 2.9 there), and the send record of "FX-NOT-02 Channel check" is deleted then. The release check of 29 December 2026 added the unpublished issue FX-ISS-02 (section 2.11 there). The settings written for testing are in `backend/scripts/settings.prelaunch.json`. Two of them change before launch: `policy_versions` gets the versions of MFW's real documents (CFG-07), and `admin_management_enabled` follows MFW's answer to OQ-58.

## 5. Configuration and Secret Management

### 5.1 Rules

1. No secret in the repository (`CODING_STANDARDS.md` §13).
2. Each environment has its own configuration. The app selects it at build time, using `--dart-define` style configuration (PROPOSED).
3. Server-side secrets live in the provider's secret store in MFW's account.
4. Developers use role-based access, never shared passwords (RS NFR-SEC-012).
5. Every credential holder is recorded at handover. The record names holders, never values (S2 Handover).

### 5.2 Configuration items

| ID | Item | Value | Status |
|---|---|---|---|
| CFG-01 | Backend project identifiers for ENV-TEST and ENV-PROD | ENV-PROD: `mfw-magazine-prod` (16 December 2026). `backend/.firebaserc` names it as the alias `prod` and sets no default project, so every deploy names its project. ENV-TEST: none, because MFW declines a test project (section 4.1) | Set for ENV-PROD. No ENV-TEST unless MFW changes its answer (OQ-40) |
| CFG-02 | Cloud region | asia-south1 (Mumbai). The database and the bucket of `mfw-magazine-prod` were created there and cannot move. The functions run there too, set in `backend/functions/src/region.ts`; the app and the admin panel call that region | Fixed by the created project. MFW's written acceptance is still needed (OQ-41) |
| CFG-03 | WordPress site address | None recorded before 8 November 2026. Update of 8 November 2026: https://metalformingworld.com, the website MFW shared (reported by YG, not filed). Written to ENV-PROD as `config/private.wordpress_base_url` on 18 December 2026, as a working position, so that SM-02 can run | OPEN (OQ-39): not yet given in writing as the site the app reads |
| CFG-04 | WordPress categories shown in the app | None recorded before 8 November 2026. Working position of 8 November 2026 (reported by YG, not filed): the nine sections of the website's News menu, the WordPress categories with IDs 7 and 11 to 18. Blog (ID 1) is not shown. Update of 24 December 2026: MFW asks for the website's exact categories (reported by Sanika Attarde, not filed), which these nine are (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.10) | OPEN (RS INT-WP-003; OQ-39): not given in writing |
| CFG-05 | Upload size limit | 150 MB by default (RS FR-ADMIN-007). Set as `config/private.max_upload_bytes`; there is no default in code, so a missing value refuses every PDF upload. Working position of 14 November 2026 (PROVISIONAL): 157286400, which is 150 x 2²⁰ bytes, with a file of exactly the limit accepted. Written to ENV-PROD on 18 December 2026 | OPEN (OQ-30) |
| CFG-06 | Issue-file grant lifetime | Set as `config/private.signed_url_lifetime`, in seconds, at most 3600 in code. Working position of 18 December 2026, chosen by Sanika Attarde and agreed by Yuvraj Gaykhe on 18 December 2026 (PROVISIONAL until MFW answers OQ-37): 900, so a link works for 15 minutes. Written to ENV-PROD by `backend/scripts/write-settings.mjs` | OPEN (OQ-37) |
| CFG-07 | Privacy policy and terms-of-use addresses | — | MFW input (CH §12) |
| CFG-08 | Store links used for sharing | — | OPEN (OQ-15) |
| CFG-09 | Google Sign-In client configuration (Android package name and signing-certificate fingerprints; iOS bundle ID and URL scheme) | — | OPEN (DEC-006, OQ-42) |
| CFG-10 | iOS push credential in MFW's Apple Developer account | — | OPEN |
| CFG-11 | Crash-reporting and usage-event configuration | `CFG_11_CRASH_REPORTING_ENABLED` and `CFG_11_USAGE_EVENTS_ENABLED`, build-time values. Working position of 19 December 2026, chosen by Sanika Attarde (PROVISIONAL): crash reports go to Firebase Crashlytics (TD-16), on in the store builds; usage events stay off until MFW answers OQ-23 | OPEN (OQ-23) |
| CFG-12 | Admin panel address; optional custom domain at MFW's cost [S1 Costs outside the fee] | https://mfw-magazine-prod.web.app, the default Hosting site of `mfw-magazine-prod`, deployed on 16 December 2026 (also served at https://mfw-magazine-prod.firebaseapp.com). No custom domain | OPEN for a custom domain, if MFW wants one |
| CFG-13 | Notification categories | Documents in `notification_categories`, written with the industry segments by `backend/scripts/write-reference-lists.mjs` from `backend/scripts/reference-lists.prelaunch.json`. Working position of 19 December 2026, chosen by Sanika Attarde (PROVISIONAL): New editions, Event Coverage and Industry News, loaded in ENV-PROD (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.7). Update of 24 December 2026: MFW asks for the website's exact words (reported by Sanika Attarde, not filed), so New editions becomes New Issue in the file, with the same identifier, loaded in ENV-PROD that day (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.10) | OPEN (OQ-18) |
| CFG-14 | Admin accounts | — | MFW's admin list (CH §12); OQ-20 |
| CFG-15 | App name and identifiers (Android application ID, iOS bundle ID) | Working position of 16 December 2026, chosen by Sanika Attarde: `com.metalformingworld.app` for both, registered as the Android and Apple apps of `mfw-magazine-prod`. The Android build uses it (`app/android/app/build.gradle.kts`). The Xcode project keeps its local test bundle ID until MFW's Apple Developer team exists, so the identifier is not claimed under a developer's own team. The app name is not decided | OPEN (OQ-42). MFW confirms it in writing before any Google Play or App Store set-up. Until then a change means registering the apps again |
| CFG-16 | Cover image rules | Set as `config/private.cover_rules`; there is no default in code, so a missing or unusable value refuses every cover upload. Working position of 14 November 2026 (PROVISIONAL): `max_bytes` 5242880 (5 x 2²⁰), `min_width_px` 600, `min_height_ratio` 1.27, `max_height_ratio` 1.56, `stored_max_width_px` 1600. Written to ENV-PROD on 18 December 2026 | OPEN (OQ-22) |

## 6. Verification and Smoke Tests

Run after every deployment. The results are recorded as evidence (`DEFINITION_OF_DONE.md` §11). With no ENV-TEST, the ENV-TEST column runs in ENV-PROD before the launch wipe (section 4.1). Update of 18 December 2026: the ENV-TEST column ran in ENV-PROD. SM-10 is BLOCKED (OQ-23) and the other eleven pass, after three fixes found on the way (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.6). The project had no industry segment and no notification category; on 19 December 2026 the website's lists were loaded (OQ-13, CFG-13, PROVISIONAL). Update of 19 December 2026: with Firebase Crashlytics chosen (CFG-11), SM-10 passes on Android (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.8). Update of 23 December 2026: SM-10 passes on an iPhone, SM-09 passes on an Android phone on the app's own channel, and SM-09 on iOS is BLOCKED until CFG-10 (section 2.9 there).

| ID | Check | ENV-TEST | ENV-PROD |
|---|---|---|---|
| SM-01 | The app launches, and a signed-out user sees the published catalogue | Yes | Yes |
| SM-02 | The news list loads from WordPress | Yes | Yes |
| SM-03 | Sign-in works: a fixture account in test; the store-review demo account (OQ-43) in production | Yes | Yes, if approved |
| SM-04 | A full-access reader downloads a small issue, opens it, and opens it again offline | Yes | Demo account only, if approved |
| SM-05 | Signed out, opening an issue shows a prompt, and a direct file request is refused | Yes | Yes (refusal only) |
| SM-06 | A bookmark and a favourite are saved and reloaded | Yes | Demo account only, if approved |
| SM-07 | Admin sign-in works, and a non-admin is refused | Yes | Yes |
| SM-08 | Admin uploads FX-PDF-01, publishes it, then unpublishes it | Yes | No. MFW handles production content. |
| SM-09 | A notification reaches a test device | Yes | Only with MFW's agreement, and only to a test device (method OPEN) |
| SM-10 | Crash reporting receives a test event | Yes | No |
| SM-11 | The deployed backend and access-rule versions match the release tag | Yes | Yes |
| SM-12 | Deleting a test account removes its data | Yes | No |

## 7. Component Deployment

### 7.1 Backend services

BLOCKED by DEC-003. PROPOSED principles: deploy from a release tag only; access rules and server logic are versioned in `backend/`; deploy to ENV-TEST first, then ENV-PROD; a backend release must keep the app version in the stores working (`API_AND_MODULE_CONTRACTS.md` §4.5).

Update of 16 December 2026: every function runs in asia-south1 (CFG-02), and a backend test checks it. The first deploy to a project needs permissions that the Editor role does not have (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 4.1). Update of 18 December 2026: the 26 functions are deployed to ENV-PROD. The project's Cloud Run quota in asia-south1 is 20 vCPU at once, which a deploy of many functions can exhaust for a few minutes; MFW may ask Google for more before launch (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.4).

### 7.2 Database and file storage

BLOCKED by DEC-003 and `DATABASE_AND_DATA_MODEL.md` (draft exists; planned as `DATABASE_DESIGN.md`). Fixed requirements:

- Issue PDFs are stored privately, with no public listing or reading (RS NFR-SEC-003; DEC-009).
- Access rules deny by default and are deployed with tests (QG-08).
- Backup is configured before the first production data exists (PROPOSED: backup is not an S2 deliverable, OQ-46; `BACKUP_AND_RECOVERY.md`).
- There is no CDN at launch (RS ASM-15). Adding one is an architecture decision needing MFW's approval for cost.

### 7.3 Authentication provider

BLOCKED by DEC-003. Set up in MFW's account:

- Email and password with verification and reset (RS INT-AUTH-001).
- Google Sign-In for Android and iOS (RS INT-AUTH-002, PROVISIONAL). This needs CFG-09 and the app identifiers (OQ-42).
- The admin role (RS DATA-011).

Sign in with Apple is not configured (excluded; risk R9).

### 7.4 Push notifications

The iOS push credential is created in MFW's Apple Developer account (RS INT-PUSH-002), which must be active first. S1 expects it by the end of Week 4. The provider is BLOCKED by DEC-003. The Android side follows the chosen provider.

### 7.5 Admin panel

DEC-004 is AGREED: a React app on Firebase Hosting (`admin/`). Deployed from a release tag to MFW-owned hosting. A custom domain is optional and at MFW's cost (S1).

The `hosting` entry of `backend/firebase.json` (16 December 2026) serves the admin panel's build as a single-page app, copied into `backend/admin-dist` by its predeploy hook, which refuses a build not set for the project being deployed (`backend/scripts/stage-admin.mjs`): `no-cache` on the page, a year's cache on the hashed files in `assets/`, and the headers `X-Content-Type-Options`, `X-Frame-Options` and `Referrer-Policy` on every response. `Content-Security-Policy` is set too (28 December 2026; PROPOSED, OQ-60; deployed on 29 December 2026). Since October 2026 Firebase creates a new project's default Hosting site on demand, so the site may need creating before the first deploy. The bucket's CORS setting for uploads is `backend/storage-cors.json` (`admin/README.md`). Update of 16 December 2026: the panel is deployed to ENV-PROD (CFG-12; `CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.3). The first admin accounts are created from MFW's admin list (CH §12; OQ-20). The first admin is a named step and not an implicit one: it is run from that list by one developer, verified by the other and recorded (PROPOSED).

**The first-admin step and recovery (OP-42, MOD12-P1-T02, SC-14).** `backend/scripts/bootstrap-admin.mjs`, never deployed, holding no key (SC-19):

1. The person registers an ordinary reader account in the app and verifies the email address.
2. MFW's authorised approver names the person in writing (OQ-28). The written request's reference is the step's `--reference`; its content never goes into the database.
3. One developer runs, with their own credentials under role-based access (NFR-SEC-012): `npm --prefix backend/functions run build`, then `node backend/scripts/bootstrap-admin.mjs --email <address> --reference "<reference>" --project <id> --confirm <id>`. It refuses while an active admin exists. In one transaction it writes the role record (`granted_by` is the step's marker), the guard record and the change record `bootstrap_admin` (INV-03, INV-04).
4. The other developer verifies: `node backend/scripts/bootstrap-admin.mjs --verify --email <address> --project <id> --confirm <id>` shows the active role, the marker, the guard count and one change record.
5. **Recovery**, when every admin is locked out: the same two-person steps with `--recovery` and a new written reference. It may run while admin records exist, recounts the active admins and gives a removed admin the role again.

The step is rehearsed on the emulators (G13 in `backend/test/`) and in a throwaway project before ENV-TEST (ST-09). Without `--project` it writes only to local emulators.

### 7.6 WordPress integration

Nothing is deployed to WordPress, and the site is not changed (RS INT-WP-002). The app needs CFG-03 and CFG-04. Before release:

1. Confirm the REST API is reachable over HTTPS (RS ASM-03).
2. Confirm that no security plugin or firewall blocks the app's requests (FX-WP-08 scenario).
3. Confirm the categories with MFW.

Update of 8 November 2026: checks 1 and 2 were run once from public data, with no credentials, and the API answered a browser and a client that is not a browser (`test-evidence/WORDPRESS_PUBLIC_SITE_EVIDENCE.md`). That is not MFW's confirmation, and both checks are repeated before release. Check 3 waits for MFW (OQ-39). For CFG-04, the site showed ten categories that day, of which only Industry News holds posts. YG then reports (not filed) that the app may use the website's categories, with creative freedom for the team, and CFG-04 records the working position. MFW's written confirmation is still needed.

### 7.7 Logging and monitoring

Crash reporting for Android and iOS goes to a service on MFW's accounts (RS NFR-OBS-001). The provider is BLOCKED by DEC-003. Usage events come only from the approved list (OQ-23). Who at MFW receives alerts is OQ-47.

### 7.8 Mobile apps

Built and signed from the release tag (`CI_CD_AND_QUALITY_GATES.md` §6). Uploaded and submitted through MFW's store accounts, following `APP_STORE_RELEASE_CHECKLIST.md`.

## 8. Release Sequencing

PROPOSED order for the first production release:

1. Release candidate tagged after DoD-RC items 1 to 4.
2. Backend and access rules deployed to ENV-TEST from the tag. SM-01 to SM-12 pass.
3. Acceptance testing by MFW (TS-12).
4. Production backup configuration confirmed, if MFW has agreed to backups (PROPOSED addition, OQ-46; `BACKUP_AND_RECOVERY.md`).
5. Backend and access rules deployed to ENV-PROD from the approved tag. Both developers approve, and MFW is informed.
6. Admin panel deployed to ENV-PROD.
7. MFW enters the launch content in the production admin panel (S2: MFW enters production content).
8. Production smoke tests SM-01, SM-02, SM-05, SM-07 and SM-11.
9. Signed app builds from the same tag, uploaded to the store testing tracks, then a final check on devices.
10. MFW approves the listing text and the build. Submission (S2 M5).
11. After the stores release the app: post-release smoke tests on the store builds (TS-13), and crash monitoring.

Update of 16 December 2026: with no ENV-TEST (OQ-40), step 2 runs in ENV-PROD under section 4.1, MFW's acceptance testing in step 3 uses the synthetic data there, step 5 deploys the approved tag there again, and the launch wipe of section 4.1 comes between steps 6 and 7.

## 9. Rollback and Recovery

| Component | Rollback approach (PROPOSED) |
|---|---|
| Backend logic | Redeploy the previous release tag. The method follows DEC-003. |
| Access rules | Redeploy the previous rules version. Rule changes are released as their own step. |
| Data | Changes move forward only. Before any data migration, take a backup and restore if needed, as in `BACKUP_AND_RECOVERY.md`. |
| Admin panel | Redeploy the previous build |
| Mobile apps | Installed versions cannot be rolled back. If staged or phased release is in use, halt the Google Play staged rollout or pause the App Store phased release, then fix forward and resubmit. An expedited Apple review can be requested, but is not guaranteed. |
| WordPress | Not deployed by the project. If MFW's site fails, the app shows cached articles (RS FR-STATE-005). |

## 10. Responsibility Boundaries

| Party | Responsible for |
|---|---|
| MFW | Owning and paying for the cloud projects, Apple and Google accounts and any domain; granting role-based access; production content; privacy policy and terms; approvals; holding credentials (S2 Responsibilities; AC-12) |
| Development team | Configuring and deploying the backend, admin panel and apps on MFW's accounts; smoke tests; deployment documentation (S2 "I will"). Proposed lead: WS-A, with WS-B for app builds. |
| Google, Apple, MFW's WordPress host | Platform services, store review and push delivery. Their outages are not product defects (S2 Warranty). |

## 11. Handover

Deployment knowledge is handed over through:

- The deployment steps in the technical documentation (S2 Handover)
- This plan, updated with the actual configuration names, never secret values
- The credential-holder record
- A clean-copy rebuild into a fresh project (AC-12.2)

Details are in `MAINTENANCE_AND_HANDOVER.md`. The developers' access is removed when MFW asks after handover (S2 Handover).

## 12. Open Inputs

| Input | Needed for | Reference |
|---|---|---|
| Cloud project(s) in MFW's name with billing; environment decision | ENV-TEST, ENV-PROD | DEC-023, OQ-40; CH §12 inputs |
| Backend and admin technology | Sections 7.1 to 7.5 | DEC-003, DEC-004, OQ-35 |
| Cloud region | CFG-02 | OQ-41 |
| WordPress site address and categories | CFG-03, CFG-04 | OQ-39 |
| App identifiers; Apple and Google accounts | CFG-09, CFG-10, CFG-15 | OQ-42 |
| Store-review demo account | SM-03 in production | OQ-43 |
| Alert recipients at MFW | Section 7.7 | OQ-47 |
| Backup expectations | Release step 4 | OQ-46 |
