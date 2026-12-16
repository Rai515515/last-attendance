# Update 15 Dec (guided night)
Owner asked: give it a direction, not open world. See DIRECTION.md.
- New `scripts/campus/route.gd` (CampusRoute): chained gates seal the campus; zones grow with each escaped page (pages 0,2,5,3 = canteen, hostel, tunnel end, exam hall). Monsters wake per act (`refresh_monsters`). `GameState.s["campus_open"]=true` opens everything (tests use it).
- Tests: `route` (28), `walk` (bot follows objective_target with live monsters, ~140 s), playthrough updated for 4 pages. All 24+2 modes pass; APK signature PASS.
- Hunted uses the same acts; whole campus opens after page 4 for the north-gate run (`walk --phase=hunted` passes). First dread sound at 14 s. Exam-hall prop is in an open area (not a chokepoint).
- Not checked: real phone, ear-judged sound.

# THE LAST ATTENDANCE — HANDOFF (read this first)

**Update 15 Dec (after owner feedback), live on /preview/:** New game starts at the gate and register, then the
lights die and you are on the campus. Campus has no music until a chase; random sudden sounds every 18-45 s;
own footstep per monster; mutated monsters (`scripts/monsters/mutate.gd`, `shaders/rot.gdshader`); grime and
blood; darker; MAP button (M). All 24 test modes pass. Sound balance not judged by ear. C-Block floors are only
darker and grimier, not redressed. APK/Linux `-dec15` builds refreshed.

---

**Status 15 Dec 2026 (overnight, branch `overnight-dec15`): M1-M8 built. Passes its automated tests. No person has played it and it has never run on a phone.**

## 1. What runs now
| Milestone | What is in | Evidence |
|---|---|---|
| M1 integrate | Title -> prologue on the campus -> 3 register pages open C-Block -> chapters -> endings A/C/F end with a 90 s run to the north gate | autotest `playthrough` 133/0 |
| M2 action kit | stamina, crouch, slide, vault, slam/barricade doors, throwables, torch battery, one struggle, lockers/beds/counters, held breath, touch buttons | `campus` 62/0 with fingers on the buttons, `touch` 21/0 |
| M3 monsters | Roll-Caller, Mess Count, Warden, Invigilator, Monitor; director (max 2 hunting, 45-90 s calm, safe rooms) | `rules` 11/0 (obey lives, ignore dies) |
| M4 escapes | canteen, lights-out, closing corridor, roll call, north gate | `campus` |
| M5 feel | 3-layer music by tension, heartbeat, red edge, blended animation at ground speed, CC0 sounds | `docs/overnight/` |
| M6 dressing | chairs, benches, fans, notice boards, fire buckets, coolers, clocks, bins | `docs/overnight/m2.png` |
| M7 UI | difficulty Story/Normal/Hard, brightness, shake toggle, credits screen | `docs/overnight/m3.png` |
| M8 QA | checkpoints, stuck monsters, double catch, 20-min random bot, heaviest view | `qa` 18/0, `perf`: 159 draws, 125k tris, 61 FPS **on the laptop** |

Full run at 05:41, 24 modes, 0 failures; APK signature verified. Also passing: full 118, relaunch 4, entities 30, access 18, hints 20, layout 23, monkey 5, ch3 28, f2 118, routes 101+, bake 7.

Added near the end: distance and direction on the objective line, monster footsteps, courtyard lamps,
a separate save for Hunted (it used to erase the story save) with a Restart button, and the grab struggle
now waits while paused. Screenshots: `docs/overnight/` (first_screen, courtyard, touch_controls).

## 2. Broken, weak or skipped
- There is no separate HIDE button: hide with INTERACT.
- Mid-night an APK export failed to sign (my test files had filled /tmp). Fixed; `tools/build.sh` now
  checks the signature and fails loudly.
