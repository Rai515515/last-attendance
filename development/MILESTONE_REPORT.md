# MILESTONE REPORT — LAST-ATTENDANCE

**Milestone:** M1 — R0 Stabilisation
**Date:** 2026-12-10
**Verdict:** **VERIFIED COMPLETE** (with device-testing caveats recorded as NOT TESTED)

> **Later note (2026-12-11).** This report is the R0/M1 snapshot. R1–R5 have since landed on the same
> tree; the current counts (layout 23/23, touch 21/21, entities 27/27, access 17/17, look 11/11,
> full 118/118) and evidence paths are in `TEST_REPORT.md`. Portico draw calls are now 297–298 after
> the R2 detail pass, still inside budget.

---

## 1. Milestone definition

Deliver a complete playable game: Chapters 1–5, six endings (A–F), the photo-state correction, no spoken voice, full automated QA, local Linux/Web/Android builds, and a complete `development/` handoff.

## 2. Acceptance criteria and evidence

| # | Criterion | Evidence | Result |
|---|---|---|---|
| 1 | Chapters 1–5 playable end-to-end | `--autotest=full`, `ch3`, `ch4`, `ch5` | PASS |
| 2 | All six endings independently reachable | `--autotest=endings` 15/15; `ENDING_MATRIX.md` routes | PASS |
| 3 | Arjun photo ≠ CCTV photo | ch4 asserts `arjun_photo_taken` and `cctv_photo_taken` separately; F unaffected | PASS |
| 4 | Secret Ending F not granted by the CCTV photo | endings negative cases + hub re-check | PASS |
| 5 | Chase is fair and resolvable | ch5 caught/reload + glass doors + Stair B → D | PASS |
| 6 | No spoken voice anywhere | dialogue no-op playback, muted Voice bus, 0 voice refs in builds | PASS |
| 7 | Subtitles and instructions preserved | full/layout subtitle checks; all 79 dialogue events retained | PASS |
| 8 | Save/Continue across process restart | relaunch 4/4 from the g/pa_room checkpoint | PASS |
| 9 | Phone render budget | portico 296 draw calls / 56,960 tris; all samples < 150k | PASS |
| 10 | Accessibility/touch contract | touch 21/21, layout 22/22, hints 20/20 | PASS |
| 11 | Linux build runs | exported binary `--headless --quit-after 90` exit 0 | PASS |
| 12 | Web build produced | `build/web/index.html/pck/wasm` | PASS (build only) |
| 13 | Android build produced | `build/last-attendance.apk` debug | PASS (build only) |
| 14 | Documentation complete | this folder + registers | PASS |

## 3. Test totals

| Suite | Checks | Failed |
|---|---:|---:|
| full | 118 | 0 |
| ch3 | 28 | 0 |
| ch4 | 23 | 0 |
| ch5 | 17 | 0 |
| endings | 15 | 0 |
| route1 | 12 | 0 |
| route3 | 11 | 0 |
| route4 | 13 | 0 |
| route5 | 11 | 0 |
| route6 | 40 | 0 |
| route7 | 38 | 0 |
| hints | 20 | 0 |
| layout | 22 | 0 |
| touch | 21 | 0 |
| relaunch | 4 | 0 |
| **Total executed checks** | **393** | **0** |

## 4. Defects found and closed in this milestone

1. Roll call left the game in `VIEWING`; chase timer never ran. Fixed.
2. Entering the ground floor ended the chase automatically. Fixed; glass doors/Stair B resolve it.
3. Arjun photo and CCTV photo were conflated. Split into independent flags.
4. Forced medium photo anomaly fought the fail ramp, stretching a weak player's loop to 571 s. Fixed to 180 s.
5. `--mute` did not actually mute. Fixed.
6. Hints chase test tripped the real catch handler. Fixed without changing production logic.
7. Portico exceeded the 300 draw-call budget (303). Fixed to 296.
8. All voice playback/assets remained from the superseded plan. Removed and archived.

## 5. Residual risk

| Risk | Status |
|---|---|
| Android on-device performance and input | NOT TESTED — no device/emulator |
| Browser runtime, audio unlock, save persistence | NOT TESTED — export only |
| 2020 mid-range phone 30 FPS | NOT TESTED — desktop proxy only |
| R1 asset-first replacement | Not started; current art is CC0 props + procedural architecture |
| Direction C entities | Not implemented; planned R4 |

## 6. Sign-off

R0 is complete against the stated acceptance criteria. The game is playable from a fresh run to every canonical ending, builds for the three requested platforms, contains no spoken voice, and has reproducible automated evidence for narrative, routes, UI, accessibility and performance budgets.

**Next milestone:** R1 — asset audit and pipeline.
