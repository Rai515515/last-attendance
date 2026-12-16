# SYSTEMS SPECIFICATION — LAST-ATTENDANCE

This document specifies every gameplay system that must be present in the finished game, its implementation hook, its observable behaviour, and the test that proves it.

---

## S1 — Player movement and look (`scripts/player.gd`)

- First-person character: walk, sprint, mouse/touch look, gravity, step height, collision layer 1.
- Inputs are built by `GameState._register_inputs()`: WASD, Shift sprint, E interact, Tab/I inventory, H hint, Esc pause, F3 FPS.
- `input_enabled` is false during transitions, viewers, pause, endings.
- Look sensitivity multiplies mouse and touch look (0.3–3.0); optional invert-Y.
- **Tests:** every route walks with `_walk_to`/`_route`; `--autotest=touch` checks fixed joystick, look zone, tap-to-interact; `--autotest=full` checks mouse capture and FPS.

## S2 — Interaction ray (`scripts/interactable.gd`, `player.gd`)

- A ray from the camera finds the nearest enabled `Interactable` within range; the HUD shows its prompt.
- E / tap calls `interact()`, which emits `event("interact", id)` to the level → Story.
- Interactables can be disabled (`set_interactable`) to remove prompts without deleting geometry.
- **Tests:** `--autotest=ch4` drives every Chapter 4 interactable through the real ray; `fallback_uses` records any test that had to call `interact()` directly (route tests fail if non-empty).

## S3 — Inventory and viewers (`scripts/ui.gd`, `main.gd`)

- Bag holds ids from `GameState.inventory`; the inventory panel lists `ITEM_TITLES`.
- Choosing an item opens a full-screen viewer (`open_viewer(id)`), mode `VIEWING`; Close returns to the inventory or play.
- Viewers: `campus_map`, `note_01`–`note_04` (with reverse side), `arjun_photo`, `kavin_id`, `departure_register`, `access_log`, `cctv_photo`, `cctv_live`, `torch`, `clipboard`, `notebook`, `sheet_202`, `rules`.
- Notes support `turn_note()` (front/back), setting `note_XX_back_read`.
- **Tests:** `--autotest=full` (Note 02/bag), `route3` (auto-open bag), `ch4` (register/log/torch/clipboard/photo viewers).

## S4 — Evidence and the Departure Register

- Evidence keys: `arjun`, `priya`, `karthik`, `kavin`. Sources: loop photo, returned book, access log, ID card.
- Register: portable item `departure_register`; only obtainable in B1 after T22.
- `sign_person(person)` rules:
  - refused if `signed[person]` already true;
  - refused without `register_taken`;
  - refused without `evidence_held(person)`;
  - writes `signed[person]=true`, fires T23, saves a checkpoint, plays the building reaction;
  - the player's own row is never a signable row.
- Reactions: 1 → distant chopping; 2 → tube blackout; 3 → door slam; 4 → `chase_speed=1.25` + stinger.
- **Tests:** `--autotest=ch4` (take/sign/refuse own row/1 of 4); `--autotest=endings` (B and F eligibility depend on 3/4 signatures).

## S5 — The Look Again loop (`story.gd`, `level_loop.gd`)

