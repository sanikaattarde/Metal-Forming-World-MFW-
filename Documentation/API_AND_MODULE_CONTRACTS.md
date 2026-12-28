# API and Module Contracts: Metal Forming World (MFW) Mobile Application

## 1. Document Control

| Field | Detail |
|---|---|
| Document | API and Module Contracts |
| File | `Documentation/API_AND_MODULE_CONTRACTS.md` |
| Phase | 3 — Development Planning and Collaboration (document 24) |
| Version | 0.20 |
| Status | Draft for review. Not approved. Every contract is PROPOSED. Backend parts depend on OPEN decisions. |
| Date | 9 November 2026 |
| Approval required | Both developers. Changes follow Section 12. |

**Change history**

| Version | Date | Change |
|---|---|---|
| 0.1 | 23 October 2026 | Initial draft. 14 modules, 31 backend operations, 8 integration contracts. |
| 0.2 | 23 October 2026 | Remediation edits, see `CHANGELOG.md`. Section 8 gains a column with the main identifier in `API_AND_BACKEND_CONTRACT.md` and notes on OP-ADM-11, OP-ADM-12 and OP-ACC-01. Section 4.2 error table gains the category and reason, with GONE and RATE_LIMITED added. Registration and sign-in messages stated. Compatibility and paging requirements added (4.5). Guest-reading rule labelled as a working position. Planned names replaced by the existing documents. |
| 0.3 | 25 October 2026 | The related-documents row for `PDF_READER_AND_OFFLINE_DESIGN.md` now says the draft exists. No contract changed. |
| 0.4 | 27 October 2026 | Positions from the questioning session of 26 and 27 October 2026 applied (Technology Decisions section 10.5). MOD-06 notes the two reading actions (Read is temporary, Download is kept) and foreground-only downloads. MOD-12 notes in-panel add and remove of admins, which has no alias. The edition-update sign-up (OP-EML-01, OP-ADM-10) is dropped on the working position. OP-13 and the grace window are withdrawn. The catalogue keeps its 31 identifiers. No decision is approved. |
| 0.5 | 30 October 2026 | Two fixes from the design-draft review (findings F-01 and F-02). `IssueSummary` holds a list of industry segment identifiers, and `IssueQuery` filters on one segment identifier (`industrySegment` is renamed in both). `DownloadedIssue` gains the owner and revision fields and `IssueFileGrant` gains `revision`, as `DATABASE_AND_DATA_MODEL.md` section 7.1 and `PDF_READER_AND_OFFLINE_DESIGN.md` sections 4.3 and 5 already require, and section 6.6 gains behaviour rules 7 and 8. No code exists yet, so nothing is broken by the renames. No decision is approved. |
| 0.6 | 30 October 2026 | The bookmark contract carries the file revision, as the review of pull request #7 found. `Bookmark` gains `fileRevision`, `addBookmark` takes `(issueId, page, fileRevision)`, and the `OP-LIB-02` row adds `fileRevision` to its inputs. `DATABASE_AND_DATA_MODEL.md` section 4.10, OP-07 in `API_AND_BACKEND_CONTRACT.md`, `PDF_READER_AND_OFFLINE_DESIGN.md` sections 5 and 7, and GS-Q16 already require it. Section 6.8 gains behaviour rules 1 to 4. They record that a bookmark stays unique on the reader, the issue and the page, without the revision, that its identifier is derived from the issue and the page, and that a repeated add changes nothing and returns the stored bookmark. Rules 1 and 2 follow Sanika Attarde's review of pull request #9. That key is a working position of YG, and Sanika Attarde's review of pull request #9 agreed it as the working position. It stays PROPOSED. No code on `main` uses the old shape. No decision is approved. |
| 0.7 | 31 October 2026 | Fixes from the re-review of pull request #9. Section 6.8 rule 1 shows the conflict with the data model's identifier rule (section 4.1, INV-14). Rule 2 says how MOD-08 tells a repeated add from another refusal, that removal is FR-BKM-007 (ASSUMPTION), and that offline behaviour stays with OQ-10. Rule 3 says where MOD-07 gets the revision: `LocalIssueFile` carries `fileRevision` (PROPOSED). Rule 4 follows `DATABASE_AND_DATA_MODEL.md` sections 6.2 and 6.3. The `Bookmark` row says which fields RS DATA-005 confirms, `addBookmark` is marked idempotent, and the MOD-08 tests name the new rules. The 0.6 row is corrected on the key and on code. Three comments from the review of pull request #7 are applied: the `IssueSummary` row cites `DATABASE_AND_DATA_MODEL.md` section 4.8, the 0.5 row says `IssueFileGrant` gains only `revision`, and section 6.6 rule 7 separates `listDownloaded` from `openLocal`. `spike/yg-ws-b` still carries the old shape (`app/lib/contracts/library.dart`, commit `70acc47`). Section 12 item 2 asks for a `DECISION_LOG.md` entry for a breaking change, and both developers have yet to say whether this needs one. No decision is approved. |
| 0.8 | 4 and 5 November 2026 | Bookmark follow-up to the review of pull request #11, three changes from YG. Section 6.8 rule 1: the conflict with the data model's identifier rule becomes an exception that YG proposes for `bookmark_id`, in `DATABASE_AND_DATA_MODEL.md` section 4.1 (PROPOSED until both developers agree). Rule 4: with no local copy, opening a bookmark uses the Read action, a temporary copy, so that no kept copy results (the split is a reported working position, OQ-08). New rule 5: before it writes, MOD-08 checks that `page` and `fileRevision` are at least 1 and returns `invalidInput` if not, so that a refusal can only come from ownership or a repeated add. The MOD-08 errors, tests row and the `OP-LIB-02` row follow. Revised on 5 November 2026 after the review of pull request #15: rule 1 says "no other stored record", rule 2 says what a queued remove does when the same page is added again on another device, and rule 5 and the `OP-LIB-02` row follow OP-07 checking that the revision is at least 1 (PROPOSED). No decision is approved. |
| 0.9 | 5 November 2026 | The header of the related-documents table reads "Status", with no date. Rows that gave another document's version or date now give none. No requirement, scope item, decision or status label changed. |
| 0.10 | 5 November 2026 | Section 3 gives the workstreams and the developer mapping as AGREED (DEC-011), with each assignment row still PROPOSED until OQ-38 is answered. Revised on 5 November 2026 after the review of pull request #21: the module Owner rows read "WS-A (Sanika Attarde), PROPOSED" and "WS-B (Yuvraj), PROPOSED". No MFW approval is recorded, and no entry is APPROVED. |
| 0.11 | 5 November 2026 | The `OP-LIB-02` row follows the review of pull request #9, which found that it promised more than OP-07 checks. Full access and the check of the page against the page count are the app's (MOD-08), because rules do not look up the account status (`SECURITY_AND_ACCESS_CONTROL.md` T25) and do not know the page count. The server checks the owner and a page and a revision of at least 1, and a refused write returns no `INVALID_ARGUMENT`, as rule 2 says. The MOD-08 Authorization row says the same. Revised on 5 November 2026 after the review of pull request #24: the `OP-LIB-05` row says the same of full access and decides nothing for OQ-12. No requirement, scope item, decision or status label changed. |
| 0.12 | 6 November 2026 | Where `Result`, `Ok`, `Err`, `AppFailure` and `FailureCode` live is agreed in writing (issue 28): `app/lib/contracts/result.dart`, MOD-00. Section 4.2 says so, section 5 lists them, and section 6.2 says that MOD-02 depends on MOD-00 for `FailureCode` and `AppFailure`, where it said that it depended on nothing inside the app. No type, field or value changed. No requirement, scope item, decision, status label or MFW approval changed. Revised on 7 November 2026 after the review of pull request #37: section 4.2 says that the file is added with the shared contracts code and is not on `main` until that code merges. |
| 0.13 | 7 November 2026 | Findings of Sanika Attarde's second-person review (issue 29) that the app contract holds, with YG's positions of 6 November 2026, PROPOSED. Section 4.2: the scheme is AGREED with DEC-026, and the note that agreement was reported and not filed is gone. Six rows (ACCOUNT_CLOSED, ALREADY_DELETING, ISSUE_NOT_AVAILABLE, NO_CURRENT_FILE, LAST_ADMIN and RECENT_SIGN_IN_REQUIRED) and the rule for a reason with no row are added (R-1, R-4), and the `conflict` row no longer says "in use" (R-2). Section 6.3: `AuthService` gains two re-authentication methods (R-4 d). Sections 6.4, 6.6, 6.9 and 6.11 give the eight Dart shapes that only the code of #34 had. Section 8: OP-PRF-02, OP-PRF-03, OP-ACC-01, OP-ADM-01, OP-ADM-03 and OP-ADM-04 follow the backend contract (R-2, R-3, R-4, R-10). Section 11 lists the open items. No type, field or value of `result.dart` changed. No requirement, scope item, decision, status label or MFW approval changed. |
| 0.14 | 8 November 2026 | The code of pull request #49 follows the contract. Section 6.3: `reauthenticateWithEmail` and `reauthenticateWithGoogle` are in `auth.dart` and `FakeAuthService`, and the Authorization row says how the fake refuses and when a sign-in stops being recent. Section 6.4: `saveOwnProfile` returns `ProfileSaveResult`, a PROPOSED shape for the output of OP-10 (the status, and the names of the missing fields). The note on OP-PRF-02 in section 8 says that the input waits for OQ-27. No requirement, scope item, decision, status label or MFW approval changed. |
| 0.15 | 8 November 2026 | Section 9.1 records how the WordPress client of pull request #58 (MOD09-P1-T01) reads the three routes and what each response becomes, PROPOSED. The routes and the fields mapped are unchanged, and stay PROVISIONAL until OQ-39. Revised on 9 November 2026 after the review of pull request #58: the `contentHtml` row of the field map and its doc comment in `contracts/news.dart` say that the body is as WordPress sent it and that the renderer must never run a script; section 9.1 adds the refusal of an article ID that is not a whole number, the 5 MB body limit, and a point for T-08.2 on the size of a list page. |
| 0.16 | 9 November 2026 | MOD02-P1-T01 (pull request #61). Section 4.2 maps GONE to `notFound` and RATE_LIMITED to `serviceUnavailable`, retryable, both PROPOSED for the review, where they were not mapped; the retry-after value of RATE_LIMITED is not carried, because `AppFailure` has no field for it (issue 28). The rule after the table follows. Section 6.2 adds an Implemented row that names the files. No `FailureCode` value and no interface changes. |
| 0.17 | 9 November 2026 | MOD01-P2-T01 (pull request #62). Section 6.1 adds an Implemented row: the route table, the guard and the not-found screen are in `app/lib/app/`, with every screen a placeholder until its feature task. The guard sends a reader without `fullAccess` from the reader, `/downloads` and `/library` to the missing step, as the access column of `SCREEN_INVENTORY_AND_NAVIGATION.md` section 5 says (SCR-A-14 to SCR-A-16). No route, interface or access rule changes. |
| 0.18 | 9 November 2026 | MOD01-P2-T03 (pull request #63). The Implemented row of section 6.1 adds `PluginConnectivityService` on `connectivity_plus` (DEP-50): Wi-Fi is preferred over mobile when both are listed, a satellite link counts as mobile, and a platform failure reads as mobile, so the reader is warned (PROPOSED). The HTTPS client of #58 is the other half of the task. No interface changes. |
| 0.19 | 9 November 2026 | MOD01-P2-T04 (pull request #64). The Implemented row of section 6.1 adds `AppConfig`: CFG-03, CFG-04, CFG-07 and CFG-08 from build-time defines, with `MFW_ENV` for the environment, and a start-up failure for a production build without them. No interface changes. |
| 0.20 | 9 November 2026 | MOD06-P2-T01, T04 and T05 (pull request #65). Section 6.6 adds an Implemented row: `IssueDownloadManager` over the MOD-06 ports, the download panel (SCR-A-13) and the downloads screen (SCR-A-15), from Yuvraj Gaykhe's spike, with the repair at start of `PDF_READER_AND_OFFLINE_DESIGN.md` section 4.4 added. The ports and their real adapters stay feature-internal and PROPOSED. No interface changes. |

### 1.1 Related documents

| Document | Status |
|---|---|
| `REQUIREMENTS_SPECIFICATION.md` (RS) | Exists, draft. Source of every requirement ID below. |
| `DECISION_LOG.md` | Exists (draft). DEC-003, DEC-007, DEC-008, DEC-009, DEC-020, DEC-021, DEC-026. |
| `CODING_STANDARDS.md` | Exists (draft). Project structure and error-handling rules. |
| `TASK_OWNERSHIP_MATRIX.md` | Exists (draft). Module owners. The document map is in section 13. |
| `ACCEPTANCE_CRITERIA.md`, `TESTING_STRATEGY.md`, `TEST_DATA_AND_FIXTURES.md` | Exist (draft) |
| `SYSTEM_ARCHITECTURE.md`, `TECHNOLOGY_DECISIONS.md`, `DATABASE_AND_DATA_MODEL.md`, `API_AND_BACKEND_CONTRACT.md`, `SECURITY_AND_ACCESS_CONTROL.md` | Exist on `main` (drafts, merged by pull request #2). They were planned as `SYSTEM_ARCHITECTURE.md`, `TECH_STACK_DECISIONS.md`, `DATABASE_DESIGN.md`, `API_SPECIFICATION.md` and `AUTHENTICATION_AND_AUTHORIZATION.md`. `API_AND_BACKEND_CONTRACT.md` is the single catalogue of backend operations (section 8 below holds aliases of its identifiers). These contracts are not yet reconciled line by line with those documents; the differences are listed in `API_AND_BACKEND_CONTRACT.md` section 3.4. |
| `PDF_READER_AND_OFFLINE_DESIGN.md` | Exists (draft). The device-side lifecycle of a downloaded issue. It follows the `DownloadStatus` types in section 6.6 below and adds the removal paths. |

Status labels follow RS §1.2. **PROPOSED** marks a development-team proposal in this document. In RS terms it is an ASSUMPTION (DEV).

## 2. Purpose, Scope and Status

This document sets the boundaries between modules and the contracts each module offers, so that two developers can build in parallel against agreed interfaces.

**What is fixed and what is not**

| Content | Status |
|---|---|
| Module boundaries and responsibilities | PROPOSED |
| App-side interfaces, written in Dart because Flutter is CONFIRMED (DEC-002) | PROPOSED shapes. Names and parameters may change by agreement (Section 12). |
| Backend operations (Section 8) | Technology-neutral capability contracts. **Not** a REST API, database schema or Firebase configuration. The transport is decided under DEC-003. |
| Provider-specific notes | Labelled "PROVISIONAL example". They are not decisions. |

**Rules these contracts preserve**

- Full issues can be opened or downloaded only by a reader with full access. There is no guest reading (DEC-007, working position, PROVISIONAL until MFW confirms it in writing).
- Issue files are released only after a server-side check, never through a public or guessable address (DEC-009, baseline). This covers the app's copy only. The same issues are publicly downloadable from MFW's website, and MFW has not decided whether that stays (OQ-57).

## 3. Module Map

Workstreams and the developer mapping are in `TASK_OWNERSHIP_MATRIX.md` (DEC-011, AGREED, `DECISION_LOG.md` section 5.6; each assignment row stays PROPOSED until OQ-38 is answered): WS-A Platform and Publishing (Sanika Attarde); WS-B Reader Experience (Yuvraj).

| ID | Module | Workstream | App path (`CODING_STANDARDS.md` §3) | Backend part | Main requirements |
|---|---|---|---|---|---|
| MOD-00 | Shared domain models and interfaces | Joint | `app/lib/contracts/` | Shapes used by Section 8 | RS §7.1 |
| MOD-01 | App shell, navigation and platform services | WS-B | `app/lib/main.dart`, `app/lib/app/`, `app/lib/core/config/`, `app/lib/core/network/` | None | FR-MAG-006, NFR-UX-001, BR-005 |
| MOD-02 | Errors, logging and monitoring | WS-A | `app/lib/core/errors/`, `app/lib/core/logging/` | Server log rules | FR-STATE-001 to 007, NFR-OBS-001, NFR-OBS-002, NFR-PRIV-003 |
| MOD-03 | Authentication and account lifecycle | WS-A | `app/lib/features/auth/` | Identity provider configuration | FR-AUTH-001 to 010 |
| MOD-04 | Profile, settings and consent | WS-A | `app/lib/features/profile/` | OP-PRF-* | FR-PROF-001 to 007, FR-PRIV-001 to 004 |
| MOD-05 | Catalogue, search and home | WS-B | `app/lib/features/catalogue/` | OP-CAT-* | FR-MAG-001 to 009, FR-SRCH-001 to 007 |
| MOD-06 | Issue access and downloads | WS-B (app); WS-A (OP-FILE-01) | `app/lib/features/downloads/` | OP-FILE-01 | FR-DL-001 to 010, FR-READ-002 |
| MOD-07 | Reader | WS-B | `app/lib/features/reader/` | None | FR-READ-001 to 010, NFR-PERF-001, NFR-PERF-002, NFR-REL-001 |
| MOD-08 | Bookmarks and favourites | WS-B (app); WS-A (rules) | `app/lib/features/library/` | OP-LIB-* | FR-BKM-001 to 008 |
| MOD-09 | News from WordPress | WS-B | `app/lib/features/news/` | OP-NWS-01 | FR-NEWS-001 to 009, INT-WP-001 to 005 |
| MOD-10 | Sharing | WS-B | `app/lib/features/sharing/` | None | FR-SHR-001 to 006 |
| MOD-11 | Notifications | WS-A | `app/lib/features/notifications/` | OP-NTF-*, dispatch in OP-ADM-06 | FR-NOTIF-001 to 007 |
| MOD-12 | Admin and content management | WS-A | None (`admin/`, blocked by DEC-004) | OP-ADM-* | FR-ADMIN-001 to 019, FR-USER-001 to 005 |
| MOD-13 | Backend authorization, data rules and account deletion | WS-A | None (`backend/`, blocked by DEC-003) | Access rules for every operation; OP-ACC-01 | NFR-SEC-002 to 008, FR-PRIV-003 |

## 4. Cross-Cutting Conventions

### 4.1 Access states

```dart
/// Access state of the current user, derived from RS §3.2 and §9.2.
enum AccessState {
  signedOut,         // Logged-out visitor
  emailUnverified,   // Email account whose address is not verified (RS BR-002)
  profileIncomplete, // Mandatory profile not complete (RS BR-003, PROVISIONAL)
  fullAccess,        // May open and download full issues
}
```

States are evaluated in the order listed: the first one that applies is the state. Whether `emailUnverified` can apply to a Google account is OQ-04.

| Capability (RS §9.2) | signedOut | emailUnverified | profileIncomplete | fullAccess |
|---|---|---|---|---|
| Browse catalogue, issue details, search and filters | Yes | Yes | Yes | Yes |
| News list and articles, including cached articles offline | Yes | Yes | Yes | Yes |
| Open a full issue (OP-FILE-01) | No | No | No (PROVISIONAL) | Yes |
| Download an issue (OP-FILE-01) | No | No | No (PROVISIONAL) | Yes |
| Bookmark pages | No | No | No | Yes |
| Favourite issues | No | OPEN (OQ-12) | OPEN (OQ-12) | Yes |
| Share | OPEN (OQ-09) | Yes (ASSUMPTION) | Yes (ASSUMPTION) | Yes |
| Notifications and preferences | OPEN (OQ-09) | Yes (ASSUMPTION) | Yes (ASSUMPTION) | Yes |
| View and update own profile; delete own account | No | Yes | Yes | Yes |

### 4.2 Results and errors

`Result`, `Ok`, `Err`, `AppFailure` and `FailureCode` live in `app/lib/contracts/result.dart` (MOD-00), and the file imports nothing. The file is added with the shared contracts code (MOD-00), and is not on `main` until that code merges. Both developers agreed this in writing on 6 November 2026 (issue 28). MOD-02 maps a `FailureCode` to a message (`messageFor`, section 6.2) and imports these types. The contracts never import MOD-02.

```dart
sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final AppFailure failure;
}

enum FailureCode {
  unauthenticated, emailNotVerified, profileIncomplete, forbidden, notFound,
  invalidInput, fileTooLarge, notAPdf, fileCorrupt, insufficientStorage,
  network, timeout, serviceUnavailable, invalidResponse, conflict, cancelled,
  unknown,
}

final class AppFailure {
  const AppFailure(this.code, {this.retryable = false, this.detail});
  final FailureCode code;
  final bool retryable;

  /// Diagnostic text for logs only. Never shown to users. Never contains personal data.
  final String? detail;
}
```

**Backend error codes** (transport-neutral names) map to app codes as follows. The backend reports a category and a reason code (`API_AND_BACKEND_CONTRACT.md` section 2.5). A name that was a top-level code in earlier text is now a reason under a category, as the second column shows. The scheme, a category plus a reason, is AGREED with DEC-026 (`DECISION_LOG.md` section 5.8), and its four design points stay open for the backend spike. The rows of the table are PROPOSED. The rows for ACCOUNT_CLOSED, ALREADY_DELETING, ISSUE_NOT_AVAILABLE, NO_CURRENT_FILE, LAST_ADMIN and RECENT_SIGN_IN_REQUIRED, and the rule after the table, are the positions of issue 29 (R-1, R-4) and are PROPOSED.

| Backend code | Category and reason | `FailureCode` | Retryable | User-facing meaning (wording set in the M2 designs) |
|---|---|---|---|---|
| `UNAUTHENTICATED` | UNAUTHENTICATED | `unauthenticated` | No | Sign in to continue |
| `EMAIL_NOT_VERIFIED` | FAILED_PRECONDITION, reason EMAIL_NOT_VERIFIED | `emailNotVerified` | No | Verify your email address |
| `PROFILE_INCOMPLETE` | FAILED_PRECONDITION, reason PROFILE_INCOMPLETE | `profileIncomplete` | No | Complete your profile |
| `ACCOUNT_CLOSED` | FAILED_PRECONDITION, reason ACCOUNT_CLOSED | `forbidden` | No | You do not have access |
| `ALREADY_DELETING` | FAILED_PRECONDITION, reason ALREADY_DELETING | `forbidden` | No | You do not have access |
| `ISSUE_NOT_AVAILABLE` | FAILED_PRECONDITION, reason ISSUE_NOT_AVAILABLE | `notFound` | No | No longer available |
| `NO_CURRENT_FILE` | FAILED_PRECONDITION, reason NO_CURRENT_FILE | `notFound` | No | No longer available |
| `LAST_ADMIN` | FAILED_PRECONDITION, reason LAST_ADMIN | `conflict` | No | The last admin account cannot be deleted |
| `RECENT_SIGN_IN_REQUIRED` | FAILED_PRECONDITION, reason RECENT_SIGN_IN_REQUIRED | `unauthenticated` | No | Sign in again to continue |
| `FORBIDDEN` | FORBIDDEN | `forbidden` | No | You do not have access |
| `NOT_FOUND` | NOT_FOUND | `notFound` | No | No longer available |
| `INVALID_ARGUMENT` | INVALID_ARGUMENT | `invalidInput` | No | Check the highlighted fields |
| `FILE_TOO_LARGE` | Upload-job reason OVER_LIMIT (a request-level problem is INVALID_ARGUMENT) | `fileTooLarge` | No | File is larger than the limit (admin) |
| `NOT_A_PDF` | Upload-job reason NOT_A_PDF | `notAPdf` | No | File is not a valid PDF (admin) |
| `CONFLICT` | CONFLICT | `conflict` | No | Already exists, or the data changed since it was read |
| `UNAVAILABLE` | UNAVAILABLE | `serviceUnavailable` | Yes | Service unavailable, try again |
| `DEADLINE_EXCEEDED` | UNAVAILABLE, reason DEADLINE_EXCEEDED | `timeout` | Yes | Taking too long, try again |
| `INTERNAL` | INTERNAL | `unknown` | Yes | Something went wrong |
| `GONE` (added) | GONE: the issue was permanently deleted | `notFound` (proposed by MOD02-P1-T01, accepted in the review of #61) | No | No longer available |
| `RATE_LIMITED` (added) | RATE_LIMITED: a rate or size limit | `serviceUnavailable` (proposed by MOD02-P1-T01, accepted in the review of #61) | Yes, after the retry-after value (PROPOSED). `AppFailure` does not carry the value | Too many requests, try again later |

**A reason with no row (PROPOSED, R-1).** It maps to the `FailureCode` of its category, and to `unknown` where the category has none. FAILED_PRECONDITION has no code of its own. GONE and RATE_LIMITED share the codes in their rows, so they share those messages. `messageFor` takes only the `FailureCode`, so two reasons that share a code share a message. For M2, two rows lose the table's wording that way: LAST_ADMIN shows the general `conflict` message, not "The last admin account cannot be deleted", and RECENT_SIGN_IN_REQUIRED shows "Sign in to continue", not "Sign in again to continue". RATE_LIMITED carries no retry-after value, so a Retry on it is immediate, and the first screen that offers one must hold it back. A separate prompt for one reason, such as an `accountClosed` code, would be an additive change later, if the M2 designs ask for it, and `result.dart` stays at the 17 values agreed in issue 28. Reasons that only an admin operation raises (`NO_ACCEPTED_FILE`, `STALE_RECORD`, `IN_USE`) have no row, because the app does not call those operations.

**Open (R-2).** Whether "in use" is CONFLICT or FAILED_PRECONDITION with the reason `IN_USE`, and the name of the reason for a duplicate category name (the backend spike used `NAME_TAKEN`, finding D-2, emulator only), are not decided. They are recorded in `API_AND_BACKEND_CONTRACT.md` section 2.5 as well.

The retryable flag belongs to the category, with the exceptions listed above. In section 8, a code that the table shows as a reason (`EMAIL_NOT_VERIFIED`, `PROFILE_INCOMPLETE`, `FILE_TOO_LARGE`, `NOT_A_PDF`, `DEADLINE_EXCEEDED`) is read as that category and reason. No rate-limit value is set.

`network`, `insufficientStorage`, `fileCorrupt`, `invalidResponse` and `cancelled` arise on the device.

**Direct database reads and writes (PROPOSED).** The catalogue, the library, the profile, the news controls, the deleted-issue list and the notification choices reach the database without a callable operation, and get its own error code. `failureFromDatabase` in `app/lib/core/errors/database_failure.dart` maps it for all of them, by what the call was for:

| Database code | The reader's own records (library, notification choices) | Published catalogue | Records the app needs (profile, news controls, deleted-issue list) |
|---|---|---|---|
| `unavailable` (the device is offline) | `network` | `network` | `network` |
| `deadline-exceeded` | `timeout` | `timeout` | `timeout` |
| `resource-exhausted`, `internal`, `aborted` | `serviceUnavailable` | `serviceUnavailable` | `serviceUnavailable` |
| `permission-denied` | `forbidden` | `notFound`, because the rules refuse a hidden issue and a missing one alike | `serviceUnavailable` |
| `not-found` | `notFound` | `notFound` | `serviceUnavailable` |
| `unauthenticated` | `unauthenticated` | `unknown` | `serviceUnavailable` |
| `invalid-argument` | `invalidInput` | `unknown` | `serviceUnavailable` |
| Any other | `unknown` | `unknown` | `serviceUnavailable` |

`network`, `timeout`, `serviceUnavailable` and `unknown` are retryable here, and the others are not.

PROVISIONAL example: if DEC-003 chooses Firebase callable functions, the backend codes above can travel in the error details, alongside the platform's own codes.

### 4.3 Identifiers and data formats

| Item | Convention |
|---|---|
| IDs | Opaque strings. Never parsed and never used to build file paths for protected content. |
| Timestamps | ISO 8601 with offset in transport. Held in UTC. |
| Publication date | Calendar date (`YYYY-MM-DD`) |
| File sizes | Whole bytes |
| Page numbers | Start at 1 in every contract |
| Text | UTF-8 |

### 4.4 Authorization principle

1. The server is the authority for every rule in Section 4.1. App checks only shape the user experience.
2. Every operation in Section 8 states its authorization rule, and MOD-13 enforces it.
3. Readers can read and change only their own records (RS NFR-SEC-005, NFR-SEC-006).
4. Admin operations check the admin role on the server (RS FR-ADMIN-003, NFR-SEC-007). The check reads the current role record on each call and refuses if it cannot. The intended guarantee is that a removed admin is refused once the removal is visible to the check. How long a token stays valid and whether a read made right after the change always sees it are NOT VERIFIED. A test for a removed admin is proposed (`TESTING_STRATEGY.md` section 9). The first admin is a named step (`DEPLOYMENT_PLAN.md` section 7.5).
5. Issue-file access follows DEC-009. A request without a valid grant is refused, whatever address it uses.

### 4.5 Contract changes and compatibility

1. Changes to `app/lib/contracts/` or to Section 8 follow the shared-file protocol (`DEVELOPMENT_WORKFLOW.md` §8) and Section 12 of this document.
2. Prefer additive changes. A breaking change needs a `DECISION_LOG.md` entry agreed by both developers.
3. After the first store release, the backend must keep working for the app version in the stores: keep old fields until no supported version needs them, and accept unknown fields.
4. The fuller policy is PROPOSED in `API_AND_BACKEND_CONTRACT.md` section 9: backward compatibility by default; an impact assessment and a compatibility record for any breaking change; a migration and rollout plan with rollback; deprecation criteria; contract tests (section 10 there); and, only if MFW agrees, a minimum supported app version (the update gate, PRC-04). No version scheme and no compatibility period is set.
5. Three technology-neutral requirements (PROPOSED): admin lists page with a cursor (`page_size` and `cursor`, the largest size OPEN); a write operation carries a request identifier that makes a retry harmless; an issue file or cover is uploaded to a holding area, validated by the backend after the upload, and only then moved (`API_AND_BACKEND_CONTRACT.md` OP-19 and OP-40).

### 4.6 Logging and privacy in contracts

- No contract carries personal data into logs (`CODING_STANDARDS.md` §6.2).
- Notification payloads carry no personal data (MOD-11).
- Usage events never record which reader opened which issue or page (RS NFR-PRIV-003).

## 5. MOD-00 Shared Domain Models

These are conceptual shapes for interfaces, not a database schema. `DATABASE_AND_DATA_MODEL.md` (draft; planned as `DATABASE_DESIGN.md`) defines storage. `Result`, `Ok`, `Err`, `AppFailure` and `FailureCode` (section 4.2) are MOD-00 as well, and live in `app/lib/contracts/result.dart`.

| Model | Fields (conceptual) | Source | Status | Written by |
|---|---|---|---|---|
| `IssueSummary` | `issueId`, `title`, `description`, `categoryId`, `industrySegmentIds` (a list), `publicationDate`, `year`, `edition`, `coverImage`, `fileSizeBytes` | RS DATA-001, FR-MAG-002 | CONFIRMED fields. Which fields are public is OQ-13. An issue can carry several segments (OQ-13 working position; `DATABASE_AND_DATA_MODEL.md` section 4.8), so this field is a list. | MOD-12 |
| `IssueCategory` | `categoryId`, `name` | RS DATA-002 | CONFIRMED | MOD-12 |
| `AuthSession` | `userId`, `method` (email, Google or Apple), `emailVerified` | RS DATA-003 | CONFIRMED (Google: PROVISIONAL; Apple: CHG-06, not approved) | MOD-03 |
| `ReaderProfile` | `name`, `age`, `gender`, `occupation`, `domainOfWork`, further fields | RS DATA-004, §7.2 | PROVISIONAL. Field list OQ-01, age format OQ-02. | MOD-04 |
| `ConsentRecord` | What was agreed, and when | RS DATA-012 | ASSUMPTION (OQ-27) | MOD-04 |
| `Bookmark` | `bookmarkId`, `issueId`, `page`, `fileRevision` (the revision of the file the reader was reading), `createdAt` | RS DATA-005; `DATABASE_AND_DATA_MODEL.md` section 4.10 | RS DATA-005 names the reader, the issue and the page, so `issueId` and `page` are CONFIRMED. `bookmarkId` and `createdAt` come from the data model (section 4.10), whose entity is CONFIRMED, and the form of `bookmarkId` is PROPOSED (section 6.8, rule 1). `fileRevision` is PROPOSED: the revision comes from the data model (section 4.10), OP-07 and GS-Q16. See section 6.8, rules 1 to 4. | MOD-08 |
| `Favourite` | `issueId`, `createdAt` | RS DATA-006 | CONFIRMED | MOD-08 |
| `NewsPost` | `postId`, `title`, `contentHtml`, `imageUrl`, `publishedAt`, `categoryIds`, `link`, `isBreaking` | RS INT-WP-005, DATA-015 | CONFIRMED (`isBreaking` presentation: OQ-17) | WordPress, plus MOD-12 controls |
| `NewsControl` | `postId`, `hidden`, `breaking` | RS DATA-009 | CONFIRMED | MOD-12 |
| `NotificationPreferences` | `optedIn`, `categoryIds` | RS DATA-007 | CONFIRMED (categories: OQ-18) | MOD-11 |
| `NotificationTarget` | `type` (`issue` or `article`), `targetId` | RS FR-NOTIF-005 | CONFIRMED | MOD-11 |
| `NotificationSendRecord` | `sendId`, `sentAt`, `category`, `target` | RS DATA-008 | CONFIRMED (fields: OQ-19) | MOD-12 |
| `IssueFileGrant` | `issueId`, opaque access descriptor, `expiresAt`, `sizeBytes`, `contentHash`, `revision` (the file revision the grant is for; OP-11 returns it, `API_AND_BACKEND_CONTRACT.md` section 4.2) | DEC-020 | PROPOSED | MOD-13 |
| `DownloadedIssue` (device only) | `issueId`, `ownerUserId` (the reader who downloaded it), `fileRevision` (the revision downloaded), local file reference, `sizeBytes`, `downloadedAt`, `contentHash`, `retention` (kept or temporary; proposed, GS-Q43) | RS DATA-013 | CONFIRMED (behaviour after sign-out: OQ-11). The owner and revision fields match the file registry in `DATABASE_AND_DATA_MODEL.md` section 7.1. There is no `state` field: a `DownloadedIssue` exists only for a complete, verified copy (section 6.6 rule 4). | MOD-06 |
| `RegisteredUserRow` (admin) | Email, profile fields, registration date | RS FR-USER-002 | PROVISIONAL | MOD-12 (reads MOD-04 data) |
| `EditionUpdateSubscription` | Email, opted in | RS DATA-010 | CONFLICT C-02 (OQ-31) | MOD-04 |

```dart
/// Public issue metadata. Never contains a file location.
final class IssueSummary {
  const IssueSummary({
    required this.issueId,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.publicationDate,
    required this.year,
    this.industrySegmentIds = const [],
    this.edition,
    this.coverImageUrl,
    this.fileSizeBytes,
  });

  final String issueId;
  final String title;
  final String description;
  final String categoryId;
  final DateTime publicationDate;
  final int year;
  final List<String> industrySegmentIds; // several per issue; meaning of "industry segment": OQ-13
  final String? edition;         // meaning: OQ-13
  final Uri? coverImageUrl;
  final int? fileSizeBytes;      // shown before sign-in? OQ-13
}

/// Short-lived permission to fetch one issue file (DEC-020, PROPOSED).
final class IssueFileGrant {
  const IssueFileGrant({
    required this.issueId,
    required this.access,
    required this.expiresAt,
    required this.sizeBytes,
    required this.contentHash,
    required this.revision,
  });

  final String issueId;
  final Object access;        // opaque; shape set by DEC-020
  final DateTime expiresAt;
  final int sizeBytes;
  final String contentHash;   // for integrity checking after download
  final int revision;         // file revision this grant is for; stored with the copy as fileRevision
}
```

## 6. App Modules

### 6.1 MOD-01 App shell, navigation and platform services

| Field | Detail |
|---|---|
| Purpose | Start the app, wire dependencies, apply MFW branding, own the route table and guards, and provide connectivity information. |
| Owner | WS-B (Yuvraj), PROPOSED. Reviewer: WS-A. |
| Responsibilities | Entry point; theme with MFW's logo, colours and fonts (RS NFR-UX-001); route table and access guards (DEC-014); home structure from the M2 designs (RS FR-MAG-006); connectivity type for the mobile-data warning (RS FR-DL-004); environment configuration. |
| Excludes | Feature internals; the authentication logic itself (it consumes `AccessState`); the `app/android/` and `app/ios/` folders (shared, primary editor WS-A, `TASK_OWNERSHIP_MATRIX.md` §8) |
| Depends on | MOD-03 (`watchAccessState`), every feature's public file |
| Errors | An unknown route shows a not-found screen. |
| Authorization | Routes that open or download a full issue require `fullAccess`. Other states redirect to sign-in, verification or profile completion (RS FR-AUTH-010, FR-PROF-004). |
| Data owned | None |
| Tests | Unit tests of guard decisions for each access state; widget test of the navigation shell |
| Integration acceptance | IC-01, IC-05 |
| Implemented | MOD01-P2-T01: the routes below in `app/lib/app/routes.dart` and `router.dart`, the guard in `access_guard.dart` (`redirectFor`, on `watchAccessState`), SCR-A-22 in `placeholder_screens.dart`, and `RouterAppNavigator`. The reader, `/downloads` and `/library` need `fullAccess` (SCR-A-14 to SCR-A-16; favourites are OQ-12, kept copies after sign-out OQ-11). A step route the reader no longer needs moves on, and `from` accepts only an in-app path. Until MOD-03 provides `AuthService`, the app runs as a visitor. The IC-01 consumer check passes on the fake with FX-USR-01 to FX-USR-05 and FX-USR-09; ICP-02 needs the real `AuthService` (MOD03-P2-T03). MOD01-P2-T03: `ConnectivityService` is `PluginConnectivityService` in `app/lib/core/network/connectivity_service.dart`, on `connectivity_plus` (DEP-50). With several connections listed, Wi-Fi comes first, then Ethernet (`other`), then mobile; a satellite link is `mobile`; a VPN or Bluetooth link alone is `other`; a platform failure reads as `mobile`, so the reader is warned rather than surprised (PROPOSED). The HTTPS-only client is `HttpsGetClient` (#58). Cleartext is off on both platforms (SEC-CHK-01). `FakeConnectivityService` is in `app/test/fakes/`. MOD01-P2-T04: `AppConfig` in `app/lib/core/config/app_config.dart` reads CFG-03, CFG-04, CFG-07 and CFG-08 from build-time defines (`--dart-define-from-file`), and `MFW_ENV` picks ENV-LOCAL, ENV-TEST or ENV-PROD (DEC-023). A setting left as `replace-me` is not set. A production build without the site, its categories or the two policy addresses, or with an address that is not HTTPS, stops at start-up. Native flavours wait for OQ-42. `ReaderSession` in `app/lib/app/reader_session.dart` (PROPOSED, 28 December 2026) is the one place that says what the app does at the start, at a sign-in, at full access, at the end of a session, at a deletion and on return to the foreground, and in which order; a reaction that fails does not stop the others. It is plain Dart (DEC-013), and `readerSessionProvider` connects it. |

```dart
enum ConnectionType { none, wifi, mobile, other }

abstract interface class ConnectivityService {
  Stream<ConnectionType> watch();
  Future<ConnectionType> current();
}

/// Used by MOD-11 to open notification targets (RS FR-NOTIF-005).
abstract interface class AppNavigator {
  void openIssue(String issueId);
  void openArticle(String postId);
}
```

PROPOSED routes:

- `/`
- `/issues/:issueId`
- `/issues/:issueId/read?page=<n>` (needs `fullAccess`)
- `/downloads`
- `/library`
- `/news`
- `/news/:postId`
- `/sign-in`
- `/register`
- `/verify-email`
- `/complete-profile`
- `/settings`

### 6.2 MOD-02 Errors, logging and monitoring

| Field | Detail |
|---|---|
| Purpose | One place for turning failures into user messages, logging, crash reporting and usage events |
| Owner | WS-A (Sanika Attarde), PROPOSED. Reviewer: WS-B. |
| Responsibilities | `FailureCode` to message mapping; logger; crash-reporting facade (RS NFR-OBS-001); usage events from an approved list only (RS NFR-OBS-002, NFR-PRIV-003) |
| Excludes | Choosing the crash-reporting or analytics provider (DEC-003). Defining `Result`, `AppFailure` and `FailureCode`, which are MOD-00 (section 4.2) |
| Depends on | MOD-00, for `FailureCode` and `AppFailure` (section 4.2). Nothing else inside the app |
| Errors | Never throws. Reporting failures are swallowed after one local log line. |
| Data owned | Crash reports and usage events (RS DATA-014), with no personal data |
| Tests | Every `FailureCode` has a message. Redaction rules are tested. Usage events outside the approved list are rejected (PAC-09). |
| Implemented | MOD02-P1-T01: `messageFor` in `app/lib/core/errors/failure_messages.dart`, with placeholder wording until the M2 designs; the section 4.2 table as `failureFromBackend(category, reason: ...)` in `app/lib/core/errors/backend_failure.dart`; its table for direct database calls as `failureFromDatabase(code, call: ..., subject: ...)` in `app/lib/core/errors/database_failure.dart`; `AppLogger` and `RedactingLogger` in `app/lib/core/logging/`, with the redaction rules of `CODING_STANDARDS.md` section 6.2 in `redaction.dart`; `RecordingAppLogger` in `app/test/fakes/`. `CrashReporter` and `UsageEvents` are MOD02-P2-T01 and MOD02-P2-T02. |

```dart
abstract interface class AppLogger {
  void debug(String message, {Map<String, Object?> context = const {}});
  void info(String message, {Map<String, Object?> context = const {}});
  void warning(String message, {Map<String, Object?> context = const {}});
  void error(String message, {Object? error, StackTrace? stackTrace, Map<String, Object?> context = const {}});
}

abstract interface class CrashReporter {
  Future<void> recordFatal(Object error, StackTrace stackTrace);
  Future<void> recordNonFatal(Object error, StackTrace stackTrace);
}

/// Accepts only events on the approved list (OQ-23).
abstract interface class UsageEvents {
  void record(UsageEvent event);
}

String messageFor(AppFailure failure);
```

### 6.3 MOD-03 Authentication and account lifecycle

| Field | Detail |
|---|---|
| Purpose | Registration, sign-in, verification, password reset, sign-out and account deletion |
| Owner | WS-A (Sanika Attarde), PROPOSED. Reviewer: WS-B. |
| Responsibilities | Email and password (RS FR-AUTH-001 to 004); Google Sign-In (FR-AUTH-005, PROVISIONAL, C-04); Sign in with Apple on iOS (CHG-06, see Excludes); sign-out (FR-AUTH-008); in-app account deletion (FR-AUTH-009); computing `AccessState` |
| Excludes | Sign in with Apple is outside the Statement of Work (EXC-01). The code for change request CHG-06 is in the app, iOS only, and stays off until a build sets `MFW_APPLE_SIGN_IN_ENABLED=true`. That waits for MFW's approval of CHG-06 and MFW's Apple Developer setup (the capability, the entitlement and the Apple provider in Firebase). Also excluded: profile fields (MOD-04); admin sign-in (MOD-12) |
| Depends on | MOD-04 `watchStatus`; identity provider (DEC-003); OP-ACC-01 |
| Errors | `invalidInput`, `conflict` (address already used, shown to the visitor by design; the rule for an address used with another sign-in method is OQ-05), `unauthenticated` (wrong credentials, with a message that does not say which part was wrong), `cancelled` (Google or Apple flow cancelled), `network`, `serviceUnavailable` |
| Authorization | `deleteAccount` requires a signed-in session and a recent sign-in (OP-12; PROPOSED, R-4 d). The app calls `reauthenticateWithEmail` or `reauthenticateWithGoogle` first, so the refusal RECENT_SIGN_IN_REQUIRED is not met in normal use. If it comes, it maps to `unauthenticated` (section 4.2) and asks the reader to sign in again. The window is OQ-56. The two methods are in `auth.dart` and `FakeAuthService` since pull request #49. Each refuses a signed-out device or a session of the other method with `unauthenticated`, and the Google one also refuses another Google account. The fake treats a sign-in as recent until a test expires it, and then refuses `deleteAccount` with `unauthenticated` until the reader re-authenticates. PROPOSED: registration tells the visitor that an account exists for the address. Sign-in shows one message for any wrong email or password. Password reset shows the same message whether or not the address has an account. All three are rate limited. The identity provider's behaviour is NOT VERIFIED. CHG-06, PROPOSED: an Apple session has no separate re-authentication method. `deleteAccount` asks Apple again, revokes the app's Apple tokens with the new authorization code, and only then calls OP-12; if the reader backs out it returns `cancelled`, and if revocation fails it returns the failure, and nothing is deleted. Apple's private relay address is kept as the account's address. Real Apple is NOT VERIFIED; the local emulators test the flow without revocation. |
| Data owned | Reader account (RS DATA-003), held by the identity provider |
| Blocked | OQ-04 (Google verification), OQ-05 (linking), OQ-06 (guideline 4.8); for Apple, MFW's approval of CHG-06 and MFW's Apple Developer setup |
| Tests | Unit tests with a fake provider; widget tests of each form state; integration register → verify → full access (AC-3.1, AC-3.2); PAC-01; PAC-12 |
| Integration acceptance | IC-01, IC-08 |

```dart
enum SignInMethod { email, google, apple } // apple: CHG-06, not approved

final class AuthSession {
  const AuthSession({required this.userId, required this.method, required this.emailVerified});
  final String userId;
  final SignInMethod method;
  final bool emailVerified;
}

abstract interface class AuthService {
  Stream<AuthSession?> watchSession();     // null when signed out
  Stream<AccessState> watchAccessState();  // Section 4.1
  Future<Result<void>> registerWithEmail({required String email, required String password});
  Future<Result<void>> signInWithEmail({required String email, required String password});
  Future<Result<void>> signInWithGoogle(); // PROVISIONAL (C-04)
  Future<Result<void>> signInWithApple();  // CHG-06, iOS only, off unless enabled
  Future<Result<void>> resendVerificationEmail();
  Future<Result<void>> reloadVerificationStatus();
  Future<Result<void>> sendPasswordReset(String email);
  Future<void> signOut();
  Future<Result<void>> reauthenticateWithEmail({required String password}); // before deleteAccount (PROPOSED)
  Future<Result<void>> reauthenticateWithGoogle(); // PROVISIONAL (C-04); before deleteAccount (PROPOSED)
  Future<Result<void>> deleteAccount();    // calls OP-ACC-01; an Apple session confirms with Apple and revokes first (CHG-06)
}
```

### 6.4 MOD-04 Profile, settings and consent

| Field | Detail |
|---|---|
| Purpose | Mandatory reader profile, the settings screen, and consent to MFW's privacy policy and terms |
| Owner | WS-A (Sanika Attarde), PROPOSED. Reviewer: WS-B. |
| Responsibilities | Profile capture and validation (RS FR-PROF-001 to 004, PROVISIONAL); profile screen (FR-PROF-006); profile editing (FR-PROF-007, ASSUMPTION); consent at registration (FR-PRIV-001); links to the policy and terms (FR-PRIV-002); delete-account confirmation (FR-PRIV-004); the settings screen, which hosts MOD-11 preferences and sign-out |
| Excludes | Age gate or parental consent (none, FR-PROF-005); edition-update sign-up (dropped on the working position, GS-Q49; C-02 and OQ-31 stay open) |
| Depends on | OP-PRF-01 to 03; MOD-11 preferences widget |
| Errors | `invalidInput` (missing or invalid field), `unauthenticated`, `network` |
| Authorization | Own profile only (RS NFR-SEC-006) |
| Data owned | Reader profile (RS DATA-004); consent record (DATA-012) |
| Blocked | OQ-01, OQ-02, OQ-03, OQ-07, OQ-27 |
| Tests | Validation for each field once OQ-01 is answered; PAC-02; PAC-08 |
| Integration acceptance | IC-01, IC-08 |

```dart
enum ProfileStatus { unknown, incomplete, complete }

final class ReaderProfile {
  const ReaderProfile({this.name, this.age, this.gender, this.occupation, this.domainOfWork});
  final String? name;          // never logged
  final Object? age;           // the format is OQ-02; never logged
  final String? gender;        // the values are OQ-01; never logged
  final String? occupation;    // never logged
  final String? domainOfWork;  // never logged
}

final class ConsentRecord {
  const ConsentRecord({required this.agreedTo, required this.agreedAt});
  final String agreedTo;       // which documents, at which version
  final DateTime agreedAt;     // UTC
}

final class ProfileSaveResult { // PROPOSED shape (OP-10 output)
  const ProfileSaveResult({required this.status, this.missingFields = const <String>[]});
  final ProfileStatus status;        // complete or incomplete, never unknown
  final List<String> missingFields;  // empty when complete; the mandatory fields are OQ-01
}

abstract interface class ProfileRepository {
  Stream<ProfileStatus> watchStatus();
  Future<Result<ReaderProfile?>> getOwnProfile();                          // OP-PRF-01
  Future<Result<ProfileSaveResult>> saveOwnProfile(ReaderProfile profile); // OP-PRF-02
  Future<Result<void>> recordConsent(ConsentRecord consent);               // OP-PRF-03
}
```

### 6.5 MOD-05 Catalogue, search and home

| Field | Detail |
|---|---|
| Purpose | Show published issues and their public metadata to every user, with search and filters |
| Owner | WS-B (Yuvraj), PROPOSED. Reviewer: WS-A. |
| Responsibilities | Catalogue with the latest issue and the archive (RS FR-MAG-001 to 004); issue details (FR-MAG-005); home screen (FR-MAG-006); pull-to-refresh (FR-MAG-007, FR-MAG-008); search by title, description and category, and filters by category, industry segment, year and edition (FR-SRCH-001 to 005) |
| Excludes | Searching text inside PDFs (FR-SRCH-007); issue files (MOD-06) |
| Depends on | OP-CAT-01 to 03 |
| Errors | `network`, `serviceUnavailable`, `notFound` (unpublished issue), `invalidResponse` |
| Authorization | Public. No sign-in needed (FR-MAG-001, FR-SRCH-006). Only published issues are returned, and never a file location. |
| Data owned | None (reads issues and categories written by MOD-12) |
| Blocked | OQ-13 (public fields; meaning of "industry segment" and "edition"); OQ-10 (catalogue offline) |
| Tests | `applyQuery` unit tests for each filter and for search (AC-1.2, AC-1.3, PAC-07); widget states; publish then refresh (AC-1.4) |
| Integration acceptance | IC-07 |

```dart
final class IssueQuery {
  const IssueQuery({this.text, this.categoryId, this.industrySegmentId, this.year, this.edition});
  final String? text;
  final String? categoryId;
  final String? industrySegmentId; // matches an issue whose industrySegmentIds contains it
  final int? year;
  final String? edition;
}

abstract interface class CatalogueRepository {
  Future<Result<List<IssueSummary>>> listPublishedIssues(); // OP-CAT-01
  Future<Result<IssueSummary>> getIssue(String issueId);    // OP-CAT-02
  Future<Result<List<IssueCategory>>> listCategories();     // OP-CAT-03
}

/// Metadata-only search and filtering (RS FR-SRCH-001 to 007).
List<IssueSummary> applyQuery(List<IssueSummary> issues, IssueQuery query);
```

A segment filter takes one segment and matches an issue whose `industrySegmentIds` contains it. RS FR-SRCH-003 does not ask for several segments to be selected at once. If that is added, whether the filter means any or all of them is decided then. The segment names come from the catalogue read (OP-01 returns issues, categories and segments, `API_AND_BACKEND_CONTRACT.md` section 3.1). This contract does not yet define the model, or the method, that gives the app those names. PROPOSED.

With five to twelve issues at launch (RS ASM-02), filtering on the device is enough. A server-side query can be added later as an additive change. This is PROPOSED.

### 6.6 MOD-06 Issue access and downloads

| Field | Detail |
|---|---|
| Purpose | Obtain an authorized, complete, verified local copy of an issue, and manage downloaded issues |
| Owner | WS-B (Yuvraj), PROPOSED for the app. WS-A for OP-FILE-01 in MOD-13. |
| Responsibilities | Size and mobile-data warning before download (RS FR-DL-003, FR-DL-004); download with progress (FR-DL-001, FR-DL-005); resume after a network break (FR-DL-006); integrity check; Downloads screen (FR-DL-008); deletion that frees space (FR-DL-009); offline opening (FR-DL-007); storage checks (FR-STATE-004, FR-STATE-006) |
| Excludes | Rendering (MOD-07); reading before the download completes (S2 "Scope not included") |
| Depends on | OP-FILE-01; MOD-01 `ConnectivityService`; MOD-03 `watchAccessState` |
| Errors | `unauthenticated`, `emailNotVerified`, `profileIncomplete` (from the grant); `insufficientStorage`; `network` and `timeout` (retryable); `fileCorrupt`; `notFound` (unpublished); `cancelled` |
| Authorization | `start` checks `AccessState` for the user experience. OP-FILE-01 enforces on the server (DEC-009). |
| Data owned | Downloaded issues on the device (RS DATA-013) |
| Blocked | DEC-008 and OQ-08 (reading model); OQ-11 (FR-DL-010); DEC-020 and OQ-37 (mechanism) |
| Tests | Unit tests with a fake transport that simulates breaks (FX-NET-* in `TEST_DATA_AND_FIXTURES.md`); AC-4.1 to AC-4.7; PAC-13; PAC-14; near-limit file test (FX-PDF-05) |
| Integration acceptance | IC-02, IC-03, IC-08 |
| Implemented | MOD06-P2-T01, T04 and T05 (pull request #65), from Yuvraj Gaykhe's spike on `spike/yg-ws-b`: `IssueDownloadManager` in `app/lib/features/downloads/` over four feature ports (`FileTransport`, `FileStore`, `HashVerifier`, `DownloadRegistry`, PROPOSED), `DownloadPanel` (SCR-A-13: the size, the mobile-data warning, too little space, retry) and `DownloadsScreen` (SCR-A-15: list and delete, with no network needed). Rules 3, 4 and 7 hold, and the repair of `PDF_READER_AND_OFFLINE_DESIGN.md` section 4.4 runs at start and before each list, without a checksum. Every transfer starts at byte 0: resume (rule 1), a new grant on expiry (rule 2) and the real adapters are MOD06-P2-T02 and T03 (DEC-020, OQ-54). The deleted-issue row of section 4.4 waits for OP-03 (MOD13-P1-T05). The router keeps a placeholder at `/downloads` until a manager with real adapters exists. |

```dart
abstract interface class IssueFileService {
  Future<Result<IssueFileGrant>> requestIssueFile(String issueId); // OP-FILE-01
}

final class LocalIssueFile {
  const LocalIssueFile({required this.issueId, required this.fileRevision, required this.path});
  final String issueId;
  final int fileRevision;
  final String path;           // in app-private storage; never logged
}

sealed class DownloadStatus { const DownloadStatus(); }
final class NotDownloaded extends DownloadStatus { const NotDownloaded(); }
final class Queued extends DownloadStatus { const Queued(); }
final class InProgress extends DownloadStatus {
  const InProgress(this.receivedBytes, this.totalBytes);
  final int receivedBytes;
  final int totalBytes;
}
final class WaitingForNetwork extends DownloadStatus {
  const WaitingForNetwork(this.receivedBytes, this.totalBytes);
  final int receivedBytes;
  final int totalBytes;
}
final class Verifying extends DownloadStatus { const Verifying(); }
final class Downloaded extends DownloadStatus {
  const Downloaded(this.issue, {this.kept = true});
  final DownloadedIssue issue;
  final bool kept;             // false for a temporary copy (PROVISIONAL, OQ-08)
}
final class Failed extends DownloadStatus {
  const Failed(this.failure);
  final AppFailure failure;
}

final class DownloadPlan {
  const DownloadPlan({required this.sizeBytes, required this.onMobileData, required this.enoughSpace});
  final int sizeBytes;
  final bool onMobileData;
  final bool enoughSpace;
}

abstract interface class DownloadManager {
  Stream<DownloadStatus> watch(String issueId);
  Future<Result<DownloadPlan>> prepare(String issueId);
  Future<Result<void>> start(String issueId, {required bool mobileDataAccepted, bool temporary = false}); // temporary: PROVISIONAL, OQ-08
  Future<Result<void>> cancel(String issueId);
  Future<Result<void>> delete(String issueId);
  Future<List<DownloadedIssue>> listDownloaded();
  Stream<List<DownloadedIssue>> watchDownloaded();
  Future<Result<LocalIssueFile>> openLocal(String issueId); // only for MOD-07
  Future<void> closeLocal(String issueId);                  // the reader closed it
  Future<AppFailure> removeDamaged(String issueId);         // MOD-07 could not open it
  Future<void> resumePending();
  Future<void> removeReader(String userId);                 // after account deletion (IC-08)
  Future<void> finishRemovals();                            // one that failed, at the start and on return
  Future<int> removeIssues(Set<String> issueIds);           // deleted for good (OP-03)
}
```

**One interface for downloads (PROPOSED, 28 December 2026; DEC-034; both developers' agreement is needed, sections 4.5 and 12).** `DownloadManager` is the whole of MOD-06 for its callers. The `temporary` argument, `Downloaded.kept`, `watchDownloaded`, `closeLocal`, `removeDamaged`, `resumePending`, `removeReader`, `finishRemovals` and `removeIssues` were added. For a caller the change is additive: every earlier call keeps its meaning. A class that implements the interface must add the new methods. They replace three interfaces inside the feature (`ResumableDownloads`, `KeptCopyLifecycle`, `TemporaryCopies`), which callers had to look for at run time. Whether a copy is temporary is MOD-06's own business: the reader calls `closeLocal` whatever the copy is. `app/test/contracts/download_manager_contract_test.dart` runs the same checks on the real manager and on `FakeDownloadManager`.

**Behaviour rules (PROPOSED)**

1. When the network drops, the status becomes `WaitingForNetwork`. When it returns, the download continues from `receivedBytes`.
2. If the grant has expired, the manager requests a new one through OP-FILE-01 and continues from the same offset.
3. When the transfer completes, the manager checks the size and `contentHash`. On a mismatch it deletes the partial file and reports `fileCorrupt` with a retry (RS FR-READ-010, FR-STATE-006).
4. A partial file is never listed as downloaded (RS FR-STATE-004).
5. On the working position there are two actions (GS-Q43, reported as MFW's answer and not filed). Read downloads a complete copy that is temporary and is removed when the reader leaves the issue, or at the next start of the app after a crash. Download keeps the copy until the reader deletes it. `listDownloaded` returns only kept copies. The working position of 12 November 2026 is built (MOD06-P3-T01, PROVISIONAL): `start` with `temporary` fetches a copy for one reading, `closeLocal` removes it even when the session ended first, and `start` without it while reading keeps the copy already here. The argument stays PROVISIONAL until MFW's written answer to OQ-08.
6. Downloads run only while the app is in the foreground. A stopped download resumes the next time the app is open (GS-Q60).
7. Each stored copy records the reader who downloaded it (`ownerUserId`). `listDownloaded` returns only copies owned by the signed-in reader. `openLocal` refuses a copy owned by any other reader (`PDF_READER_AND_OFFLINE_DESIGN.md` invariant I-2). On the OQ-11 working position, sign-out hides a reader's copies until the same reader signs in again. Whether a second reader on the same device downloads a second copy is RD-05 in that document.
8. Each stored copy records the file revision it was downloaded at (`fileRevision`), and the grant carries the current revision. A copy at an older revision still opens, and the app shows an updated badge. The app never replaces a copy silently (`PDF_READER_AND_OFFLINE_DESIGN.md` section 5; the space and display questions are RD-03). If MFW does not allow replacement (OQ-21), only revision 1 exists.

### 6.7 MOD-07 Reader

| Field | Detail |
|---|---|
| Purpose | Render a downloaded issue with page-turn and swipe modes |
| Owner | WS-B (Yuvraj), PROPOSED. Reviewer: WS-A. |
| Responsibilities | Page-turn effect and plain swipe mode (RS FR-READ-006, FR-READ-007); swipe and tap page turns (FR-READ-003, FR-READ-004); zoom to 300% (FR-READ-005); two-page spread on tablets and in landscape (FR-READ-009); damaged-file error with retry (FR-READ-010); bookmark action (calls MOD-08); performance targets (NFR-PERF-001, NFR-PERF-002, NFR-REL-001) |
| Excludes | Downloading (MOD-06); text search inside PDFs |
| Depends on | MOD-06 `openLocal`; MOD-08; the rendering library (DEC-005) behind `PdfRenderer` |
| Errors | `fileCorrupt`, `notFound` (local file missing), `unknown` |
| Authorization | Opens only files returned by `openLocal`. Its route requires `fullAccess`. |
| Data owned | None |
| Blocked | DEC-005 and OQ-36 (library); OQ-14 (mode switching and default) |
| Tests | Widget tests of controls; device performance tests (AC-2.1, AC-2.3, AC-2.5); damaged files (FX-PDF-10, FX-PDF-11) |
| Integration acceptance | IC-03 |

```dart
/// Wraps the library chosen under DEC-005.
abstract interface class PdfRenderer {
  Future<Result<PdfDocumentHandle>> open(LocalIssueFile file); // fileCorrupt when damaged
}

abstract interface class PdfDocumentHandle {
  int get pageCount;
  Future<void> close(); // page-rendering methods are defined after DEC-005
}

enum ReaderMode { pageTurn, swipe }

abstract interface class ReaderController {
  Stream<int> watchCurrentPage(); // 1-based
  Future<void> goToPage(int page);
  ReaderMode get mode;            // switching and default: OQ-14
}
```

### 6.8 MOD-08 Bookmarks and favourites

| Field | Detail |
|---|---|
| Purpose | Page bookmarks and favourite issues stored with the reader's account |
| Owner | WS-B (Yuvraj), PROPOSED for the app. WS-A for the server rules in MOD-13. |
| Responsibilities | Add, open and remove bookmarks (RS FR-BKM-001, FR-BKM-002, FR-BKM-007); favourites (FR-BKM-003); list screens (FR-BKM-006); second-device availability (FR-BKM-004) |
| Excludes | Reading-activity tracking (RS NFR-PRIV-003) |
| Depends on | OP-LIB-01 to 05; MOD-07 for the bookmark action |
| Errors | `unauthenticated`, `forbidden`, `network`, `notFound`, `invalidInput` (rule 5) |
| Authorization | Own records only, enforced on the server (RS NFR-SEC-005). Bookmarking needs `fullAccess`, which MOD-08 checks before it writes, because rules do not look up the account status (`SECURITY_AND_ACCESS_CONTROL.md` T25). Favourites for incomplete access are OQ-12. |
| Data owned | Bookmarks and favourites (RS DATA-005, DATA-006) |
| Blocked | OQ-10 (offline viewing and changes), OQ-12 |
| Tests | AC-5.1 to AC-5.4; isolation between two readers (SEC-CHK-05); the repeated add, the derived identifier, the revision notice, the pre-check of rule 5, the server's check of the revision (OP-07) and the temporary copy of rule 4 (PROPOSED, `TESTING_STRATEGY.md` section 7.6) |
| Integration acceptance | IC-04 |

```dart
abstract interface class LibraryRepository {
  Stream<List<Bookmark>> watchBookmarks();
  Future<Result<Bookmark>> addBookmark(String issueId, int page, int fileRevision); // OP-LIB-02, idempotent
  Future<Result<void>> removeBookmark(String bookmarkId);            // OP-LIB-03
  Stream<Set<String>> watchFavouriteIssueIds();
  Future<Result<void>> setFavourite(String issueId, bool favourite); // OP-LIB-05, idempotent
}
```

**Behaviour rules (PROPOSED)**

1. A bookmark is unique on the reader, the issue and the page, without the revision (`DATABASE_AND_DATA_MODEL.md` section 4.10; OP-07, whose repeat is harmless). Database rules do not enforce uniqueness across records (`SECURITY_AND_ACCESS_CONTROL.md` section 12.1). So the key holds only if `bookmarkId` is derived from `issueId` and `page` rather than generated, and a repeated add then reaches the same record (`DATABASE_AND_DATA_MODEL.md` section 12, provisional). A derived identifier comes back when a reader removes a bookmark and adds it again, which the data model's identifier rule did not allow. YG's position, written into `DATABASE_AND_DATA_MODEL.md` section 4.1, INV-14 and section 10.4 rule 8, is that `bookmark_id` is a second exception beside `user_id`: no other stored record points at a bookmark, so reuse cannot misdirect a stored reference (a queued remove is the one place that carries the identifier, see rule 2). It stays PROPOSED until both developers agree. The format of the identifier is not agreed and is settled in the backend spike (DEC-003). The key is a working position of YG. Sanika Attarde's review of pull request #9 agreed it as the working position, and it stays PROPOSED.
2. Adding a page that is already bookmarked changes nothing. The stored bookmark keeps its `fileRevision` and its `createdAt`, even if the reader adds the same page again on a later revision. The server keeps the first record and refuses a write that would change it, and a replayed write with the same values changes nothing while that record exists. MOD-08 checks its bookmark list before adding, and treats that refusal for an existing key as "already bookmarked": `addBookmark` returns the stored bookmark, not an error. A refusal looks the same for every cause, so MOD-08 reads the record to tell them apart. If the record exists, it is returned. If it does not, `addBookmark` returns `forbidden`. If the read fails, `addBookmark` returns the read's own failure, such as `network`. To bookmark the page on the revision that is open, the reader removes the bookmark and adds it again. Removing is FR-BKM-007, which is an ASSUMPTION. Offline behaviour stays with OQ-10 (TD-20 proposes queued writes). A queued add meets any refusal only when it reaches the server, and one that arrives after the bookmark was removed on another device creates it again. A queued remove carries `bookmarkId` too, and that identifier comes from the issue and the page. If a reader removes a bookmark while the device is offline, and then adds the same page again on another device, the queued remove deletes the new bookmark when it reaches the server, where a generated identifier would have found nothing to delete. This fits "last write wins" (`SYSTEM_ARCHITECTURE.md` section 11.2, OPEN under OQ-10), so it is stated here and no change to the design is proposed. What `addBookmark` returns while a write is queued is not set here.
3. `fileRevision` is the revision of the file the reader had open when the bookmark action was used, and is at least 1, because revisions start at 1 (`DATABASE_AND_DATA_MODEL.md` section 4.9). MOD-07 passes the page and the revision to MOD-08 (`PDF_READER_AND_OFFLINE_DESIGN.md` section 7). MOD-07 gets the revision from `LocalIssueFile`, which `openLocal` returns with `issueId`, `fileRevision` (section 6.6, rule 8) and the local file reference (PROPOSED).
4. Opening a bookmark opens the file at the stored page. With no local copy, the app gets the current revision with the Read action, a temporary copy (section 6.6, rule 5), so that opening a bookmark leaves no kept copy that the reader did not ask for. The split between Read and Download is a reported working position, and it waits for MFW's written answer to OQ-08. An unpublished issue shows as unavailable (`DATABASE_AND_DATA_MODEL.md` sections 6.2 and 6.3). The page is clamped to the file that opens, and a notice shows if its revision differs from `fileRevision` (`PDF_READER_AND_OFFLINE_DESIGN.md` section 5; GS-Q16). A bookmark made on an older revision shows the notice each time the file that opens has another revision, until the reader removes it and adds it again (FR-BKM-007, ASSUMPTION). Revisions above 1 exist only if MFW allows a PDF to be replaced (OQ-21), as in section 6.6 rule 8.
5. Before it writes, MOD-08 checks that `page` and `fileRevision` are at least 1, and returns `invalidInput` if either is not. OP-07 checks both on the server (`API_AND_BACKEND_CONTRACT.md`, OP-07; the revision check is PROPOSED). A page of 0 would be refused there with no record behind it, which rule 2 would turn into `forbidden`. With this check first, a refusal on the write can only come from ownership or a repeated add. The server's check stops a modified client from storing a revision of 0, and it needs no extra read.

### 6.9 MOD-09 News from WordPress

| Field | Detail |
|---|---|
| Purpose | Show MFW's WordPress news in the app, with app-level controls applied |
| Owner | WS-B (Yuvraj), PROPOSED. Reviewer: WS-A. |
| Responsibilities | News list with image, title, date and category (RS FR-NEWS-001); article page (FR-NEWS-002); category filter (FR-NEWS-003); refresh (FR-NEWS-004); offline reading of loaded articles with a notice (FR-NEWS-005); hidden posts removed (FR-NEWS-008); only MFW-selected categories (INT-WP-003); small pages and caching (INT-WP-004); WordPress unreachable (FR-STATE-005) |
| Excludes | Writing or editing news (RS FR-ADMIN-019); any change to the WordPress site (INT-WP-002) |
| Depends on | WordPress REST API (Section 9.1); OP-NWS-01; DEC-021 |
| Errors | `network`, `timeout`, `serviceUnavailable`, `invalidResponse`, `notFound` |
| Authorization | Public (RS FR-NEWS-007) |
| Data owned | None. WordPress is the master source (RS DATA-015). The app keeps a cache only. |
| Blocked | OQ-16 (offline save model), OQ-17 (breaking presentation), OQ-39 (site details) |
| Tests | Fixture-based tests (FX-WP-*); AC-7.1 to AC-7.5 |
| Integration acceptance | IC-06 |

```dart
final class NewsPage {
  const NewsPage({required this.posts, required this.hasMore, required this.fromCache});
  final List<NewsPost> posts;
  final bool hasMore;
  final bool fromCache; // drives the offline notice (RS FR-NEWS-005)
}

abstract interface class NewsRepository {
  Future<Result<NewsPage>> listPosts({String? categoryId, int page = 1});
  Future<Result<NewsPost>> getPost(String postId);
  Future<Result<List<NewsCategory>>> listCategories();
}

final class NewsCategory {
  const NewsCategory({required this.categoryId, required this.name});
  final String categoryId;
  final String name;
}

final class NewsControls {
  const NewsControls({required this.hiddenPostIds, required this.breakingPostIds});
  final Set<String> hiddenPostIds;    // removed from the app (FR-NEWS-008)
  final Set<String> breakingPostIds;  // marked breaking (FR-NEWS-009)
}

abstract interface class NewsControlsService {
  Future<Result<NewsControls>> getNewsControls(); // OP-NWS-01
}
```

### 6.10 MOD-10 Sharing

| Field | Detail |
|---|---|
| Purpose | Share an issue or an article through the device's share sheet |
| Owner | WS-B (Yuvraj), PROPOSED. Reviewer: WS-A. |
| Responsibilities | Issue: title and store-listing link (RS FR-SHR-001, FR-SHR-002). Article: title and WordPress address (FR-SHR-003, FR-SHR-004). |
| Excludes | Sending files (FR-SHR-006); links that open the app (FR-SHR-005) |
| Errors | `cancelled`, `unknown` |
| Blocked | OQ-15 (which store link); OQ-09 (sharing while logged out) |
| Tests | AC-6.1, AC-6.2; PAC-05 |

```dart
abstract interface class ShareService {
  Future<Result<void>> shareIssue(IssueSummary issue);
  Future<Result<void>> shareArticle(NewsPost post);
}
```

### 6.11 MOD-11 Notifications

| Field | Detail |
|---|---|
| Purpose | Notification permission, category preferences, device registration, opening notification targets, and dispatch |
| Owner | WS-A (Sanika Attarde), PROPOSED. Reviewer: WS-B, who owns tap routing in MOD-01. |
| Responsibilities | Explanation before the system prompt (RS FR-NOTIF-001); category choice and later changes (FR-NOTIF-002, FR-NOTIF-003); delivery only to opted-in devices for the category (FR-NOTIF-004); tap opens the target, with access rules applied (FR-NOTIF-005, BR-005); dispatch and send log on the server (FR-ADMIN-016 to 018) |
| Excludes | Scheduled sends, audience segments, delivery and open statistics (S2 "Later-phase features") |
| Depends on | OP-NTF-01 to 04; OP-ADM-06; MOD-01 `AppNavigator`; platform push services (Section 9.2) |
| Errors | Permission denied is an outcome, not a failure. `network`, `unknown`. |
| Data owned | Notification preferences and device registrations (RS DATA-007) |
| Blocked | OQ-09 (logged-out users), OQ-18 (categories), OQ-19 (send-log fields) |
| Tests | AC-9.1 to AC-9.6; payload fixtures FX-NTF-* |
| Integration acceptance | IC-05 |

```dart
enum PermissionOutcome { granted, denied, notDetermined }

enum NotificationTargetType { issue, article } // what a tapped notification opens (PROPOSED name; the two values are the contract's)

abstract interface class NotificationService {
  Future<Result<PermissionOutcome>> explainAndRequestPermission();
  Future<Result<NotificationPreferences>> getPreferences();       // OP-NTF-03
  Future<Result<void>> savePreferences(NotificationPreferences p); // OP-NTF-04
  Stream<NotificationTarget> watchOpened();                        // forwarded to AppNavigator
}
```

**Payload (PROPOSED).** The visible title and body, plus `{"type": "issue" | "article", "targetId": "<opaque id>", "sendId": "<opaque id>"}`. No personal data.

## 7. Backend Modules

### 7.1 MOD-12 Admin and content management

| Field | Detail |
|---|---|
| Purpose | Let MFW's editors run the app without developer help (S2 Objectives) |
| Owner | WS-A (Sanika Attarde), PROPOSED. Reviewer: WS-B. |
| Responsibilities | Admin sign-in and the single admin role (RS FR-ADMIN-002 to 004), with in-panel add and remove of admins (GS-Q44, OQ-58); issue upload with validation (FR-ADMIN-005 to 008); issue details (FR-ADMIN-009); categories (FR-ADMIN-010); publish and unpublish (FR-ADMIN-011); news controls (FR-ADMIN-013 to 015); notifications and send log (FR-ADMIN-016 to 018); registered-user list and export (FR-USER-002, FR-USER-003, PROVISIONAL); subscriber export (FR-USER-001, CONFLICT C-02, dropped on the working position, GS-Q49); result messages (FR-STATE-007) |
| Excludes | News authoring (FR-ADMIN-019); editorial roles, drafts, scheduled publishing and audit log (S2 "Later-phase features"), apart from the narrow record of admin adds and removes (GS-Q44); readership analytics (FR-USER-004) |
| Interface | OP-ADM-01 to OP-ADM-11 (Section 8). OP-ADM-12 is a note: sign-in is the identity provider's job, and the role lookup is OP-14 in `API_AND_BACKEND_CONTRACT.md`. Adding and removing admins is OP-35 and OP-37 in section 5.2 of that document and has no alias (DEC-026) |
| Authorization | The admin role is checked on the server for every operation. |
| Data owned | Issues, categories, news controls, send records, admin accounts (RS DATA-001, 002, 008, 009, 011) |
| Blocked | DEC-003, DEC-004, OQ-20, OQ-21, OQ-22, OQ-30, OQ-31 |
| Tests | AC-8.1 to AC-8.9; AC-9.4; AC-9.5; PAC-03; upload fixtures FX-PDF-06 to FX-PDF-09; FX-ADM-* |
| Integration acceptance | IC-06, IC-07 |

### 7.2 MOD-13 Backend authorization, data rules and account deletion

| Field | Detail |
|---|---|
| Purpose | Enforce the access rules of Section 4.1 on the server, and remove a reader's data on deletion |
| Owner | WS-A (Sanika Attarde), PROPOSED. Reviewer: WS-B. |
| Responsibilities | Authorization for every operation in Section 8; OP-FILE-01; owner-only rules for profiles, bookmarks, favourites and preferences; OP-ACC-01 deletion of the account, profile, bookmarks, favourites, notification preferences and any edition-update sign-up (RS FR-PRIV-003) |
| Blocked | DEC-003, DEC-020, OQ-24 (records kept after deletion) |
| Tests | Rule tests for every operation and access state (allowed and refused); SEC-CHK-02 to 06; SEC-CHK-11 |
| Integration acceptance | IC-02, IC-04, IC-08 |

## 8. Backend Operation Catalogue

`API_AND_BACKEND_CONTRACT.md` is the single catalogue of backend operations, and its OP-nn identifiers are the main ones. The identifiers in this table are aliases of them (last column). This table stays until that catalogue is agreed, and then becomes a pointer to it. The two catalogues differ in four design points that are open, not decided (`API_AND_BACKEND_CONTRACT.md` section 3.4).

These are technology-neutral operations. Each row is a contract: who may call it, what it takes, what it returns, and which errors it can raise. The transport (SDK call, function, HTTP endpoint) is decided under DEC-003.

| OP | Operation | Caller | Authorization (enforced on the server) | Input | Output | Errors | Requirements | Main identifier (`API_AND_BACKEND_CONTRACT.md`) |
|---|---|---|---|---|---|---|---|---|
| OP-CAT-01 | `listPublishedIssues` | App | Public | None | Published `IssueSummary` list | `UNAVAILABLE` | FR-MAG-001, FR-MAG-004, FR-MAG-007 | OP-01 |
| OP-CAT-02 | `getIssue` | App | Public. Unpublished returns `NOT_FOUND`. | `issueId` | `IssueSummary` | `NOT_FOUND` | FR-MAG-005, FR-MAG-008 | none (open) |
| OP-CAT-03 | `listCategories` | App | Public | None | `IssueCategory` list | `UNAVAILABLE` | FR-MAG-003, FR-SRCH-002 | OP-01 |
| OP-FILE-01 | `requestIssueFile` | App | Signed in; email verified for email accounts (Google: OQ-04); profile complete (PROVISIONAL, BR-003); issue published | `issueId` | `IssueFileGrant` | `UNAUTHENTICATED`, `EMAIL_NOT_VERIFIED`, `PROFILE_INCOMPLETE`, `NOT_FOUND` | FR-READ-001, FR-DL-001, FR-DL-002, NFR-SEC-002, INT-FILE-001 | OP-11 |
| OP-PRF-01 | `getOwnProfile` | App | Signed in; own record | None | `ReaderProfile` or none | `UNAUTHENTICATED` | FR-PROF-006 | OP-06 |
| OP-PRF-02 | `saveOwnProfile` | App | Signed in; own record | `ReaderProfile`, a `request_id`, and on the first call the accepted policy and terms versions (OP-10; PROPOSED) | The profile status: complete, or the names of the missing fields | `INVALID_ARGUMENT` (field names), `UNAUTHENTICATED`, `ACCOUNT_CLOSED` (a FAILED_PRECONDITION reason) | FR-PROF-001, FR-PROF-002, FR-PROF-007 | OP-10 |
| OP-PRF-03 | `recordConsent` | App | Signed in; own record | `ConsentRecord` | None | `INVALID_ARGUMENT`. No standalone backend operation exists (see the notes) | FR-PRIV-001, DATA-012 | OP-10 (first call only) |
| OP-LIB-01 | `listBookmarks` | App | Signed in; own records | None | `Bookmark` list | `UNAUTHENTICATED` | FR-BKM-006 | OP-07 |
| OP-LIB-02 | `addBookmark` | App | Own record; idempotent. The server checks the owner, and a page and a revision of at least 1 (the revision check is PROPOSED). Full access is checked by the app (MOD-08), because rules do not look up the account status (`SECURITY_AND_ACCESS_CONTROL.md` T25) | `issueId`, `page`, `fileRevision` | `Bookmark` | `UNAUTHENTICATED`, `FORBIDDEN` (a refusal that is not a repeated add; section 6.8, rule 2). A refused write does not say why, so the server returns no `INVALID_ARGUMENT`. MOD-08 returns `invalidInput` for a page or revision below 1 before the write (rule 5). The app, not the server, checks the page against the page count it knows (`DATABASE_AND_DATA_MODEL.md` section 4.10), because rules do not know it | FR-BKM-001 | OP-07 |
| OP-LIB-03 | `removeBookmark` | App | Own record | `bookmarkId` | None | `NOT_FOUND` | FR-BKM-007 | OP-07 |
| OP-LIB-04 | `listFavourites` | App | Signed in; own records | None | Issue ID list | `UNAUTHENTICATED` | FR-BKM-006 | OP-08 |
| OP-LIB-05 | `setFavourite` | App | Own record; idempotent. Full access is checked by the app (MOD-08). Whether incomplete access may favourite is OQ-12 | `issueId`, `favourite` | None | `NOT_FOUND` | FR-BKM-003 | OP-08 |
| OP-NWS-01 | `getNewsControls` | App | Public | None | Hidden and breaking post IDs | `UNAVAILABLE` | FR-NEWS-008, FR-NEWS-009 | OP-04 |
| OP-NTF-01 | `registerDevice` | App | Signed in, or a logged-out visitor on the working position (GS-Q46; OQ-09 stays open); idempotent | Device token, platform | None | `INVALID_ARGUMENT` | DATA-007 | none (open) |
| OP-NTF-02 | `unregisterDevice` | App | Own device | Device token | None | None | DATA-007 | none (open) |
| OP-NTF-03 | `getPreferences` | App | Own record | None | `NotificationPreferences` | `UNAUTHENTICATED` | FR-NOTIF-002 | OP-09 |
| OP-NTF-04 | `savePreferences` | App | Own record | `NotificationPreferences` | None | `INVALID_ARGUMENT` | FR-NOTIF-002, FR-NOTIF-003 | OP-09 |
| OP-EML-01 | `setEditionUpdateSubscription` | App | OQ-09 | Opt in or out | None | None | FR-EMAIL-001, FR-EMAIL-002 (CONFLICT C-02) | none (conditional, C-02; dropped on the working position, GS-Q49) |
| OP-ACC-01 | `deleteOwnAccount` | App | Signed in; own account; a recent sign-in (OP-12, AOQ-14; PROPOSED) | None | None | `UNAUTHENTICATED`, `LAST_ADMIN`, `ALREADY_DELETING`, `RECENT_SIGN_IN_REQUIRED` (the last three are FAILED_PRECONDITION reasons) | FR-AUTH-009, FR-PRIV-003 | OP-12 (OP-13 is withdrawn) |
| OP-ADM-01 | `uploadIssue` | Admin panel | Admin role | PDF, cover, issue details, in the staged order of the notes | `issueId` (unpublished), from OP-16 | `FORBIDDEN`, `INVALID_ARGUMENT` (size or type, at the request). A rejected file is a reason on the upload job (`NOT_A_PDF`, `OVER_LIMIT`), not an error to the caller | FR-ADMIN-005 to 009, NFR-SEC-008 | OP-19, OP-20, OP-40 |
| OP-ADM-02 | `updateIssueDetails` | Admin panel | Admin role | `issueId`, details | None | `NOT_FOUND`, `INVALID_ARGUMENT` | FR-ADMIN-009 | OP-16 |
| OP-ADM-03 | `setIssuePublished` | Admin panel | Admin role | `issueId`, `published` | None | `NOT_FOUND`, `FAILED_PRECONDITION` (`NO_ACCEPTED_FILE` when publishing without an accepted file) | FR-ADMIN-011 | OP-21, OP-22 |
| OP-ADM-04 | `manageCategory` | Admin panel | Admin role | Create, rename or remove | Category | `INVALID_ARGUMENT`, `CONFLICT`, `FAILED_PRECONDITION` with `IN_USE`. Which refusal uses which code is open (R-2) | FR-ADMIN-010 | OP-17, OP-18 |
| OP-ADM-05 | `setNewsControl` | Admin panel | Admin role | `postId`, `hidden`, `breaking` | None | `INVALID_ARGUMENT` | FR-ADMIN-013, FR-ADMIN-014 | OP-23 |
| OP-ADM-06 | `sendNotification` | Admin panel | Admin role | Category, target, title, body | `sendId` | `FORBIDDEN`, `INVALID_ARGUMENT` | FR-ADMIN-015 to 017, FR-NOTIF-004 | OP-25, OP-26 |
| OP-ADM-07 | `listSendLog` | Admin panel | Admin role | Paging | `NotificationSendRecord` list | `FORBIDDEN` | FR-ADMIN-018 | OP-27 |
| OP-ADM-08 | `listRegisteredUsers` | Admin panel | Admin role | Paging | `RegisteredUserRow` list | `FORBIDDEN` | FR-USER-002 (PROVISIONAL) | OP-31 |
| OP-ADM-09 | `exportRegisteredUsersCsv` | Admin panel | Admin role | None | CSV file | `FORBIDDEN` | FR-USER-003, NFR-PRIV-004 | OP-32 |
| OP-ADM-10 | `exportSubscriberListCsv` | Admin panel | Admin role | None | CSV file | `FORBIDDEN` | FR-USER-001 (CONFLICT C-02, OQ-31). Dropped on the working position (GS-Q49) | OP-33 |
| OP-ADM-11 | `deleteIssue` or `replaceIssueFile` | Admin panel | Admin role | `issueId` | None | `NOT_FOUND` | FR-ADMIN-012 (OPEN, OQ-21) | OP-30 (delete); a replacement is OP-19 with OP-40 |
| OP-ADM-12 | `adminSignIn` | Admin panel | Valid credentials and admin role | Credentials | Admin session | `UNAUTHENTICATED`, `FORBIDDEN` | FR-ADMIN-002, FR-ADMIN-003, NFR-SEC-011 (OQ-20) | OP-14 |

**Notes on the table**

- "Admin role" means the one admin role (RS FR-ADMIN-004). Every admin has the same permissions (GS-Q44). The two-role model (PRC-01) is withdrawn (`API_AND_BACKEND_CONTRACT.md` section 3.2).
- OP-ADM-11 joins two different things, deleting an issue and replacing its PDF. They need different safeguards (a typed confirmation, an atomic swap, the effect on copies already downloaded). The split waits for OQ-21. One rule applies now, whatever OQ-21 decides: a replacement file is validated before the old file is removed.
- OP-ADM-12 is not a backend operation: sign-in is the identity provider's job, and the role lookup is OP-14 in the catalogue.
- OP-ACC-01 is an immediate deletion (GS-Q50). The grace window with undo (PRC-02) is withdrawn.
- **OP-PRF-02 and OP-PRF-03 (R-3, PROPOSED).** The app rows follow OP-10: the input, the output and the refusals above. The Dart `saveOwnProfile` of section 6.4 and `profile.dart` return a `ProfileSaveResult` (the status, and the names of the missing fields) since pull request #49, a PROPOSED shape. The input is not aligned yet: the `request_id` and the accepted policy and terms versions wait for OQ-27. OP-10 writes the consent record on the first call. The backend spike found no operation that records consent on its own (B-8) and no route to accept a changed policy version later (B-9, OQ-27; emulator only). Whether the `recordConsent` row stays is open.
- **OP-ADM-01 and OP-ADM-03 (R-10, PROPOSED).** The upload is staged, and the issue must exist first. The panel calls OP-16 to create the issue, OP-19 for an upload job, uploads to the returned address, and reads the result from OP-20 (backend spike findings G-5 and G-6, emulator only). A rejected file is a reason code on the upload job. Publishing without an accepted file is FAILED_PRECONDITION with `NO_ACCEPTED_FILE`, and in the spike missing details are `INVALID_ARGUMENT` naming the fields, which the backend contract does not list for OP-21. The alias table already marks the staging as open (section 3.4 of the backend contract).

## 9. External Interfaces

### 9.1 WordPress REST API

PROVISIONAL example: standard WordPress REST routes. Each must be confirmed against MFW's site (OQ-39). The app only reads, and never authenticates to WordPress.

| Use | Example request | Notes |
|---|---|---|
| News list | `GET <site>/wp-json/wp/v2/posts?categories=<ids>&per_page=<n>&page=<p>&_embed` | Pagination totals come in the `X-WP-Total` and `X-WP-TotalPages` response headers. |
| One article | `GET <site>/wp-json/wp/v2/posts/<id>?_embed` | |
| Categories | `GET <site>/wp-json/wp/v2/categories?include=<ids>` | Only the categories MFW selects (RS INT-WP-003) |

| WordPress field | Contract field |
|---|---|
| `id` | `postId` |
| `title.rendered` | `title` (entities decoded) |
| `content.rendered` | `contentHtml`, as WordPress sent it: it may hold scripts and embedded media, and the renderer must never run a script (`CODING_STANDARDS.md` §7, SEC-CHK-15) |
| `date_gmt` | `publishedAt` |
| `link` | `link`, used for sharing (RS FR-SHR-004) |
| `categories` | `categoryIds` |
| Featured media in `_embedded` | `imageUrl` |

**In the code (pull request #58, MOD09-P1-T01), PROPOSED.** `WordPressNewsRepository` in `app/lib/features/news/data/` implements `NewsRepository` on the three routes above, through `HttpsGetClient` in `app/lib/core/network/` (the HTTP part of MOD01-P2-T03; the connectivity service and the platform settings that refuse plain HTTP are not built yet). The site and the categories come in a `WordPressSiteConfig` (`app/lib/core/config/`), and the app holds no values for them until CFG-03 and CFG-04 are confirmed (OQ-39). How it reads:

- The list asks for `_embed=wp:featuredmedia`, so only the featured image is embedded, and pages of 10 posts. With no category it asks for every selected category; a category that is not selected is refused with `notFound` before any request.
- The categories are asked for with `include=<ids>&orderby=include`, so they come in the configured order, and any category not selected is dropped.
- One article in a category that is not selected is `notFound` (RS INT-WP-003). An article ID that is not a whole number, for example from a deep link, is `notFound` without a request, because WordPress would answer it as an unknown route.
- `date_gmt` has no offset and is read as UTC (WP-PV-10). Titles and category names have their HTML references decoded. The article body is kept as sent; removing scripts is the renderer's work (SEC-CHK-15, MOD09-P2-T01). Only an `https` featured image is kept.
- `isBreaking` is false, and hidden posts are not removed, until the news controls are applied (MOD09-P2-T03). There is no cache yet, so `fromCache` is false (MOD09-P2-T02).
- HTTPS only. Redirects are not followed. One request may take 15 seconds in all, and a body may hold at most 5 MB (both PROPOSED: no document sets a value).
- **Point for T-08.2, not decided.** The list asks for the full body of every post, because `NewsPost` requires `contentHtml`. On 9 November 2026 one page of 10 posts with `_embed=wp:featuredmedia` was 412,508 bytes, and 43,166 bytes with `_fields` that leave out the body (measured by Sanika Attarde in the review of pull request #58). A list shape without the body is a contract change for the news list (T-08.2, INT-WP-004).

| Response | Result |
|---|---|
| 200 with a JSON body of the expected shape | `Ok`. `hasMore` comes from `X-WP-TotalPages`, or from a full page when the header is missing |
| 200 that is not JSON, or JSON of another shape (FX-WP-12), or a body over 5 MB | `invalidResponse` |
| 400 `rest_post_invalid_page_number` (FX-WP-07) | `Ok` with an empty last page |
| 404 `rest_post_invalid_id`, for one article, or an article ID that is not a whole number (no request) | `notFound` |
| 401 or 403 (FX-WP-08), 404 `rest_no_route` (FX-WP-09), a redirect, or another 4xx | `serviceUnavailable`, not retryable |
| 429, or 5xx (FX-WP-10) | `serviceUnavailable`, retryable |
| No answer within the time limit (FX-WP-11) | `timeout`, retryable |
| A connection, TLS or HTTP protocol failure | `network`, retryable |

### 9.2 Push notification services

Notifications are delivered through the platform push services, and on iOS through Apple's push service using MFW's Apple Developer account (RS INT-PUSH-001, INT-PUSH-002). The provider that calls those services is decided under DEC-003. S2 proposes Firebase Cloud Messaging.

### 9.3 App store links

Issue sharing uses the store-listing link (RS FR-SHR-002). Which link, and what is shared before the listings are live, is OQ-15.

## 10. Cross-Workstream Integration Contracts

Each contract has a provider, a consumer and a pass condition. They are checked under DoD-INT (`DEFINITION_OF_DONE.md` §7).

| ID | Contract | Provider | Consumer | Passes when |
|---|---|---|---|---|
| IC-01 | Access state | MOD-03 and MOD-04 (WS-A) | MOD-01 and MOD-05 to MOD-08 (WS-B) | For each test user FX-USR-01 to FX-USR-05, `watchAccessState` emits the expected state, and the route guard shows the right screen or prompt. |
| IC-02 | Issue-file grant | MOD-13 (WS-A) | MOD-06 (WS-B) | A grant is issued only to a reader with full access. A download completes, and resumes with a new grant after expiry. Each refused state maps to its prompt. |
| IC-03 | Local file to reader | MOD-06 | MOD-07 | `openLocal` returns only complete, verified files. A damaged file gives `fileCorrupt` and a retry. |
| IC-04 | Library rules | MOD-13 (WS-A) | MOD-08 (WS-B) | Reader A cannot read or change reader B's items. Items appear on a second device. |
| IC-05 | Notification tap | MOD-11 (WS-A) | MOD-01 (WS-B) | Each payload in FX-NTF-01 to FX-NTF-08 opens the right screen or prompt, with access rules applied. |
| IC-06 | News controls | MOD-12 (WS-A) | MOD-09 (WS-B) | A post hidden in the admin panel disappears from the app after a refresh. |
| IC-07 | Catalogue publication | MOD-12 (WS-A) | MOD-05 (WS-B) | Publishing and unpublishing show correctly after a refresh. |
| IC-08 | Account deletion | MOD-03 and MOD-13 (WS-A) | MOD-04, MOD-06, MOD-08, MOD-11 | After deletion, the server holds none of the reader's data in RS FR-PRIV-003, the app clears local user data, and downloads behave as OQ-11 decides. |

## 11. Blocked and Open Items

| Item | Blocks | Resolved by |
|---|---|---|
| Backend platform | Section 8 transport; MOD-12 and MOD-13 implementation | DEC-003, OQ-35 |
| Admin technology | MOD-12 user interface | DEC-004, OQ-35 |
| Issue-file mechanism | OP-FILE-01; MOD-06 transport | DEC-020, OQ-37 |
| Reader library | `PdfRenderer` implementation | DEC-005, OQ-36 |
| Profile fields and age format | `ReaderProfile`; OP-PRF-02 validation | OQ-01, OQ-02 |
| Google verification and linking | `AccessState` for Google accounts; FR-AUTH-006 | OQ-04, OQ-05 |
| Reading model | MOD-06 copy retention | DEC-008, OQ-08 |
| Subscriber list | OP-ADM-10, OP-EML-01 | C-02, OQ-31 |
| A route to accept a changed policy version, and whether `recordConsent` stays | OP-PRF-03; consent after a policy change | OQ-27 (backend spike finding B-9) |
| The code for "in use" and for a duplicate category name | OP-ADM-04; the `conflict` row of section 4.2 | `API_AND_BACKEND_CONTRACT.md` section 2.5 (R-2) |
| How recent a sign-in must be before a reader deletes the account | OP-ACC-01; the re-authentication methods of section 6.3 | OQ-56, AOQ-14 |

## 12. Change Control

1. A change to a contract here, or to `app/lib/contracts/`, is a shared-file change (`DEVELOPMENT_WORKFLOW.md` §8). It goes in its own pull request, reviewed by both developers.
2. Additive changes need the review only. Breaking changes also need a `DECISION_LOG.md` entry.
3. When a Phase 2 document makes a contract concrete, this document points to it rather than repeating it.
4. Operation and module IDs are never reused.
