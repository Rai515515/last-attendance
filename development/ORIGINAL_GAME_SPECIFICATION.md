# ORIGINAL GAME SPECIFICATION (reconstructed)

This document reconstructs the complete intended game from the owner-authored `DESIGN_V2.md`, the Phase 2/3 handoff (`HANDOFF.md`), the implemented scenes, and the dialogue/voice content already produced. It is the specification the final build is measured against. Where the baseline implementation differed, the difference is recorded in §12.

---

## 1. The rule of the building (developer canon — never stated as text in-game)

1. Everyone who enters is written **IN**. Leaving needs an **OUT** written by **someone else**. Nobody can sign themselves out.
2. Answering **"Present"** writes you IN again. Answer at the final roll call and you never leave.
3. Years ago, students in an unofficial night session were never signed out. The college called them transfers. Their echoes still walk C-Block; their rows sit open in the Departure Register.
4. The building rearranges itself only at fixed trigger points, and only when the player cannot see it happen (blackout, door transition, back turned).
5. Every failed night leaves a copy of the player behind. That copy is the double on CCTV; the PA voice that sounds like the player is a past player who chose to stay (Ending B).
6. The screen may lie (map, inventory, clocks). The save data never lies.

## 2. Setup and hook

- The player is a second-year B.Sc. student. Their practical-record notebook (internal assessment, due 9:00 AM) is in Classroom 101, C-Block. It is 11:38 PM and raining.
- The night guard lets them in: "Quick. Main door locks at eleven-forty. After that, OUT only through the machine."
- The player writes their name in the guard's late-entry register (the name-entry screen, shown as handwriting on the page).
- They press a thumb on the biometric machine: `IN 11:38 PM — DUPLICATE ENTRY. Previous IN: 11:38 PM`.
- At 11:40 the magnetic lock clunks shut. The machine shows `OUT NOT PERMITTED — SESSION OPEN`. The guard cabin is empty; rain drowns the knocking.

Goal ladder: get the notebook → get out → find out why OUT is refused → decide who signs whom out.

## 3. Map (four floors, ~22 spaces)

| Floor | Spaces |
|---|---|
| **G** | Portico + guard cabin (outside the glass) · Lobby (directory map, notice boards, biometric, lift) · Admin office (locked, seen through glass) · **PA / CCTV room** · Canteen corridor (shutters) + kitchen · Washroom + water cooler · Stair A · Stair B (chained until the finale) |
| **F1** | Long corridor (24 m, 18 m loop segment in Ch2) · Classroom 101 · Classroom 102 · Library annex · Computer lab (locked) · HOD cabin (locked) · Washroom with mirror · Water cooler |
| **Stair A** | six landing dressings: normal, wet, dim, old posters, flooded, 1990s |
| **F2** | 1990s version of F1: corridor (blackboards, CRT TV, slow fans) · Classrooms 201–204 · Lift lobby |
| **B1** | Records / Archive (Departure Register) · Generator room · Stair landing |

Loading: one scene per floor, swapped only through stair doors, the lift or blackouts.

## 4. Chapters

### Chapter 1 — Late Entry (G + Classroom 101) · ~7 min
1. Portico: rain, guard's line, late-entry register (T01). The turnstile opens only after the name is written.
2. Lobby: biometric IN shows DUPLICATE (T02). Take the fold-out map (T03, MAP_0). Notices: practical-record submission 9:00 AM; biometric OUT punch mandatory.
3. Stair A up works normally once. Note 01 lies folded on the F1 floor: "DO NOT GO TO THE SECOND FLOOR."
4. Classroom 101: the class register is fully filled — classmates marked P in the teacher's blue pen with a few realistic A's, Kavin A for the last three weeks, and the player's own row for today marked **P in the player's own handwriting**, black. The notebook is not on the desk.
5. Leaving 101 after reading the register (T05): lights flicker, blackout, clock jumps to 11:40, a magnetic lock clunks far below. Objective "Go back down."
6. Lobby: biometric OUT shows SESSION OPEN (T06); the glass door is locked; the corridor becomes the loop; autosave Chapter 2.

