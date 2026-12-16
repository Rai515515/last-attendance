# DEVELOPMENT LOG — LAST-ATTENDANCE

Chronological record of the delivery pass. Times are local (UTC+5:30). No Git commits were made.

---

## 2026-12-08 — Baseline and specification pass

- Read the owner handoff, `DESIGN_V2.md`, the existing `development/` docs, all core scripts, levels, dialogue data and build tools.
- Confirmed engine: Godot 4.7.2.stable (`/usr/bin/godot`, `~/apps/godot/godot`).
- Confirmed project runs with the Compatibility renderer at 1280×720.
- Created a read-only baseline snapshot from `git archive HEAD` at `~/games/last-attendance-checkpoints/base-source/` (8.6 MB). Working tree was clean; branch `main`, HEAD `712fc1a`.
- Established the documentation hierarchy: owner spec > confirmed decisions > handoffs > recent records > implementation > abandoned plans > inference.
- Wrote `CHAPTER_BREAKDOWN.md`, `CHARACTER_AND_RELATIONSHIP_MATRIX.md`, `ENDING_MATRIX.md`, `ARCHITECTURE.md`, `SYSTEMS_SPECIFICATION.md`, `SAVE_LOAD_SPECIFICATION.md`.

## 2026-12-09 — Chapters 4–5, endings, state model

- Extended `game_state.gd`: item titles, Chapter 4/5 defaults, deep-merge saves, signing helpers, separate photo flags.
- Rebuilt `level_b1.gd`: Records room, guard, portable Departure Register, generator, torch, clipboard, service stair, interactables and collision.
- Extended `level_g.gd`: PA/CCTV room, monitor bank, printer, access terminal, playback console, Chapter 4/5 spawns, Stair B chain, PA door.
- Extended `level_f1.gd`: `room101_ch5` spawn and roll-call silhouettes.
- Extended `map_view.gd`: MAP_4 blank page; `describe()` now includes `YOU ARE HERE`, `EXIT`, `STAIR B`.
- Extended `ui.gd`: Departure Register signing, roll-call hold panel, exit hub, six ending screens, CCTV/access/playback viewers.
- Extended `main.gd`: `Mode.ENDING`, roll-call/hub/ending wiring, modal guards, mode restoration.
- Extended `story.gd`: T22–T29, endings A–F, chase updates, level-arrival objectives, photo guarantee, roll-call flow.
- Wrote the full Chapter 4/5 dialogue events in `data/dialogue/later.json` (still carried voice references at this point).
- Fixed roll call leaving `Main.mode == VIEWING`; the chase timer now runs.
- Fixed the chase ending on level entry; the glass-door interaction ends it, Stair B gives Ending D during the chase.
- `--autotest=endings` reached 15/15 (all six endings and negative eligibility cases).

## 2026-12-10 — Stabilisation, voice removal, QA, builds

### Voice policy change (owner directive)

- Removed voice stream loading/playback from `scripts/dialogue.gd`; reading time is now text-based.
- `AudioDirector.play_voice()` and `stop_voice()` are no-ops; the Voice bus is force-muted; no audio is ever routed to it; music ducking removed.
- Audio panel reduced to Music + SFX; no Voice slider.
- Stripped all 67 `"audio"` keys from `data/dialogue/*.json` with a verified JSON rewrite.
- Archived 46 voice OGGs (and `.import` files) to `~/games/last-attendance-checkpoints/voice-archive-2026-12-10/voice/`.
- `tools/make_voices.py` now refuses to run and explains the policy.
- Added regression asserts: no dialogue history entry has `audio_played`; the Voice bus is muted; the Voice bus carried no sound during the full run.

### Test harness fixes

- `--mute` now calls `AudioDirector.set_mute_all(true, false)` instead of only setting a flag, so automated runs are actually silent.
- The layout audio test clears the temporary mute before checking user defaults and restores state afterwards.
- The hints chase test sets `chase_t`/`chase_tick` far out so the chase does not catch during the 100 s observation.

### Loop fairness correction

- `route4` initially failed: 80 passes / 571 s in the loop, threshold 480 s.
- Root cause: the forced Arjun-photo anomaly (tier "medium") kept being injected after `loop_ramp` promised only obvious anomalies.
- Fix: force anomaly 10 only while `loop_ramp` is off. Route 4 now finishes in 25 passes / 180 s.
- Rationale recorded in `DECISIONS.md` D-019.

### Performance fix

