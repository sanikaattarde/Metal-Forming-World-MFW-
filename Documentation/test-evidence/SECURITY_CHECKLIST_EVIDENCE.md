# Security Checklist Results: Metal Forming World (MFW) Mobile Application

| Field | Detail |
|---|---|
| File | `Documentation/test-evidence/SECURITY_CHECKLIST_EVIDENCE.md` |
| Task | MOD17-P3-T03 (T-11.3), for AC-10.3 |
| Status | Draft. Run by Sanika Attarde (WS-A). Yuvraj Gaykhe has not yet read it, and `TESTING_STRATEGY.md` section 9 asks both developers to agree the checklist |
| Date | 24 December 2026 |
| Build | `main` at `46b07b1`; the functions, rules and panel live in `mfw-magazine-prod` |

**How it was run.** Automated tests on the local emulators with synthetic accounts (DEC-024); requests to the live production project with no account or with an invalid token only; and inspection of the builds, the logs and the settings. Nothing was signed in to, written or changed in production.

**Result words.** PASS: checked, as expected. PASS (local): shown on the emulators or by tests, not yet repeated on production with an account. DEFECT: logged in `INTERNAL_TEST_SUMMARY.md` section 4. OPEN: needs an account, a phone or a console page, as the row says.

## 1. Results

| ID | Result | Evidence |
|---|---|---|
| SEC-CHK-01 HTTPS only | PASS | The Android manifest sets `usesCleartextTraffic="false"` and the iOS build has no transport security exception (`cleartext_config_test.dart`). The live panel redirects http to https with 301 and sends HSTS. No proxy was used to watch the traffic |
| SEC-CHK-02 Issue file refused | PASS | G7 and G4: signed out, unverified, profile incomplete, another reader's grant, an expired grant and guessed paths are refused. Live: `getIssueFile` answers 401 with no token, an unsigned token and a forged token, and five listing or guessed-path addresses in the bucket answer 403. PASS (local) for the cases that need an account |
| SEC-CHK-03 PDFs not public | PASS | The bucket refuses listing and reads (403). A link lasts 900 seconds, and the server refuses to issue one longer than 3,600 seconds (G7, U6) |
| SEC-CHK-04 App-private copies | PASS by inspection, OPEN on a device | Android keeps copies in the no-backup folder of the app's own storage; iOS marks the folder as excluded from backup in `AppDelegate`. The files were not inspected on a phone. Since 28 December 2026 Android neither backs up the app's files nor copies them to a new phone |
| SEC-CHK-05 Own records only | PASS (local) | G3, G20 (676 checks) and `library_rules_test.dart` with two readers. Live, signed out: `users` answers 403 |
| SEC-CHK-06 Admin operations | PASS (local) | G5, G8, G12, G15, G16 and G22 refuse a reader, a removed admin and an unverified admin. Live: three admin operations answer 401 with no valid token, and the panel refused a reader on 18 December 2026 (SM-07) |
| SEC-CHK-07 Upload checks on the server | PASS (local) | G10, G23, U5 and U11 write straight to the store, past the panel: a fake PDF, a file over the limit, a file with no upload job and a removed admin's file are refused and deleted |
| SEC-CHK-08 Admin sign-in | PASS (local), part OPEN | The panel refuses a wrong password with the same words as an unknown address. The further measures of OQ-20 (second factor, session expiry) are not decided or built |
| SEC-CHK-09 No secrets | PASS | The secret scan (QG-11) is green on `46b07b1`. A release bundle holds no key, token or private key. DEF-07, the build computer's folder path in the compiled app, is fixed in the code since 28 December 2026 |
| SEC-CHK-10 Nothing personal in logs | PASS | The live function logs of 18 to 24 December 2026 hold no token, signed link, file path or push token. Email addresses appear only in Google's own audit records of console actions. G14 and U8 test the log, and `redaction_test.dart` the crash reports |
| SEC-CHK-11 Account deletion | PASS, one defect | G11, and SM-12 on production: no account, record or copy was left. DEF-05, a session opened before the deletion could still write a record for up to an hour, is fixed in the code since 28 December 2026 and deployed on 29 December 2026 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.11). On production that day a signed-in reader could save, and a deletion left no account, record or copy. The refusal itself is tested on the emulators only |
| SEC-CHK-12 CSV export | PASS (local) | G16 and U10: admins only, the approved fields only, and cells that could run as formulas are escaped |
| SEC-CHK-13 Dependencies | PASS, deployed on 29 December 2026 | All 37 direct dependencies are in `DEPENDENCY_REGISTER.md`. The Dart packages have no published advisory. DEF-02: the npm packages had, section 2; `npm audit` reports 0 since the updates of 28 December 2026 |
| SEC-CHK-14 Role-based access | OPEN | MFW reports that the two temporary roles are removed. The project's IAM page was not read again |
| SEC-CHK-15 WordPress content | PASS | `article_content_test.dart` with FX-WP-05: no script runs, and external links open outside the app |
| SEC-CHK-16 Notification payloads | PASS (local) | G15: a payload holds the text, the category and a content identifier only. `ic05_notification_taps_test.dart`: a tap goes through the access check, and signed out it leads to sign-in |
| SEC-CHK-17 Same answer for unknown address | PASS (local), OPEN on production | The app and panel tests compare the messages for a known and an unknown address (FX-USR-13) |
| SEC-CHK-18 Removed admin | PASS (local), OPEN on production | G5 and G22 refuse the next call from a session opened before the removal. The delay on production is not measured |
| SEC-CHK-19 Rate limits | PASS (local), OPEN on production | G18: a limited request is refused with `RATE_LIMITED`. Sign-in, registration and reset use Firebase's own limits, which were not provoked |
| SEC-CHK-20 Panel web surface | PASS on production, 29 December 2026 | The panel sends `X-Frame-Options: DENY`, and a forged request from another site carries no sign-in, because the panel sends a token and not a cookie. DEF-01: since 28 December 2026 the functions refuse a browser origin other than the panel's, and the panel sends a content security policy. Both were deployed on 29 December 2026 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.11) |

## 2. SEC-CHK-13: Published Advisories, 24 December 2026

From `npm audit`. "Shipped" means the package is in what runs on production.

| Part | Critical | High | Moderate |
|---|---|---|---|
| Admin panel, all | 2 | 6 | 0 |
| Admin panel, shipped | 1 | 5 | 0 |
| Functions | 2 | 0 | 8 |
| Backend tools (development only) | 2 | 6 | 17 |

None was found to be reachable in the way the project uses the packages: the panel is a static single-page app, and the Realtime Database, whose client brings in one of the critical ones, is not used. That is a reading of the advisories, not a test. Updates exist for some of them.

On 28 December 2026, after the updates (`DEPENDENCY_REGISTER.md`), `npm audit` reports 0 in all three folders.

## 3. Still to Do

1. With an account on production, in one session: the account cases of SEC-CHK-02, SEC-CHK-17, SEC-CHK-18 (with the delay measured) and SEC-CHK-19.
2. On a phone: SEC-CHK-04.
3. In the Google Cloud console: SEC-CHK-14.
4. On production, with two devices on one account, check that the old session of a deleted account is refused. The fixes for DEF-01, DEF-02 and DEF-05 were deployed on 29 December 2026, and SEC-CHK-11, SEC-CHK-13 and SEC-CHK-20 were repeated that day.
5. Yuvraj Gaykhe reads the checklist and this record.
