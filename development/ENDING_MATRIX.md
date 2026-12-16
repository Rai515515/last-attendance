# ENDING MATRIX — LAST-ATTENDANCE

Source of truth: `DESIGN_V2.md` §7 (Endings) and §6 (Departure Register). Priority is fixed:

1. **E** (Present for yourself, at the roll call) and **D** (Stair B during the chase) end the night **before** the exit hub.
2. At the hub, **F** fires automatically if eligible and replaces the choice menu.
3. Otherwise the hub offers **A** always, **C** if the double was seen **and** the CCTV still was printed, **B** if at least three people were signed out.

Endings are never random. `photo_taken` (the old conflated flag) is kept in saves for backward compatibility but **no ending reads it**. The separate flags are `arjun_photo_taken` (the loop evidence photo) and `cctv_photo_taken` (the printed PA-room still).

---

## Matrix

| Ending ID | Narrative title | Prerequisites | Story flags (exact) | Critical decisions | Trigger | Narrative outcome | Unique presentation | Verification |
|---|---|---|---|---|---|---|---|---|
| **A** | Walk Out (default) | Reach the exit hub after the chase | `chase_finished == true`; no other ending required | Interact with the glass doors, then choose “Ask the guard to write you out” | `story.hub_choice("A")` implemented by `ending_A()` | The guard writes OUT in his own late-entry register; the magnetic lock releases; the notebook stays inside; morning marks the player PRESENT | Ending A screen; final line `PHONE — ATTENDANCE UPDATED: PRESENT 11:38 PM` | `--autotest=endings` → “A: Walk Out -> ENDING A”; shot `60_ending_A` |
| **B** | The Witness | Chase finished; **at least 3 of 4 classmates signed out** | `chase_finished == true`; `signed_count() >= 3` | At the hub, choose “Stay” | `story.hub_choice("B")`, guarded by `signed_count() >= 3` | The player returns to Records and writes the next line; next night a new student stands at the glass and the PA speaks in the player's voice | Ending B screen; final line `PA — ONE STUDENT HAS YET TO COMPLETE ATTENDANCE` | `--autotest=endings` → B positive + “fewer than three signed is not eligible”; shot `61_ending_B` |
| **C** | The Replacement | Chase finished; the CCTV double was seen; the CCTV still was printed | `chase_finished == true`; `cctv_double_seen == true`; `cctv_photo_taken == true` | At the hub, choose “Sign him out” | `story.hub_choice("C")`, guarded by both CCTV flags | The double leaves with the player's notebook; CAM 04 later shows one student still seated in 101 | Ending C screen; final line `CAM 04 — 101 — ONE STUDENT SEATED` | `--autotest=endings` → C positive + “double without the photo is not eligible”; shot `62_ending_C` |
| **D** | The Loop | During the Chapter 5 chase, follow the MAP_4 EXIT to Stair B | `chase_active == true`; `stair_b_open == true` | Interact with `stair_b` before the dark catches the player | `story.on_event("interact","stair_b")` → `ending_D()` only while `chase_active` | Portico at 11:38 PM, the guard's register already has one line in the player's hand, Note 01 folded on the step: DAY 2 | Ending D screen; final line `11:38 PM — LATE ENTRY` | `--autotest=ch5` (Stair B after the roll call) and `--autotest=endings` D positive + “without the chase does nothing”; shots `52_ending_D`, `65_ending_D` |
| **E** | Present | Reach the Chapter 5 roll call; hear your own name | `rollcall_done == true`; `pa_call_done == true` | Hold “Present” 1.5 s for **yourself** at the final name | `story.rollcall_choice("player","present")` → `ending_E()` | Morning; the player sits at the back of 101 while another name is called; the register already has `P` beside the player's name | Ending E screen; final line `ATTENDANCE — PRESENT` | `--autotest=ch5` checks the hold/proxy flow; `--autotest=endings` E positive; shot `64_ending_E` |
| **F** | Departure (secret, “true” ending) | **All four** classmates signed out **and** silence at the player's own name | `signed_count() == 4`; `rollcall.player == "silent"`; `chase_finished == true` | Sign all four in the Departure Register, stay silent at the roll call, survive to the glass doors | At the hub, `t29_hub()` fires `ending_F()` automatically and never shows the menu | Kavin's echo signs the player out beside the guard; the real notebook is returned; dawn; phone reads ATTENDANCE: ABSENT | Ending F screen; final line `PHONE — ATTENDANCE: ABSENT` | `--autotest=endings` F positive + “all signed but Present for yourself does not fire F”; shot `63_ending_F` |

---

## Evidence required for the four signatures

| Person | Evidence | Where |
|---|---|---|
| Arjun | `evidence.arjun`, `arjun_photo_taken` | Chapter 2 loop, anomaly 10 “Arjun's photo with the eyes scratched out” (forced every third pass until collected) |
| Priya | `evidence.priya` | Chapter 3, the returned library book in the Library annex (`returned_book`) |
| Karthik | `evidence.karthik` | Chapter 4, the PA-room access-log printout (`access_log`) |
| Kavin | `evidence.kavin` | Chapter 3, Kavin's ID card in room 204 (`kavin_id`) |

Signing also requires `register_taken` (the Departure Register from B1) and the player can never sign their own row.

---

## Reproducible routes

All commands run from `~/games/last-attendance` with `XDG_CONFIG_HOME=~/apps/godot/config` and a display; add `--mute` to keep audio off.

### Ending A
```
~/apps/godot/godot --path . -- --autotest=endings --mute --report=/tmp/endings.json
```
Sub-check: warp `hub` → `story.t29_hub()` → choose A. Also reachable in normal play by finishing Chapter 5, reaching the glass doors, and choosing A.

### Ending B
Normal route: reach Chapter 4, sign at least three of Arjun/Priya/Karthik/Kavin, finish Chapter 5, reach the glass doors, choose “Stay”.
Automated: `--autotest=endings` sets three signatures and calls `hub_choice("B")`.

### Ending C
Normal route: in the PA room, view the monitor (`T24`) **and** print the still (`T24_PHOTO`), finish Chapter 5, reach the glass doors, choose “Sign him out”.
Automated: `--autotest=endings` sets `cctv_double_seen` + `cctv_photo_taken` and calls `hub_choice("C")`.

### Ending D
Normal route: stay silent at your name, then run to the canteen and interact with Stair B before the 60 s chase timer ends.
Automated: `--autotest=ch5` does the real roll call + chase and takes Stair B; `--autotest=endings` covers the negative case first.

### Ending E
Normal route: in Classroom 101 at the final roll call, hold “Present” for 1.5 s at your own name.
Automated: `--autotest=ch5` exercises `rollcall_hold_complete()`; `--autotest=endings` verifies the ending result.

### Ending F
Normal route:
1. Loop: collect Arjun's photo (guaranteed by the every-third-pass force).
2. Library annex: Priya's returned book.
3. Room 204: Kavin's ID.
4. B1: take the Departure Register, then sign all four in the register UI.
5. PA room: gather the access log and print the CCTV still (optional for F, needed for C).
6. Return to 101, stay silent at every name including your own.
7. Run the chase, reach the glass doors: F fires automatically.
Automated: `--autotest=endings` sets all four signatures + silent roll call and calls `t29_hub()`.

---

## Anti-false-positive checks (implemented in `--autotest=endings`)

- B is refused with fewer than three signatures.
- C is refused with the double seen but no printed photo.
- F is refused when all four are signed but the player answered “Present”.
- D is refused outside an active chase.
- The old `photo_taken` flag is never read by any ending.