- Decision at a door only: `decide("far")` = “nothing wrong”, `decide("back")` = “something wrong”.
- `correct = (door=="back") == (anomaly!=0)`.
- Right: `loop_progress++`, chime, plate advances. Wrong: blackout, tone, reset or −2 under the ramp.
- Fail ramp after 2 consecutive wrong: only obvious anomalies, soft loss; “LOOK AGAIN” after 4.
- `loop_progress == 8` completes the loop (T11).
- 18 anomalies with tiers; the first pass is always clean; anomaly 10 (Arjun's photo) is excluded once collected and **forced every third pass until then**.
- **Tests:** `full`, `route3`, `route4`, `route5`.

## S6 — Stairs and the impossible descent (`level_stair.gd`)

- Stair A: up from F1 returns to F1 (`stair_up_loops++`); Kavin voice at 3; arrow sign at 5 (T15).
- Kavin on the first landing going down (T16) hands Note 03, says “204”, vanishes; he cannot be skipped.
- Descent chain 1 → G → B1 → B2 → B3 → 2 (T17); each landing dressed progressively older.
- F2 stair down → B1 (T21). Lift is a one-way F2 → F1 shortcut.
- **Tests:** `--autotest=ch3`, `route6`, `route7`.

## S7 — Chapter 4 sequence (B1 + PA room)

- T22 guard dialogue in Records; opens the generator door and service stair after 11 s.
- `departure_register` portable.
- Generator: torch (T22B), clipboard key tag.
- Service stair → G canteen (only after `guard_met`).
- PA room: monitor (T24), print (T24_PHOTO, separate `cctv_photo_taken`), access log (Karthik), playback (T24_VOICE).
- T25 auto PA call after the monitor was viewed: `chapter=5`, MAP_4, checkpoint `g/pa_room`.
- **Tests:** `--autotest=ch4` (full walk + every flag).

## S8 — Chapter 5 roll call (`ui.gd`, `story.gd`)

- `start_rollcall()` only if `pa_call_done` and the player is in F1; sets `rollcall_active`, darkens the room, shows silhouettes.
- Order: Arjun, Priya, Karthik, Kavin, player. Each name opens a panel; “Stay silent” is a tap; “Say Present” needs a 1.5 s hold.
- Proxy Present for a classmate: `proxy_given++`; if already signed, the silhouette shakes its head and the answer is recorded silent.
- Player Present → Ending E. Player silent → chase (T27).
- **Tests:** `--autotest=ch5` (all five names, proxy, silent, chase); `--autotest=endings` (E).

## S9 — The chase (`story.gd`)

- 60 s divided by `chase_speed` (1.0 base, 1.25 after four signatures).
- Lights decay with the remaining time; chopping every 1.5 s; no visible monster.
- Reaching the ground floor does **not** end the chase; the glass doors do (exit hub) or Stair B (Ending D).
- Timer expiry → caught: lights out, checkpoint reload `f1/room101_ch5`, roll call repeats.
- **Tests:** `--autotest=ch5` (timer forced short, caught reload, Stair B → D); `--autotest=endings` (D outside chase refused).

## S10 — Exit hub and endings

- At the glass doors after the chase: F automatic if 4 signed + player silent; else options A always, C if double+photo, B if ≥3 signed.
- `hub_choice` re-validates B/C (defence in depth).
- Ending screens pause the tree (`Mode.ENDING`), show title/body/final line, and return to the title.
- **Tests:** `--autotest=endings` (six positives + four negatives).

## S11 — HUD, pause, options (`ui.gd`, `audio_panel.gd`)

- Objective + clock, subtitle panel, interaction prompt, message/flash labels, bag hint, FPS toggle.
- Pause: Resume, Options, Hint, Title, Quit.
- Options: Master/Music/SFX/Voice volumes, mute all, look sensitivity, invert Y, reduce flicker, hint mode, touch controls.
- All text ≥ 28 px at 1280×720; touch targets ≥ 96 px.
- **Tests:** `--autotest=layout` (phone shapes, text size, touch targets), `--autotest=hints`, `--autotest=full` (audio buses), `--autotest=touch`.

## S12 — Hints (`scripts/hints.gd`)

- 90 s idle → prompt; tap / H / pause Hint → next hint; level 1 → 2; Off/Manual; suppressed during dialogue, the register and the chase.
- **Tests:** `--autotest=hints`.

## S13 — Audio (`scripts/audio_director.gd`)

- Four buses; music crossfade; ambience per level; SFX pool with positional variants; voice with subtitle timing; stingers; focus-loss pause; mute-all.
- `--mute` test flag silences the whole run (used for development builds).
- **Tests:** `--autotest=full` (bus existence/peak), `touch` (audio panel).

## S14 — Touch / web (`touch_controls.gd`, `touch_bridge.gd`)

- Fixed joystick, look zone, tap-to-interact, sprint/inventory/pause buttons; safe-area insets; iOS audio unlock via the web head helper.
- **Tests:** `--autotest=touch`, `--autotest=layout`; web debug hooks (`?debug=1`, `?warp=`) publish state for a browser harness.

## S15 — Save/load

- See `SAVE_LOAD_SPECIFICATION.md`. One checkpoint slot; deep-merge load; Continue only when a checkpoint exists.
- **Tests:** `--autotest=relaunch`, plus checkpoint checks in `full`, `ch3`, `ch4`, `ch5`.

## S16 — Autotest harness (`scripts/autotest.gd`)

- Inert unless `--autotest=` or `?debug=1`. Modes: `full`, `ch3`, `ch4`, `ch5`, `endings`, `route1/3/4/5/6/7`, `relaunch`, `touch`, `layout`, `hints`, `monkey`, `bake`, `gallery`.
- `--mute` disables audio; `--speed=N` scales time; `--report=path` writes JSON evidence; `--shots=dir` saves screenshots.
- Warp stages: `lobby`, `register`, `stair`, `f1`, `loop`, `ch3`, `f2`, `f1real`, `ch4`, `ch5`, `hub`.
- **Tests:** the harness is itself the test driver; `_finish()` writes the report and exits with code 1 on failure.

---

## Acceptance criteria (all systems)

1. No system may block chapter progression through a random outcome.
2. Every critical item/evidence has a deterministic source.
3. Every level transition goes through `Main.go` and produces a checkpoint where specified.
4. Every modal (`viewer`, `name register`, `roll call`, `hub`) freezes player movement and cannot be closed by the wrong key.
5. Every ending is reachable only through its stated conditions and cannot be triggered by an ineligible choice.
6. The game remains playable at 1280×720, on a phone aspect ratio, and on the Web build.