### Chapter 2 — Look Again (F1 loop) · ~10 min
1. Stair A up now opens the **Long Corridor loop**.
2. Note 02 at the loop start: "YOU HAVE ALREADY LEFT THIS ROOM." / reverse "CHECK YOUR BAG." (T07). The bag button pulses; opening the bag shows Note 01's slot empty (T08); the bag auto-opens after 20 s if ignored.
3. The wall notice "C-BLOCK CORRIDOR RULES" teaches the loop.
4. After 8 correct passes the corridor snaps back to the real F1 (T11, MAP_1) and opens:
   - Classroom 102: set for 60, 61 benches; a bench scrapes in the dark; Note 04 (T12).
   - Library annex: a returned book with Priya's library card (T13, evidence).
   - Washroom mirror: the reflection moves 0.7 s late, once (T14).
   - Water cooler: runs red-brown for 2 s on the first visit.
5. Loop rules: 60 % chance of exactly one anomaly per pass; the decision is only at a door (far door = nothing wrong, back door = something wrong). Right: chime, plate +1. Wrong: blackout, low tone, plate reset (after two wrong in a row: fail ramp, only obvious anomalies, plate −2). Corridor failures never count toward Ending D.

### Chapter 3 — Thirteen Steps (Stair A + F2) · ~8 min
1. Going up from F1 returns to the F1 landing (T15); after 3 up-loops Kavin's voice: "Not up. Go down."; after 5, a ↓ DOWN arrow.
2. Kavin's echo waits on the first landing going down, unavoidable (T16). He hands over Note 03 ("DON'T ANSWER WHEN YOUR NAME IS CALLED." / "YOU ALREADY DID."), says "To go up, keep going down." and "My ID is in two zero four. Don't leave it." Then vanishes in a flicker. Fleeing makes him reappear at the next landing.
3. Going down the landing signs read 1 → G → B1 → B2 → B3 → 2, each dressing older and wetter.
4. F2: 201 Note 01 taped unfolded to the door (T18, reverse now readable); 202 the old night-session chairs and attendance sheet (4 names, one blank row, all IN 11:38, no OUT); 203 the projector shows CCTV of the F1 corridor — and the player walking it (T19); 204 Kavin's ID card (T20, evidence).
5. The F2 lift is a one-way shortcut down to F1. The F2 stair down leads straight to B1 (T21, MAP_3, autosave Chapter 4).

### Chapter 4 — Departure Not Recorded (B1 + the PA / CCTV room) · ~8 min
1. **Records room (T22).** The guard is here, real, doing his rounds with a torch. Dialogue (player lines are inner thoughts):
   > "I know these names. Arjun was a senior. Priya used to be in the library. Karthik… I heard he moved away."
   > Guard: "That is what people were told."
   > "Then why does every entry say departure not recorded?"
   > Guard: "Because nobody signed them out."
   > "But they left, didn't they?"
   > Guard: "That is what their families were told."
   The guard leaves to "check the generator". He warns: "The PA room's open. Go and see what it wrote about you." His torch is found later in the generator room, still on.
2. **Departure Register.** Can be taken (into the bag). Columns: Name · IN · OUT · Signed by. Rows: Arjun, Priya, Karthik, Kavin, then the player (IN 11:38 PM, OUT blank). Signing mechanic §6.
3. **Generator room.** Door opens after the guard leaves. The torch on the floor, still on; the generator dead; a smell of diesel. A clipboard: the PA room key tag ("G · PA/CCTV — returned 11:40"). This confirms where to go.
4. **PA / CCTV room (G, now open from inside), T24.**
   - One monitor shows **the player's double** sitting in 101. Printing it gives the CCTV photo (`cctv_photo`).
   - The access-log printout is **Karthik's evidence** (`access_log`).
   - Pressing play on the PA's last announcement plays **the player's own voice**.
5. **T25.** The PA switches on by itself: "One student has yet to complete attendance." / "Please return to Classroom 101." Map becomes MAP_4: mostly blank, "YOU ARE HERE" outside the building, an **EXIT →** arrow to Stair B. Chapter 5; autosave.