- Full run measured portico at 303 draw calls against the 300 phone budget.
- Replaced eight steel mullions with one `MultiMeshInstance3D`; portico now 296 draw calls / 56,960 triangles.
- All other sampled viewpoints are well under budget (see `PERFORMANCE_REPORT.md`).

### Final verification

- Parse/boot: clean.
- `full`: 118/118.
- `ch3` 28/28, `ch4` 23/23, `ch5` 17/17, `endings` 15/15.
- `route1` 12/12, `route3` 11/11, `route4` 13/13, `route5` 11/11, `route6` 40/40, `route7` 38/38.
- `hints` 20/20, `layout` 22/22, `touch` 21/21, `relaunch` 4/4.
- Linux export runs; Web and Android debug artifacts produced.
- `strings` checks confirm no `audio/voice` paths in the Linux binary or Web PCK.

### Documentation

- Wrote the complete `development/` set: state, plan, board, decisions, log, milestones, QA, narrative matrix, regression, performance, build, handoff and review packages; asset/licence/audio registers.

---

## Commands used (representative)

```bash
# parse / boot
XDG_CONFIG_HOME=~/apps/godot/config ~/apps/godot/godot --headless --path . --quit-after 120

# full narrative + render/audio probe (no --headless: screenshots need frame_post_draw)
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- \
  --autotest=full --speed=2 --mute --report=/tmp/opencode/full_novoice2.json

# chapter / ending / route modes
... -- --autotest=ch4 --mute
... -- --autotest=ch5 --mute
... -- --autotest=endings --mute
... -- --autotest=route4 --mute

# touch and layout
... -- --autotest=touch --touch --mute
... -- --autotest=layout --mute

# Continue across a process restart
... -- --autotest=ch4 --mute                 # writes the g/pa_room checkpoint
... -- --autotest=relaunch --expect_level=g "--expect=WARP TESTER" --mute

# builds
tools/build.sh all
```

## Incidents / notes

- A long full run previously hit a 1800 s wrapper timeout after 50 passes. Running with `--speed=2` completes in ~140 s on this machine; QA uses that for the long path.
- Another OpenCode session may run Godot for `~/games/borrowed-seconds`. It was not touched.
- Check counts can differ by one between runs when a conditional branch is exercised (for example a viewer that only opens on a particular path). The pass/fail total is the contract, not the exact check count.

---

# 2026-12-11 — R1–R5 production pass

## R1 — asset pipeline and licensing

- Wrote `tools/licence_gate.py` (register check + reference existence + no-voice) and
  `tools/asset_audit.py` (triangle/texture budgets, per-level usage). Both now run at the top of
  `tools/build.sh`, so an unregistered or over-budget asset cannot be exported.
- Added `tools/prepare_maps.sh`: copies each ambientCG pack's `NormalGL` and `Roughness` maps into
  `assets/textures/<name>_n.jpg` / `_r.jpg` at the colour-map size (10 packs → 20 files).
- Registered all 118 shipped files, including the 20 new maps. Gate: `shipped=118 unregistered=0
  broken_refs=0 voice=0 — PASS`. Audit: `models=25 textures=30 problems=0`.

## R2 — environment art

- `shaders/baked.gdshader`: world-projected normal + roughness, relief key-light term, specular for
  wet/steel, painted skirting shadow, floor grime gradient, ceiling tile grid.
- `scripts/kit.gd`: per-kind contrast/spec/relief, normal/roughness loading, `LIGHT_GAIN := 1.35`,
  `shell_boxes()` (merge static walls into one draw call / one collision body).
- `scripts/levels/level.gd`: ambient 0.62, exposure 1.12 / white 1.4, glow, fog 0.014.
- Props/dressing in lobby, corridor, 101, canteen (mess table + trays), portico; glass, mullions,
  rails and door pulls batched.
- Guard cabin rebuilt with real walls and a glazed 1.6 × 0.9 m service window (the guard was
  invisible behind an opaque panel); walls merged with `shell_boxes`; cabin lamp 1.0.
- Rain emitter moved beyond the canopy (was falling indoors).
- `--autotest=look` (11 viewpoints) reviewed; portico 297 calls / 56,976 tris, all views inside budget.

## R3 — character animation

- `scripts/idle_figure.gd` rewritten as a per-part procedural rig: `stand`, `guard`, `watch`
  (player head-tracking), `walk` (host-driven `stride`), `sit`, `still`.
- The animation never writes the root transform. This fixed a real R4 bug: the warden's `guard` idle
  was overwriting the patrol yaw, so his torch cone never turned.
- `Kit.live()` now returns the animation node; the warden drives `stride` while patrolling.
- Invigilator and Kavin's echo track the player with their heads (clamped), a readable tell.

