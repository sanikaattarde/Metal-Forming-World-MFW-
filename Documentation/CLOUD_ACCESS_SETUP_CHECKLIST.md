# Cloud Access Set-up Checklist: Metal Forming World (MFW) Mobile Application

## 1. Document Control

| Field | Detail |
|---|---|
| Document | Cloud Access Set-up Checklist |
| File | `Documentation/CLOUD_ACCESS_SETUP_CHECKLIST.md` |
| Phase | 4: Testing, Release and Risk Management. The first steps of `DEPLOYMENT_PLAN.md` once MFW grants cloud access |
| Version | 0.1 |
| Status | Draft for review. Update of 16 December 2026: MFW's production project exists, and steps S-01 and S-02 are done (section 2.1). Second update of 16 December 2026: MFW declines a test project, sign-in and the apps are set up (section 2.2), the access rules and the admin panel are deployed (section 2.3), and testing before launch follows `DEPLOYMENT_PLAN.md` section 4.1. The other steps are PLANNED. The checklist itself creates no cloud resource, credential or billing plan. DEP-05 is PARTLY RECEIVED. DEC-003 is AGREED, and DEC-023 is AGREED as an internal position (`DECISION_LOG.md` sections 5.11 and 5.12). |
| Date | 8 November 2026 |
| Prepared by | Yuvraj Gaykhe (WS-B), 8 November 2026 |
| Approval required | Both developers. MFW for the provider, the projects, the region and the cost (DEC-003, DEC-023, OQ-40, OQ-41, OQ-53) |

**Change history**

| Version | Date | Change |
|---|---|---|
| 0.1 | 8 November 2026 | First checklist: what to confirm with MFW when access is granted, the set-up steps and their gates, and the work that can go ahead locally before then. |

### 1.1 Related documents

| Document | Status |
|---|---|
| `DEPLOYMENT_PLAN.md` sections 4, 5, 7 | Exists, draft. Environments, configuration items CFG-01 to CFG-15, and component deployment |
| `CLOUD_INFRASTRUCTURE_AND_COSTS.md` | Exists, draft. Candidate clouds and the cost model, written while DEC-003 is open |
| `DECISION_LOG.md` DEC-003, DEC-023, DEC-031 | Exists, draft. Backend platform (OPEN), environment model (PROPOSED), region |
| `DEPENDENCY_REGISTER.md` DEP-05, DEP-22 to DEP-29, section 10 | Exists, draft. The cloud project input and the backend candidates |
| `CI_CD_AND_QUALITY_GATES.md` section 7 | Exists, draft. Secrets per environment |
| `BACKUP_AND_RECOVERY.md` | Exists, draft. Backup before the first production data (a proposed addition, OQ-46) |
| `DEVELOPMENT_ROADMAP.md` T-01.3, T-01.4, T-01.6, section 4.3, section 4.4 | Exists, draft. The set-up tasks and the work that needs no input |

## 2. What MFW Said

Reported by YG on 8 November 2026, not filed: MFW will provide cloud access next week, which read from 8 November 2026 is the week that starts on Monday 9 November 2026. That is MFW's statement as reported, not a filed commitment. MFW did not say which provider, how many projects, or what kind of access. Update of 8 November 2026: YG reports that none of the items of section 3 is provided yet: the provider, the project identifiers, the roles, the region, a test project and the cost ceiling. The Apple and Google store accounts are not provided either (DEP-06, DEP-07).

