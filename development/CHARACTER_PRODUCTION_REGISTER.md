# CHARACTER PRODUCTION REGISTER — LAST-ATTENDANCE

**Date:** 2026-12-12 (updated after Phase B character integration)
**Status vocabulary:** VERIFIED COMPLETE / INCOMPLETE / BLOCKED / NOT TESTED

Production pipeline: Blender 5.2.2 headless (`tools/blender/characters.py`), glTF/GLB interchange,
`.blend` sources in `assets/source/blender/characters/`, runtime driver `scripts/skinned_figure.gd`.

Two production classes exist:

* **Skinned (hero) characters** — one armature, weighted mesh, baked action clips, blended idle ⇄ walk
  at runtime, optional clamped/smoothed head tracking that *composes* with the animated base pose.
* **Static background characters** — the posed mesh is baked into a single static surface (no armature,
  no animation) to save rigs, clips and draw calls. They are still authored meshes, not primitives.

| ID | Character / entity | Runtime host | Asset (GLB) | Class | Rig | Clips | Measured tris | Blender source | Integration | Verified by | Status |
|---|---|---|---|---|---|---|---|---|---|---|---|
| CH-01 | Warden | `LevelG` / `WardenEntity` | `char_warden.glb` | skinned | 17-bone humanoid | idle, walk, scan, still, sit, hunch, write | 5,748 | `assets/source/blender/characters/char_warden.blend` | `LevelG` warden + `skinned_figure.gd` | `--autotest=entities` (armature + idle⇄walk blend), `look_warden.png` | VERIFIED COMPLETE |
| CH-02 | Invigilator | `LevelF1` room 101 | `char_invigilator.glb` | skinned | 17-bone humanoid | idle, walk, scan, still, sit, hunch, write | 5,952 | `.../char_invigilator.blend` | `LevelF1` invigilator + `skinned_figure.gd` (`watch`, head-track player) | `look_invigilator.png` | VERIFIED COMPLETE |
| CH-03 | Guard | `LevelG` guard cabin | `char_guard.glb` | static bake (seated writing pose) | none | — | 5,640 | `.../char_guard.blend` | cabin guard node | `look_guard_cabin.png` | VERIFIED COMPLETE |
| CH-04 | Roll-Caller | `LevelF1` dais / story roll call | `char_rollcaller.glb` | static bake (still, head-down at register) | none | — | 5,784 | `.../char_rollcaller.blend` | dais node, revealed with `rollcall_active` | `look_rollcall.png` | VERIFIED COMPLETE |
| CH-05 | Mess Count | `LevelG` canteen / `MessCountEntity` | `char_mess_count.glb` | static bake (hunched rest pose) | none | — | 5,264 | `.../char_mess_count.blend` | canteen figure node | `look_canteen.png`, `look_warden.png` | VERIFIED COMPLETE |
| CH-06 | Monitor | `LevelG` PA room / `MonitorEntity` | `prop_cctv_housing.glb` | mechanical prop | none | — | ≤ 800 | `.../prop_cctv_housing.blend` | `monitor.gd` yaw/tilt | `look_pa_room.png`, `entities` | VERIFIED COMPLETE |
| CH-07 | Proxy | story / UI motif | none (signature motif only) | — | — | — | — | — | — | by design, no body | NOT APPLICABLE (decision D-021) |
| CH-08 | Kavin echo | `LevelStair` | `char_kavin.glb` | skinned | 17-bone humanoid | idle, walk, scan, still, sit, hunch, write | 5,460 | `.../char_kavin.blend` | stair echo node, `watch` head-track player | `look_stair.png` | VERIFIED COMPLETE |
| CH-09 | Background students | `LevelF1` 101, canteen | `char_student_sit.glb` / `char_student_stand.glb` | static bake (seated / standing) | none | — | 5,460 each | `.../char_student_sit.blend`, `.../char_student_stand.blend` | rows in 101, canteen seats, mirror avatar | `look_rollcall.png`, `look_canteen.png` | VERIFIED COMPLETE |
| CH-10 | Mirror avatar | `LevelF1` washroom | `char_student_stand.glb` | static bake | none | — | 5,460 | shared | mirror viewport, tinted copy | `access`/`look` suite | VERIFIED COMPLETE |

## Evidence log

| Date | Step | Result |
|---|---|---|
| 2026-12-11 | Blender 5.2.2 headless export test | PASS (cube GLB) |
| 2026-12-11 | Baseline character screenshots | `development/evidence/baseline-2026-12-11/look_records.png`, `look_rollcall.png`, `look_guard_cabin.png` |
| 2026-12-11 | `tools/blender/characters.py` authored, 8 characters exported | 8 `.blend` + 8 GLB, static bakes for background cast |
| 2026-12-12 | Entity close-up look views added (`look_warden`, `look_invigilator`) | `--autotest=look` 19/19 PASS |
| 2026-12-12 | Skinned armature + idle⇄walk blend asserted in the entity suite | `--autotest=entities` 30/30 PASS |
| 2026-12-12 | Head tracking composes with clip base pose | `scripts/skinned_figure.gd` `_track_head()`; no anim freeze |
| 2026-12-12 | Cheap blob contact shadow under every character prop | `scripts/kit.gd` `_blob_shadow()` |

## Acceptance gate (per character)

- [x] `.blend` saved, reproducible (`tools/blender/characters.py`)
- [x] `.glb` exports, opens, correct scale/orientation (all 8 load in `look`/`gallery`)
- [x] hero characters: one armature, weighted vertices (Warden, Invigilator, Kavin)
- [x] actions present in Godot (`AnimationPlayer` clip list enumerated in `_ready`)
- [x] integrated under existing host, host AI still passes (`entities` 30/30)
- [x] in-game close-up screenshot (Warden, Invigilator; others in scene views)
- [x] manifest + licence register updated (CC0 / original procedural)
- [x] no root-motion conflict (host owns transform; driver never writes it)
