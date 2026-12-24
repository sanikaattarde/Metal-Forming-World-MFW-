# Reader Zoom and Two-Page Results: Metal Forming World (MFW) Mobile Application

| Field | Detail |
|---|---|
| File | `Documentation/test-evidence/READER_ZOOM_EVIDENCE.md` |
| Criteria | AC-2.3 (sharp text at 300%) and AC-2.4 (two pages side by side) |
| Status | Draft. Simulators only. AC-2.3 is judged by a tester's eye on a real phone, which is still to do |
| Date | 24 December 2026 |
| Run by | Sanika Attarde (WS-A) |
| Build | `main` at `46b07b1` with `app/integration_test/reader_zoom_detail_test.dart`; debug simulator build, iOS 27.2 |

## 1. What Was Measured

The page is synthetic (DEC-024), with the size of MFW's pages (684 by 972 points) and their small text sizes (8 and 9 points). The test zooms it to 300% in the real reader screen and compares the width in pixels at which the page is drawn with the width at which the screen shows it. At 100% the page uses every pixel of the screen; below that the picture is stretched a little.

| Simulator | Pages side by side | Page drawn | Screen shows it | Detail |
|---|---|---|---|---|
| iPhone SE (3rd generation) | 1, upright | 2,058 px | 2,058 px | 100% |
| iPhone 11 | 1, upright | 2,292 px | 2,292 px | 100% |
| iPhone 17 | 1, upright | 2,905 px | 3,330 px | 87% |
| iPad Air 11-inch, landscape | 2 | 2,600 px | 2,601 px | 100% |
| iPad Air 11-inch, upright | 1 | 2,905 px | 4,121 px | 70% |

The limit is the 12-million-pixel budget for a page image, which keeps the memory flat (`READER_SAMPLES_DEVICE_EVIDENCE.md` section 3).

## 2. Findings

1. **Text at 300%:** in the saved pictures the small text is clean on the iPhone 17, and readable but slightly soft on the upright iPad. A bigger budget would sharpen it there and use more memory (DEF-04).
2. **Two pages:** shown in landscape. An iPad held upright shows one page, which S2's words do not allow and MOD07-P2-T03 proposed for M2 (DEF-03).
3. **Older iPhones:** the reader works at their screen sizes. A simulator runs at the Mac's speed and memory, so it says nothing about how fast or stable the reader is on an older iPhone.

## 3. Still to Do on Real Devices

- 300% zoom on a text-heavy page of an MFW sample, judged by eye, on the iPhone 17 and an Android phone.
- A tablet, a low-cost Android phone and an older iPhone (NFR-COMP-003). The team has none of them (OQ-26, GS-Q54).
