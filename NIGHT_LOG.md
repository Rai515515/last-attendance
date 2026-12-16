# ART PASS 16 Dec (branch art-dec16, from overnight-dec16 d458c42) - DONE, preview live
Switch: project setting `last_attendance/art_v2` (default true) or user arg `--art=v1` / `--art=v2` (ArtV2.on(), scripts/art_v2.gd).
## MORNING REPORT (art pass)
**What runs:** art_v2 = true (default). Monsters and story figures wear the 7 pack characters mapped in ArtV2.CHARS; campus walls, floors, ceilings use the pack textures; 11 prop types swapped; fans (every 3rd turns at 60 deg/s), tube lights (1 in 5 flickers), gate, coolers, notice boards. `--art=v1` gives the old look back (campus 61/0 and rules 11/0 re-run on v1).
**Tests, art_v2 on, all pass:** qa 23, route 28, route1 12, route3 11, route4 13, route5 11, route6 40, route7 38, rules 11, entities 30, access 18, hints 20, layout 23, ch3 28, bake 7, tension 15, monlook 5, full 118, f2 118, playthrough 131, campus 61 (67 with --touch), touch 24, perf 3, relaunch 4, monkey 5, soak 5 (100 s each, shortened), walk 3 and walk --phase=hunted 3 (900 s at speed 3 / default). Two test edits: campus test "mutated" check now accepts a v2 model; no check weakened. One playthrough failure (note_04 unreachable) came from swapping bench/table props inside the story rooms; fixed by limiting the prop swap to the campus.
**FPS (perf test, 5 monsters, <=2 animated, worst spot):** Linux export 62 fps, 176 draws, 93k tris; editor build v2 57 fps, 170 draws, 99k tris; v1 63 fps, 191 draws, 132k tris. These are on the laptop (software-rendered virtual display), not a phone. Web preview (headless Chromium, iPhone viewport): 60 fps, 0 console errors, but only the starting scene was measured (my web script cannot warp). Budget "30 FPS on a budget phone": NOT measured.
**Size:** web pck 25.7 -> 41.6 MB (pack textures 63 MB source). APK 68 MB, Linux 115 MB.
**Builds:** web preview pushed to /preview/ of the test repo (root untouched, commit e67de81), live pck size matched. Debug APK signature PASS, Linux export built. Game repo not pushed (no remote).
**Screenshots (NIGHT_LOG_shots/):** v2_/v1_ for 5 monsters x close/mid/far, plus v2_/v1_ gate (north gate), corridor (door shot), hostel, mess (kitchen), exam, classroom (library: there is no classroom on the campus). In v2_exam the Invigilator stands in a bind pose: the test freezes monster processing in that shot.
**Not done / differs from the brief:** kit wall/floor pieces were not placed (campus is a 2 m / 3.2 m grid, see above); no LightmapGI and no lighting changes (2700K hostel bulbs, tube colours unchanged); Warden torch SpotLight3D on `DEF-hand.R` exists only for the story-mode warden (level_g), the campus Warden has no spot light; Roll-Caller chest bulb is model emission only (the campus light cone is the old mesh); echoes: only Kavin exists and uses the ghost shader (tint set for all four); Proxy has no model in the code; guard sits on no chair (no sit clip, he stands); story-level walls/floors, bookshelves, racks, buckets keep old art; art_v2 flag is not in a debug menu (none exists), set via project setting or `--art=`. Mipmaps on for all pack textures (checked in the .import files), anisotropic filtering 4x project-wide.
**Three worst-looking things left:** (1) story-mode rooms (lobby, 101, corridors) still old materials next to new characters, so the two halves of the game look different; (2) hostel and tunnel red-oxide floors read as flat saturated red under the torch; (3) the north gate shows a dark slab between the posts and the campus lighting is unchanged, so the pack's baked look is darkened a lot.
**Housekeeping:** /tmp hit its disk quota twice (APK signing fails then; worked with TMPDIR and java.io.tmpdir on the home disk). I deleted only my own scratch files and stopped my local test server (pid 2071684). /tmp/opencode holds ~950 MB of old runs that are not mine; I left it.

