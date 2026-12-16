# TEST REPORT — LAST-ATTENDANCE

**Execution date:** 2026-12-11 (R1–R5 pass; R0 rows retained)
**Engine:** Godot 4.7.2.stable, Compatibility renderer, DISPLAY=:0
**Command form:**

```bash
cd ~/games/last-attendance
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- \
  --autotest=<mode> --mute --report=/tmp/opencode/<name>.json
```

`--mute` now applies `set_mute_all(true, false)` immediately, so every run below was silent. The suite deliberately runs **without** `--headless` because screenshot/visual checks await `RenderingServer.frame_post_draw`.

---

## 1. Summary

| Mode | Checks | Failed | Classification | Log |
|---|---:|---:|---|---|
| parse/boot (`--headless --quit-after 120`) | — | — | VERIFIED COMPLETE (no `SCRIPT ERROR`) | — |
| `full` (`--speed=2`) | 118 | 0 | VERIFIED COMPLETE | `/tmp/opencode/full_r6.log` |
| `ch3` | 28 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_ch3.log` |
| `ch4` | 23 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r5_ch4.log` |
| `ch5` | 17 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r5_ch5.log` |
| `endings` | 15 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_endings.log` |
| `route1` | 12 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_route1.log` |
| `route3` | 11 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_route3.log` |
| `route4` | 13 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_route4.log` |
| `route5` | 11 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_route5.log` |
| `route6` | 40 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_route6.log` |
| `route7` | 38 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_route7.log` |
| `hints` | 20 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r5_hints.log` |
| `layout` | 23 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r5_layout.log` |
| `touch` (`--touch`) | 21 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r5_touch.log` |
| `relaunch` (expect `b1`, `WARP TESTER`) | 4 | 0 | VERIFIED COMPLETE | `/tmp/opencode/r6_relaunch2.log` |
| `entities` (R4) | 27 | 0 | VERIFIED COMPLETE | `/tmp/opencode/entities3.log` |
| `access` (R5) | 17 | 0 | VERIFIED COMPLETE | `/tmp/opencode/access4.log` |
| `look` (R2 art + budget) | 11 views | 0 | VERIFIED COMPLETE | `/tmp/opencode/look16.log` |
| `bake` (all levels) | 6 levels | 0 | VERIFIED COMPLETE | `/tmp/opencode/bake13.log` |
| **All executed modes, final tree** | **455 checks/views** | **0** | VERIFIED COMPLETE | logs listed above |

Check counts can differ by one between runs when a conditional branch is exercised (for example a viewer that only opens on a specific path). All executed checks passed; the total is a record, not a fixed contract.

## 2. What each mode covers

### `full` — complete narrative run
- Title screen/new game, portico, register filter and turnstile.
- Biometric duplicate entry, directory/map, notice boards.
- 101 register, blackout, biometric OUT, session open, loop entry.
- Look Again loop: forced anomalies, fail ramp, correct/wrong decisions, T09/T10, 8 correct passes, T11.
- Room 102, Priya, mirror delay, Chapter 3 (13 steps), Kavin, IDs, cameras, MAP_2.
- Second floor, Note 01, CCTV, Kavin's ID, basement access, MAP_3.
- Audio buses (Ambience/SFX/Music carried sound; Voice silent), render budgets, FPS sample.
- Subtitle-only assertion: no dialogue line has `audio_played`.
- Save checkpoints at Chapters 1–4.
- Render budget on eight viewpoints.

### `ch3` — Chapter 3 walk
- Real first floor → room 102 → Priya → mirror → 13 steps → Kavin → ID → cameras → MAP_2/Chapter 3 checkpoint.

### `ch4` — Chapter 4 walk
- Warp to B1; guard, Records, portable Departure Register, own-row refusal, 1-of-4 signing.
- Generator door, torch, clipboard, service stair.
- Canteen, PA/CCTV door, monitor double, CCTV print (`cctv_photo_taken`), access log, playback (`pa_own_voice`), T25, MAP_4, Chapter 5 checkpoint (`g/pa_room`).
- Asserts `arjun_photo_taken` remains independent of `cctv_photo_taken`.

### `ch5` — Chapter 5 walk
- Warp to `f1/room101_ch5`; T26 roll call with silhouettes.
- Proxy answer for Karthik, silence for self, hold-to-confirm "Present".
- Chase start, caught → checkpoint reload → roll call again.
- Second run: finish roll call, chase, Stair B → Ending D.
- Asserts mode returns to `PLAY` and the chase timer runs.

### `endings` — endings A–F and negative cases
- A: default at hub.
- B: ≥ 3 signed; negative with fewer than 3.
- C: double seen + CCTV photo; negative without the photo.
- D: Stair B during the chase; negative without the chase.
- E: hold "Present" for yourself.
- F: all four signed + silent at your name; negative when present for yourself.
- Hub re-checks conditions; no `force_ending` shortcut.

### `route1`, `route3`–`route7` — player-behaviour bots
- route1: speedrunner, turnstile/exit gates.
- route3: never opens the bag; T08 auto-open after 20 s.
- route4: weak spotter; fail ramp, ≥ 2 wrong streak, under-8-minute loop bound.
- route5: always turns back; feedback + chime.
- route6: Kavin unavoidable, multi-floor route.
- route7: stair behaviour, loop/real transitions.

### `hints` — stuck-player system
- 90 s idle prompt, 10 s display, text/touch-target fit.
- Level-1/level-2 hints, pause-menu Hint, no prompt on register screen, progress reset.
- No prompt during a chase (test sets the chase timers far out so the real catch handler cannot fire).
- Manual-only and Off modes; settings persistence.

### `layout` — 720p / 1560×720 UI
- Inventory, pause, subtitle size, audio panel fit and target sizes.
- Music/SFX sliders live, Mute all, settings save/load, no Voice slider, Voice bus muted.
- All text ≥ 28 px and every button/field ≥ 96 px tall.
- Every viewer fits 720 px.

### `touch` — touch contract
- `--touch` enables the HUD; fixed joystick moves, outer edge sprints, dead zone.
- Look-zone drag, tap-to-interact, map, bag, pause.
- Tap-to-interact on the biometric machine and viewers.

### `relaunch` — process restart
- Precondition: any checkpoint saved by a previous run. The expectations are passed as arguments:
  `--autotest=relaunch --expect_level=b1 "--expect=WARP TESTER"` (2026-12-11 run restored the
  Chapter 4 `b1` checkpoint).
- Start menu shows Continue; Continue restores the checkpoint level, player name and story flags.

### `entities` — six R4 rule entities
- Roll-Caller: in-order start, out-of-turn refusal, accepted answer, double-answer refusal, advance,
  silence (7).
- Proxy: self refusal, already-out refusal, justified grant (3).
- Invigilator: warn before acting, re-seat on continued noise, recovery after silence (3).
- Mess Count: balanced start, warn before discrepancy, discrepancy flag, doorway silhouette,
  recovery, silhouette leaves (6).
- Monitor: ignores movement outside the cone, logs movement inside, clears when you leave (3).
- Warden: warn before infraction, write-up, third-infraction walk-back to the real spawn (4).
- Presence: all six exist on their hosts (1).

### `access` — R5 captions and accessibility
- Audio panel exposes captions, contrast, flicker and three text sizes.
- Captions off → no caption; on → `[a door opens]`; caption line above the live subtitle.
- Dialogue subtitle and a sound caption coexist; a caption never replaces dialogue.
- Large text 41 px and small 31 px apply live to subtitles (captions scale too).
- High contrast makes the subtitle backing opaque; normal restores 0.82.
- A blackout flickers 3 times by default and 1 time with reduced flicker; lights return.
- All four choices persist in `user://save.cfg`.