### Chapter 5 — Roll Call (101 → chase → exit hub) · ~6 min
1. **101 (T26).** The room is dark; faint silhouettes fill the benches; the projector shows the register. The PA calls Arjun… Priya… Karthik… Kavin… and finally the player's name, shown in subtitles only (never voiced).
2. Each name offers **[Stay silent]** or **[Say "Present"]**. Present requires a 1.5 s hold (a stray tap cannot choose it).
   - **Present for a classmate** (a proxy, like answering for a friend): that classmate is written IN again. If they were already signed out, their silhouette shakes its head and nothing happens.
   - **Present for yourself** → **Ending E**.
3. **Silent at your name (T27).** The chopping from the kitchen becomes loud, and the lights die in sequence behind the player. There is no visible monster. If the dark catches the player, they restart from the Chapter 5 checkpoint.
4. The route runs down Stair A, now normal, to the lobby.
5. **Stair B** (unchained now) with the MAP_4 arrow leads to **Ending D**.
6. **Exit hub at the glass doors.** The guard is outside again. Options depend on state (§7). F fires automatically if eligible.

## 5. The Look Again corridor spec

- 18 m segment; doors 101–104 one side, courtyard windows the other; props: notice board, bench, water cooler, fans, fire bucket + extinguisher, CCTV dome, wall clock, far door EXIT → and a back door.
- Each pass: 60 % exactly one anomaly, else none. Decision only at a door. Walking direction alone never counts.
- Right: chime, plate +1 (0→8). Wrong: short blackout, low tone, plate reset.
- Fail ramp: after 2 wrong in a row, only obvious-tier anomalies for the rest of the loop; a wrong answer drops the plate by 2 (never below 0). After 4, "LOOK AGAIN" flashes. Corridor failures never count toward Ending D.
- Anomalies: 1 water cooler red · 2 student on the bench facing the wall · 3 daytime courtyard full of students · 4 door 103 open, full class silently facing the board · 5 all tubes off except one above a door · 6 clock backward · 7 fans spinning while the lights say power is off · 8 every door plate 101 · 9 notice "DEBARRED — <NAME> — attendance shortage" · 10 Arjun's photo with eyes scratched out (**collectible evidence**) · 11 extinguisher replaced by a red school bag · 12 CCTV dome follows you · 13 your bag at the far door · 14 feet under the far door · 15 footsteps continue after you stop · 16 PA whispers your roll number.
- **Arjun's photo must be guaranteed discoverable** (audit fix): it is forced into the anomaly pool before the loop can be completed if not yet collected.

## 6. Evidence and signing out

| Person | Evidence | Where |
|---|---|---|
| Arjun (senior, "transferred") | Photo from the notice board | Ch2 loop, anomaly 10 (guaranteed) |
| Priya ("went home") | Library card | Ch2, library annex |
| Kavin (friend, "transferred") | ID card | Ch3, room 204 |
| Karthik ("moved towns") | ID access-log printout | Ch4, PA room |

- Open the register from the bag (or the Records table), tap a name's OUT box. Signing is allowed only if the player holds that person's evidence. Without it: "You don't know when they left."
- Signing writes an OUT time, autosaves, and makes the building angrier:
  1. first signature: faint chopping starts.
  2. second: a zone's lights die.
  3. third: doors slam on the route.
  4. fourth: the chase in Ch5 starts faster.
- The register is portable: players can sign in any order. This fixes the problem that Karthik's evidence is found after the Records room.

## 7. Endings (6)