- **Phone: untested.** 60 FPS is the laptop's GPU; a budget Android will be much slower.
- The five monsters roam the campus only. Inside C-Block the chapters play as before.
- "Prologue" is four short messages outside C-Block, not a written scene.
- Lighting is not baked on the campus (baking needs the editor). The courtyard is dark: try Brightness.
- No CC0 whistle found: the Warden has keys and chains. Heartbeat and music are still synthesised.
- Animation is hand-keyed and simple; Mixamo needs your Adobe login.
- Balance is guesswork: escape timers, hearing ranges, stamina and battery were never felt by a human.
- Backbencher and Drowned One models are no longer used.
- OpenCode was not running, so nothing was delegated.
- Screenshots and draw counts came from an invisible sway display. Once, before that, the touch test
  opened a real window on your desktop, against the headless-only rule.

## 3. NEEDS RAHUL
- Play it on the phone and report FPS, darkness, difficulty.
- Meshy (terms dated 4 Dec 2026): free-plan models are CC BY 4.0, so selling is allowed with the credit that
  is already on the title and credits screens. Upgrading later is not stated to change models already made.
- Source is not pushed or merged. Only the web build is public, at `/preview/`. Say "ship" to replace the main link.

## 4. Test in 5 minutes
1. iPhone: open https://rai515515.github.io/last-attendance-test/preview/ in Safari, turn it sideways. The old game
   stays at the main link. The preview has its own save. (Tested in Chromium only, not in Safari.)
2. **New game**: read the prologue, open the settings (II) and try Story difficulty first.
3. Take the canteen page (north-west): the first escape starts. Slam the kitchen door.
4. Hide in a locker, under a bed; throw a bottle; let something catch you once and tap INTERACT.
5. **Hunted: the night campus** = the whole campus, six pages, north gate.

Judge: is it scary? too dark? too hard or too easy? can you reach every button? does the frame rate hold?

## 5. Next
Phone tuning (FPS, buttons, timers) -> monster animation -> campus lighting -> monsters inside C-Block -> a written prologue.

---


**Status 14 Dec 2026 (night): campus level, hunting monsters and new characters are in. Untested by a person and on a phone.**

## Session 14 Dec: campus, monsters, new characters
- **Play it:** title screen, "Hunted: the night campus" (or the side gate on the ground-floor forecourt).
  Six register pages, then the north gate. Lockers hide you; the two safe rooms are checkpoints.
- **Code:** `scripts/levels/level_campus.gd` (map, dressing, scares, ending), `scripts/monsters/monster.gd` (hunter + stalker).
- **Art:** `tools/art/clean_meshy.py` -> `tools/art/rig_monster.py <name> [story] [skirt]`. Old dolls in `_archive/assets/models`.
- **Builds:** `build/last-attendance.apk` (debug), `build/last-attendance.x86_64`, `build/web/`. Dec 13 builds in `_archive/build-2026-12-13`.
  Nothing pushed; the web test link still serves the old game.
- **Tests:** `--autotest=campus|soak` are new. `touch` needs `--touch` and a real window (fails headless).
- **Not done / weak:** campus is not part of the story chapters; monster animation is hand-keyed and stiff; rooms are plain
  (ChatGPT texture/UI queue unprocessed); sounds are synthesised; the Android build and web build have not been run.
- **Changed limits:** tri budget for creatures/characters is 12k (owner spec), `tools/asset_audit.py`.
- **Open licence questions:** Meshy free-plan output is CC BY 4.0 (credit added on the title screen; confirm the plan's
  terms before any commercial release); ChatGPT concept art is used as model input only.

**Status 27 Nov 2026: Phases 2 + 3 done (Chapters 1–3, T01–T21). Next: Phase 4 (Ch4 + Ch5, T22–T29, endings).**
Source of truth for design: `DESIGN_V2.md`. Older history (M0/M1, Phase 1) is further down this file.
Live test link: https://rai515515.github.io/last-attendance-test/ (deploy: `tools/build.sh web && tools/deploy_web.sh "msg"`;
ask the owner before every push to that repo). Always export with `XDG_CONFIG_HOME=~/apps/godot/config` (build.sh does).

## Session 27 Nov (afternoon) — web audio, options, shorter corridors, hints
- **Web build was completely silent (all sound, not only music).** Root cause: the four buses were created at runtime
  (`AudioServer.add_bus`); Godot's web sample-playback backend mirrored them into a Web Audio graph with a LOOP
  (Music → … → Music). Web Audio silences any loop without a delay, so everything came out as digital silence.
  Fix: buses declared in `default_bus_layout.tres` (Ambience / SFX / Voice / Music → Master). Verified by recording the
  laptop's real output: title drone −31.7 dB RMS (was −inf). The old live build was silent too.