## What I found (Phase 3 step 1)
- Campus map is NOT on the kit's 4 m / 3.6 m grid: LevelCampus builds a 48x40 grid of 2 m cells, 3.2 m walls, as MultiMesh boxes per zone, collision = one box per wall cell. Story buildings (level_f1, level_g, level_b1, stair) are built from Kit shell boxes with Kit shader materials.
- So I did not replace walls with kit pieces (they would not line up). Per the brief's fallback: geometry kept, pack textures applied (plaster_wall period 4 m = scale 0.25 so the dado sits 0-1.2 m, floors period 2 m = scale 0.5, courtyard walls exterior_wall, ceiling `ceiling`), normal + roughness (ORM green).
- Props swapped one-for-one where the pack has a match: chairs, school chairs, desks, benches, bins, bunk beds, almirahs, dekchi pots, mess table, exam desk, coolers, notice boards, tube lights (1 in 5 flickers), ceiling fans (every 3rd turns at 60 deg/s), north gate. Kept (no match): bookshelves, racks, fire buckets/extinguishers, clocks, chalkboards.
- Story levels (f1/g/stair) get v2 characters through Kit.prop; their walls/floors still use the old Kit materials.
## Notes
- Characters: monsters + story figures use pack glbs; old clip names are aliased onto the new clips (ArtV2.CLIPS); bones through ArtV2.find_bone. Mutate (v1 neck/arm stretch) is skipped for v2. Seated guard (no sit clip) stands. Proxy has no 3D model in the code, so la_char_proxy is imported but unused. Echo: only Kavin exists in code; he gets the ghost shader. Arjun/Karthik/Priya have no scene yet.

# NIGHT_LOG (branch overnight-dec16, from e40f3b5)
Started 2026-12-16. Rahul asleep. If context resets: read this file, continue from "CURRENT PHASE".

## CURRENT PHASE
ALL PHASES DONE (P1-P6). Preview live. Nothing left running. Branch overnight-dec16 (main untouched, root link untouched).

## MORNING REPORT

### 1. Bots, final code (real-input bots: stick, sprint, stamina, collisions, noise; seconds = real game seconds)
| bot | difficulty | finished | time s | catches (grabs) | deaths (reloads) | s under threat | verdict vs target |
|---|---|---|---|---|---|---|---|
| smart | Story | yes | 204 | 1 | 0 | 46 | target 0 catches: **MISSED by 1** (Story gives a free break-free) |
| smart | Normal | yes | 213 | 2 | 1 | 48 | target 0-2: met |
| smart | Hard | yes | 231 | 2 | 2 | 70 | target "finishes": met |
| dumb | Story | yes | 150 | 0 | 0 | 46 | - |
| dumb | Normal | yes | 152 | 1 | 0 | 48 | target "caught >=1 per act": **MISSED** (1 of 5 acts) |
| dumb | Hard | yes | 172 | 2 | 2 | 63 | caught in 2 of 5 acts |
Autotests on the final code (all pass): qa 23, route 28, route1 12, route3 11, route4 13, route5 11, route6 40, route7 38, campus 61 (67 --touch), rules 11, playthrough 131, full 118, f2 118, bake 7, perf 3 (191 draws, 132k tris, 62 fps), touch --touch 24, tension 15 (new), monlook 5 (new), entities 30, access 18, hints 20, layout 23, ch3 28, relaunch 4, monkey 5, soak 5, walk --phase=hunted difficulty 0/1/2 all pass (hunted walk now delegates to the real-input dumb bot, see below).
Build: licence_gate PASS (323 shipped, 0 unregistered), apk signature PASS, web + APK built.
Live preview: https://rai515515.github.io/last-attendance-test/preview/ : 60 fps, 0 console errors (Chromium, iPhone viewport).

