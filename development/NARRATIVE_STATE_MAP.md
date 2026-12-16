# NARRATIVE STATE MAP

Authoritative mapping of story flags, items, triggers and ending eligibility. Mirrors `scripts/game_state.gd`, `scripts/story.gd`, `scripts/ui.gd`.

## 1. Persistent state (`GameState.s`, saved at every checkpoint)

| Key | Values | Set by | Meaning |
|---|---|---|---|
| `chapter` | 1–5 | T01, T06, T16/T17, T21, T25 | current chapter (checkpoint label) |
| `map_state` | −1…4 | T03, T11, T17, T21, T25 | MAP_0…MAP_4 |
| `corridor_mode` | `normal`/`loop`/`real` | T06, T11 | F1 corridor behaviour |
| `loop_progress` | 0–8 | T09/T10 | correct passes |
| `loop_fail_streak`, `loop_ramp`, `loop_passes`, `loop_fails_total` | ints/bool | T09/T10 | fail-ramp bookkeeping |
| `note_01..04_front_read`, `*_back_read`, `*_visible` | bool | note viewers | note states |
| `evidence` | `{arjun,priya,karthik,kavin}: bool` | T13, T20, T24, loop photo | who can be signed out |
| `signed` | `{arjun,priya,karthik,kavin}: bool` | T23 | OUT written |
| `register_taken` | bool | T22 | Departure Register in the bag |
| `kavin_met` | bool | T16 | Kavin handed over Note 03 |
| `stair_up_loops` | int | T15 | impossible-staircase counter |
| `cctv_double_seen` | bool | T24 | saw the double on the monitor |
| `cctv_photo_taken` | bool | T24 | printed the CCTV photo |
| `arjun_photo_taken` | bool | loop anomaly 10 | collected Arjun's scrapbook photo |
| `photo_taken` | bool | legacy | no longer read by any condition (kept for save compatibility) |
| `rollcall` | `{arjun,priya,karthik,kavin,player: "silent"/"present"}` | T26 | final roll call |
| `proxy_given` | int | T26 | classmates answered Present for |
| `ending` | `""`/`A`–`F` | T26–T29 | final ending |
| `name_written`, `biometric_in`, `register_read`, `blackout_done`, `session_open`, `bag_checked`, `loop_done`, `room102_seen`, `mirror_seen`, `cooler_red_seen` | bool | T01–T14 | early bookkeeping |
| `guard_met` | bool | T22 | Records guard dialogue done |
| `torch_found` | bool | T22B | guard's torch picked up / seen in the generator room |
| `pa_room_visited` | bool | T24 | first PA-room interaction |
| `pa_call_done` | bool | T25 | PA auto-call and MAP_4 |
| `chase_started`, `chase_finished`, `chase_caught` | bool | T27 | chase state (not saved mid-chase; a caught player reloads the Ch5 checkpoint) |
| `stair_b_open` | bool | T27 | Stair B unchained |
| `hint_level`… | — | Hints | not persisted |
| `seen` | dict of one-shot beats | various | notices, lines, arrivals |
| `time` | string | T01/T05/endings | HUD clock |
| `objective` | string | various | current objective |

`rollcall` and `signed`/`evidence` are dictionaries; `load_checkpoint()` merges them into a fresh default dictionary, so older saves without the new keys still load with defaults (false / empty).

## 2. Inventory ids (`GameState.ITEM_TITLES`)

`campus_map`, `note_01`, `note_02`, `note_03`, `note_04`, `arjun_photo`, `priya_card`, `kavin_id`, `departure_register`, `access_log`, `cctv_photo`, `torch`, `notebook`.

## 3. Trigger table

