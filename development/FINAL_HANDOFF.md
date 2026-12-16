# FINAL HANDOFF — LAST-ATTENDANCE

**Handoff date:** 2026-12-11
**State:** R0–R5 complete and verified. Chapters 1–5, endings A–F, six rule entities with fairness
tests, asset/licence gate, R2 environment art, per-part character animation, R5 captions and
accessibility, Linux/Web/Android builds, full QA and this documentation set.
**Next phase:** R6 — device/browser matrices and release signing (see `MASTER_PLAN.md`).

> **Update 2026-12-12:** a production-expansion pass added environment detailing, authored/skinned characters, instanced props, entity close-up views and graphics profiles. Historical R1–R5 statements here remain accurate for that tree; current counts and open work are in `PROJECT_STATE.md`, `PERFORMANCE_REPORT.md` and `VISUAL_GAP_ANALYSIS.md` §8.

### What this pass added (R1–R5)

| Phase | Added | Proof |
|---|---|---|
| R1 | `tools/licence_gate.py` (118 shipped, 0 unregistered, 0 voice), `tools/asset_audit.py`, 20 CC0 normal/roughness maps | gates now run inside `tools/build.sh`; `ASSET_AUDIT_REPORT.md` |
| R2 | world-projected normal/roughness + relief in `baked.gdshader`; lighting/grade; detail props; batched glass/mullions/rails/pulls; real cabin window; rain outside | `--autotest=look` 11 views, portico 297 calls |
| R3 | per-part procedural rig (`idle_figure.gd`): breathing, scan, player-tracking head, walk cycle, writing hand; no root writes | figures in cabin, Records, stairs, 101, warden patrol |
| R4 | Roll-Caller, Proxy, Invigilator, Monitor, Warden, Mess Count with tells/recovery | `--autotest=entities` 27/27; `ENTITY_DESIGN.md`, `ENTITY_AI_SPECIFICATION.md` |
| R5 | sound captions (16 cues), subtitle size, high contrast, reduced flicker; dynamic caption placement | `--autotest=access` 17/17 |

---

## 1. Run the game

```bash
cd ~/games/last-attendance
XDG_CONFIG_HOME=~/apps/godot/config ~/apps/godot/godot --path .
```

Editor:

```bash
XDG_CONFIG_HOME=~/apps/godot/config ~/apps/godot/godot -e --path .
```

Exported Linux build:

```bash
./build/last-attendance.x86_64
```

Web build: serve `build/web/` over HTTP (not `file://`) and open `index.html`.
Android: install `build/last-attendance.apk` (debug-signed).

## 2. Controls

| Action | Keyboard / mouse | Touch |
|---|---|---|
| Move | WASD | Fixed left joystick (10 % dead zone) |
| Look | Mouse | Drag in the right look zone |
| Interact | E / left click | Tap `INTERACT` / tap the object |
| Bag | Tab / I | `BAG` |
| Pause | Esc | Pause button |
| Hint | H | Tap the "Stuck?" prompt |
| Sprint | Shift | Push the joystick to its outer edge |
| Note turn | Click the note / E | Tap the note |
| Roll call "Present" | Hold E / click 1.5 s | Hold the button 1.5 s |

Subtitles are always on. There is **no spoken voice**; all dialogue and story instructions are text.

## 3. Player-facing loop (spoiler-light)

1. Sign the late-entry register.
2. Enter, find Classroom 101, read the register, survive the blackout, punch OUT.
3. The corridor becomes the Look Again loop: notice what is wrong, turn back; eight correct passes.
4. First floor → 102 → Priya → mirror → stairs → Kavin → second floor → IDs → basement.
5. Chapter 4: Records, Departure Register, generator, PA/CCTV room; print the CCTV still; hear the playback.
6. Chapter 5: roll call in 101; answer or stay silent; survive the chase; choose the glass doors or Stair B.
7. Six endings A–F. F requires all four classmates signed out and silence at your own name.

Exact routes: `ENDING_MATRIX.md`.

## 4. Test

```bash
cd ~/games/last-attendance
export XDG_CONFIG_HOME=~/apps/godot/config

# fast regression
DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=full --speed=2 --mute \
  --report=/tmp/opencode/full.json

# chapters / endings
for m in ch3 ch4 ch5 endings; do
  DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=$m --mute
done

# UI / touch / hints / routes
DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=touch --touch --mute
DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=layout --mute
DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=hints --mute
for m in route1 route3 route4 route5 route6 route7; do
  DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=$m --mute
done
```

Do **not** add `--headless` for visual modes: screenshots await `RenderingServer.frame_post_draw`.

Final evidence: `TEST_REPORT.md`, `REGRESSION_REPORT.md`, `PERFORMANCE_REPORT.md`.

## 5. Build

```bash
cd ~/games/last-attendance
tools/build.sh all        # linux + web + android
tools/build.sh web        # one platform
```

Artifacts and hashes: `BUILD_REPORT.md`.

## 6. Project map

