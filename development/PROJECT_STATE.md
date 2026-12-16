# PROJECT STATE — LAST-ATTENDANCE

**As of:** 2026-12-13
**Baseline:** Git `main` @ `712fc1a` (working tree was clean before this delivery pass; nothing was committed, reset, rebased or pushed)
**Baseline snapshot:** read-only `git archive` at `~/games/last-attendance-checkpoints/base-source/`
**Engine:** Godot 4.7.2.stable (Compatibility renderer, 1280×720, stretch `canvas_items`/`expand`)
**Design source of truth:** `DESIGN_V2.md` (owner-authored)
**Overall state:** **R0–R5 VERIFIED; production expansion (environment/characters/lighting/profiles) delivered and measured; R6 device/browser/signing still blocked.** Chapters 1–5 and endings A–F remain reachable and covered by executed runs. The expansion added merged architectural trim, shader v3, a bounded forecourt and facade, 24 authored Blender assets, eight production characters (three skinned heroes), instancing, entity close-up views and persisted graphics profiles. Lighting contrast, corridor rhythm and per-tint glazing are now applied and re-baked. A curated
external CC0 pass added seven Poly Haven models (records shelving, service riser, stopped clock, gate
bench, grass/nettle clumps) and upgraded five ambientCG material families to 1024 px from 2K sources,
with a damp decal; see `EXTERNAL_ASSET_REGISTER.md`. Characters remain authored and are the largest
remaining gap. Remaining: records lighting, ceiling/stairs/weather/window detail, character sculpting,
per-tier density controls, on-device/browser validation and release signing.

Status vocabulary used throughout `development/`:

- **VERIFIED COMPLETE** — implemented and covered by an automated run executed in this delivery pass.
- **INCOMPLETE** — partially implemented or not yet produced.
- **BLOCKED** — cannot proceed without an external dependency (device, account, owner decision).
- **NOT TESTED** — implemented or built, but no executed evidence on the target.

---

## 1. What the game currently is

*The Last Attendance* is a first-person psychological-horror narrative game. A student returns to their college at 11:38 PM for a forgotten practical-record notebook and finds the building running an attendance session that has already recorded them and never records anyone leaving. The threat is the rule, the register and the record — not a monster.

- Six levels: ground floor (`g`), two stairwells (`stair`), first floor (`f1`), second floor (`f2`), basement (`b1`), the Look Again loop corridor (`loop`).
- Five chapters, 29 numbered story triggers (T01–T29) plus supporting events.
- Six endings A–F with independent preconditions and reproducible routes.
- Save/load with per-chapter checkpoints, deep-merged forward-compatible fields.
- Touch-first controls (fixed joystick, look zone, tap-to-interact, 96 px targets) plus keyboard/mouse.
- Subtitle-only dialogue. **No spoken voice acting anywhere** (owner directive, 2026-12-10).
- CC0 Poly Haven props, ambientCG photo textures and a world-projected baked shell; R2 material/lighting pass applied.
- Six rule entities (Roll-Caller, Proxy, Invigilator, Monitor, Warden, Mess Count), each with tells and recovery.
- Accessibility: sound captions, subtitle size, high contrast, reduced flicker (saved settings).

## 2. Verified state (executed 2026-12-11)

| Area | Evidence | Result |
|---|---|---|
| Parse / boot | headless `--quit-after 120` | no `SCRIPT ERROR` |
| Full narrative | `--autotest=full --speed=2 --mute` | **118 checks, 0 failed** at High, Medium and Low |
| Chapter 3 | `--autotest=ch3 --mute` | **28 / 0** |
| Chapter 4 | `--autotest=ch4 --mute` | **23 / 0** |
| Chapter 5 | `--autotest=ch5 --mute` | **17 / 0** |
| Endings A–F | `--autotest=endings --mute` | **15 / 0** |
| Endpoint routes | `route1, route3–route7 --mute` | **11–40 checks each / 0 failed** |
| Hints/accessibility | `--autotest=hints --mute` | **20 / 0** |
| Layout/720 px/touch targets | `--autotest=layout --mute` | **23 / 0** |
| Touch controls | `--autotest=touch --touch --mute` | **21 / 0** |
| Relaunch/Continue | checkpoint + `--autotest=relaunch --expect_level=b1 "--expect=WARP TESTER"` | **4 / 0** |
| Linux export | `tools/build.sh all`; exported binary full-suite smoke | **117 / 0** (boot-tap prompt already acknowledged); exit 0 |
| Web export | `tools/build.sh all` | `index.html/pck/wasm` produced |
| Android export | `tools/build.sh all` | debug APK produced |
| No voice in builds | `strings index.pck` / Linux binary / APK for `audio/voice` | **0 hits** |
| Six entities + skinned animation | `--autotest=entities --mute` | **30 / 0** |
| Accessibility + graphics profile | `--autotest=access --mute` | **18 / 0** |
| Art review + budget | `--autotest=look --mute` | **18 views (19 checks), all < 150k tris / < 300 calls**; `VISUAL_QUALITY_REPORT.md` |
| Baked light | `--autotest=bake --mute` | **7 checks / 0** (6 levels saved, boot check) |
| Licence gate | `tools/licence_gate.py` | **162 shipped, 0 unregistered, 0 broken refs, 0 voice** |
| Asset audit | `tools/asset_audit.py` | **49 models, 39 textures, 0 problems** |

Full per-check evidence and commands are in `TEST_REPORT.md`, `REGRESSION_REPORT.md` and `PERFORMANCE_REPORT.md`.

## 3. Work completed in R1–R5