### 2. Before / after
| | before (e40f3b5) | after |
|---|---|---|
| dumb bot Normal, seconds under threat | 45 | 48 |
| dumb bot Normal, catches | 1 in the whole night | 1 in the whole night (act 0) |
| smart bot Normal, catches / deaths | 2 / 1 | 2 / 1 |
| Hard (dumb and smart) | NOT beatable (act 1 lights-out, 19-21 deaths in 250 s) | beatable (finishes in 172 s / 231 s) |
Honest read: the pacing phase did NOT make Normal force survival decisions for a bot that ignores the rules. Under-threat time stayed ~46-70 s and the dumb bot is still caught only once on Normal. What did change: Hard is now winnable, escapes have a head start, deaths no longer loop behind sealed gates, and the monsters appear earlier in the night. Monster screenshots: NIGHT_LOG_shots/before_*.png and after_*.png (5 monsters x close/mid/far, in-game torch lighting). The after set is darker, matte, no flat red, and was kept (scarier and the silhouette reads in the corridor).

### 3. What changed per phase (plain words)
- P1 Pacing: two real-input bots added (dumb = ignores every rule, smart = crouches near the Mess Count, keeps moving in the Roll-Caller's light, faces the Monitor, hides when chased, throws to break a chase, torch off near the Invigilator). Tuning kept: more monsters earlier (act 1 has the Mess Count, act 2 adds the Monitor, act 3 the Warden, act 4 the Invigilator); post-chase calm 15-30 s (x1.4 Story, x0.7 Hard); Roll-Caller/Invigilator are a little above sprint speed for the first 3 s of a chase; scripted hunters x1.0/1.18/1.25 by difficulty; sprint stamina shorter on Normal/Hard; 4/2/2 batteries by difficulty; a Mess Count patrols the courtyard in acts 1-3; a head start in the lights-out escape (needed for Hard); respawns at the escape goal instead of behind a sealed gate.
- P2 Forced decisions: partly done. The courtyard patrol is the one set piece where a monster walks the only way through. Corridor patrols (hostel, Warden awake in the hostel) were tried and REVERTED: the smart bot died in loops (two attempts, then reverted per the rules).
- P3 Tension feedback: monster signature sounds with a direction caption ("[wet breathing - left]") are tested at 18 m with no line of sight; the music/ambience drops for 2-4 s right before a monster is introduced or an escape starts; hiding = dark vignette + low-pass muffled sound on every bus + a breathing loop (hide_breath.ogg, generated by tools/make_hide_audio.py, original CC0, in CREDITS.md); music is three layers (dread -> pulse -> chase) driven by the one tension value, nothing but the chase is loud. Subtitles stay on, no voice acting, no downloaded audio.
- P4 Monster look: shader is matte (roughness 0.92, specular 0.08), colours desaturated, flat red replaced by dark grime and long wet streaks, thin rim light so the silhouette reads in a doorway; monsters animate in a stepped 10 frames a second while the world runs at full rate; only the two nearest monsters animate (budget). No model swapped (current ones are fine).
- P5 Touch: tapping the biometric machine failed because a finger landing slightly off hit nothing. Tap-to-interact now looks in widening rings around the finger (28/56/90 px); tests added for a tap 40-50 px off.
- P6: all tests rerun, build + signature, preview published (see above). Old walk bot for the hunted phase was replaced by the real-input bot (the old one teleported, had no noise or stamina, and died in a loop against a parked Monitor).
Reverted / not met: corridor patrols (death loops); dumb bot "caught once per act" on Normal; Story smart "0 catches".

### 4. QUESTIONS FOR RAHUL
1. To catch a rule-ignoring player in every act on Normal I would have to add something bigger than tuning: e.g. a second roaming hunter from act 1, or monsters that sense a sprinting player from further away. Want that (it makes Normal harder for everyone)?
2. Story gives one free break-free per night, so the smart bot is caught once. Keep it, or make Story catches non-lethal everywhere?
3. Corridor patrols that block the only path caused death loops. Do you want an adaptive mercy (after 2 deaths at one spot the monster starts further away) so they can be brought back?
4. Batteries on Normal are now 2 (was 4). Too tight for a phone player? Needs a real playthrough to judge.
5. The Monitor can park itself in the route to the north gate. A player must look at it and wait, or lure it. Is that fair, or should it never stand on the only path?

### 5. Check by eye and ear on the phone (max 5)
1. Act 1: do you hear something (wet breathing / footsteps) and see a direction caption BEFORE the first monster shows up?
2. Hide in a locker while chased: does it go dark at the edges, muffled, with breathing, and does it feel safe or claustrophobic?
3. The pause (silence) just before a chase starts: scary or does it feel like a bug?
4. Monsters in a dark corridor: do they read as a person-shaped shape, and is the stepped animation creepy or just laggy?
5. Tap the biometric machine and doors with your finger (not the E button): does it open every time?

## BASELINE (commit e40f3b5, results from this session's runs the previous evening, same code except the last small commits)
qa 18/0, route 28/0, route1 12/0, route3 11/0, route4 13/0, route5 11/0, route6 40/0, route7 38/0, campus 61/0 (67/0 --touch offscreen), rules 11/0, playthrough 131/0, full 118/0, f2 118/0, bake 7/0, perf 3/0.

Real-player bots (touch input, real physics; `--autotest=bot --bot=dumb|smart --difficulty=N`), BASELINE e40f3b5:
| bot | diff | finished | time s | grabs | deaths | threat s |
|---|---|---|---|---|---|---|
| dumb | Story | yes | 149 | 1 | 0 | 45 |
| dumb | Normal | yes | 149 | 1 | 0 | 45 |
| dumb | Hard | NO (act1 lights-out, 19 deaths in 250 s) | - | 19 | 19 | 136 |
| smart | Normal | yes | 172 | 2 | 1 | 46 |
| smart | Hard | NO (act1, 21 deaths in 270 s) | - | 21 | 21 | 143 |
(smart Story not run at baseline)


## LOG

### P1/P2 log (bots: `--autotest=bot --bot=dumb|smart --difficulty=0|1|2`)
Found while building real-input bots: the old walk bot teleports so noise()==0 (invisible to Mess Count, "still" to Roll-Caller). New bots drive the real Player (touch_move/touch_sprint/crouch/slide/vault).
Changes kept: act monsters shifted earlier (n0 Mess Count, n1 +Monitor, n2 +Warden, n3 +Invigilator, n4 +Roll-Caller); post-chase calm 15-30 s (x1.4/1/0.7); Roll-Caller/Invigilator chase burst 5.05 m/s for first 3 s; scripted escape hunters x1.18 (Normal) / x1.25 (Hard) speed; Warden "lights out" escape gets a 7 s head start (it used to be unwinnable on Hard: the Warden cut the player off at the junction, only the one Normal break-free saved the bot); stamina x1.2/0.8/0.7 by difficulty; batteries 4/2/2 by difficulty; thrown item can break a chase once the hunter has lost sight; director IDLE_LIMIT 16 s and sends a hunter toward where you are heading; courtyard patrol (one monster laps the courtyard each act: MC, MC, Warden, - ); checkpoint after an escape now wakes you at the escape GOAL (go_N), and a spawn behind a gate falls back to the courtyard (a death in act 3 used to respawn you inside the sealed tunnel, stuck for good).
Tried and reverted (2 attempts each, per rules): corridor patrols on the route to each page (a 2 m corridor has no way past a patrolling monster: death loops for both bots, the Warden in the hostel H-corridor and Invigilator in the exam approach); Warden awake in act 1 (hostel entrance death loop); shorter calm (12 s) -> Mess Count death loop in canteen on the walk to the exam hall.
NOT MET: "dumb bot caught at least once per act on Normal". It is caught in 0-1 of 5 acts (Hard: 2 of 5). The walking parts between set pieces are too quiet for a bot that never lingers. See QUESTIONS.