```
scripts/
  main.gd            level registry, modes, transitions, endings/hub/rollcall wiring
  story.gd           trigger director T01–T29, loop, chase, endings
  game_state.gd      flags, inventory, deep-merge save/load, settings, signing helpers
  dialogue.gd        subtitle-only dialogue queue (no audio)
  audio_director.gd  buses, SFX, ambience, music; Voice bus muted legacy
  ui.gd              HUD, subtitles, viewers, register, roll call, hub, endings
  hints.gd           idle hints, manual mode
  autotest.gd        QA driver (inert unless --autotest)
  kit.gd             procedural architecture, materials, props, bake cache
  levels/            6 levels + base
data/dialogue/       story.json, later.json, thoughts.json, hints.json
assets/              25 GLB models, 30 textures (10 colour + 20 normal/roughness), 2 fonts
audio/               amb, music, sfx (37 OGG; no voice)
development/         this documentation set
tools/               build, asset/audio generators, sync
DESIGN_V2.md         design source of truth
```

## 7. Critical invariants

- Never commit/reset/rebase/push or otherwise change Git state.
- Do not touch other projects or sessions.
- Owner docs and art are preserved; do not overwrite originals.
- No spoken voice, TTS or voice clips. Subtitles only.
- Preserve ambiguity; no generic monster/jump-scare chain.
- Six endings stay independently reachable and negative-tested.
- `arjun_photo_taken` ≠ `cctv_photo_taken`; legacy `photo_taken` is unread.
- `chase_active` must be false before `finish_rollcall()`.
- Entering the ground floor must not end the chase.
- Keep every tested viewpoint < 150k triangles and < 300 draw calls.

## 8. Environment notes

- Baseline snapshot: `~/games/last-attendance-checkpoints/base-source/` (read-only, 8.6 MB).
- Voice archive: `~/games/last-attendance-checkpoints/voice-archive-2026-12-10/voice/` (46 OGG, outside the project).
- Test logs from this pass: `/tmp/opencode/*.log`, reports `/tmp/opencode/*.json`.
- Another OpenCode session may run Godot for `~/games/borrowed-seconds`; leave it alone.
- A full run at `--speed=2` takes ~140 s on the dev APU.

## 9. Open items for the next owner

1. R6 Android device matrix and 30 FPS verification on real low-end hardware (NOT TESTED here).
2. R6 Web browser matrix: audio unlock, save persistence, WASM load (NOT TESTED here).
3. R6 release signing: the shipped APK is debug-signed; a release keystore/password is required (BLOCKED).
4. Optional R3 upgrade: a skinned hero character. The segmented rig already gives joint-level motion;
   a skinned re-export is an art upgrade, not a functional gap.
5. Ending G only after explicit authorisation, as an expansion.

---

## 10. Requirement status (final classification)

| Requirement | Classification | Evidence |
|---|---|---|
| R1 asset audit, manifest, licence register, pipeline | VERIFIED COMPLETE | `ASSET_MANIFEST.md`, `ASSET_LICENSE_REGISTER.md`, `licence_gate` 118/0/0/0, `asset_audit` 0 problems |
| R2 environment art transformation | VERIFIED COMPLETE | `look` 11/11 views in budget; `ENVIRONMENT_ART_GUIDE.md`; D-020 |
| R3 production character art, rigs, animation | VERIFIED COMPLETE for the authored segmented figures | `ANIMATION_REGISTER.md`, D-025; figures animated in every host |
| Unique skinned character mesh per entity | INCOMPLETE (documented, optional) | `ANIMATION_REGISTER.md` §5; not required by a test |
| R4 six distinct rule-based entities | VERIFIED COMPLETE | `entities` 27/27; `ENTITY_DESIGN.md`, `ENTITY_AI_SPECIFICATION.md` |
| Fair encounters: tell → consequence → recovery | VERIFIED COMPLETE | 27/27 asserts tell-before-consequence; D-022 |
| Horror presentation (lighting, sound, captions) | VERIFIED COMPLETE | `PERFORMANCE_REPORT.md`, `AUDIO_ASSET_REGISTER.md` §7, `access` 17/17 |
| Preserve psychological mystery / no generic monster | VERIFIED COMPLETE | entities are rules, not kills; D-003/D-022 |
| No spoken voice / TTS in source or builds | VERIFIED COMPLETE | `strings` 0 hits on Linux, PCK, APK; 46 OGG archived outside |
| Subtitles/instructions preserved | VERIFIED COMPLETE | full 118/118, layout 23/23, access 17/17 |
| R5 accessibility options persist | VERIFIED COMPLETE | `access` 17/17; `user://save.cfg` |
| Full QA + regression on final tree | VERIFIED COMPLETE | full 118/118, ch3/ch4/ch5/endings, routes 1/3/4/5/6/7, hints, layout, touch, relaunch, entities, access, look, bake |
| Linux build | VERIFIED COMPLETE | `tools/build.sh all` exit 0; 79,712,976 B |
| Web build (artifact) | VERIFIED COMPLETE | `index.html/pck/wasm` built; 0 voice strings |
| Web runtime in a real browser | NOT TESTED | no browser automation in this environment |
| Android build (debug) | VERIFIED COMPLETE | APK 33,470,940 B; 0 voice strings |
| Android runtime + low-end 30 FPS | NOT TESTED | no device/emulator here |
| Release-signed Android package | BLOCKED | owner keystore/password unavailable |
| Ending G | BLOCKED BY DECISION | explicitly deferred; not implemented |
| No Git state change / no other project touched | VERIFIED COMPLETE | HEAD still `712fc1a`; only this project edited |