### `look` — R2 art review
- Eleven fixed viewpoints: portico, guard cabin, lobby north/west, f1 corridor, 101 approach, loop,
  f2, Records, roll call, exit hub.
- Each samples triangles/draw calls and writes `look_*.png`; the run fails if any view leaves the
  phone budget (< 150k tris, < 300 calls).

### `bake` — baked light regeneration
- Runs after any lamp/geometry/`LIGHT_GAIN` change; saves `data/bake/{g,stair,f1,loop,f2,b1}.res`.
- 2026-12-11: g 98 meshes, stair 101, f1 98, loop 81, f2 103, b1 23.

## 3. Cross-cutting assertions

- No dialogue line loads or plays spoken audio.
- Voice bus is muted at runtime and carried no sound in `full`.
- The player's name is displayed, never spoken.
- Photo flags are independent; F is not granted by the CCTV photo.
- Chase cannot soft-lock; caught reloads the Chapter 5 checkpoint.
- Hints never appear during a chase or a modal.
- Every UI target is ≥ 96 px, text ≥ 28 px.

## 4. Not tested

| Target | Why | Classification |
|---|---|---|
| Android device run | No device/emulator in this environment | NOT TESTED |
| Web browser run (audio unlock, save) | No browser automation in this pass | NOT TESTED |
| 2020 mid-range phone 30 FPS | Desktop proxy only | NOT TESTED |
| `gallery` contact sheet | Existing mode; not re-run in this pass (the `look` harness covers the art review) | NOT TESTED |
| `monkey` random-input fuzz | Route bots provide deterministic coverage; not re-run this pass | NOT TESTED |
| Unique skinned entity mesh | Not produced; segmented rig documented | INCOMPLETE |
| Long-duration monkey fuzz | Time-boxed out of R0; route bots provide deterministic coverage | NOT TESTED |

No test result above was inferred: every PASS line quoted comes from an executed Godot process whose log is named.
