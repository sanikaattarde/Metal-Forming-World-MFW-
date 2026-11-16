# App Design Pass for M2: Metal Forming World (MFW) Mobile Application

## 1. Document Control

| Field | Detail |
|---|---|
| Document | App Design Pass for M2 |
| File | `Documentation/design/APP_DESIGN_PASS.md` |
| Phase | 3: Development. The wording and layouts the app shows MFW at M2 |
| Version | 0.1 |
| Status | Draft for review. **PROPOSED for M2.** MFW has not seen these screens and approves nothing here; the approval is MOD16-P2-T01 (ICP-09). The choices were made by Sanika Attarde in a question session on 15 November 2026 |
| Date | 15 November 2026 |
| Prepared by | Sanika Attarde (WS-A) |
| Approval required | Yuvraj Gaykhe reviews the reader-side changes (his frames, MOD16-P1-T02). MFW approves the screens at M2 |

### 1.1 Related documents

| Document | Status |
|---|---|
| `design/READER_SCREEN_DESIGNS.md` | Exists, draft. The reader frames, redrawn on 15 November 2026 with the wording and the Home layout below |
| `design/ACCOUNT_SCREEN_DESIGNS.md` | Exists, draft. The account frames, redrawn on 15 November 2026 with the wording below |
| `DESIGN_TOKENS.md` section 8b | Exists, draft. The breakpoints of the tablet layouts |
| `SCREEN_INVENTORY_AND_NAVIGATION.md` | Exists, draft. The screens; no route changed |
| `OPEN_QUESTIONS.md` OQ-13, OQ-25, OQ-63 | OPEN. The edition label, the accessibility baseline and the brand |

## 2. What Changed

Until this pass every text class in the app said "PLACEHOLDER wording until M2", and the screens were drawn for phones only. This pass gives the app the wording and layouts it shows MFW at M2. Each text class now says that its wording is PROPOSED for M2.

| Choice | Detail |
|---|---|
| Scope | Wording and layout on every app screen, PROPOSED, as the admin panel was on 15 November 2026 |
| Voice | Editorial, in the manner of a trade magazine: "Current edition", "Past editions", "Industry news", "Browse all editions". Full sentences with "Please" where a reader is asked to retry. British spelling stays |
| Vocabulary | The magazines are **editions** on every screen. Code, documents and the backend keep "issue", the requirements' word |
| Edition filter | Called **Cover date** ("Any cover date"), the publishing term for a label such as "April-May 2026" (OQ-13 working position). "Year" is unchanged |
| Phone Home | The current edition's cover large on a grey band, then its title, category and date, three lines of its description and "Open this edition"; then the past editions and industry news. Reading needs a sign-in check that the edition page makes, so the button opens the edition page, where Read is |
| Covers | Drawn in the A4 shape (height 1.414 times the width) that the cover check keeps (OQ-22 working position), in place of four to three |
| Tablets: tabs | From 600 points wide the tab bar becomes a rail on the left, with every label shown |
| Tablets: two panes | From 720 points of a screen's own width: Home puts industry news beside the editions; edition details put the cover beside the text; News shows the chosen article beside the list (the newest at first); Settings shows the notification choices, the profile or account deletion beside the list. On a phone each still opens on its own page, and the routes are unchanged |
| Tablets: other screens | The catalogue, library and downloads lists stay within 720 points, and articles and the account pages within 600, centred |
| Notices | A notice's action, such as Retry, sits under its message. On a phone a long action label had squeezed the message into a column a word wide; the phone-sized test screen found it |

## 3. The Frames

The phone frames in `design/reader/` and `design/account/` are redrawn with the new wording, the new Home and MFW's logo in place of the logo box. The tablet frames are new, and are drawn from the app's real screens over fakes with synthetic data, so they cannot drift from the app.

| Frame in `design/tablet/` | Shows |
|---|---|
| `t10_home_landscape` | Home on its side (1180 by 820 points): editions left, industry news right, the rail |
| `t10_home_portrait` | Home upright (820 by 1180) |
| `t12_edition` | Edition details for a visitor: the cover beside the text |
| `t18_news` | Industry news with the newest article open beside the list |
| `t07_settings` | Settings with the notification choices open beside the list |

`app/test/design/tablet_frames_test.dart` checks each tablet frame against the tap-target and label baseline proposed for OQ-25 on every `flutter test`. To redraw the images, run on a Mac, from `app/`:

```bash
flutter test --dart-define=MFW_DESIGN_FRAMES=true --update-goldens test/design
```

## 4. Tests

- `app/test/flutter_test_config.dart` runs every widget test on a 390 by 844 point phone unless a test sets another size, because the framework's default of 800 by 600 is now a tablet.
- `app/test/app/tablet_layouts_test.dart`: the rail, the two panes of each screen, and that a phone keeps its own pages.

## 5. Open Points

| Point | Waits for |
|---|---|
| MFW's approval of the wording, the vocabulary and the layouts | MOD16-P2-T01 at M2 |
| Whether "edition" or "issue" is MFW's word, and whether "Cover date" names the edition label | MFW at M2; OQ-13 |
| The breaking label and its place | OQ-17 |
| Android tablets: the layouts follow the width, so they apply there too, but none was tried | NFR-COMP-003 device set |
| The admin panel still says "issues" | A choice for MFW at M2, with this one |
