# FILE-LEVEL IMPLEMENTATION PLAN — LAST-ATTENDANCE PRODUCTION EXPANSION

**Baseline:** HEAD `712fc1a`, working tree uncommitted.
**Line ranges verified:** 2026-12-12 against the checked-out files (re-run `grep -n` before any further edit).
**Status:** VERIFIED COMPLETE / INCOMPLETE / BLOCKED / NOT TESTED.

Every record below names the file, the exact functions and current line numbers, what changed, and the
executed evidence that proves it. Nothing is marked complete because a node or symbol exists.

---

## B-01 — Global architectural trim (skirting, dado, cornice, architraves)

| Field | Value |
|---|---|
| Task ID | B-01 |
| File | `scripts/kit.gd` |
| Current functions | `_wall()` 347–386; `_trim_boxes()` 388–400; `_wall_mesh()` 401–452; `bake()` 759–802 |
| Implemented | Every wall segment and door gap is recorded in `_wall()`; trim boxes are generated per segment and merged into that wall's single mesh; trim kind is tagged in UV2.x (1 skirting, 2 dado, 3 cornice, 4 architrave) and painted by the surface shader |
| Outcome | Zero extra draw calls for trim; 100 mm skirting, split-wall dado, 60 mm cornice, 70 mm door architraves |
| Evidence | `look` corridor/lobby/101/rollcall screenshots; full suite 118/118; portico 278 calls |
| Status | VERIFIED COMPLETE |

---

## B-02 — Surface shader v3 (multi-scale, damp, wear, joints, wet)

| Field | Value |
|---|---|
| Task ID | B-02 |
| File | `shaders/baked.gdshader` (259 lines, whole file) |
| Implemented | hash/value-noise/fbm; macro + micro albedo blend; vertical grime; damp bleed near the floor; sparse paint chips revealing plaster (bug-fixed from blotchy "camouflage"); panel seams; floor joint grid; edge scuffs; wet mask driving sheen; ceiling stain/tile variation; UV2 trim painting; baked vertex light retained |
| Removed | all temporary `debug_mode` code and its uniforms (shader and `kit.gd`) |
| Evidence | `r6_look31` all 18 views reviewed; no shader errors; look suite 19/19 |
| Status | VERIFIED COMPLETE |

---

## B-03 — Forecourt expansion (G-FORECOURT)

| Field | Value |
|---|---|
| Task ID | B-03 |
| File | `scripts/levels/level_g.gd` |
| Current functions | `_portico()` 108–265; `_front_facade()` 266–340; `_forecourt()` 341–445 |
| Implemented | 28 × 26 m slab; side walls + chained gate wall; asphalt driveway, grass verges, kerbs, drain, puddles; two street lamps; gate sign; bike rack, dumpster, tree silhouettes; upper-storey front facade with six window bays, two lit panes, cornice/parapet/pilasters; rain emitter moved beyond the canopy (z ≈ 17.5) |
| Preserved | spawns, register trigger, turnstile, all chapter flags |
| Evidence | `look_grounds`, `look_gate`, `look_portico`; full suite 118/118; bake g=87 meshes |
| Status | VERIFIED COMPLETE |

---

## B-04 — Panelled door leaves

| Field | Value |
|---|---|
| Task ID | B-04 |
| File | `scripts/levels/level.gd` |
| Current function | `swing_door()` 388–407 |
| Implemented | Authored Blender leaf (`door_leaf.glb` / `door_leaf_green.glb`, 4-panel, mouldings, lever, kick plate) under the original pivot; width-scaled for odd openings; original collider, handle, tween, door IDs and `set_door()` contract unchanged |
| Evidence | full suite walks every door; `ch5` chase doors; no collision regressions |
| Status | VERIFIED COMPLETE |

---

## B-05 — Look/evidence viewpoints

| Field | Value |
|---|---|
| Task ID | B-05 |
| File | `scripts/autotest.gd` |
| Current function | `_run_look()` 2348–2385 (18-view table at 2349–2368) |
| Implemented | Reframed `f1_to_101` and `hub_glass`; added `grounds`, `gate`, `canteen`, `pa_room`, `stair`, `warden`, `invigilator`; per-view budget assertion retained |
| Evidence | `--autotest=look` 19/19 PASS (`r6_look31.json`) |
| Status | VERIFIED COMPLETE |

---

## C-01 — Production character generator (Blender)

| Field | Value |
|---|---|
| Task ID | C-01 |
| New file | `tools/blender/characters.py` (549 lines) |
| New assets | `char_warden`, `char_invigilator`, `char_guard`, `char_rollcaller`, `char_mess_count`, `char_kavin`, `char_student_sit`, `char_student_stand` (`.glb`) |
| Blender sources | `assets/source/blender/characters/*.blend` (8) |
| Implemented | Lofted torso, joint-sphere limbs, detailed head/hands/shoes, clothing; 17-bone armature + deterministic weights for the three hero characters; actions idle/walk/scan/still/sit/hunch/write; background cast exported as single static posed surfaces (no rig) |
| Measured | 5,264–5,952 tris per character; hero GLBs carry `skins=1` and 7 clips |
| Evidence | `development/CHARACTER_PRODUCTION_REGISTER.md`; `look_warden` / `look_invigilator`; entity suite asserts armature + clip list |
| Status | VERIFIED COMPLETE |

---

## C-02 — Skinned figure runtime