| ID | Where | Requires | Does |
|---|---|---|---|
| T01 | Portico register | — | name → `player_name`; turnstile opens; autosave G |
| T02 | Biometric IN | T01 (or fallback) | DUPLICATE screen |
| T03 | Directory | — | MAP_0 |
| T04 | 101 register | — | register viewer; inner thoughts |
| T05 | 101 exit volume | T04 | flicker + blackout; 11:40; lock SFX; objective "Go back down" |
| T06 | Biometric OUT | T05 | SESSION OPEN; glass locked; corridor loop; autosave Ch2 |
| T07 | Loop note 02 | T06 | Note 02 |
| T08 | Bag after Note 02 reverse | T07 | Note 01 slot empty; auto-open after 20 s |
| T09/T10 | Loop far/back door | — | evaluate anomaly; progress or reset |
| T11 | Loop complete | progress 8 | corridor real; MAP_1; 102/library/washroom open; autosave F1 |
| T12–T14 | 102 / library / mirror | T11 | Note 04 / Priya card / delayed mirror |
| T15 | Stair A up from 1 | T11 | return to 1; hint at 3; arrow at 5 |
| T16 | First landing down | T11 | Kavin echo; Note 03; `kavin_met` |
| T17 | B3 → 2 | T16 | F2; MAP_2; autosave Ch3 |
| T18–T20 | 201 / 203 / 204 | T17 | Note 01 reverse / CCTV / Kavin ID |
| T21 | F2 stair down | T17 | B1; MAP_3; autosave Ch4 |
| T22 | Records room, first entry + guard | T21 | guard dialogue; guard leaves; generator unlocked; register takeable; objective → PA room |
| T22B | Generator room | T22 | torch, still on; clipboard points to the PA room; optional |
| T23 | Sign(person) | evidence[person] + register in bag | write OUT; autosave; building reaction (1 chopping, 2 lights die, 3 doors slam, 4 faster chase) |
| T24 | PA / CCTV room | T22 | CCTV double; print photo (`cctv_photo`, `cctv_photo_taken`, `cctv_double_seen`); access log (Karthik evidence); own-voice playback |
| T25 | Auto after T22 + double seen | T24 | PA call; MAP_4; objective 101; Ch5; autosave |
| T26 | 101 enter, chapter 5 | T25 | roll call; per name silent/present (hold 1.5 s); Present for self → E |
| T27 | Silent at own name | T26 | chopping; lights die; chase; caught → reload Ch5 checkpoint |
| T28 | Stair B during chase | T27 | Ending D |
| T29 | Exit hub (glass doors) | T27 | F automatic if eligible; else A / C / B |

## 4. Signing rule

```
can_sign(p) = register_taken and evidence[p] and not signed[p]
signed_count() = signed.values().count(true)
all_signed() = signed_count() == 4
```
Signing from the bag register or the Records table opens the same viewer. Without evidence: message "You don't know when they left."

## 5. Ending eligibility (exact)

| Ending | Predicate | Hook |
|---|---|---|
| E | `rollcall.player == "present"` | T26, immediately at roll call |
| D | `chase_started and player uses Stair B` | T28 |
| F | `all_signed() and rollcall.player == "silent" and not rollcall.values().has("present")` | T29, automatic on hub entry |
| C | `cctv_double_seen and cctv_photo_taken` | hub choice "Sign him out" |
| B | `signed_count() >= 3` | hub choice "Stay" |
| A | always | hub choice "Ask the guard to write you out" |

`F` overrides the menu. `E` and `D` never reach the hub. No ending is chosen randomly; corridor failures never set `ending`.

## 6. Story triggers already implemented (T01–T21)

Implemented in `scripts/story.gd`; verified by `--autotest=full`, `ch3`, `route6`, `route7`. Behaviour matches the spec except the discrepancies listed in `ORIGINAL_GAME_SPECIFICATION.md` §12.

## 7. Checkpoint / save layout (`user://save.cfg`)

```
[player] name
[settings] look_sensitivity, invert_y, reduce_flicker
[checkpoint] level, spawn, story=<JSON of GameState.s>, inventory=<JSON array>, saved_at
```
`clear_checkpoint()` on New game. `load_checkpoint()` resets to defaults, merges saved keys, coerces ints, restores inventory and name.

## 8. Test hooks

- `Autotest.warp_target(stage)` sets flags and returns `[level, spawn, opts]`; used by `?debug=1&warp=` and test modes. Stages needed for Ch4/Ch5: `b1rec` (Records after T21), `pach4` (PA room, T22 done), `ch5` (101 before roll call), `hub` (lobby, chase finished), `stairb`.
- `story.force_ending(id)` must only be used by tests to render an ending screen (never by gameplay).
- `ui.rollcall_hold(choice)` / `ui.rollcall_press(choice)` for tests; `ui.hub_choose(id)`.
