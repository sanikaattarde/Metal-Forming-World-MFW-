# Owner Permissions Guide: First Deploy of the Functions

| Field | Detail |
|---|---|
| File | `Documentation/OWNER_PERMISSIONS_GUIDE.md` |
| For | The holder of MFW's Owner account on the Firebase project `mfw-magazine-prod` |
| Status | Ready for MFW. Written on 16 December 2026, after a trial deploy that named the missing grants |
| Replaces | The shared-screen call of `CLOUD_ACCESS_SETUP_CHECKLIST.md` section 4.2, which MFW asked to replace with this guide |

## 1. Why This Is Needed

The server functions of the app (sign-up checks, issue uploads, protected downloads, notifications) run in MFW's project. Sanika Attarde and Yuvraj Gaykhe are Editors there. An Editor can deploy the functions but cannot give permissions, and the first deploy needs some. The project's organisation policy also gives Google's default service accounts no permissions, so the account the functions run as starts with none.

A trial deploy on 16 December 2026 stopped before creating anything and named the grants it could not make. This guide asks MFW for two short steps. The rest is done from Sanika Attarde's account and is listed in section 4 for MFW to review.

## 2. Step A: Give Sanika Attarde Two Temporary Roles (about 3 minutes)

1. Sign in to https://console.cloud.google.com with MFW's Owner account.
2. At the top of the page, choose the project **mfw-magazine-prod**.
3. Open the menu (three lines, top left), then **IAM and Admin**, then **IAM**.
4. In the list, find **sanika attarde**, shown with the role **Editor**. Click the pencil icon on that row.
5. Click **Add another role**, type **Project IAM Admin** and choose it.
6. Click **Add another role** again, type **Cloud Run Admin** and choose it.
7. Click **Save**. The row now shows Editor, Project IAM Admin and Cloud Run Admin.
8. Tell Sanika Attarde that Step A is done.

Leave the Editor role as it is. Change nothing else.

## 3. What Happens Next (no action for MFW)

With the two roles, Sanika Attarde:

1. Gives the permissions of section 4 to the service accounts, in the same IAM page.
2. Deploys the functions to `mfw-magazine-prod` (region asia-south1).
3. Checks that the admin panel at https://mfw-magazine-prod.web.app reaches the functions, and records the result.
4. Tells MFW that Step B can be done.

No real reader, no MFW content and none of MFW's sample PDFs is used (`DEPLOYMENT_PLAN.md` section 4.1).

## 4. The Permissions Given, for MFW's Review

These stay in place, because the functions need them every day. The project number of `mfw-magazine-prod` is 506244296595.

| Account | Roles | Why |
|---|---|---|
| `506244296595-compute@developer.gserviceaccount.com`, the default compute service account, which the functions run as and which builds them | Cloud Build Service Account | Builds the functions from their code at each deploy |
| The same account | Cloud Datastore User | Reads and writes the app's database (Firestore) |
| The same account | Firebase Authentication Admin | Checks accounts, sets admin access and deletes an account when a reader asks |
| The same account | Storage Object Admin | Checks uploaded PDFs and covers, and moves them into place |
| The same account | Firebase Cloud Messaging API Admin | Sends notifications to readers |
| The same account | Service Account Token Creator | Signs the short-lived download and upload links (DEC-020) |
| The same account | Eventarc Event Receiver, Cloud Run Invoker | Lets the upload check start when a file arrives in storage |
| `service-506244296595@gs-project-accounts.iam.gserviceaccount.com`, Google's Cloud Storage service agent | Pub/Sub Publisher | Announces each finished upload |
| `service-506244296595@gcp-sa-pubsub.iam.gserviceaccount.com`, Google's Pub/Sub service agent | Service Account Token Creator | Delivers that announcement to the upload check |

The deploy also lets anyone call the app's request functions, as every Firebase app's functions are called. Each function checks the caller's sign-in and role itself, and the upload check takes no calls from outside.

## 5. Step B: Remove the Two Temporary Roles (about 2 minutes)

When Sanika Attarde says the deploy is done:

1. Open **IAM and Admin**, then **IAM**, in the project **mfw-magazine-prod**, as in Step A.
2. Click the pencil icon on the row of **sanika attarde**.
3. Click the bin icon beside **Project IAM Admin**, and beside **Cloud Run Admin**.
4. Click **Save**. The row shows **Editor** only.
5. Check the list: the three accounts of section 4 show the roles listed there, and nobody else has a new role.
6. Tell Sanika Attarde that Step B is done.

If something looks different from section 4, do not change it. Send a screenshot of the IAM page to Sanika Attarde.

## 6. Record

Each grant and its removal is recorded with its date, by role and account, never with a password or key (`CLOUD_ACCESS_SETUP_CHECKLIST.md` S-12).

| Step | Done by | Date |
|---|---|---|
| Step A | MFW's Owner account | 18 December 2026 |
| Section 4 grants and the deploy | Sanika Attarde | 18 December 2026 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.4) |
| Step B | MFW's Owner account | |