## R4 — six rule entities

- `rule_entity.gd` + `entity_director.gd`: tell → consequence → recovery, cones/LOS, per-level tick.
- Roll-Caller (`roll_caller.gd`), Proxy (`proxy.gd`), Invigilator (`invigilator.gd`) are Story-owned;
  Warden (`warden.gd`), Monitor (`monitor.gd`), Mess Count (`mess_count.gd`) are scene entities.
- Integration: Chapter 5 roll-call validation, PM/P.A. CCTV cone + LED, canteen tray count with a
  doorway silhouette, warden patrol/torch/infractions/relocation, invigilator noise/re-seat.
- New flags: `infractions`, `reseated`, `cctv_motion`, `mess_count_bad`, `proxy_denied`.
- `--autotest=entities`: 27/27 (order, out-of-turn, double answer, silence, proxy self/out/grant,
  warn-before-act, re-seat, recovery, count discrepancy/restore, monitor cone/clear, warden
  warn/write-up/third-infraction relocation).

Two integration defects found and fixed by the new tests:

1. `bool(x.get(...))` is not a valid constructor in GDScript 4.7 for `Variant`; replaced with explicit
   comparisons/sentinels (`roll_caller.gd`, `story.gd`, `level_g.gd`, `autotest.gd`).
2. A merged statement (`return` + `if`) in `story.gd` from an earlier edit was a parse error; split.

## R5 — captions and accessibility

- `AudioDirector.SFX_CAPTIONS` (16 salient cues) + `_caption()` with a 900 ms per-cue throttle.
- `GameUI`: caption line above the subtitle, reparsed on subtitle height so it never covers dialogue
  (including Large text); `caption_history` for tests.
- `GameState`: `captions`, `subtitle_scale`, `high_contrast`, `reduce_flicker`,
  `accessibility_changed`, `save_accessibility()`.
- `AudioPanel`: scrollable settings column, captions/contrast/flicker switches, Small/Medium/Large.
- `--autotest=access`: 17/17 (captions off/on, cues, coexistence, placement, sizes, contrast,
  3→1 flicker, light recovery, persistence).

## Verification (executed this pass)

```
licence_gate       PASS (118 shipped, 0 unregistered, 0 broken, 0 voice)
asset_audit        0 problems (25 models, 30 textures)
entities           27/27
ch4                23/23
ch5                17/17
access             17/17
hints              20/20
layout             23/23
touch              21/21
look               11/11 views inside budget (portico 297 calls)
bake               all six levels saved
full               118/118, exit 0
build.sh all       exit 0 (Linux 79,712,976 B; APK 33,470,940 B; PCK 6,193,556 B)
strings            0 hits for audio/voice in Linux/Web/APK
```

## Notes

- The R2 plan's "replace the architecture with imported modules" was revised to "upgrade the shell"
  (D-020) after measuring the draw-call and coherence cost of the alternative.
- `bool()` misuse and the warden-idle/patrol conflict are recorded because both were found by tests,
  not by inspection.

## Production expansion — environment, characters, profiles (2026-12-11 → 12)

Art/tech pass on top of the R0–R5 tree, with the shell kept (D-020) and no narrative or Git changes.

### Environment

- Architectural trim merged into each wall mesh (skirting/dado/cornice/architrave tagged in UV2.x).
- `baked.gdshader` v3: multi-scale albedo, grime, damp, plaster chips, panel/floor seams, wet sheen,
  ceiling stains and trim painting. Removed all temporary debug uniforms.
- `G-FORECOURT`: bounded 28 × 26 m forecourt with gate, wall, lamp posts, bike rack, dumpster, trees,
  driveway/verges/kerbs/drain/puddles; rain moved beyond the canopy.
- Front facade with six window bays, two lit panes, cornice, parapet and pilasters.
- Production props integrated: reception desks, CCTV console, canteen counter, lockers, vents, hoses,
  exit signs, batten fixtures, clocks, notice boards.
- Repeated props instanced (`kit.batch_prop`/`flush_batches`); grounds recovered to 286 draw calls.

### Characters

- `tools/blender/characters.py`: 8 authored characters, `.blend` + GLB.
- Skinned heroes (Warden, Invigilator, Kavin) with 17 bones and 7 clips; static posed bakes for Guard,
  Roll-Caller, Mess Count and students.
- `skinned_figure.gd`: idle⇄walk crossfade, speed from `stride`, head/neck tracking composed with the
  animated base pose; never writes the root.
- One-quad blob contact shadow under every `char_*` prop (`kit._blob_shadow`).