- **Drones inaudible on phone speakers** even when playing: 90–99 % of their energy was below 150 Hz.
  `tools/make_music.py` adds quiet upper partials (`PRESENCE`): level above 200 Hz +13 / +8 / +4 dB (ch1/2/3), overall
  loudness unchanged. Only drone_ch1..3.ogg were regenerated. chase_loop is not played anywhere yet (Phase 4).
- iOS Silent switch: `navigator.audioSession.type = "playback"` now set before the engine starts (and on every tap).
- **Audio & hints panel** (start menu "Audio", pause menu "Audio"): Mute all; Music / SFX / Voice 0–100 % (defaults
  70 / 80 / 100; ambience follows SFX); Hints Auto / Manual only / Off. Saved in `user://settings.cfg`.
- **Corridors 40 % shorter:** first-floor Long Corridor 40 → 24 m (library annex moved to the east side opposite 101,
  washroom/cooler/HOD/lab/lift moved up); Look Again loop 30 → 18 m (all doors, props, 16 anomalies, class behind 103
  scaled ×0.6). Weak-player bot: 153 s in the loop. Map redrawn.
- **Stuck-player hints** (`scripts/hints.gd`, `data/dialogue/hints.json`): 90 s without progress → "Stuck? Tap for a
  hint" / "Press H for a hint"; pause menu "Hint"; level 1 nudge, then level 2 directions; never during dialogue,
  viewers, menus, the register, fades or a chase (`Story.chase_active`, for Phase 4). `--autotest=hints --touch`.
- Web tests: `audioweb.mjs` (real output level via a ?debug=1-only analyser in the page helper; sliders live; mute;
  settings survive reload). Kill local test servers by PID (`pkill -f "http.server 8099"` kills its own shell).

## Phase 3 — Chapter 3 "Thirteen Steps" (T15–T21)
How it plays (all on Stair A = one stairwell of 3 identical storeys; the player is silently shifted one storey when they
reach a landing, and only the signs / dressing change — `scripts/levels/level_stair.gd`):
- **T15** after the loop, going UP from the first floor arrives at the first floor again (sign "1"). 1st time: "Still one."
  3rd: Kavin's voice "Not up, go down." + objective. 5th: a "↓ DOWN" arrow sign. (Walking up from G to 1 is not a loop.)
- **T16** going DOWN, Kavin's echo (pale, translucent figure) stands on the landing in front of the down flight. Walking past
  him (1.6 m) = he hands over **Note 03** ("DON'T ANSWER WHEN YOUR NAME IS CALLED" / "YOU ALREADY DID."), says
  "To go up, keep going down." and "My ID is in two zero four", then vanishes in a light flicker. Run back up instead? He is
  waiting again on the next landing down ("You can't skip me."). The B3 → 2 step is closed until he has met you.
- Landings going down: 1 → G (wet) → B1 (dim) → B2 (old posters) → B3 (flooded) → **2**.
- **T17** the door at "2" opens onto the 1990s second floor: MAP_2, autosave "Chapter 3".
- **T18** room 201: Note 01 taped to the door, unfolded — its reverse "YOU SHOULD HAVE LEFT IT UNREAD." (back in the bag).
  202: chairs for the night session + attendance sheet (4 names, one blank row, all IN 11:38, no OUT).
  **T19** 203: the projector shows CCTV of the first-floor corridor with someone walking it. **T20** 204: Kavin's ID card (evidence).
- **T21** lift lobby → "Stair ↓" goes straight to the basement Records room (placeholder for Ch4): MAP_3, autosave "Chapter 4".
  B1 "Stair ↑" returns to F2; the F2 lift is a one-way shortcut down to the F1 lift.
- Campus map: second floor pencilled in red (MAP_2), basement (MAP_3). Also fixed an old map bug (north was drawn downward,
  so the first floor fell off the bottom of the page).
