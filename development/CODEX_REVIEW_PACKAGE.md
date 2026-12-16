# CODEX REVIEW PACKAGE — LAST-ATTENDANCE

**Prepared:** 2026-12-11
**Review target:** R0–R5 delivery (working tree, uncommitted; R6 partially blocked)
**Baseline for diff:** Git `712fc1a` / read-only snapshot `~/games/last-attendance-checkpoints/base-source/`
**Review posture:** read-only analysis; do not commit, reset or push.

---

## 1. What changed

| Area | Files | Summary |
|---|---|---|
| Story | `scripts/story.gd` | T22–T29, endings A–F, chase, roll call, anomaly-10 ramp guard |
| State | `scripts/game_state.gd` | Ch4/5 defaults, item titles, signing helpers, deep-merge load, split photo flags |
| Level B1 | `scripts/levels/level_b1.gd` | Records, guard, register, generator, torch, clipboard, service stair |
| Level G | `scripts/levels/level_g.gd` | PA/CCTV room, spawns, Stair B, PA door, MultiMesh mullions |
| Level F1 | `scripts/levels/level_f1.gd` | `room101_ch5`, roll-call silhouettes |
| Map | `scripts/map_view.gd` | MAP_4, `YOU ARE HERE`/`EXIT`/`STAIR B` |
| UI | `scripts/ui.gd` | Register signing, roll-call hold, exit hub, six ending screens, viewers |
| Main | `scripts/main.gd` | `Mode.ENDING`, hub/rollcall/ending wiring, mode guards |
| Dialogue | `scripts/dialogue.gd`, `data/dialogue/*.json` | subtitle-only, 67 `audio` keys stripped |
| Audio | `scripts/audio_director.gd`, `scripts/audio_panel.gd` | voice no-op, muted Voice bus, no Voice slider, real mute |
| Tests | `scripts/autotest.gd` | ch4/ch5/endings/hub modes, `--mute` fix, hints test timers, voice asserts |
| Tools | `tools/make_voices.py` | refuses to run (deprecated) |
| Docs | `development/**` | full R0 documentation set |

No owner-authored design/spec files were overwritten. `CREDITS.md` receives only a dated note about retired voices.

## 2. Highest-value review targets (in order)

1. **Ending gating** — `story.gd` `ending_A..F`, `hub_choice`, `t29_hub`. Confirm each is reachable only under its stated conditions and that F cannot be granted by the CCTV photo.
2. **Photo state** — `game_state.gd` defaults and `story.gd` photo collection. Confirm `arjun_photo_taken`, `cctv_photo_taken` and legacy `photo_taken` never collapse.
3. **Chase lifecycle** — `story.t27_chase`, `_update_chase`, `chase_caught`, `end_chase`, `on_level_ready("g")`, `finish_rollcall`. Confirm no soft-lock and no escape-by-entering-G.
4. **Loop fairness** — `roll_anomaly` ramp guard; confirm the fail-ramp contract still holds and the Arjun photo remains available while coping.
5. **Voice removal** — `dialogue.gd`, `audio_director.gd`, `audio_panel.gd`; confirm nothing can route audio to the Voice bus and no legacy JSON key is read.
6. **Save/load** — `game_state.load/save`, checkpoint merge; confirm old saves lacking new fields load and do not gain endings.
7. **Test harness** — `autotest.gd` `--mute`, `_check_audio_settings`, `_run_hints`, warp fixtures. Confirm the fixes test production behaviour rather than bypassing it.
8. **Performance change** — `level_g.gd` mullion MultiMesh; confirm no collision gap and no visual regression.

## 3. Selected source anchors

| Behaviour | Anchor |
|---|---|
| Ending F auto at hub | `story.gd` `t29_hub()` / `ending_F()` |
| Ending priority | `story.gd` `hub_choice()` |
| Photo split | `game_state.gd` defaults; `story.gd` `t24_print()` / photo collect |
| Anomaly guarantee + ramp | `story.gd` `roll_anomaly()` |
| Chase start | `story.gd` `t27_chase()` |
| Chase caught | `story.gd` `chase_caught()` |
| Chase end | `story.gd` `end_chase()` |
| Roll call finish/mode | `story.gd` `finish_rollcall()` |
| Voice no-op | `audio_director.gd` `play_voice()` / `_silence_voice_bus()` |
| Subtitle timing | `dialogue.gd` `_run()` |
| Mullion batch | `level_g.gd` `_portico()` |

## 4. How to verify

```bash
cd ~/games/last-attendance
export XDG_CONFIG_HOME=~/apps/godot/config

# parse
~/apps/godot/godot --headless --path . --quit-after 120

# strongest single signal
DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=full --speed=2 --mute

# endings (real conditions, negative cases)
DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=endings --mute

# chapters
for m in ch3 ch4 ch5; do DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=$m --mute; done

# routes (route4 is the fairness canary)
for m in route1 route3 route4 route5 route6 route7; do DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=$m --mute; done
```