1. **R1 — asset pipeline** — `tools/licence_gate.py`, `tools/asset_audit.py` and `tools/prepare_maps.sh`; 20 CC0 normal/roughness maps registered; both gates run inside `tools/build.sh` and fail the export on a violation.
2. **R2 — environment art** — world-projected normal/roughness + relief/specular in `baked.gdshader`, `LIGHT_GAIN` 1.35, filmic exposure 1.12/white 1.4, glow, fog 0.014, ambient 0.62; detail props; batched glass, mullions, rails and door pulls; real guard-cabin window with merged walls; rain moved outside the canopy.
3. **R3 — animation** — `idle_figure.gd` animates the segmented parts directly: breathing, scan, writing hand, player-tracking head and a host-driven walk cycle; it never writes the root transform, which fixed the warden's patrol facing. `Kit.live()` returns the node; `Kit.shell_boxes()` merges static walls.
4. **R4 — entities** — Roll-Caller, Proxy, Invigilator, Monitor, Warden and Mess Count with visible/audible tells, bounded consequences and live recovery; `--autotest=entities` 27/27.
5. **R5 — accessibility** — 16 sound captions with anti-spam, subtitle sizes 31/34/41 px, high-contrast backing, reduced flicker (3 → 1), dynamic caption placement; settings persist in `user://save.cfg`; `--autotest=access` 17/17.
6. **R0 fixes retained** — split photo flags, forced-anomaly ramp bound (571 s → 180 s), chase rules, roll-call mode restore, voice removal/archiving, mullion batching (portico 303 → 297–298 calls).
7. **Builds** — Linux, Web and Android rebuilt from the final tree with the gates first; `strings` finds 0 `audio/voice` in all three artifacts.
8. **Documentation** — this `development/` set updated with executed evidence and explicit classifications.

## 4. Known gaps / open work

| Item | Status | Notes |
|---|---|---|
| R1 asset audit & licensed environment/character sourcing | **VERIFIED COMPLETE** | licence gate + audit in `tools/`, both run inside `build.sh`; 20 CC0 normal/roughness maps registered. |
| Rule-based entities (Roll-Caller, Mess Count, Monitor, Warden, Invigilator, Proxy) | **VERIFIED COMPLETE** | six distinct rules, tell/recovery, 30/30 tests; `ENTITY_DESIGN.md`, `ENTITY_AI_SPECIFICATION.md`. |
| Unique production character model per entity | **VERIFIED COMPLETE** | eight authored Blender characters; Warden/Invigilator/Kavin skinned (17 bones, 7 clips, crossfade + head track), Guard/Roll-Caller/Mess Count/students static posed bakes. |
| R5 captions/accessibility | **VERIFIED COMPLETE** | 18/18 `access` checks; settings persisted. |
| Ending G | **NOT STARTED (by decision)** | Explicitly deferred to a later expansion; must not be implemented during stabilisation. |
| Global lighting contrast / corridor rhythm / glass | **VERIFIED COMPLETE** | ambient 0.40, `LIGHT_GAIN` 1.38, exposure 1.12, fog 0.016, brighter 101 practicals, one authored dead batten in the corridor, glass cached per tint with fresnel 0.55; re-baked, `look` 19/19, before/after in `VISUAL_QUALITY_REPORT.md`. |
| Graphics profiles (Auto/High/Medium/Low) | **INCOMPLETE** | persisted + live apply of render scale/MSAA/glow/fog/exposure and `access` test pass; per-tier density controls (light cap, particles, LOD) outstanding. |
| Android on-device run | **NOT TESTED** | Debug APK builds; no device/emulator was available. |
| Web browser/audio run | **NOT TESTED** | Export produced; not exercised in a browser in this pass. |
| 2020 mid-range phone 30 FPS | **NOT TESTED** | Desktop Compatibility measurements only. |
| Voice licence entry in `CREDITS.md` | **SUPERSEDED** | Voice clips retired; attribution no longer required for shipped builds. A dated note is appended to `CREDITS.md`. |
| Owner-authored `HANDOFF.md` voice sections | **HISTORICAL** | Left untouched; the current policy is recorded in `DECISIONS.md` and `AUDIO_ASSET_REGISTER.md`. |

## 5. Invariants that must not be broken

- No commits, resets, rebases, pushes or other Git-state changes.
- No edits outside `~/games/last-attendance/` except read-only checkpoints and `/tmp/opencode`.
- `DESIGN_V2.md` outranks every inferred decision.
- Psychological ambiguity is preserved; no generic monster, no jump-scare chain, no definitive explanation.
- Six endings must remain independently reachable and testable.
- Dialogue stays subtitle-only; no TTS or recorded speech may be reintroduced.
- The player's typed name is displayed, never spoken.
- Autosave/checkpoint data must remain forward-compatible (deep merge).
- `chase_active == false` before `finish_rollcall()`.
- `GameState.s.photo_taken` is legacy only; use `arjun_photo_taken` / `cctv_photo_taken`.

## 6. Next action

1. Portico wet specular, ceiling/stair/rain/window detail (E-06/E-10/E-12/E-16/E-18).
2. Complete per-tier profile density controls (dynamic-light cap, rain count, visibility ranges).
3. Rebuild Linux/Web/Android from the final tree; refresh the release evidence.
4. Run the Android debug APK on a physical low-end device; record FPS/heap/load times (no device here → NOT TESTED).
5. Run the Web build in a browser: WASM load, audio unlock, save persistence, touch (no browser automation here → NOT TESTED).
6. Obtain the owner keystore and export a release-signed APK/AAB (BLOCKED).
7. Keep the licence gate + asset audit + full/entities/access/look suites green after every change.