Tests: `--autotest=ch3` (fast: warps to Stair A after the loop, 28 checks); full now plays Ch1→Ch3 (118 checks);
`route6` (runs from Kavin), `route7` (keeps climbing). Relaunch after full: `--autotest=relaunch --expect_level=b1`.
Web warps: `?debug=1&warp=ch3` (Stair A after the loop), `?debug=1&warp=f2`. Web test: `node ~/apps/webtest/p3web.mjs`.
Bake after moving geometry: `--autotest=bake` (now also bakes f2 and b1).

## Phase 2 — what changed in the session before
- Classroom 102 benches moved 0.6 m toward the board (door aisle was 0.42 m; the player needs 0.64 m).
- Loop corridor: the classroom behind door 103 is drawn only when that door is open (450 → 158 draw calls; budget 300).
- Lobby glass door: its use-zone now wraps its blocker, so it can be tapped from inside.
- Biometric: the first punch after the blackout always gives SESSION OPEN (a player who skipped IN no longer gets DUPLICATE).
- **Look Again fail ramp (DESIGN_V2 §5):** once 2 wrong in a row, the ramp stays on for the rest of the loop: only obvious
  anomalies, and a wrong answer drops the plate by 2 (never below 0) instead of to 0. Players who never trip it keep the full reset.
  Weak-player bot (route 4): 244 s and 280 s in the corridor on two seeds (target < 8 min; was ~13.5 min, and never finished
  in one run before the ramp change).