Expected: 118/118 full; 15/15 endings; 28/23/17 chapters; all routes 0 failed.

## 5. Review questions

1. Is any ending reachable by a state combination the narrative does not justify?
2. Can the player lose the run irrecoverably (chase, loop, menus, save)?
3. Does the fail ramp still tell the truth ("only obvious anomalies") after the photo guard?
4. Is there any path that plays spoken audio or re-enables the Voice bus?
5. Do old saves load without gaining a photo, signature or ending?
6. Is the portico mullion MultiMesh collision-equivalent to the previous eight boxes?
7. Are the test-mode shortcuts (`force_ending`, `forced_anomaly`, warp fixtures) confined to tests?
8. Does any "fix" only relax a test threshold instead of correcting behaviour? (Two thresholds were changed only where the old number was demonstrably wrong; see D-015/D-019.)

## 6. Known limitations (not defects)

*Updated 2026-12-11 after R1–R5; see §12 for the delta.*

- Android/Web runtime and low-end device FPS are not tested (no device/browser here).
- R1/R2 are delivered: licensed-asset pipeline plus a material/lighting/prop upgrade of the procedural
  shell (D-020). No imported modular environment replaced the architecture.
- R4 Direction C entities are implemented (six, 27/27 checks).
- Unique skinned character meshes are not produced; the segmented rig is animated per part (D-025).
- Ending G is intentionally absent.
- Android release signing is an owner dependency (debug APK only).

## 7. Files safe to ignore for narrative review

`development/*` (documentation), `build/*` (generated), `.godot/*` (import cache), `audio/*` (no dialogue content), `assets/*` (art).


---

## 12. R1–R5 delta (2026-12-11)

| Area | Files | Summary |
|---|---|---|
| Entity framework | `scripts/entities/rule_entity.gd`, `entity_director.gd` | tell → consequence → recovery contract, cone/LOS helpers, director tick/reset |
| Six entities | `scripts/entities/{roll_caller,proxy,invigilator,monitor,warden,mess_count}.gd` | six distinct rules; no health, no instant death; Story-owned vs scene-owned split |
| Entity integration | `scripts/story.gd`, `scripts/levels/level_g.gd`, `level_f1.gd` | roll-call validation, proxy refusals, invigilator noise; warden patrol + torch; monitor cone + LED; mess table/trays/silhouette |
| State | `scripts/game_state.gd` | `infractions`, `reseated`, `cctv_motion`, `mess_count_bad`, `proxy_denied`; `captions`, `subtitle_scale`, `high_contrast`, `accessibility_changed`, `save_accessibility()` |
| Animation | `scripts/idle_figure.gd`, `scripts/kit.gd` | per-part rig, `walk`/`watch`/`guard` kinds, `Kit.live()` returns the node; `Kit.shell_boxes()` merges static walls into one draw call |
| Art | `shaders/baked.gdshader`, `scripts/kit.gd`, `scripts/levels/*.gd` | normal/roughness/relief, `LIGHT_GAIN` 1.35, detail props, batched glass/mullions/rails/pulls, real guard-cabin window, rain moved outside the canopy |
| UI/a11y | `scripts/ui.gd`, `scripts/audio_panel.gd`, `scripts/audio_director.gd` | caption line + dynamic placement, size/contrast/flicker controls, 16 cue captions with 0.9 s anti-spam |
| Tools | `tools/licence_gate.py`, `tools/asset_audit.py`, `tools/prepare_maps.sh`, `tools/build.sh` | gates run before export; derived maps reproducible |
| Tests | `scripts/autotest.gd` | `--autotest=entities` (27), `--autotest=access` (17), `look` viewpoints + budget, cabin view reframed |

### Reviewer focus

1. `rule_entity.gd` / `entity_director.gd`: is the tell/consequence separation enforced for every entity?
2. `story.gd` roll-call path: can any input skip a name or soft-lock the roll call? (Silence/reseat must resume the same name.)
3. `game_state.gd`: do the new flags survive save/load and deep merge without changing chapter logic?
4. `idle_figure.gd`: does it ever write the root transform (it must not, or the warden's facing breaks)?
5. `ui.gd` caption placement: can a caption cover a subtitle at the Large text size?
6. `level_g.gd` cabin: collision still blocks entry; portico stays < 300 draw calls.
7. `audio_director.play_sfx`: the caption hook must not double-count or block playback.

### Known non-blocking gaps

- Entity models reuse the authored segmented figures/silhouettes; no unique skinned mesh per entity (documented in `ANIMATION_REGISTER.md` §5).
- No real-time shadows; baked lighting only (engine/compat decision).
- Android/Web runtime matrices and release signing remain blocked (no device/browser/keystore).
