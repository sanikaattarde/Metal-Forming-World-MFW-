# Internal Test Summary: Metal Forming World (MFW) Mobile Application

| Field | Detail |
|---|---|
| File | `Documentation/test-evidence/INTERNAL_TEST_SUMMARY.md` |
| Task | MOD17-P3-T04 (T-11.4), the S2 M4 test summary |
| Status | Draft for Yuvraj Gaykhe's review. Not yet shared with MFW. The phone and production session of `REGRESSION_EVIDENCE.md` section 5 is still to run |
| Date | 24 December 2026 |
| Prepared by | Sanika Attarde (WS-A) |
| Build | `main` at `46b07b1` |

## 1. In Short

- **Automated tests:** all pass, 1,055 in the app, 1,317 in the backend and 171 in the admin panel.
- **Defects:** no critical or high defect is known. DEF-01, DEF-02 and DEF-05 to DEF-07 were fixed in the code on 28 December 2026; the first four stay open on production until they are deployed. Two points need a decision (section 4). The severities are PROPOSED.
- **M4 is not met yet.** It asks for every S2 feature and notifications working end to end. Push on iPhone and the store links wait for MFW's accounts (OQ-42).
- **Not ready for acceptance testing yet:** many criteria are shown by tests only, and not on the agreed phones, because no device list is agreed (OQ-26).

## 2. What Was Tested

| Area | Record |
|---|---|
| Every acceptance criterion, S2 and proposed | `REGRESSION_EVIDENCE.md` |
| The 20 items of the security checklist | `SECURITY_CHECKLIST_EVIDENCE.md` |
| Reader zoom, sharpness and two pages | `READER_ZOOM_EVIDENCE.md` |
| Reader speed and stability on MFW's samples | `READER_SAMPLES_DEVICE_EVIDENCE.md` |
| Smoke checks on production, crash reports and Android notifications on phones | `CLOUD_ACCESS_SETUP_CHECKLIST.md` sections 2.6 and 2.9 |

## 3. Limits of This Testing

- **Devices:** one iPhone 17 and one OnePlus Android phone, for some checks only. No tablet, low-cost Android phone or older iPhone.
- **Environment:** the emulators, and `mfw-magazine-prod` with test data. There is no separate test project.
- **Content:** synthetic, apart from MFW's three sample issues, which were read on one phone.
- **Not run:** accessibility with a screen reader on a device (TS-10), store pre-submission (TS-11), the clean build into a fresh project (AC-12.2; the rebuild on the local emulators passed on 28 December 2026).
- **Independence:** the tester is one of the developers.

## 4. Defects and Decisions

| ID | Severity (PROPOSED) | What | Affects | Status |
|---|---|---|---|---|
| DEF-01 | Medium | The functions accept browser calls from any website's origin, and the admin panel sends no content security policy. Every call still needs a valid sign-in token, which another site cannot get from the browser, so no way to use it is known | SEC-CHK-20, OQ-60 | Fixed in the code on 28 December 2026, and deployed on 29 December 2026 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.11). Closed |
| DEF-02 | Medium | npm packages with published advisories: the admin panel ships 1 critical and 5 high, the functions 2 critical and 8 moderate. None was found to be reachable | SEC-CHK-13 | Fixed in the code on 28 December 2026: `npm audit` reports 0 in all three folders. Deployed on 29 December 2026 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.11). Closed |
| DEF-03 | Decision | A tablet held upright shows one page; S2 says that tablets show two. It was built so on purpose, to keep the text large, and recorded as PROPOSED for M2 (MOD07-P2-T03). MFW has not answered | AC-2.4, FR-READ-009 | MFW decides |
| DEF-04 | Decision | At 300% a page is drawn with about 70 to 100% of the screen's detail, because of the memory limit for a page image, so small text can look slightly soft on large, dense screens | AC-2.3 | Judge on a phone, then keep or raise the limit |
| DEF-05 | Medium | For up to an hour after a reader deletes the account, a session that was open before can still write a bookmark, favourite or preference, which stays behind as an orphan record (finding A-10) | AC-3.7, SEC-CHK-11 | Fixed in the code on 28 December 2026, emulators only. The rule is AGREED by both developers and deployed on 29 December 2026 (`CLOUD_ACCESS_SETUP_CHECKLIST.md` section 2.11). A signed-in reader can save there. The refusal is tested on the emulators only |
| DEF-06 | Medium | Nothing yet runs the cleanup tasks on a schedule (OP-41): the one that finishes a deletion that stopped part-way, and the one that marks old pending sends as unknown | AC-3.7, AC-9.4 | Fixed in the code on 28 December 2026 for these two and the admin count: one hourly job. It has not run on production. The other OP-41 tasks are not built |
| DEF-07 | Low | The compiled Android app holds the folder path of the computer that built it | SEC-CHK-09 | Fixed in the code on 28 December 2026: a release build from any folder leaves the path out, and one that still holds it is refused (`app/README.md`) |

## 5. Before Acceptance Testing

1. Run the phone and production session (`REGRESSION_EVIDENCE.md` section 5).
2. Decide DEF-03 and DEF-04; deploy the fixes for DEF-01, DEF-02, DEF-05 and DEF-06, and check them on production.
3. MFW: the device list (OQ-26), the developer accounts for the stores and push (OQ-42), the policy and terms (OQ-27), and the launch issues.
4. Both developers agree the severities and this summary, and Sanika Attarde shares it with MFW.
