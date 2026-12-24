# Regression Results: Metal Forming World (MFW) Mobile Application

| Field | Detail |
|---|---|
| File | `Documentation/test-evidence/REGRESSION_EVIDENCE.md` |
| Task | MOD17-P3-T02 (T-11.2), for AC-10.1 |
| Status | Draft. The local part of the regression. The checks of section 5 are still to run on phones and on production |
| Date | 24 December 2026, with the earlier runs that a row names |
| Run by | Sanika Attarde (WS-A) |
| Build | `main` at `46b07b1` |

This is an internal regression, not S2 acceptance testing: there is no acceptance build, no agreed device set (OQ-26) and no launch content yet. All data is synthetic (DEC-024).

## 1. What Was Run

| Run | Result |
|---|---|
| App unit and widget tests (`flutter test`) | 1,055 passed, 57 skipped |
| `flutter analyze`, format | No issues |
| Backend tests on the emulators (`npm test`) | 1,317 passed |
| Admin panel tests on the emulators | 171 passed, in 22 files |
| App integration tests on an iPhone 17 simulator, against the local emulators | See section 2 |
| Earlier runs used below | Smoke checks on production, 18 December 2026 (SM-01 to SM-12, `CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.6); phone checks, 23 December 2026 (section 2.9); iPhone 17 runs, 12 November 2026 (`IPHONE_DEVICE_TEST_EVIDENCE.md`, `READER_SAMPLES_DEVICE_EVIDENCE.md`) |

## 2. Integration Tests on the Simulator

| Test file | Tests | Result |
|---|---|---|
| `reader_pdfrx_test.dart` | 5 | Passed |
| `ic03_offline_opening_test.dart` | 1 | Passed |
| `download_adapters_test.dart` | 4 | Passed |
| `ic07_catalogue_publication_test.dart` | 3 | Passed on the second run |
| `library_rules_test.dart` | 3 | Passed |
| `google_sign_in_access_test.dart` | 3 | Passed |
| `google_sign_in_app_test.dart` | 2 | Passed |
| `apple_sign_in_app_test.dart` | 3 | Passed |
| `reader_zoom_detail_test.dart` | 2 | Passed; numbers in `READER_ZOOM_EVIDENCE.md` |

**The first run of `ic07_catalogue_publication_test.dart` failed**, 2 of 3. The app was right and the test was out of date: it looked for "1 issue", and the screens say "1 edition" since the M2 wording. These tests do not run in CI, so nobody saw it. The test now uses the screens' words.

Not run: `notifications_device_test.dart` and `reader_mfw_samples_test.dart`, which need a real phone. Nothing was run on Android on this date.

## 3. Results by Criterion

**PASS**: seen on production or on a real phone, and covered by tests. **LOCAL**: passes in the tests on the emulators or a simulator, and still to be seen on a phone or on production. **OPEN**: not run. **BLOCKED**: waits for MFW. **DEFECT** and **DECISION**: see `INTERNAL_TEST_SUMMARY.md` section 4.

| ID | Result | Evidence |
|---|---|---|
| AC-1.1 | PASS, content BLOCKED | SM-01; `catalogue_screens_test.dart`. MFW's launch issues are not loaded |
| AC-1.2 | LOCAL | `issue_search_test.dart`, `catalogue_screens_test.dart` |
| AC-1.3 | LOCAL | The same two files, each filter alone and together |
| AC-1.4 | PASS | SM-08; `ic07_catalogue_publication_test.dart` on the simulator |
| AC-2.1 | PASS on one phone | iPhone 17, MFW's samples: first page in 100 to 147 ms, against 3 s. The mid-range Android phone is not timed |
| AC-2.2 | PASS on one phone | iPhone 17. A tap turns the page on the Previous and Next buttons; there are no turn zones on the page itself |
| AC-2.3 | OPEN | Zoom reaches 300% and the page is redrawn. Whether it looks sharp is judged by eye on a phone (`READER_ZOOM_EVIDENCE.md`) |
| AC-2.4 | PASS in landscape, DECISION upright | Two pages in landscape on an iPad simulator. A tablet held upright shows one (DEF-03). No real tablet |
| AC-2.5 | PASS on one phone | iPhone 17: 20 turns, six readings, no crash |
| AC-2.6 | PASS on one phone | iPhone 17 and simulator with FX-PDF-10; `ac26_damaged_file_test.dart` for the error and its button |
| AC-2.7 | PASS on one phone | iPhone 17, both modes; `reader_modes_test.dart` |
| AC-3.1 | PASS | SM-03 |
| AC-3.2 | PASS | SM-03, SM-04 |
| AC-3.3 | PASS | SM-05; `access_guard_test.dart` |
| AC-3.4 | LOCAL | G7; `access_guard_test.dart` |
| AC-3.5 | PASS signed out, LOCAL unverified | SM-05 and the live requests of `SECURITY_CHECKLIST_EVIDENCE.md`; G7 |
| AC-3.6 | LOCAL | `sign_in_test.dart`. The email and the new password are not tried on production |
| AC-3.7 | PASS | SM-12; G11. One defect after deletion: DEF-05 |
| AC-4.1 | PASS | SM-04; `download_panel_test.dart` |
| AC-4.2 | PASS | SM-04 in airplane mode; `ic03_offline_opening_test.dart` on iPhone 17 and the simulator |
| AC-4.3 | PASS on one phone, against a test server | iPhone 17 and simulator: a cut connection goes on from its last byte. Not tried with a large file on production |
| AC-4.4 | LOCAL | `download_panel_test.dart` |
| AC-4.5 | LOCAL | `download_panel_test.dart`. Needs a phone on mobile data |
| AC-4.6 | LOCAL | `download_adapters_test.dart`: the file is gone. The phone's own storage figure is not compared |
| AC-4.7 | LOCAL | `downloads_screen_test.dart` |
| AC-5.1 | PASS listing, LOCAL opening | SM-06; `library_screens_test.dart` |
| AC-5.2 | PASS | SM-06; `library_screens_test.dart` |
| AC-5.3 | LOCAL | G19, two signed-in sessions of one reader. Needs two phones |
| AC-5.4 | LOCAL | `library_rules_test.dart` on the simulator; G3, G20 |
| AC-6.1 | LOCAL, BLOCKED | `share_test.dart`. The issue link is the store listing, which does not exist yet (OQ-42), so the app offers no Share on an issue today |
| AC-6.2 | LOCAL | `share_test.dart`, `content_routes_test.dart` |
| AC-7.1 | PASS | SM-02 |
| AC-7.2 | LOCAL | `news_screens_test.dart`. Needs a new post by MFW |
| AC-7.3 | LOCAL | `news_screens_test.dart` |
| AC-7.4 | LOCAL | `offline_news_test.dart`. Not tried in airplane mode on a phone |
| AC-7.5 | PASS | SM-02; `article_content_test.dart` for the scripts |
| AC-8.1 | LOCAL | `sign-in-page.test.tsx`, `sign-in.emulator.test.ts` |
| AC-8.2 | PASS panel, LOCAL direct call | SM-07; G5, G20 |
| AC-8.3 | PASS | SM-08 |
| AC-8.4 | LOCAL | G10, U5 |
| AC-8.5 | LOCAL, boundary BLOCKED | G10 at the working limit of 150 MB (OQ-30) |
| AC-8.6 | LOCAL | G8; `screens.test.tsx` |
| AC-8.7 | PASS | SM-08; `ic07_catalogue_publication_test.dart` |
| AC-8.8 | LOCAL | `controlled_news_repository_test.dart`, `news.emulator.test.ts` |
| AC-8.9 | LOCAL, CONFLICT C-02 | G16, U10: the registered-user list. MFW has to agree it in writing (OQ-31) |
| AC-9.1 | PASS on one phone | iPhone 17, 12 November 2026 |
| AC-9.2 | PASS receiving on Android, rest OPEN | SM-09 and the OnePlus check. A second device that did not choose the category was not used. iOS is BLOCKED (CFG-10, OQ-42) |
| AC-9.3 | LOCAL | `ic05_notification_taps_test.dart`. The production sends had no link target |
| AC-9.4 | LOCAL | G15 |
| AC-9.5 | LOCAL | G15 |
| AC-9.6 | OPEN | Recorded, not judged. No delivery time is recorded yet |
| AC-9.7 | LOCAL | `controlled_news_repository_test.dart`, G15 |
| AC-10.1 | In progress | This record: every row has a result or the reason it has none |
| AC-10.2 | BLOCKED | The device list is not agreed (OQ-26) |
| AC-10.3 | In progress | `SECURITY_CHECKLIST_EVIDENCE.md` |
| AC-10.4 | Met today | No critical or high defect is known. The severities are PROPOSED until both developers agree them |
| AC-11.1 | BLOCKED | The Android signing set-up is ready and tested with a throwaway key; the real key and the store accounts are MFW's (OQ-42) |
| AC-11.2 to AC-11.4 | BLOCKED | Store listings, privacy answers and accounts (OQ-42, OQ-44) |
| AC-12.1 to AC-12.3 | OPEN | Handover (OQ-48). The clean build into a fresh project is not run |

## 4. Proposed Criteria

| ID | Result | Evidence |
|---|---|---|
| PAC-01 | LOCAL | `google_sign_in_access_test.dart`, `google_sign_in_app_test.dart`. Google Sign-In is not switched on in production (CFG-09, OQ-42) |
| PAC-02 | LOCAL | `profile_test.dart`, G6, G7 |
| PAC-03 | LOCAL | G16; `registered-users.emulator.test.ts` |
| PAC-04 | PASS | SM-01, SM-02, SM-05; `content_routes_test.dart` for search and filters |
| PAC-05 | LOCAL, BLOCKED for issues | As AC-6.1 and AC-6.2 |
| PAC-06 | PASS sign-in, LOCAL lists | SM-12; G11, G16 |
| PAC-07 | LOCAL | `issue_search_test.dart` |
| PAC-08 | LOCAL, texts BLOCKED | `consent_test.dart`. MFW's policy and terms are missing (OQ-27) |
| PAC-09 | LOCAL | `usage_events_test.dart`; usage events are off (OQ-23) |
| PAC-10 | LOCAL | The screen tests. The M2 screens are not approved |
| PAC-11 | Not applicable | Dropped on the working position (GS-Q49) |
| PAC-12 | LOCAL | G21; `google_sign_in_test.dart` |
| PAC-13 | PASS signed out, LOCAL the rest | As SEC-CHK-02 and SEC-CHK-03 |
| PAC-14 | LOCAL, rule BLOCKED | `kept_copy_lifecycle_test.dart` tests the working position (OQ-11) |
| PAC-15 | BLOCKED | OQ-45 |
| PAC-16, PAC-18 | Withdrawn | Nothing to test |
| PAC-17 | LOCAL | `sign_in_test.dart`, `account_registration_test.dart` |
| PAC-19 | LOCAL | G22. Switched off until MFW confirms (OQ-58) |
| PAC-20 | LOCAL | `copy_kinds_test.dart`, `download_resumer_test.dart` |

## 5. Still to Run, in One Session on Phones and Production

The password holder types every password. The accounts and content are synthetic.

| Step | Criteria |
|---|---|
| A test issue published in the panel; search, filters and refresh in the app | AC-1.2, AC-1.3 |
| Read it on the Android phone: first page timed, 20 turns, 300% zoom judged by eye, landscape | AC-2.1, AC-2.3 to AC-2.5 |
| A reader who has not verified tries to open it | AC-3.4 |
| Password reset by email | AC-3.6 |
| Download on mobile data, cut the network halfway, restore it, delete the copy and compare the storage | AC-4.3 to AC-4.7, SEC-CHK-04 |
| The same reader on a second phone | AC-5.1, AC-5.3 |
| Share an article; read opened articles in airplane mode; choose a news category | AC-6.2, AC-7.3, AC-7.4 |
| In the panel: a wrong password, a renamed file, a file over the limit, a hidden post, a breaking post, a renamed category, the export | AC-8.1, AC-8.4 to AC-8.6, AC-8.8, AC-8.9, AC-9.7 |
| Two linked notifications with one phone opted out; tap them signed in and signed out; read the send log | AC-9.2 to AC-9.4, AC-9.6 |
| A reader's and a removed admin's direct calls; repeated requests until the limit | AC-8.2, AC-9.5, SEC-CHK-17 to SEC-CHK-19 |