### Presentation and profiles

- Persisted Auto/High/Medium/Low (`GameState.quality`), live apply of 3D render scale, MSAA, glow,
  fog and exposure; settings-panel control; `--quality=` override; `access` test covers persistence.
- Screen-space vignette on layer 1, below the UI layer, one draw call.
- Entity close-up `look` views (`warden`, `invigilator`) plus grounds/gate/canteen/PA/stair.

### Gates and suites (executed)

```
licence_gate       PASS (shipped=162, unregistered=0, broken=0, voice=0)
asset_audit        models=49 textures=39 problems=0
entities           30/30 (incl. skinned armature + idle⇄walk)
access             18/18 (incl. graphics profile persistence)
look               19/19 (18 views inside <150k tris / <300 calls)
bake               6/6
full               118/118, exit 0
```

### Notes

- The licence gate initially failed on 32 new files; manifest/licence-register entries and the build
  script audit classification were updated until both gates were clean. Gates must be re-run after
  any new shipped asset.
- Desktop FPS remains a proxy; Android/Web device runs are still NOT TESTED.

### Lighting and glazing pass (2026-12-13)

- Global contrast: ambient 0.62 → 0.40, baked `LIGHT_GAIN` 1.35 → 1.38, exposure 1.12, fog 0.016;
  classroom 101 practicals raised to 1.25/1.20/1.15. A first attempt at gain 1.50 washed the canopy
  out, so it was pulled back and the ambient drop did the work instead.
- Corridor rhythm: one authored **dead batten** (`kit.dead_fixture()`, `level_f1.gd` 174–179) between
  three working tubes, giving a dark stretch by the library door without adding a light or a call.
- Fixed a real glazing bug: `glass_material()` cached one material and ignored every later tint, so
  the guard cabin and dark hub panes rendered with the first material. Now one material per tint,
  roughness 0.06, metallic 0.6, fresnel rim 0.55.
- Entity portraits are framed from the figure's own position at capture time (patrol-safe), with a
  fixed offset for the static Invigilator; both now fill the frame instead of shooting across a table.
- Re-bake 7/7, look 19/19, low-profile look 18/18 view checks, entities 30/30, access 18/18,
  full 118/118 at High/Medium/Low. Final High: 38.3 avg FPS, 11.2 1 % low, 24.0 worst 1 s,
  peak RSS 340.1 MiB.
- Rebuilt Linux/Web/Android; 0 `audio/voice` references in all three. New checkpoint at
  `~/games/last-attendance-checkpoints/production-expansion-2026-12-13/`.


### External CC0 asset pass (2026-12-13)

- Acquired 12 CC0 assets (129.2 MiB archives) from Poly Haven and ambientCG only, sequentially, with
  SHA-256 and `unzip -t` verification; sources retained under `assets/source/external/` (260 MiB,
  `.gdignore`d). Mixamo was **blocked** by the Adobe login and no animation was faked; no realistic
  human base mesh met the licence/quality bar, so characters are unchanged.
- Seven GLBs imported from the official Poly Haven `.blend` bundles by a new reproducible script,
  `tools/blender/import_external.py`. Five existing ambientCG material families were replaced with
  higher-resolution versions of the **same asset IDs** (2K source → 1024 px runtime), plus a damp
  decal derived from Leaking012A.
- Integration: B1 records shelf, service riser, stopped telephone clock and two damp stains; a gate
  waiting bench; 34 instanced grass/nettle clumps with per-instance baked tint and alpha-scissor
  cut-out; one F2 corridor leak.
- Three real defects were found by looking at the frames: batched meshes inherited the Blender
  object offset (grass landed off the kerb), `MultiMesh.use_colors` was set after the instance
  count, and the dumpster had been half-buried since R6. All fixed; the importer now re-pivots every
  export to a base-centred origin.
- Verification: bake 7/7, look 19/19 High and Low with 0 `ERROR` lines, entities 30/30, access 18/18,
  full 118/118 at High/Medium/Low. Texture upgrade and new props measured with identical-viewpoint
  before/after frames; f2 corridor RMSE 0.7% (no silent relighting).
- Docs: `EXTERNAL_ASSET_REGISTER.md`, `ASSET_ACQUISITION_REPORT.md`, `ENVIRONMENT_ASSET_GAP_REPORT.md`,
  `CHARACTER_ASSET_GAP_REPORT.md`, `ASSET_INTEGRATION_REPORT.md`; manifest, licence register and
  CREDITS updated; `asset_audit.py` gained a `detail` class.