| Ending | Where | Condition | Final image |
|---|---|---|---|
| **E — Present** | Roll call | Say "Present" for yourself | Morning; the player sits at the back of 101 as another student's name is called |
| **D — The Loop** | Stair B | During the chase, follow the MAP_4 EXIT arrow | Portico, 11:38 PM, Note 01 on the floor, "DAY 2" |
| **F — Departure** (secret, true) | Exit hub (automatic) | All 4 signed + silent at roll call | Kavin's echo stands beside the guard and signs the player out. Doors open at dawn. The player holds the real notebook (Kavin had it). Phone: "Attendance: ABSENT" |
| **C — The Replacement** | Exit hub (choice) | Saw the CCTV double + took the CCTV photo | The double at the door: "Sign me out. I'll come back for you." **Sign him out**: he leaves with the player's notebook; CCTV shows one student left inside |
| **B — The Witness** | Exit hub (choice) | ≥ 3 signed | **Stay**: the player returns to Records; next night a new student stands at the glass, and the PA voice is the player's |
| **A — Walk Out** (default) | Exit hub (choice) | Always available | The guard writes OUT in his late-entry register and the lock opens. The notebook stays inside. Phone: "Attendance updated: PRESENT 11:38 PM" |

Priority:
1. E and D end the game before the exit hub.
2. At the hub, F fires automatically if eligible and replaces the choice menu.
3. Otherwise the player chooses from {A, plus C if eligible, plus B if eligible}.
4. Endings are never picked at random.

## 8. Flags and triggers

See `NARRATIVE_STATE_MAP.md` for the authoritative flag/trigger tables. Important state:
`player_name`, `chapter`, `map_state`, `corridor_mode`, `loop_progress`, `signed{arjun,priya,karthik,kavin}`, `evidence{...}`,
`register_taken`, `kavin_met`, `stair_up_loops`, `cctv_double_seen`, `cctv_photo_taken`, `arjun_photo_taken`,
`photo_taken` (legacy), `rollcall{}`, `proxy_given`, `guard_met`, `torch_found`, `pa_room_visited`, `pa_call_done`,
`chase_active`, `chase_caught`, `ending`.

## 9. Presentation rules

- Semi-realistic low-poly with real photo textures; Indian college details; baked vertex lighting; ≤ 6 dynamic lights; glowing tube meshes; 512–1024 px textures; ≤ 150k triangles and ≤ 300 draw calls on screen.
- Subtitles always on, including sound captions. Inner thoughts are italic with no speaker label.
- Audio: night traffic/crickets, rain, 3D tube hum, footsteps tied to speed, doors, paper, chair creak, PA tannoy, chase percussion tied to chopping, three stingers. Silence is a tool; no repeating horror stingers.
- Comfort: reduce flicker option; adjustable master/music/SFX/voice; look sensitivity and invert-Y.
- The game never explains the rule of the building outright. Every ending leaves at least one question open.

## 10. Save/load

- Autosave at each chapter start and after each signature (DESIGN_V2 §4).
- Checkpoint = level, spawn, all story flags, inventory, player name.
- The save data never lies: the save always reflects the true flags, even when the on-screen map/clock contradicts them.
- Continue is offered on the title screen when a checkpoint exists.

## 11. Acceptance definition

A finished build: all five chapters playable start-to-finish; every chapter's opening objective, interactions, flags, transitions and consequences verified; all six endings independently reachable and verified; no placeholder text in shipped content; save/load works in every chapter; builds succeed for Linux, Web and Android; automated narrative routes plus manual play evidence exist.

## 12. Baseline discrepancies found before completion work

1. **Chapter 4 was a placeholder.** B1 contained a locked generator door and a chained register; no guard, no signing, no PA room interior, no Chapter 5.
2. **Chapters 5 and all six endings were unimplemented.** `photo_taken` existed but no ending consumed it.
3. **The Arjun photo conflated two different photographs.** A single `photo_taken` flag was set when the loop photo was picked up; the CCTV photo did not exist. Ending C's condition could therefore be satisfied by the wrong item.
4. **Arjun's photo was randomly selected** (1 of 16 anomalies, 60 % per pass) and could be missed for an entire run, blocking Ending F.
5. **`b1` objective still read "Chapter 4 — coming next."** and the hints ended with "This is as far as it goes for now."
6. **MAP_4 did not exist**; the map viewer had no blank/exit state.
7. The `unused` dialogue file held five recorded lines (guard_families, kavin_signed_out, pa_incomplete, pa_return, kavin_dont_answer) intended for Chapter 4/5, never loaded.
