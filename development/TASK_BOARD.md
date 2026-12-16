# TASK BOARD — LAST-ATTENDANCE

**As of:** 2026-12-11
**Source of truth for priority:** `MASTER_PLAN.md` (R0–R6).
**WIP limit:** one active implementation stream at a time; QA may run in parallel.

---

## DONE (R0)

| ID | Task | Owner | Evidence |
|---|---|---|---|
| R0-01 | Baseline inventory, read owner docs, snapshot source read-only | agent | `git archive` at `~/games/last-attendance-checkpoints/base-source/` |
| R0-02 | Complete Chapter 4 (Records/register/generator/PA room/MAP_4) | agent | `--autotest=ch4` 23/23 |
| R0-03 | Complete Chapter 5 (roll call/chase/hub) | agent | `--autotest=ch5` 17/17 |
| R0-04 | Endings A–F, priority and negative eligibility | agent | `--autotest=endings` 15/15 |
| R0-05 | Split Arjun photo and CCTV photo state | agent | ch4 asserts both flags separately |
| R0-06 | Guarantee Arjun photo anomaly without granting F | agent | loop test + ch4/endings |
| R0-07 | Chase: level arrival does not end it; glass doors/Stair B do | agent | `--autotest=ch5`, `endings` |
| R0-08 | Roll call returns mode to PLAY before chase | agent | ch5 rerun green |
| R0-09 | Fix forced-medium anomaly conflict with fail ramp | agent | route4 571 s → 180 s |
| R0-10 | Remove all spoken voice playback | agent | dialogue/AudioDirector/UI/tools; builds contain 0 `audio/voice` |
| R0-11 | Archive voice assets outside the project | agent | `voice-archive-2026-12-10/` (46 OGG) |
| R0-12 | Remove Voice slider, keep subtitles/captions | agent | `--autotest=layout` 23/23 |
| R0-13 | Fix `--mute` to actually mute Master | agent | layout/hints/full muted runs |
| R0-14 | Repair hints chase test (timers) | agent | `--autotest=hints` 20/20 |
| R0-15 | Portico draw calls under phone budget | agent | 303 → 297 |
| R0-16 | Full regression suite | agent | 118/118 |
| R0-17 | Route regression (1,3,4,5,6,7) | agent | all green |
| R0-18 | Touch/layout/relaunch checks | agent | 21/21, 23/23, 4/4 |
| R0-19 | Linux/Web/Android builds | agent | `tools/build.sh all` exit 0 |
| R0-20 | Documentation set | agent | `development/` |

## DONE (R1 — assets, licensing, pipeline)

| ID | Task | Evidence |
|---|---|---|
| R1-01 | Complete `ASSET_MANIFEST.md` usage audit | 118 shipped files, per-pack rows + derived maps |
| R1-02 | Complete `ASSET_LICENSE_REGISTER.md` proof links | every Poly Haven/ambientCG/Kenney entry has a source page |
| R1-03 | Placeholder priority list | P0 environment shell, P1 props, P2 decoration — all shipped asset categories covered |
| R1-04 | Blender import/prep contract | scale/pivot/collision/UV/budget rules in `MASTER_PLAN.md` §R1; enforced by `tools/asset_audit.py` |
| R1-05 | Licence gate in `tools/` | `tools/licence_gate.py` — 118 shipped, 0 unregistered, 0 broken refs, 0 voice; now runs inside `tools/build.sh` |
| R1-06 | Normal + roughness maps | `tools/prepare_maps.sh` → 20 CC0 maps, registered |
| R1-07 | Asset audit report | `tools/asset_audit.py --md development/ASSET_AUDIT_REPORT.md` (25 models, 30 textures, 0 problems) |

## DONE (R2 — environment art)

| ID | Task | Evidence |
|---|---|---|
| R2-01 | Portico + front glass hero shot | `look_portico`: 297 calls / 56,976 tris; cabin window + rain fixes |
| R2-02 | Corridor / stairwell materials | normal/roughness + relief in `baked.gdshader`; `look_f1_corridor` 283 calls |
| R2-03 | 101, PA room, basement set pieces | `look_rollcall`, `look_records`, `look_f2_corridor` reviewed |
| R2-04 | Art-direction screenshot review | `--autotest=look` 11 fixed viewpoints, contact sheet reviewed each pass |
| R2-05 | Lighting/grade pass | `LIGHT_GAIN` 1.35, exposure 1.12/white 1.4, glow, fog 0.014, ambient 0.62 |
| R2-06 | Detail props + batching | benches/bins/notices/EXIT/101 shelf/books/chart; glass, mullions, rails, door pulls, cabin walls batched |