- Inner thoughts: subtitles in italics with no "THOUGHT" label (owner's request); other speakers keep their name tags.
- Web test links: `?debug=1&warp=<stage>` now skips the title and starts a fresh run at that stage (it never did before).
- Route bots use a fixed story seed (1) unless `--seed=N` is given, so runs are repeatable.

## Self-tests (run from the project root; `G=~/apps/godot/godot`, `XDG_CONFIG_HOME=~/apps/godot/config`)
`$G --path . -- --autotest=<mode> --report=<file.json>`; modes: `full`, `route1/3/4/5`, `touch --touch`, `layout`,
`relaunch` (**must run right after a mode that leaves a checkpoint** — every other mode deletes the save first),
`monkey --seconds=N --touch`, `bake` (rerun after moving any geometry). Exported build: `./build/last-attendance.x86_64 -- --autotest=full`.
Web: `node ~/apps/webtest/{p2web,looktest,audiotest}.mjs <url> <outdir> --headed` with `TMPDIR=~/apps/webtest/tmp`
(/tmp is a small RAM disk).
Last results (27 Nov, Phase 3 build): full 118/118 · route1 12/12 · route3 11/11 · route4 13/13 · route5 11/11 ·
route6 40/40 · route7 38/38 · touch 21/21 · layout 9/9 · relaunch 4/4 (B1) · monkey 480 s 5/5 (all levels incl. Ch3/F2) ·
**live web**: p3web 6/6 (F2 60 FPS), p2web 10/10 (Long Corridor 59.8 FPS), look 14/14, audio 10/10, 0 console errors.
Sizes: web data 6.3 MB (+ 39.5 MB engine, ~10 MB gzipped), APK 33.4 MB.

---

# (history) Handoff after M0 + M1 + mobile/audio/dialogue slice

Godot **4.7.2 stable** (official binary at `~/apps/godot/godot`), Compatibility renderer, base 1280x720 landscape.
Target: **Android phone game**. Tested via web build (iPhone Safari / laptop browser); keyboard + mouse still work.
Separate project; shares nothing with Deep Catch (its Android export settings live in `~/apps/godot/config`, not your normal Godot config).

## Play / test links
- **Web (phone or laptop): https://rai515515.github.io/last-attendance-test/** — public repo `Rai515515/last-attendance-test` (web build only).
  Add `?touch=1` to force touch controls on a laptop.
- Linux: `build/last-attendance.x86_64`
- Android debug APK: `build/last-attendance.apk` (arm64, landscape, debug-signed; not installed anywhere yet)

## Controls
Phone: left half = floating joystick (appears under your thumb; push to the edge to sprint) · right half = drag to look ·
INTERACT (bottom-right, lights up only when something is usable) · BAG (inventory) and II (pause) top-right.
Keyboard: WASD, Shift sprint, mouse look (click to capture in a browser), E interact/close, Tab/I inventory, Esc/P pause, F3 FPS.
Look sensitivity slider in the pause menu (saved).

## What works (all verified on exported builds)
- Everything from M1: title + name entry (saved to `user://save.cfg`), greybox lobby → corridor → Classroom 101, map / Note 01 / register,
  story trigger, inventory, pause, FPS counter. Name is only ever read from `GameState.player_name`.
- **Mobile layout**: stretch `canvas_items` + aspect `expand` (16:9 to 21:9 fill the screen, no bars/stretching), safe-area margins,
  all text ≥ 28 px, all buttons/fields ≥ 96 px, touch controls only on touch devices, name entry works with on-screen keyboards
  (form lifts above the keyboard; web uses Godot's experimental virtual keyboard).
- **Hidden corridor swap**: leaving 101 after the register → lights flicker 3× (buzz) → 0.4 s total blackout (power-down buzz) →
  corridor swapped while the screen is black → pop, lights return → "Was this corridor always this long?"
- **Door 101** swings open as you approach and shuts behind you (with sounds).
- **Audio** (`scripts/audio_director.gd`, buses Ambience / SFX / Voice / Music): night traffic+crickets and rain beds, 3D tube hum from
  the lights, footsteps synced to speed (faster + higher when sprinting), door open/close, paper pickup/unfold, page flip, 3D chair creak,
  tube flicker/blackout/pop, inventory sound. Sources and licences: `CREDITS.md`. Total audio < 1 MB.
- **Dialogue** (`scripts/dialogue.gd`, lines in `data/dialogue/*.json`: speaker, text, audio, delay). Subtitles always on, bottom centre,
  34 px white on dark backing, speaker name colour-coded. 6 inner-thought events (7 lines) wired in; 5 PA/Kavin/guard lines generated
  and stored in `data/dialogue/later.json` (`"unused": true`).
  Voices: Piper TTS + per-speaker ffmpeg treatment (`tools/make_voices.py`). Only commercial-safe voice models (see CREDITS).
  Lines containing `{name}` are subtitle-only — the player's name is never in a voice file.
  Speaker guess to confirm: PA = "One student…", "Please return…"; Kavin = "Don't answer…", "Because nobody signed them out."; Guard = "That is what their families were told."
  To re-assign: change `speaker` in later.json and run `~/apps/piper/venv/bin/python tools/make_voices.py --force`.

## Sizes
| Build | Size |
|---|---|
| Web (`build/web`) | 41 MB on disk; **≈ 11 MB actually downloaded** (GitHub Pages gzips the 39.5 MB engine .wasm to 10.2 MB; game data .pck 1.2 MB) |
| Android APK (debug, arm64 only) | 29.4 MB |
| Linux | 74.7 MB |
The web size is almost all the Godot engine itself; shrinking it further needs a custom-compiled engine with unused modules stripped (later, optional).

## FPS (Ryzen 5 5500U + integrated Radeon)
| Build | Average | Worst 1-second | Notes |
|---|---|---|---|
| Linux export, vsync on | 57.4 | 53.8 | 35 s scripted walk, worst single frame 59 ms |
| Linux export, vsync off | 693 | 580 | headroom |
| Web, Brave on this laptop (real GPU), local server | 57.3 | 54 | touch-driven walk |
| Web, live GitHub Pages URL | 50.6 | 48 | same test |
Headless browser (software rendering, no GPU) only manages ~2 FPS — that number says nothing about phones.
**Not measured on a real phone yet** — the first iPhone Safari test will tell us the real number.

## Self-tests (how it was verified)
Native build: `./build/last-attendance.x86_64 -- --autotest=full` (78 checks: all M1 checks + blackout black-frame check, every dialogue
line once with subtitle and voice, audio reaching Ambience/SFX/Voice buses, footstep cadence, door, sfx), `--autotest=relaunch --expect=NAME`
(4), `--autotest=touch --touch` (16: joystick, sprint, look, INTERACT lighting, BAG, pause, Close buttons), `--autotest=layout` (7: 16:9/20:9/21:9/16:10,
text ≥ 28 px, targets ≥ 96 px, panels fit 720 px). Last run: **105/105 passed**.
Web: `node ~/apps/webtest/webtest.mjs <url> <outdir> --headed` (12 checks with real touch + keyboard events in Brave). **12/12 passed**
locally and on the live URL, 0 console errors. Real keyboard/mouse input is ignored while a native self-test runs.

## Rebuild / republish
```
cd ~/games/last-attendance && export XDG_CONFIG_HOME=~/apps/godot/config
~/apps/godot/godot --headless --path . --export-release "Linux"   build/last-attendance.x86_64
~/apps/godot/godot --headless --path . --export-release "Web"     build/web/index.html
~/apps/godot/godot --headless --path . --export-debug   "Android" build/last-attendance.apk
# web republish: copy build/web/index.* (not *.import) into ~/games/last-attendance-test, commit, git push
```
Toolchain under `~/apps`: `godot/`, `android/jdk` (Temurin 17), `android/sdk` (platform-tools, build-tools 35.0.1, android-35),
`android/debug.keystore`, `piper/` (venv + voice models), `webtest/` (puppeteer-core test).

## Known limits
- Never run on a real phone yet (no Android device; iPhone only via the web link). Phone FPS, notch handling and the iOS keyboard lift are untested on hardware.
- Footsteps use Kenney "concrete" steps (no CC0 tile set found); fine for now, swap later.
- Web pauses audio until the first tap (browser rule) — the title screen tap covers it.
- The APK is debug-signed only; a release keystore is needed before any store upload.

## What's next — M2: Classroom 102 extra-desk scene
- Make door 102 openable; build Classroom 102 (greybox) with one desk too many; reuse the blackout/dialogue/audio systems.
- Later: `GameState.player_name` in the old departure register and the final PA roll call (subtitle-only for the name, PA voice skips it).

---

# PHASE 1 (DESIGN_V2) — fixes from the iPhone test · 26 Nov 2026
DESIGN_V2.md (project root) is now the source of truth. Live: https://rai515515.github.io/last-attendance-test/

## 1. Look bug — root cause (measured first, then fixed)
Logged every raw touch/mouse event in an iPhone-shaped page (`?debug=1&inputlog=1`, `~/apps/webtest/lookprobe.mjs`):
- **Main cause: sensitivity.** 0.48° of camera turn per CSS point of finger travel. A half-screen swipe asked for ~90°, hit the
  ±85° clamp, and the camera sat at the ceiling/floor ("snaps to the ceiling").
- **Second path: fingers also arrive as mouse events** (Godot's touch→mouse emulation + the browser's own: 172 mouse moves during one
  test). Harmless only while the mouse is not captured — a latent double-look.
- **Third bug found on the way:** the safe-area (notch) margins read nonsense on the web (bottom margin > screen), which can push
  the on-screen controls off-screen.
Fixes: `emulate_mouse_from_touch` off; a menu-only TouchBridge turns the first finger into clicks for buttons/fields (never in play);
mouse-look ignored on touch devices and for synthetic events; look zone = right 55 %, owned only by the finger that started there;
sensitivity normalised to screen height (90° per full-height drag at 1.0); ±80° clamp; light smoothing (45 ms); per-event glitch cap;
invert-Y option (pause menu, saved); web safe-area read from CSS `env(safe-area-inset-*)`, each margin capped at 15 %.
Regression test `~/apps/webtest/looktest.mjs` (2532×1170 px, real touch drags up/down/left/right): pitch moves exactly in
proportion (+9.2° for 40 px, −18.5° for 80 px), largest step between samples 2.6°, clamps exactly at ±80°, 0 mouse-look events.

## 2. Controls (DESIGN_V2 §10)
Fixed joystick bottom-left, always visible (ring 30 %, knob 60 %, radius 140 px @720p, 10 % dead zone, edge = sprint);
tap an object directly to use it (ray from the tap point) + the INTERACT button.

## 3. Audio on iPhone
First screen "Tap to begin" + "Turn off Silent mode — headphones recommended". A page helper (`web/head_include.html`, injected by
`tools/sync_web_head.py`) keeps every Web Audio context, and on each tap resumes it, sets the iOS audio session to "playback" and
starts a silent looping <audio> (older-iOS trick so sound plays despite the Silent switch). Hidden page / app switch → game pauses
+ audio suspended; Resume tap brings it back. All voices normalised to −16 LUFS (inner thoughts were −27); voices duck music/ambience
by 8 dB; master limiter. Test `audiotest.mjs` (browser forced to the iPhone rule: audio blocked until a tap): suspended before the
tap → RUNNING after it → paused + suspended on app switch → running again after Resume. 10/10.

## 4. Music (CC0, original, `tools/make_music.py`)
Chapter drones ×3, the loop corridor's single tone, chase percussion (toms + knife chopping, 120 BPM), 3 stingers, plus chime /
wrong tone / chop / magnetic lock sfx. Ch1 drone plays now; the rest are wired for Phases 2–4. Listed in CREDITS.md.

## 5. Class 101 register
40 fictional students + roll numbers (24BSC01…40), teacher's blue pen P with ~6 % realistic A's, Kavin R: A for the last 15 working
days, the player's row today: P in the player's own handwriting (Caveat font, black). Scrollable; opens at the player's row.

## 6. Real models + photo textures + baked light
- `scripts/kit.gd`: walls/floors/ceilings are subdivided boxes with ambientCG photo textures (terrazzo floor, plaster walls painted
  green below the dado line and cream above, wood doors…), lit by **baked vertex lighting** (light falloff + occlusion rays = soft
  shadows) saved per level in `data/bake/<level>.res` (`--autotest=bake`); loads in ~50 ms. Only the 6 nearest tube lights are real
  lights (no shadows) to light the props. Tube lights are glowing meshes.
- Props: Poly Haven CC0 (ceiling fan with spinning blades, CCTV dome, wall clock with hands, extinguisher, monobloc chairs, table,
  bookshelf, notebook, clipboard, boxes, drawer cabinet, roller shutter, books) decimated for phones; own Blender models
  (`tools/blender_props.py`): long bench-desks, steel water cooler, fire buckets, tube light, school bags, biometric machine,
  turnstile; figures (`tools/blender_figures.py`): guard, standing/seated person. All in CREDITS.md.
- Budget (measured in the self-test): lobby 34k triangles / 190 draw calls, corridor 13k / 88, classroom 20k / 78 (limit 150k / 300).
- Textures stored as lossy WebP (works on every phone GPU; web data 14 MB → 5 MB). For the Android store build (P5) switch to
  ETC2/ASTC VRAM compression.

## Tests run for Phase 1 (all passed)
| Test | Result |
|---|---|
| Native self-test `--autotest=full` (old checks + register, bake, budget, music) | 89/89 |
| `--autotest=touch --touch` (fixed joystick, dead zone, look zone, tap-to-interact) | 20/20 |
| `--autotest=layout` / `--autotest=relaunch` | 8/8, 5/5 |
| Random-input bot `--autotest=monkey --seconds=600 --touch` | 601 s, 998 actions, 0 script errors, 0 falls, menus always closable, longest stuck 4 s |
| Web `webtest.mjs` / `looktest.mjs` / `audiotest.mjs` — local | 13/13, 14/14, 10/10 |
| Same three on the **live URL** | 13/13, 14/14, 10/10, 0 console errors |

FPS (this laptop, web build in Brave, walking lobby → corridor): local avg 53.8 (min 43); live avg 55.1 (min 47). Native 59.9 avg.
Sizes: web data 5.2 MB + engine 39.5 MB (≈10 MB gzipped by Pages); APK 33.1 MB; Linux 78.7 MB.
Note: test output now goes to `~/apps/webtest/out` (TMPDIR=~/apps/webtest/tmp): /tmp is a small RAM disk with a user quota.

---

## Update 2026-12-10 — R0 delivery handoff

This file is the historical Phase 1 handoff. The current delivery state is documented in:

- `development/FINAL_HANDOFF.md` — how to run, test, build, and the current invariants.
- `development/PROJECT_STATE.md` — what is complete and what is still open.
- `development/MASTER_PLAN.md` — R0–R6 roadmap (R0 complete; R1 asset audit next).
- `development/TEST_REPORT.md` / `REGRESSION_REPORT.md` — executed evidence.

Changes since this handoff: Chapters 4–5 and endings A–F completed, photo-state split, chase/roll-call fixes, **all spoken voice removed** (subtitle-only; 46 clips archived outside the project), Linux/Web/Android rebuilt, full suite 118/118. No Git commits were made.