Until access is granted, no cloud resource is created or configured in a personal account or in any other project (YG's instruction of 8 November 2026, and `DEVELOPMENT_ROADMAP.md` section 4.3). Cloud-dependent tasks stay blocked.

### 2.1 What the Project Shows on 16 December 2026

Checked by Sanika Attarde (WS-A) on 16 December 2026 in the Firebase console and the Google Cloud console, signed in with their own account as an Editor. Nothing was changed. This records what the consoles showed, not MFW's written answers. Its default bucket was created on 15 December 2026 and its browser API key on 6 December 2026, so the project existed by 6 December 2026.

| ID | What the consoles show | Still needed |
|---|---|---|
| CA-01 | Firebase on Google Cloud, as DEC-003 agrees | None |
| CA-02 | One project, for production. No test project | MFW declines a test project because of its cost (reported by Sanika Attarde on 16 December 2026, not filed). MFW's written agreement to `DEPLOYMENT_PLAN.md` section 4.1 (OQ-40, R17) |
| CA-03 | `mfw-magazine-prod` | None: there is no test project (OQ-40) |
| CA-04 | The Blaze plan (pay as you go) | The billing account is not visible to an Editor. MFW confirms that it is MFW's |
| CA-05 | MFW's Google account is the Owner. Sanika Attarde and Yuvraj Gaykhe are Editors, each through their own Google account | The extra permissions of section 4.1, for the first deploy |
| CA-06 | The Firestore database `(default)` (Standard edition, Native mode) and the default bucket `mfw-magazine-prod.firebasestorage.app` (one region, not public, uniform access, soft delete) are both in asia-south1 (Mumbai). Their locations cannot be changed | MFW's written acceptance of the region (OQ-41, DEC-031) |
| CA-07 | Budget alerts are not visible to an Editor. No service spend cap is set | MFW's cost ceiling, budget alerts and their recipients (OQ-53) |
| CA-08 | Not visible to an Editor | MFW's answer |
| CA-09 | MFW's Google account is the only Owner | Who at MFW holds that account, with two-step verification and recovery details of MFW's own |

The Firestore and Storage rules deny every read and write, as the console creates them. Authentication, Functions, Hosting and App Check are not started, and no app is registered.

Step results: S-01 is done (CA-05). S-02 is done: the identifier and the region are in `DEPLOYMENT_PLAN.md` CFG-01 and CFG-02, and the code names the region (`backend/functions/src/region.ts`). S-03 waits for the Owner. Nothing is deployed to `mfw-magazine-prod` before the test environment passes S-07 (S-11). With no test project, `DEPLOYMENT_PLAN.md` section 4.1 replaces that condition.

### 2.2 Changes Made on 16 December 2026

Made by Sanika Attarde (WS-A), signed in as an Editor, in the Firebase console and the Google Cloud console. Each change was described before it was made.

| Change | Result |
|---|---|
| Authentication started, and the Email/Password provider switched on | Email link (passwordless) sign-in stays off. Google Sign-In is not on yet (CFG-09, OQ-42) |
| Web app "MFW admin panel" registered, with Firebase Hosting | The default Hosting site `mfw-magazine-prod` exists, with no deploy (CFG-12) |
| Android app "MFW app (Android)" registered as `com.metalformingworld.app` (CFG-15) | No signing-certificate fingerprint yet (CFG-09) |
| Apple app "MFW app (iOS)" registered as `com.metalformingworld.app` (CFG-15) | No App Store ID or team ID yet |
| The IAM Service Account Credentials API turned on, in the Google Cloud console | Signed links need it (DEC-020). The signing role comes on the Owner call (section 4.2) |

Firebase made an API key for each platform (Google Cloud console, APIs and Services, Credentials). The keys and the app IDs are public identifiers, not secrets (DEC-009). They are kept outside Git, in `config/prod.env` and `admin/.env.production` on the deploying developer's machine, in the shape of `config/config.example.env` and `admin/README.md`.

The project sits in a Google Cloud organisation. Its policy "Disable Automatic IAM Grants for Default Service Accounts" is enforced, so Google's default service accounts start with no project role (section 4.1). Its domain restricted sharing allows all domains.

### 2.3 Deploys of 16 December 2026

Made by Sanika Attarde (WS-A) with the Firebase command line tools, signed in as an Editor, with `--project prod`. No test account or test file was made (`DEPLOYMENT_PLAN.md` section 4.1).

| Deploy | From | Checked |
|---|---|---|
| Firestore rules and indexes, Storage rules | `main` at `ebf1b41`, after a dry run that compiled both rule files | Signed-out reads: `categories/<missing>` answers 404 (public read allowed), `config/private` and `users/<missing>` answer 403, and a file in `issues/` answers 403. The console's deny-all rules are replaced |
| Admin panel on Hosting | Its source at `main` `ebf1b41`, deployed from `ec7b6c8`, which moves the Hosting folder inside `backend/` | https://mfw-magazine-prod.web.app and the `firebaseapp.com` address show the sign-in page, with no console error. The page has `no-cache`, `nosniff`, `DENY` and `no-referrer`, a hashed script has the year's cache, and any other path returns the page itself |

A trial deploy of the functions, from `main` at `3993e64` with the build hook added in the next merge, stopped before creating any function. On the way it turned on the APIs that functions need (Cloud Functions, Cloud Build, Artifact Registry, Cloud Run, Eventarc and Firebase Extensions), and named four project grants an Editor cannot make: Pub/Sub Publisher for the Cloud Storage service agent, Service Account Token Creator for the Pub/Sub service agent, and Cloud Run Invoker and Eventarc Event Receiver for the default compute service account. The default compute service account exists and has no role. `OWNER_PERMISSIONS_GUIDE.md` section 4 lists these with the roles the build and the running functions need.

### 2.4 Functions Deploy of 18 December 2026

MFW's Owner account made Step A of `OWNER_PERMISSIONS_GUIDE.md` (reported by Sanika Attarde, checked on the IAM page): Sanika Attarde holds Project IAM Admin and Cloud Run Admin besides Editor. Then, from Sanika Attarde's account:

| Change | Result |
|---|---|
| The default compute service account given Cloud Build Service Account, Cloud Datastore User, Firebase Authentication Admin, Storage Object Admin, Firebase Cloud Messaging API Admin and Service Account Token Creator, in the IAM page | Shown on the IAM page with exactly these six roles |
| The functions deployed from `main` at `45c1145`, with `--project prod` | The command line tools made the four grants of section 2.3 themselves. 20 of the 26 functions were created at the first try |
| Five request functions failed with "Quota exceeded for total allowable CPU per project per region" | The project's Cloud Run quota in asia-south1 is 20 vCPU, and each new function holds a 1 vCPU instance for a while after its start check. Deployed again 16 minutes later, all five were created |
| The upload trigger `onUploadFinalized` failed twice, first because Google's Eventarc service agent could not yet read the bucket, then on the quota | The failed attempts left an empty request function of that name, so it was deleted and created again as the storage trigger |
| A clean-up policy for the build images in asia-south1 (`firebase functions:artifacts:setpolicy`) | Images older than one day are deleted, so they add no storage cost |

Checked: `firebase functions:list` shows 26 functions in asia-south1, 25 callable and one on `google.cloud.storage.object.v1.finalized`, matching the 26 exports of `backend/functions/src/index.ts`. A signed-out call to `getMyAdminRole`, `getUploadLimits` and `listWordPressPosts` answers 401 with the functions' own "Sign-in is required.", so the callables are open to the app, run the deployed code and check the caller. A browser preflight from https://mfw-magazine-prod.web.app is allowed. The upload trigger, signed links and a signed-in call are not yet tried: they need the settings of `config/private`, the bucket's CORS setting and a test admin (section 4.2, after the call).

**For MFW:** 20 vCPU at once is enough for testing, but could limit the live app at busy times. MFW can ask Google for more on the console's Quotas page (Cloud Run Admin API, Total CPU allocation, asia-south1) at no cost for the request itself.

### 2.5 Settings, Bucket CORS and the First Test Admin, 18 December 2026

From Sanika Attarde's account, in Cloud Shell, on a fresh clone of `main` at `956cfe4`:

| Change | Result |
|---|---|
| `node scripts/write-settings.mjs --project mfw-magazine-prod --confirm mfw-magazine-prod` | `config/public` and `config/private` written from `backend/scripts/settings.prelaunch.json` (DEPLOYMENT_PLAN section 5.2) and read back through the functions' own checks: the upload limit 157286400, the cover rules usable |
| `gcloud storage buckets update gs://mfw-magazine-prod.firebasestorage.app --cors-file=storage-cors.json` | Read back with `gcloud storage buckets describe`: POST and PUT from the two admin panel addresses, the five response headers, an hour's cache |
| A test admin account (FX-USR-08, uid `8M4PbKlRo1eynsMnL7Nzn32Lruo1`) made with Email and Password through Firebase Authentication, and its address verified through Firebase's own email | The account's email address is a developer's own and is not recorded here. The password was typed by its holder only |
| OP-42 for that account, with the reference "Pre-launch test admin FX-USR-08, DEPLOYMENT_PLAN 4.1 step 4, removed at the launch wipe" | Answered `active_admin_count` 1. The check step (`--verify`) shows the role active, `granted_by` the step's marker, the guard count 1 and one change record |

The account was made by a short script outside the repository rather than in the app, because no app build points at the project yet; it is an ordinary Email and Password account all the same. OP-42 asks the other developer to run the check step: Yuvraj Gaykhe runs `--verify` and signs below. Under DEPLOYMENT_PLAN section 4.1 this account is deleted at the launch wipe, and MFW's first admin is then made by OP-42 on MFW's written request.

| Check | By | Date |
|---|---|---|
| OP-42 run and checked | Sanika Attarde | 18 December 2026 |
| OP-42 checked by the other developer | Yuvraj Gaykhe | 19 December 2026 |

Yuvraj Gaykhe ran the check step from their own Google account in Cloud Shell, on a fresh clone of `main` at `3219463`, using Sanika Attarde's computer with Sanika Attarde present: `role_active` true, `granted_by` the step's marker, the guard count 1 and one change record, exit code 0. This matches the result of 18 December 2026.

### 2.6 Smoke Checks of 18 December 2026

The ENV-TEST column of `DEPLOYMENT_PLAN.md` section 6, run in `mfw-magazine-prod` under section 4.1 by Sanika Attarde (WS-A). The app was a debug build of `main` (the app code is unchanged since `2b42c99`) with `MFW_ENV=test` against this project, on an Android emulator (Android 16, Google Play image). The admin panel was the deployed one at https://mfw-magazine-prod.web.app. Every password was typed by its holder only.

| ID | Result | Evidence |
|---|---|---|
| SM-01 | PASS | Signed out, the app showed "No editions published yet", and after SM-08 published FX-ISS-01 it showed that issue as the current edition with its cover, category and date |
| SM-02 | PASS | The WordPress posts of the categories in CFG-04 answer 200, and the app's news list and an article load |
| SM-03 | PASS | FX-USR-01 signed up in the app, verified its address through Firebase's email, and was signed in |
| SM-04 | PASS | FX-USR-01, with a complete profile, downloaded FX-ISS-01 (file revision 1), and with the emulator in airplane mode the reader opened the kept copy at page 1 of 4 |
| SM-05 | PASS | Signed out, `getIssueFile` answers 401 and a listing of `issues/` in the bucket answers 403. In the app a signed-out reader sees "Sign in to read and download full editions" and no download |
| SM-06 | PASS | A bookmark on page 2 and a favourite of FX-ISS-01 were written under the reader's `users` document, and after the app was stopped and started the Library listed the bookmark |
| SM-07 | PASS | The test admin FX-USR-08 signs in to the panel and sees the dashboard. FX-USR-01 signed in through Firebase at 17:38 UTC and its role check ran (its `rate_limits` counter), and the panel refused it with its sign-in message, which does not say whether the account exists |
| SM-08 | PASS | In the panel: FX-CAT-01 created, FX-ISS-01 created with a synthetic cover and FX-PDF-01, the upload check accepted the PDF as file revision 1, then published and unpublished. After unpublishing, a signed-out read of the issue answers 403 |
| SM-09 | PASS | The emulator chose the test category FX-NCAT-01 and allowed notifications. The panel's "Send a notification" sent a synthetic notification titled "FX-NOT-01 Smoke test" with no link target (no fixture of `TEST_DATA_AND_FIXTURES.md` section 11 matches a send with no target), the push service accepted it, and it showed in the emulator's notification tray |
| SM-10 | BLOCKED | No crash reporting service is chosen (OQ-23) |
| SM-11 | PASS | The live Firestore and Storage rules equal `backend/firestore.rules` and `backend/storage.rules` at `main` `72c3508`. The six composite indexes are live, READY and equal to `backend/firestore.indexes.json`. `firebase functions:list` shows 26 functions. The functions were deployed from `15323a0`, the indexes from `72c3508` and the panel from `ec7b6c8`, and `main` has no change in those areas since |
| SM-12 | PASS | FX-USR-01 deleted its account in the app, confirming with its password. Afterwards Authentication has no such account, its `users` document and every collection under it are gone, no `rate_limits` counter names it, and the kept PDF is gone from the emulator |

**Defects found and fixed during the checks.** None showed in the emulators, which apply no quota, no memory limit and no index requirement.

| Defect | Fix |
|---|---|
| Five callables (`deleteCategory`, `listNotificationSends`, `publishIssue`, `saveCategory`, `saveProfile`) answered 403 at Cloud Run, because the retried deploy of section 2.4 left them without the public invoker binding that a callable needs | `gcloud run services add-iam-policy-binding <service> --region=asia-south1 --member=allUsers --role=roles/run.invoker` for each, in Cloud Shell. The functions still check the caller themselves |
| Calls answered 503 "exceeded its quota limit for run.googleapis.com/cpu_allocation" once many functions were awake, because each held a whole vCPU against the quota of 20 | Every function takes the CPU share of its memory, and the upload check has 1 GiB, which a PDF at the 150 MB limit needs. Deployed from `15323a0` in batches of six to stay inside the quota |
| `listUploadJobs` and other admin lists failed with FAILED_PRECONDITION, so the panel showed "The change could not be saved" | Six composite indexes, deployed from `72c3508` and READY before the checks went on |

**Configuration gaps found.** FX-SEG-01 and FX-NCAT-01 are IDs named here: `TEST_DATA_AND_FIXTURES.md` has no segment or notification-category fixture.

- **Segments:** the project had no industry segment, so the profile form's "Domain of work" list was empty and no reader could complete a profile. The test segment FX-SEG-01 was added in the Firebase console. MFW's list (OQ-13) must be loaded before launch.
- **Notification categories:** the project had none, so nothing could be sent. The test category FX-NCAT-01 was added in the Firebase console. MFW's categories (CFG-13) must be loaded before launch.

**App findings, not fixed.** The Android launcher and the permission prompt name the app "mfw_app", not "Metal Forming World". A notification arrives on Firebase's fallback channel, because the app sets no default notification channel. A row in Downloads cannot be tapped to open the copy, so a reader goes through the issue page. The issue page still offers "Download" when a copy is kept.

**Test data left for the launch wipe** (`DEPLOYMENT_PLAN.md` section 4.1, step 6): the admin account FX-USR-08 and its role, guard and change records; the category FX-CAT-01; the unpublished issue FX-ISS-01 (id `9b6f7d0f6cb249f802bf6da0e0948e4e`) with its cover, its PDF and its upload job; the segment `segments/fx-seg-01` and the notification category `notification_categories/fx-ncat-01` (both deleted on 19 December 2026, section 2.7); the send record of "FX-NOT-01 Smoke test"; and the change records the panel wrote. FX-USR-01 is already deleted by SM-12.

| Check | By | Date |
|---|---|---|
| Smoke checks run | Sanika Attarde | 18 December 2026 |
| Smoke record checked by the other developer | Yuvraj Gaykhe | 18 December 2026 |

Yuvraj Gaykhe read this section on Sanika Attarde's computer, with Sanika Attarde present, and confirmed it in person (relayed by Sanika Attarde, not filed).

### 2.7 Industry Segments and Notification Categories, 19 December 2026

The two gaps of section 2.6, closed from MFW's website on Sanika Attarde's instruction. MFW has not confirmed either list, so both stay PROVISIONAL (OQ-13, OQ-18).

| Change | Result |
|---|---|
| `node scripts/write-reference-lists.mjs --project mfw-magazine-prod --confirm mfw-magazine-prod`, from Sanika Attarde's own Firebase sign-in on the branch `feat/sa-reference-lists` | `segments` and `notification_categories` written from `backend/scripts/reference-lists.prelaunch.json` and read back: 16 segments and 3 categories, each active and in the file's order |
| The segments | The 16 industries of "Circulation by Industries" on https://metalformingworld.com/about/, read again on 19 December 2026 and unchanged since 23 October 2026, in the site's wording and order |
| The notification categories | New editions (`new-editions`), Event Coverage (`event-coverage`) and Industry News (`industry-news`): the three fixed categories of the working position (OQ-18: new issues, expo specials, major news), the last two named as the website's News sections |
| The test records FX-SEG-01 and FX-NCAT-01 deleted | Nothing referred to the segment: no reader and no issue. The send record of "FX-NOT-01 Smoke test" keeps the old category identifier and goes at the launch wipe |

### 2.8 Crash Reporting and SM-10, 19 December 2026

Sanika Attarde chose Firebase Crashlytics for OQ-23's crash part, as TD-16 proposes (CFG-11, PROVISIONAL). The app sends reports through `CrashlyticsSink` (DEP-104) on the branch `feat/sa-crashlytics`.

| ID | Result | Evidence |
|---|---|---|
| SM-10 | PASS | A debug build of that branch with `MFW_ENV=test` and `CFG_11_CRASH_REPORTING_ENABLED=true`, on the Android 16 emulator. Crashlytics 21.0.1 started with collection off from the manifest, and the app switched it on at start-up. A crash forced with `adb shell am crash` was sent on the next start, and at 18:52 UTC the console showed one crash from one user: `RemoteServiceException$CrashedByAdbException`, "shell-induced crash", version 0.1.0 |

Not covered: iOS (checked on 23 December 2026, section 2.9), and a crash from Dart code on a device, which the unit tests of the adapter cover instead. The test crash is test data: its Crashlytics issue is closed at the launch wipe (`DEPLOYMENT_PLAN.md` section 4.1).

### 2.9 Phone Checks, 23 December 2026

The iPhone checks ran on Sanika Attarde's iPhone 17 (iOS 26.6.1), with a signed profile build of the app at `main` `cf989fb`, `MFW_ENV=test` and `CFG_11_CRASH_REPORTING_ENABLED=true`, against `mfw-magazine-prod`. The build uses the Xcode project's local test bundle ID and a free Apple Personal Team, because MFW's Apple Developer team does not exist yet (OQ-42). The Android check ran on a OnePlus CPH2619 (Android 16), with a debug build of the same commit and settings.

| Check | Result | Evidence |
|---|---|---|
| SM-10 on iOS | PASS | Crashlytics started on the phone. A SIGABRT signal sent from the Mac at 15:38:10 UTC was recorded and sent on the next start, and the console showed one crash from one user at that time: version 0.1.0 (1), iPhone 17, iOS 26.6.1, SIGABRT on the main thread, with readable function names |
| Push on iOS (SM-09) | BLOCKED | A Personal Team cannot sign an app for push, and there is no push credential (CFG-10). Turning on a notification category in the app showed an error (reported by Sanika Attarde), as expected until then: the topic subscription needs the credential |
| Notification channel on an Android phone (SM-09) | PASS | On first start Android listed one channel for the app, `mfw_notifications`, shown as "Notifications". With New editions chosen and the app in the background, the panel sent the synthetic notification "FX-NOT-02 Channel check" with no link target, and by 15:56:45 UTC it was in the phone's notification list on that channel, not on Firebase's fallback one |

**Finding: iOS crashes need the build's symbol files.** A first crash at 15:20 UTC reached Firebase but was held as "1 unprocessed crash" until the build's `Runner` dSYM was uploaded. Nothing uploads these files yet, so crashes from a store build would be held the same way. For this check the `Runner` and `App` dSYMs were uploaded by hand with Firebase's `upload-symbols` tool. The release build must do it (`APP_STORE_RELEASE_CHECKLIST.md` IOS-20). Update of 23 December 2026: the iOS build now uploads them itself when crash reporting is on (`app/ios/scripts/upload_crash_symbols.sh`).

Not covered: a crash from Dart code on a device. The signal does not end the app as a real crash does, so the app was restarted from the Mac. The test crashes and the send record of "FX-NOT-02 Channel check", with its change record, are test data: the crash issues are closed and the records deleted at the launch wipe (`DEPLOYMENT_PLAN.md` section 4.1).

### 2.10 MFW's Answers on the Lists and the Cloud Account, 24 December 2026

Reported by Sanika Attarde on 24 December 2026, not filed. No written answer from MFW is in the repository, so the questions stay OPEN until one is.

| Item | MFW's answer, as reported | What was checked |
|---|---|---|
| Industry segments (OQ-13) | Use the website's exact words | The 16 segments equal "Circulation by Industries" on https://metalformingworld.com/about/, read again on 24 December 2026: same words, order and spelling, "Dies & Molds" included. No change needed |
| News categories (CFG-04) | Use the website's exact categories | The nine sections of the News menu are the WordPress categories 7 and 11 to 18, read again that day. The app shows their names as the website gives them. No change needed |
| Notification categories (OQ-18, CFG-13) | Use the website's exact words | Event Coverage and Industry News are website sections. "New editions" is not a website wording, so Sanika Attarde chose "New Issue", after the site's "April-May 2026 Issue". The identifier stays `new-editions`, which readers never see, so existing choices keep working. Loaded in `mfw-magazine-prod` on 24 December 2026 at 07:07 UTC with `backend/scripts/write-reference-lists.mjs`, from Sanika Attarde's own Firebase sign-in on `main` at `f702bca`, and read back: only this name changed, and the 16 segments are the same as before |
| The two temporary roles (section 4.2, step 4) | MFW removed them | Not removed: the IAM page on 29 December 2026 still shows Project IAM Admin and Cloud Run Admin for Sanika Attarde. MFW removes them after the release that creates the scheduled job (OP-41), which needs Cloud Run Admin |
| Billing alerts and cost limit (CA-07, OQ-53) | Set by MFW | Not checked: an Editor cannot see them. The amount, who gets the alerts, and whether the limit only warns or stops the service are not known. A limit that stops the service would also stop the app for readers |
| Backups (S-10, OQ-46) | Keep the weekly database backup. MFW keeps its own master copies of the issue PDFs | Read with the Firebase command line tools: a weekly backup on Sundays, kept for 14 weeks, set since 15 December 2026, and one backup of 20 December 2026 in state READY |

What the weekly backup means: up to seven days of changes can be lost, a deleted reader's data stays in backups for up to 14 weeks, which the privacy policy must allow for (OQ-24), and the backup does not hold the sign-in accounts, the covers or the PDFs. No restore has been tested.

### 2.11 Release of 29 December 2026

From Sanika Attarde's account, with the Firebase command line tools and `--project mfw-magazine-prod`, from `main` at `ebbabd5`, after clean installs in `admin/`, `backend/` and `backend/functions/`. Both developers agreed the deleted-account rule first (threat T25; `SECURITY_AND_ACCESS_CONTROL.md` section 13).

| Deploy | Result |
|---|---|
| The 26 existing functions, two first and then three groups of eight | All updated at the first try |
| `scheduledMaintenance` (OP-41) | Created. The deploy turned on the Cloud Scheduler API and made one hourly job, so `firebase functions:list` now has 27 functions |
| Firestore rules, Storage rules and indexes | Released. The Storage rules were already up to date |
| Admin panel on Hosting | Released. The live script file equals the build |

| Check | Result | Evidence |
|---|---|---|
| Signed-out calls | PASS | All 25 callables answer 401 to a call with no sign-in |
| Browser origins (DEF-01, SEC-CHK-20) | PASS | None of the 25 allows the origin `https://example.com`, which `getMyAdminRole` did before the release. `getMyAdminRole` allows the panel's own |
| Panel headers (SEC-CHK-20) | PASS | The page has the content security policy, `nosniff` and `DENY` |
| Signed-out reads | PASS | A missing category answers 404 (public read allowed). `config/private`, `users/<missing>` and a bookmark under it answer 403 |
| Packages (DEF-02, SEC-CHK-13) | PASS | `npm audit` reports 0 in the three folders the release was built from |
| Panel signed in as FX-USR-08 | PASS | Dashboard, issues, categories, news, send log and readers load with the policy on. The password was entered by its holder only |
| Uploads (FX-ADM-01) | PASS | The issue FX-ISS-02 "Release check" was created, unpublished, and the server accepted a synthetic cover and FX-PDF-01 as file revision 1 |
| First scheduled run | PASS | 12:17 IST: `repairAdminCount`, `markStaleSends` and `finishDeletions` ended with "done", with one active admin and nothing to correct, mark or finish |
| App signed out | PASS | A debug build on the iPhone 17 simulator shows the empty catalogue and the website's news |
| App signed in, under the new rule (DEF-05, SEC-CHK-11) | PASS | On the simulator, with FX-ISS-02 published for about three hours, a test reader with a complete profile downloaded and opened it. A bookmark on page 2, a favourite and a notification choice were saved, and each was there when its screen was opened again |
| Unpublish | PASS | A signed-out read of FX-ISS-02 answers 403 again |
| Account deletion (SM-12, SEC-CHK-11, IC-08) | PASS | The reader deleted the account in the app with its password. Authentication holds only FX-USR-08, the `users` document and its collections are gone, and on the device the PDF is gone and `registry.json` and `removals.json` are empty |
| A write refused from a deleted account's old session | NOT RUN | Emulator tests only. It needs a second device signed in to the same account |
| Reader export | NOT RUN | No reader is registered after the deletion |

**App findings.** None comes from this release. All three were fixed in the code on 29 December 2026 and reach readers with the next app build; not repeated on a device.

| Finding | Effect |
|---|---|
| The library listens to the sign-in stream once for the whole app, so every later watch fails with "Stream has already been listened to" (`document_library_repository.dart`; in the code since 10 November 2026) | A Library or favourite button that is open when another reader signs in may keep the earlier reader's records. Reproduced in a test |
| On an iPhone with no push credential (CFG-10), the notification settings say that the change could not be saved, although the account holds it | A wrong message, and the switch goes back until the page is opened again |
| The progress circle of the download sheet is stretched to the width of the sheet | Appearance only |

**Test data added for the launch wipe** (`DEPLOYMENT_PLAN.md` section 4.1): the unpublished issue FX-ISS-02 (id `ae17dc34f4d3330d043f3c01ae46c9b0`) with its cover, its PDF, two upload jobs and its change records.

To go back: deploy the functions and the Firestore rules from the commits in sections 2.6 and 2.3, and roll the panel back in the Hosting release history.

## 3. Ask MFW When Access Is Granted

Information to record, never secrets. No password, key or token goes into the repository, a pull request or a chat message (`CODING_STANDARDS.md` section 13; `DEPLOYMENT_PLAN.md` section 5.1).

| ID | Item | Why | Tracked in |
|---|---|---|---|
| CA-01 | The provider and products of the account. S1 names Firebase and Google Cloud | DEC-003 is OPEN. The checklist steps after CA-07 depend on it | DEC-003; OQ-35 |
| CA-02 | How many projects: one, or a separate test project as well as production | DEC-023 proposes three environments, two of them in MFW's account | DEC-023; OQ-40 |
| CA-03 | The project identifiers | Configuration item CFG-01 | CFG-01 |
| CA-04 | Who owns the billing account, and that billing is switched on | S1 asks for a project with billing switched on. Usage is billed to MFW | DEP-05; S1 Costs outside the fee |
| CA-05 | Each developer's access, by a named role in MFW's account and through the developer's own sign-in, never a shared password | RS NFR-SEC-012 | T-01.3 |
| CA-06 | The region for the data and backups | Working position Mumbai (asia-south1), PROPOSED. MFW and its legal adviser decide | OQ-41; CFG-02; DEC-031 |
| CA-07 | The monthly cost ceiling, the budget alerts MFW wants, and who receives them | No ceiling is recorded | OQ-53; OQ-47 |
| CA-08 | The billing currency and tax setup | Affects every cost figure | `CLOUD_INFRASTRUCTURE_AND_COSTS.md` CL-01 |
| CA-09 | Who at MFW administers the account and can add or remove access | Handover records the holders, never the values (S2 Handover) | OQ-47 |

## 4. Set-up Steps and Their Gates

PLANNED. Each step starts only when its gate is met, and each result is recorded with its date in the document named.

| Step | Action | Gate | Record in |
|---|---|---|---|
| S-01 | Each developer signs in with their own account and checks the role granted (T-01.3) | Access granted (CA-05) | `DEPENDENCY_REGISTER.md` DEP-05; `DEVELOPMENT_ROADMAP.md` section 4.2 row 5 |
| S-02 | Record the project identifiers and the region | CA-03; OQ-41 answered | `DEPLOYMENT_PLAN.md` CFG-01, CFG-02 |
| S-03 | Check the billing plan, and set the budget alerts in MFW's account with MFW's approval | CA-04; CA-07 | `CLOUD_INFRASTRUCTURE_AND_COSTS.md` |
| S-04 | Switch on only the services the backend decision names | DEC-003 AGREED | `DEPENDENCY_REGISTER.md` DEP-22 to DEP-29 |
| S-05 | Add the register rows for the server-side tools (Node.js, TypeScript, the server packages, the provider's command line tools) in the pull request that merges the first backend code | That pull request | `DEPENDENCY_REGISTER.md` section 10 |
| S-06 | Deploy the backend skeleton, the access rules and their tests to the test environment from a tag (T-01.4), then the admin panel skeleton (T-01.6) | DEC-003 AGREED; DEC-004 for the admin panel; the test environment approved (OQ-40) | `DEPLOYMENT_PLAN.md` sections 6 and 7 |
| S-07 | Run the smoke tests SM-01 to SM-12 that apply to the test environment | S-06 | `DEPLOYMENT_PLAN.md` section 6 |
| S-08 | Run again on the test environment the cases the emulator evidence names | S-06 | `test-evidence/BACKEND_RULES_EMULATOR_EVIDENCE.md` |
| S-09 | Store the CI deploy credentials as environment secrets, if CI deploys | QG-08 and QG-09 planned in CI | `CI_CD_AND_QUALITY_GATES.md` section 7 |
| S-10 | Set up backup before the first production data | OQ-46 | `BACKUP_AND_RECOVERY.md` |
| S-11 | Set up production only after the test environment passes S-07 | S-07 | `DEPLOYMENT_PLAN.md` section 7 |
| S-12 | Record every credential holder by name and role, never the values | Each step that grants access | S2 Handover; `MAINTENANCE_AND_HANDOVER.md` |

If MFW provides one project only, the team and MFW agree in writing how testing avoids production data before S-06 (`DEPLOYMENT_PLAN.md` section 4; R17).

Update of 16 December 2026: MFW provides one project only (OQ-40). S-06 to S-08 run in `mfw-magazine-prod` under `DEPLOYMENT_PLAN.md` section 4.1, and S-11 becomes the launch wipe of that section. Deploys that hold no data go first. Test accounts and test files wait for MFW's written agreement to section 4.1.

### 4.1 Permissions the First Deploy Needs

NOT VERIFIED. Expected from Google Cloud's permission model on 16 December 2026, and confirmed at the first deploy to `mfw-magazine-prod`. The Editor role cannot change IAM policies, and three first-time steps do:

1. The callable functions are opened to the app: on the first deploy the Firebase command line tools set who may invoke each function.
2. The Storage trigger `onUploadFinalized`: the first deploy grants roles to Google's service agents for Cloud Storage events.
3. Signed download links (DEC-020): the functions' runtime service account needs the Service Account Token Creator role, and the IAM Service Account Credentials API must be on.

MFW either grants the developer who deploys a role that can change IAM policies for the set-up, removed afterwards, or makes these grants on a shared screen. The holder of each grant is recorded (S-12).

### 4.2 The Owner Call for the Functions

Update of 16 December 2026: MFW cannot hold a shared-screen call and asked for a step-by-step guide instead (reported by Sanika Attarde, not filed). The guide is `OWNER_PERMISSIONS_GUIDE.md`, written after the trial deploy below named the missing grants. It replaces the call steps of this section: MFW gives Sanika Attarde Project IAM Admin and Cloud Run Admin for the deploy, Sanika Attarde makes the grants it lists and deploys, and MFW then removes the two roles.

NOT VERIFIED, as section 4.1. MFW chose on 16 December 2026 to make the grants itself, on a call with a shared screen. Before the call, the deploying developer tries the functions deploy once as an Editor: the Firebase command line tools stop when a project role is missing and name the grants they need. Their names replace the list below where the two differ.

Before the call, the deploying developer:

1. Deploys the access rules and the admin panel, which need no extra role. Done on 16 December 2026 (section 2.3).
2. Turns on the IAM Service Account Credentials API, which signed links need (DEC-020). Done on 16 December 2026 (section 2.2).

On the call, MFW's Owner account, in the Google Cloud console under IAM and Admin:

1. (Done on 18 December 2026, section 2.4.) Grants the deploying developer Project IAM Admin and Cloud Run Admin for the call only. With them the deploy opens the callable functions to the app and gives Google's service agents their roles for the upload trigger.
2. Grants the default compute service account (`<project number>-compute@developer.gserviceaccount.com`) the roles that the build and the running functions need, because the organisation policy of section 2.2 gave it none: Cloud Build Service Account, Cloud Datastore User, Firebase Authentication Admin, Storage Object Admin, Firebase Cloud Messaging API Admin, Service Account Token Creator and Eventarc Event Receiver.
3. Watches the developer deploy the functions with `--project prod`, and the check that the callable functions answer.
4. (Done, reported on 24 December 2026, section 2.10.) Removes the two roles of step 1 from the developer. The roles of step 2 stay, and every holder is recorded (S-12).

After the call (done on 18 December 2026, section 2.5), the developer writes the settings of `config/private` (CFG-05, CFG-06 and CFG-16) and sets the bucket's CORS setting from `backend/storage-cors.json`. CFG-06 is OPEN (OQ-37), so it needs a working value that both developers agree, recorded as PROVISIONAL.

## 5. What Can Be Written Now and Moved Later

The code that needs no cloud account can be written now on the developers' machines (ENV-LOCAL) and deployed once access and the decisions are in place. The rules of `DEVELOPMENT_ROADMAP.md` section 4.3 still apply: work that rests on an OPEN or PROPOSED decision stays on a `spike/` branch and is not merged as production code (`DEFINITION_OF_DONE.md` section 5 check 2).

| Work | Where it runs now | How it moves to the cloud |
|---|---|---|
| App modules against the shared contracts and fakes (MOD-00), such as the shell, the catalogue on seeded data, downloads on the app side and the reader interface | `main`, on simulators and emulators | The fakes are swapped for the real providers once DEC-003 is AGREED |
| The WordPress client and its fixture tests (T-08.1) | `main`; the public response shapes are recorded in `test-evidence/WORDPRESS_PUBLIC_SITE_EVIDENCE.md` | No cloud step. The live read waits for OQ-39 |
| Access rules, server functions and the admin panel | `spike/` branches against the local emulators (the backend and admin spikes) | S-06, after DEC-003 and DEC-004 |
| Design tokens and the app theme from `BRAND_REFERENCE.md`, PROVISIONAL | `main` | No cloud step |
| This checklist and the configuration item list | `main` | Filled in at S-01 and S-02 |

This document only plans this work. It changes no application code and no infrastructure.