| Field | Value |
|---|---|
| Task ID | C-02 |
| New file | `scripts/skinned_figure.gd` (102 lines) |
| Existing file | `scripts/kit.gd` `live()` 684–705 |
| Implemented | Detects `AnimationPlayer` on the instantiated figure and attaches `skinned_figure.gd`, else the legacy `idle_figure.gd`; exposes `stride`, `tracked`, `kind`; crossfades idle ⇄ walk; clamps/smooths head and neck tracking and **composes it with the clip's animated base pose**; never writes the root transform; blob contact shadow added in `prop()` → `_blob_shadow()` 590–618 |
| Evidence | `--autotest=entities` 30/30 (armature, walk blend, settle to idle); `look_warden` frames show blended motion + grounded shadow |
| Status | VERIFIED COMPLETE |

---

## C-03 — Warden visual replacement

| Field | Value |
|---|---|
| Task ID | C-03 |
| Files | `scripts/levels/level_g.gd` `_lobby()` (warden block 468–475); `scripts/entities/warden.gd` `_patrol()` |
| Implemented | `char_warden` replaces the primitive; torch node, `configure()` waypoints and the `Idle`/`stride` contract preserved |
| Evidence | entity suite 30/30; `look_warden` screenshot |
| Status | VERIFIED COMPLETE |

---

## C-04 — Invigilator visual replacement

| Field | Value |
|---|---|
| Task ID | C-04 |
| File | `scripts/levels/level_f1.gd` |
| Current functions | `_room101()` 192–262; invigilator 245–248; visibility 78–79 |
| Implemented | `char_invigilator` at the dais, `kit.live(inv, "watch", 0.5, player)` so the head tracks the player; visibility still tied to `rollcall_active`; monobloc chair moved off the teacher's desk |
| Evidence | `look_invigilator` screenshot; full Ch5 route pass |
| Status | VERIFIED COMPLETE |

---

## C-05 — Guard / Mess Count / Roll-Caller / Kavin visuals

| Field | Value |
|---|---|
| Task ID | C-05 |
| Files | `level_g.gd` guard 223 / canteen 572–660; `level_f1.gd` dais 249–252 and silhouettes 230–244; `level_stair.gd` 49–50 |
| Implemented | `char_guard` (seated writing bake), `char_mess_count` (hunched bake), `char_rollcaller` (still, head-down bake), `char_kavin` (skinned, head-tracking echo), `char_student_sit` foreground rows; all entity rules and flags unchanged |
| Evidence | `look_guard_cabin`, `look_canteen`, `look_rollcall`, `look_stair`; entities 30/30 |
| Status | VERIFIED COMPLETE |

---

## E-01 — Lighting and atmosphere rebalance

| Field | Value |
|---|---|
| Task ID | E-01 |
| Files | `scripts/levels/level.gd` env 52–71; `scripts/kit.gd` `LIGHT_GAIN` 16, `set_light_level()` 533–551; level lamps |
| Implemented | Filmic tonemap; ambient **0.62 → 0.40** (`env` 57, `set_light_level()` 175–178); `LIGHT_GAIN` **1.35 → 1.38**; exposure 1.12, fog 0.016; screen-space vignette (`_vignette()` 83–105, one layer-1 quad below the UI); classroom 101 practicals raised 0.95/0.95/0.90 → 1.25/1.20/1.15 (`level_f1.gd` 227–229); corridor gets three working tubes plus one **dead fitting** (`kit.dead_fixture()` 488, used at `level_f1.gd` 174–179); glass material cached per tint with fresnel rim 0.55 (`level.gd` 210–232) |
| Not done | Wet-sheen practical pass on the portico is partial (street/gate practicals exist) |
| Evidence | `--autotest=bake` 7/7 after the new values; `look` 19/19 (`r6_look38.json`); before/after pairs in `VISUAL_QUALITY_REPORT.md` §1 |
| Status | VERIFIED COMPLETE (with portico wet sheen noted partial) |

---

## F-01 — Quality profiles

| Field | Value |
|---|---|
| Task ID | F-01 |
| Files | `scripts/game_state.gd` 108; `set_quality()` 244–251; load 277–279; save 202, 239. `scripts/levels/level.gd` `quality_tier()` 122–131, `apply_quality()` 133–166. `scripts/audio_panel.gd` graphics row 143–169; `graphics_buttons` 23 |
| Implemented | Persisted `auto` / `high` / `medium` / `low`; Auto = Medium on Web/mobile, High on desktop; live apply (3D render scale, MSAA, glow, fog, exposure); settings-panel segmented control; `--quality=` command-line override |
| Not done | Dynamic-light cap, rain particle count, visibility ranges, character LOD distance (no LOD chain shipped yet) |
| Evidence | `--autotest=access` 18/18 incl. "graphics profile is selected and saved"; `--quality=low` look run 19/19 (portico 278 calls); measured matrix in `PERFORMANCE_REPORT.md` §5 |
| Status | INCOMPLETE (core profiles verified; per-tier density controls outstanding) |

---

## Verification commands

```bash
cd ~/games/last-attendance
XDG_CONFIG_HOME=~/apps/godot/config ~/apps/godot/godot --headless --path . --import
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=bake --mute
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=look --mute --shots=/tmp/opencode/prod_look
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=full --speed=2 --mute
# then entities, ch3/4/5, endings, routes, hints, layout, touch, relaunch, access
```

**Status key:** VERIFIED COMPLETE / INCOMPLETE / BLOCKED / NOT TESTED. Line ranges must be re-read
before each edit; never trust a stale number.