## DONE (R3 — character art, rig, animation)

| ID | Task | Evidence |
|---|---|---|
| R3-01 | Character roster + segmented rig | `scripts/idle_figure.gd` part cache; joints verified in all 25 GLBs |
| R3-02 | Animation set | breathing/sway/glance (`stand`), scan+writing (`guard`), player-tracking head (`watch`), `walk` cycle (`stride`), `sit`, `still` |
| R3-03 | Integration | guard ×2, warden (walk), Kavin echo (track), invigilator (track); no root-transform writes |
| R3-04 | Distinct entity presentation | warden figure + torch; invigilator at the dais; monitor body + LED; mess silhouette; roll-call silhouettes; proxy/roll-caller through the panel |
| R3-05 | Animation register | `ANIMATION_REGISTER.md` |

## DONE (R4 — entity AI, encounters, tests)

| ID | Task | Evidence |
|---|---|---|
| R4-01 | Entity state machine + detection contract | `scripts/entities/rule_entity.gd`, `entity_director.gd` |
| R4-02 | Roll-Caller | `roll_caller.gd`, Story `rollcall_choice`; 7 checks |
| R4-03 | Mess Count | `mess_count.gd`, canteen table/trays/silhouette; 6 checks |
| R4-04 | Monitor | `monitor.gd`, camera cone + LED; 3 checks |
| R4-05 | Warden | `warden.gd`, patrol/torch/infractions/relocation; 4 checks |
| R4-06 | Invigilator | `invigilator.gd`, noise/re-seat/recovery; 3 checks |
| R4-07 | Proxy | `proxy.gd`, self/out/grounds refusals; 3 checks |
| R4-08 | Fairness tests | `--autotest=entities` 27/27; tell-before-consequence asserted |
| R4-09 | Entity docs | `ENTITY_DESIGN.md`, `ENTITY_AI_SPECIFICATION.md` |

## DONE (R5 — horror direction, audio, accessibility, polish)

| ID | Task | Evidence |
|---|---|---|
| R5-01 | Caption pass for non-speech cues | `AudioDirector.SFX_CAPTIONS` (16 cues), anti-spam 900 ms, skilled one-shots only |
| R5-02 | Accessibility options | captions, subtitle size 31/34/41 px, high contrast, reduced flicker; saved in `user://save.cfg` |
| R5-03 | Caption/dialogue layout | dynamic placement above the live subtitle height |
| R5-04 | Accessibility tests | `--autotest=access` 17/17 |
| R5-05 | Audio register + docs | `AUDIO_ASSET_REGISTER.md`, `ENVIRONMENT_ART_GUIDE.md`, `DECISIONS.md` D-020…D-026 |

## ACTIVE (R6 — release QA, builds, audit)

| ID | Task | State |
|---|---|---|
| R6-01 | Android device matrix / 30 FPS | NOT TESTED — no device/emulator in this environment; desktop proxy in `PERFORMANCE_REPORT.md` |
| R6-02 | Web browser matrix | NOT TESTED — no browser automation available; Web export + PCK string audit done |
| R6-03 | Release audit + packaging | Linux/Web/Android artifacts built; release Android signing blocked (no owner keystore) |
| R6-04 | Independent audits | `CODEX_REVIEW_PACKAGE.md`, `CLAUDE_RELEASE_AUDIT_PACKAGE.md` updated with R1–R6 evidence |

## BLOCKED / DEFERRED

| ID | Task | Reason |
|---|---|---|
| X-01 | Ending G | Explicitly deferred to a later expansion; not part of R0–R6 |
| R6-01a | Physical Android device test | No device/emulator available in this environment |
| R6-02a | Live browser test | No browser automation available for this pass |
| R6-03a | Release-signed Android APK/AAB | Owner keystore/password not available; debug APK only |
| — | Purchases / external publishing | Prohibited by the delivery constraints |

## DEFINITION OF DONE

- Code parses and the relevant automated mode passes.
- `--autotest=full` still 118/118.
- No voice, no unlicensed asset, no Git-state change.
- Documentation updated in the same pass.
- Evidence path recorded in `TEST_REPORT.md` or `REGRESSION_REPORT.md`.
