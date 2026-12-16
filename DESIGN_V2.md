# THE LAST ATTENDANCE — Design v2 (26 Nov 2026)

Source of truth for building. Replaces GDD v1 wherever they differ.
Kept from v1 (the core): student returns to a functioning Indian college at night for a forgotten notebook; attendance already marked in their handwriting; the building rearranges itself; an old Departure Register of students who "transferred"; missing friend Kavin; several endings; no combat.

---

## 0. Why v2

| Problem in v1 / current build | v2 answer |
|---|---|
| Map is 3 rooms. No very long hallway, no impossible staircase | 4 floors, ~22 spaces, built from reused modular kits (§3) |
| Player only walks and reads; no mechanic tied to the theme | Two core mechanics: the **Look Again corridor** (spot what's wrong) and **signing people out** of the Departure Register (§5, §6) |
| Player could just walk out of the front door | Main door locks at 11:40; the biometric machine refuses OUT (§2) |
| Endings had no single logic | One rule decides everything: *you can't sign yourself out* (§1) |
| Desktop design | Mobile rules: chapters, autosave, touch UI, audio unlock, perf budget (§9) |

---

## 1. The rule of the building (developer canon — never shown as text)

1. Everyone who enters is written **IN**. Leaving needs an **OUT** written by **someone else**. Nobody can sign themselves out.
2. Answering **"Present"** writes you IN again. Answer at the final roll call and you never leave.
3. Years ago, students in an unofficial night session were never signed out. The college called them transfers. Their echoes still walk C-Block; their rows sit open in the Departure Register.
4. The building rearranges itself only at fixed trigger points, and only when the player can't see it happen (blackout, door transition, back turned).
5. Every failed night leaves a copy of the player behind. That copy is the double on CCTV, and the PA voice that sounds like the player is a past player who chose to stay (Ending B).
6. The screen may lie (map, inventory, clocks). The save data never lies.

Tagline: **It records who is present. It never records who leaves.**

---

### 1a. Roaming rule (owner, 2026-12-14; overrides anything below)
Monsters are not locked to a zone: all roam the whole campus, each keeping its own detection rule. Full text: `development/DECISIONS.md` D-027.

## 2. Story v2

**Setup.** The player is a 2nd-year student. Their practical record notebook (internal assessment, due 9:00 AM tomorrow) is in Classroom 101 of C-Block. 11:38 PM, raining. The night guard lets them in: "Quick. Main door locks at 11:40. After that, OUT only through the machine."

**Hook.**
1. The player writes their name in the guard's late-entry register. This is the name-entry screen, shown as handwriting on the page.
2. They press a thumb on the biometric machine, which shows: `IN 11:38 PM — DUPLICATE ENTRY. Previous IN: 11:38 PM`.

**Why they can't just leave.** At 11:40 the main door's magnetic lock clunks shut. The biometric machine shows: `OUT NOT PERMITTED — SESSION OPEN`. The guard cabin outside the glass is empty, and the rain drowns out the player's knocking.

**Goal ladder (what the player wants, in order).**
1. Get the notebook.
2. Get out.
3. Find out why OUT is refused.
4. Decide who signs whom out.

---

## 3. Map v2 (4 floors, ~22 spaces, ~10 unique kits)

| Floor | Spaces | Kit reuse |
|---|---|---|
| **G** Ground | Portico + guard cabin (outside the glass) · Lobby (directory map, notice boards, biometric machine, lift) · Admin office (locked, seen through glass) · PA / CCTV room · Canteen corridor (shutters) + canteen kitchen (source of the chopping) · Washroom + water cooler · Stair A · Stair B (emergency, chained until the finale) | lobby kit, corridor kit |
| **F1** First | **Long Corridor** (real length 24 m; loop segment 18 m — both shortened 40 % on 27 Nov 2026) · Classroom 101 · Classroom 102 (west) · Library annex (east, opposite 101) · Computer lab (locked) · HOD cabin (locked) · Washroom with mirror · Water cooler | corridor kit, classroom kit |
| **Stair A** | 6 landing variants: normal, wet, dim, old posters, flooded, 1990s green paint | 1 landing mesh + dressing swaps |
| **F2** Forbidden (1990s version of F1) | Old corridor (blackboards, CRT TV, slow fans) · Classrooms 201–204 · Lift lobby | F1 kits + old textures |
| **B1** Basement | Records / Archive (Departure Register) · Generator room (the guard's torch) · Stair landing | small archive kit |

Loading: one scene per floor. Swaps only through stair doors or blackouts. The portico/exterior is used only in Ch1 and the endings.

```
F2   [201][202][203][204]====old corridor====[LIFT]
                   ^ reached only by going DOWN Stair A
F1   [101][102][LIB]=========LONG CORRIDOR (loop in Ch2)=========[WC/mirror][LIFT]
       |                                                            |
G    [Lobby: map, notices, BIOMETRIC]--[PA/CCTV]--[Canteen corridor]--[kitchen]
       |  glass doors -> [Portico + guard cabin]           [Stair B, chained]
B1   [Records/Archive]--[Generator]
```

---

## 4. Chapters (first run 35–45 min · autosave at each chapter start and after each signature)

### Ch1 — Late Entry (G + Classroom 101) · ~7 min · fear 2/10
1. **Portico:** rain, guard's line, late-entry register (name entry). The turnstile opens only after the name is written.
2. **Lobby:** biometric IN shows DUPLICATE. Take the fold-out map from the directory (MAP_0). Notice board: "Practical record submission — 9:00 AM tomorrow" (why the player came) and "Biometric OUT punch mandatory".
3. **Stair A up** (works normally the first time). **Note 01** lies folded on the F1 floor; the front reads "DO NOT GO TO THE SECOND FLOOR."
4. **Classroom 101:** the class register is fully filled in:
   - Classmates are marked P in the teacher's blue pen, with a few realistic A's.
   - Kavin is marked A for the last 3 weeks.
   - The player's row for today is marked P in **the player's own handwriting**, in black pen.
   - The notebook is not on the desk.
5. **Leaving 101:**
   - Lights flicker, then a blackout. When they return it is 11:40, and a magnetic-lock clunk echoes from far below.
   - Objective: "Go back down."
   - At the lobby, biometric OUT shows SESSION OPEN and the glass door is locked. Objective: "Find another way out."

### Ch2 — Look Again (F1) · ~10 min · fear 3→5
1. Stair A up now opens into the **Long Corridor loop** (§5).
2. **Note 02** is at the start of the loop:
   - Front: "YOU HAVE ALREADY LEFT THIS ROOM." Reverse: "CHECK YOUR BAG."
   - The bag button pulses. Opening the bag shows Note 01's slot empty.
3. The wall notice "C-BLOCK CORRIDOR RULES" teaches the loop:
   1. Walk, don't run.
   2. If anything is out of place, turn back.
   3. If nothing is out of place, keep walking.
4. After 8 correct passes the corridor snaps back to the real F1 (MAP_1) and these rooms open:
   - **Classroom 102:** the room is set for a strength of 60, but 61 benches stand there. A bench scrapes in the dark. Note 04, front: "THIS IS NOT THE FIRST COPY." Reverse: "THE ORIGINAL IS NOT IN THIS ROOM."
   - **Library annex:** a returned book with **Priya's library card** (evidence).
   - **Washroom mirror:** the reflection moves 0.7 s late. This happens once.
   - **Water cooler:** on the first visit it runs red-brown for 2 s, then clear.

### Ch3 — Thirteen Steps (Stair A + F2) · ~8 min · fear 5→6
1. Going **up** from F1 puts the player back on the F1 landing, with the sign still reading "1". After 3 up-loops, Kavin's voice says: "Not up. Down."
2. **Kavin's echo** is on the first landing going down. The encounter can't be avoided; if the player flees, he reappears at the next landing.
   - He hands over **Note 03**. Front: "DON'T ANSWER WHEN YOUR NAME IS CALLED." Reverse: "YOU ALREADY DID."
   - He says "To go up, keep going down." Then: "My ID… 204. Don't leave it."
   - He vanishes during a flicker.
3. **Going down**, the landing signs read 1 → G → B1 → B2 → B3 → **2**. Each landing reuses one mesh, with the dressing getting progressively older and wetter.
4. **F2 (1990s version):**
   - **201:** Note 01 is taped to the door, unfolded. Reverse: "YOU SHOULD HAVE LEFT IT UNREAD."
   - **202:** chairs are set for the old night session. The attendance sheet lists 4 names plus one blank row.
   - **203:** the projector shows CCTV of the F1 corridor, and the player sees themself walking it (foreshadowing).
   - **204:** **Kavin's ID card** (evidence).
5. The **F2 lift** is a one-way shortcut down to F1. **F2 Stair down** leads straight to B1 (MAP_2 → MAP_3).

### Ch4 — Departure Not Recorded (B1 + PA room) · ~8 min · fear 6→8
1. **Records room:** the **guard** is here, real and doing his rounds with a torch.

   > **Player:** "I know these names. Arjun was a senior. Priya used to be in the library. Karthik… I heard he moved away."
   >
   > **Guard:** "That is what people were told."
   >
   > **Player:** "Then why does every entry say departure not recorded?"
   >
   > **Guard:** "Because nobody signed them out."
   >
   > **Player:** "But they left, didn't they?"
   >
   > **Guard:** "That is what their families were told."

   The guard then leaves to "check the generator". His torch is found later in the generator room, still on.
2. **Departure Register:** can be taken (it goes into the bag). Columns: Name · IN · OUT · Signed by. Rows: Arjun, Priya, Karthik, Kavin, and then the player (IN 11:38 PM, OUT blank). Signing mechanic: see §6.
3. **PA / CCTV room** (G, now open from inside):
   - One monitor shows **the player's double** sitting in 101. Printing it gives the **photo**.
   - The access-log printout is **Karthik's evidence**.
   - Pressing play on the PA's last announcement plays **the player's own voice**.
4. The PA switches on by itself: "One student has yet to complete attendance. Please return to Classroom 101." The map becomes MAP_4: mostly blank, with a "YOU ARE HERE" mark outside the building and an **EXIT →** arrow pointing to Stair B.

### Ch5 — Roll Call (101 → chase → exit hub) · ~6 min · fear 8→9
1. **101:**
   - The room is dark. Faint silhouettes fill the benches, and the projector shows the register.
   - The PA calls Arjun… Priya… Karthik… Kavin… and finally the player's name, which is shown in subtitles only.
   - Each name offers **[Stay silent]** or **[Say "Present"]**. Saying it needs a 1.5 s hold to confirm, so a stray tap can't choose it.
   - **Present for a classmate** (a proxy, like answering for a friend in class): that classmate is written IN again. If they were already signed out, their silhouette shakes its head and nothing happens.
   - **Present for yourself** leads to **Ending E**.
2. **Silent at your name:**
   - The chopping from the canteen kitchen becomes loud, and lights die in sequence behind the player.
   - There is no visible monster. If the dark catches the player, they restart from the Ch5 checkpoint.
   - The route runs down Stair A, now normal, to the lobby.
3. **Stair B** (unchained now) with the MAP_4 arrow leads to **Ending D**.
4. **Exit hub at the glass doors:** the guard is outside again. The options depend on state (§7).

---

## 5. The Look Again corridor (Ch2) — spec

- **The segment:**
  - Length: 18 m (was 30 m; shortened 40 % so each pass takes ~6–8 s).
  - Doors: 101–104 on one side; windows to the courtyard on the other.
  - Props: notice board, bench, water cooler, 2 ceiling fans, fire bucket + extinguisher, CCTV dome, wall clock, a far door marked EXIT → and a back door.
- **Each pass:**
  - 60% chance of exactly one anomaly; otherwise none.
  - The decision is made only at a door. Reaching the **far door** means "nothing is wrong". Going back through the **back door** means "something is wrong".
  - Walking direction alone never counts.
- **Right decision:** a soft chime, and the plate above the far door goes up by one (0 → 8).
- **Wrong decision:** a short blackout, a low tone, and the plate resets to 0.
- **Fail ramp:**
  - After 2 wrong decisions in a row the ramp switches on and stays on for the rest of the loop:
    - only obvious-tier anomalies appear;
    - a wrong decision drops the plate by 2 (never below 0) instead of resetting it. Players who never trip the ramp keep the full reset.
  - After 4, "LOOK AGAIN" flashes on screen for 1 s.
  - Corridor failures **never** count toward Ending D.
- **Arjun's photo anomaly:** this one can be picked up, and doing so gives Arjun's evidence. The player should still turn back.

| # | Anomaly | Tier |
|---|---|---|
| 1 | Water cooler pours red | obvious |
| 2 | Student seated on the bench facing the wall | obvious |
| 3 | Windows show a daytime courtyard full of students | obvious |
| 4 | Classroom door open; a full class silently faces the board | obvious |
| 5 | All tube lights go off except one above a door | obvious |
| 6 | Wall clock runs backward | medium |
| 7 | Fans spinning while the lights say power is off | medium |
| 8 | Every door plate reads 101 | medium |
| 9 | Notice: "DEBARRED — <PLAYER NAME> — attendance shortage" | medium |
| 10 | Arjun's photo on the notice board with its eyes scratched out (**collectible evidence**) | medium |
| 11 | Fire extinguisher replaced by a red school bag (Kavin's) | medium |
| 12 | CCTV dome turns to follow the player | medium |
| 13 | The player's own bag lies at the far door | medium |
| 14 | Feet visible in the gap under the far door | medium |
| 15 | Footsteps continue after the player stops (subtitle: [footsteps behind you]) | audio |
| 16 | PA whispers the player's roll number (subtitle shown) | audio |

---

## 6. Evidence + signing out

| Person | Evidence | Where |
|---|---|---|
| Arjun (senior, "transferred") | Photo from the notice board | Ch2 loop, anomaly #10 |
| Priya ("went home") | Library card | Ch2, library annex |
| Kavin (friend, "transferred") | ID card | Ch3, room 204 |
| Karthik ("moved towns") | ID access-log printout | Ch4, PA room |

- Open the register from the bag, then tap a name's OUT box. Signing is allowed only if the player holds that person's evidence. Without it: "You don't know when they left."
- Signing writes an OUT time, autosaves, and makes the building angrier:
  - 1st signature: faint chopping starts.
  - 2nd: a zone's lights die.
  - 3rd: doors slam on the route.
  - 4th: the chase in Ch5 starts faster.
- The register is portable, so players can sign in any order. This fixes the problem that Karthik's evidence is found after the Records room.

---

## 7. Endings (6)

| Ending | Where it happens | Condition | Final image |
|---|---|---|---|
| **E — Present** | Roll call | Say "Present" for yourself | Morning; the player sits at the back of 101 as another student's name is called |
| **D — The Loop** | Stair B | During the chase, follow the MAP_4 EXIT arrow | Portico, 11:38 PM, Note 01 on the floor, title card "DAY 2" |
| **F — Departure** (secret, "true" ending) | Exit hub (automatic) | All 4 signed + silent at roll call | Kavin's echo stands beside the guard and signs the player out. Doors open at dawn. The player holds the real notebook (Kavin had it). Phone: "Attendance: ABSENT" |
| **C — The Replacement** | Exit hub (choice) | Saw the CCTV double + took the photo | The double, at the door: "Sign me out. I'll come back for you." **[Sign him out]**: he leaves with the player's notebook, and CCTV shows one student left inside |
| **B — The Witness** | Exit hub (choice) | ≥ 3 signed | **[Stay]**: the player returns to Records. Next night a new student stands at the glass, and the PA voice is the player's |
| **A — Walk Out** (default) | Exit hub (choice) | Always available | The guard writes OUT in his late-entry register and the lock opens. The notebook stays inside. Phone buzzes: "Attendance updated: PRESENT 11:38 PM" |

Priority:
1. E and D end the game before the exit hub.
2. At the hub, F fires automatically if eligible and replaces the choice menu.
3. Otherwise the player chooses from {A, plus C if eligible, plus B if eligible}.

Endings are never picked at random.

---

## 8. Flags (GameState) + trigger table

**Flags:**

| Flag | Type / values |
|---|---|
| `player_name` | string |
| `chapter` | 1–5 |
| `map_state` | 0–4 |
| `corridor_mode` | normal / loop / real |
| `loop_progress` | 0–8 |
| `loop_fail_streak` | int |
| `note_XX_front_read`, `note_XX_back_read`, `note_XX_visible` | bools, for XX = 01–04 |
| `evidence{arjun, priya, karthik, kavin}` | bool each |
| `signed{arjun, priya, karthik, kavin}` | bool each |
| `register_taken` | bool |
| `kavin_met` | bool |
| `stair_up_loops` | int |
| `cctv_double_seen` | bool |
| `photo_taken` | bool |
| `rollcall{name: silent/present}` | per name |
| `proxy_given` | int |
| `ending` | which ending |

**Triggers:**

| ID | Where | Requires | Does |
|---|---|---|---|
| T01 | Portico register | — | Name UI → `player_name`; turnstile opens |
| T02 | Biometric IN | T01 | DUPLICATE screen |
| T03 | Directory | — | Map → `map_state` 0 |
| T04 | 101 register | — | Register UI; inner thoughts |
| T05 | 101 door (exit) | T04 | Flicker + blackout; clock 11:40; distant lock SFX; objective "Go back down" |
| T06 | Biometric OUT | T05 | SESSION OPEN; glass door locked; `corridor_mode` = loop; autosave Ch2 |
| T07 | Loop start | T06 | Note 02 |
| T08 | Bag opened | Note 02 reverse read | Note 01 slot empty; `note_01_visible` = false; auto-open the bag after 20 s if the player never opens it |
| T09 / T10 | Loop far door / back door | — | Evaluate anomaly; progress or reset (§5) |
| T11 | Loop complete | `loop_progress` = 8 | `corridor_mode` = real; `map_state` 1; 102 / library / washroom open |
| T12–T14 | 102 / library / mirror | T11 | Extra bench + Note 04 / Priya evidence / mirror delay |
| T15 | Stair A up from F1 | T11 | Return to the F1 landing; `stair_up_loops`++; hint at 3; arrow sign at 5 |
| T16 | First landing going down | T11 | Kavin echo; Note 03; `kavin_met` |
| T17 | Landing B3 → F2 | T16 | Arrive F2; `map_state` 2; autosave Ch3 |
| T18–T20 | 201 / 203 / 204 | T17 | Note 01 reverse / CCTV foreshadow / Kavin ID |
| T21 | F2 stair down | T17 | B1; `map_state` 3; autosave Ch4 |
| T22 | Records | T21 | Guard dialogue; register can be taken |
| T23 | Sign(name) | evidence[name] | `signed[name]`; building reaction; autosave |
| T24 | PA room | T22 | CCTV double, photo, access log, own-voice playback |
| T25 | Auto PA call | T22 + CCTV viewed | Objective "Return to 101"; `map_state` 4; autosave Ch5 |
| T26 | 101 roll call | T25 | Name sequence; E if Present for self |
| T27 | Chase | T26 silent | Lights die behind; caught → reload Ch5 |
| T28 | Stair B | T27 | Ending D |
| T29 | Exit hub | T27 | F / A / B / C per §7 |

---

## 9. Ten design walkthroughs: problems found, and the fix already in this doc

| # | Player type and choices | Ending | Problem found | Fix |
|---|---|---|---|---|
| 1 | Speedrunner: skips reading, sprints for the exit | A | Could walk straight out before 11:40, or skip writing a name, which breaks the guard writing OUT in Ending A | Turnstile needs T01; the lock fires at T05/T06 |
| 2 | Reads everything, frees all 4 | F | v1 never showed how Note 01's reverse becomes readable | Note 01 reappears unfolded on door 201 (T18) |
| 3 | Never opens the bag | A | The Note 02 "check your bag" scare is wasted | Bag button pulses; bag auto-opens after 20 s (T08) |
| 4 | Bad at spotting anomalies on a small screen | stuck | Frustration and quitting; in v1 logic, repeat failures could trigger the Loop ending by accident | Fail ramp + "LOOK AGAIN" hint; corridor fails never count toward D |
| 5 | Turns back on every pass "to be safe" | stuck | No feedback, so the player never understands why there's no progress | Chime + plate counter on right, blackout + reset on wrong; decision only at doors |
| 6 | Runs away from Kavin | — | Misses Note 03 and the ID → silently loses Endings F and A's hint | Kavin can't be avoided: he reappears at the next landing and hands the note at 2 m; he says "204" out loud |
| 7 | Keeps climbing the stairs up | stuck | Endless loop, no clue | Voice hint at 3 loops, arrow sign at 5 |
| 8 | Taps "Present" immediately | E | One accidental tap ends the game; roll call could fire before the archive | Hold-to-confirm 1.5 s; T26 needs T25 (Ch4 done) |
| 9 | Hunts all the evidence | F | Karthik's evidence is found after leaving the Records room, so he could never be signed | Register is portable; sign from the bag anywhere (§6) |
| 10 | Follows the double | C | The double could appear without the player ever seeing CCTV; C and F could both apply at the door | Double spawns only if `cctv_double_seen`; F overrides at the hub |

**Mobile problems found in the same runs:**
- A phone call or app switch mid-chase loses audio. Fix: pause on focus loss, resume audio on return.
- A muted iPhone plays nothing. Fix: "Tap to begin" screen that unlocks audio, plus a Silent-mode hint.
- Dying in the chase meant replaying everything. Fix: Ch5 checkpoint.

---

## 10. Mobile engineering rules

- **Controls:**
  - Joystick: fixed zone bottom-left, always visible. Ring ~30% opacity, knob ~60%, radius ~140 px at 720p, 10% dead zone. The joystick edge = sprint.
  - Look zone: right ~55% of the screen, excluding buttons. Only the finger that started in the zone controls the look.
  - `emulate_mouse_from_touch` off. Pitch clamp ±80°. Sensitivity normalized to screen height, light smoothing, invert-Y option.
  - Interact: tap the object directly, or use the INTERACT button.
- **Performance (budget Android, ~2020 mid-range):**
  - Target 30 FPS.
  - ≤ 6 dynamic lights per scene, mostly without shadows. Tube lights are glowing meshes; bake the lighting.
  - Textures 512–1024 px.
  - Under ~150k triangles on screen and under ~300 draw calls.
- **Saves:** autosave per §4. "Continue" on the title screen.
- **Audio:** tap-to-begin unlock. Voices normalized (~-16 LUFS); inner thoughts must be clearly audible on a phone speaker.
- **Subtitles:** always on, including sound captions ([chopping], [footsteps behind you]).
- **Comfort options:** reduce or turn off flicker and shake.

---

- **Stuck-player hints** (`scripts/hints.gd`, lines in `data/dialogue/hints.json`):
  - One step per story beat (register → 101 → leave 101 → punch OUT → loop → bag → stairs → keep going down → 204 →
    way down → B1). Two levels each, in the protagonist's own voice: level 1 = a vague nudge, level 2 = clear directions.
  - Auto: after 90 s of free play with no progress (no trigger, objective or level change), a fading prompt at the
    bottom: "Stuck? Tap for a hint" (desktop: "Press H for a hint"). The clock stops during dialogue, notes/viewers,
    menus, the name register, level fades and the chase.
  - Pause menu "Hint" (always there unless hints are Off). 1st request on a step = level 1, after that level 2.
  - Setting in the Audio & hints panel: Auto / Manual only / Off (default Auto), saved in user://settings.cfg.
- **Audio options** (start menu + pause): Mute all; Music 70 / SFX 80 / Voice 100 % by default (ambience follows SFX);
  saved in user://settings.cfg. Music must have energy above ~200 Hz: phone speakers play almost nothing below.

## 11. Art + audio direction

- **Look:** semi-realistic, low-poly models with real photo textures. Indian college details:
  - Terrazzo floor; walls with the lower half oil-paint green and the upper half cream.
  - Long wooden bench-desks, green chalkboards, ceiling fans, tube lights.
  - Notice boards with A4 notices; steel water cooler; red fire buckets.
- **Asset sources** (commercial use allowed):
  - Poly Haven (models, textures, HDRIs — CC0), ambientCG (textures, CC0), Kenney (CC0), Quaternius (CC0).
  - CC-BY only with a credit line. **Never** non-commercial licences.
  - If an India-specific prop is missing, model it in Blender via Python and export `.glb`.
- **ChatGPT** (Rahul's subscription): paper and poster backgrounds, notice designs, the map illustrations. Readable text is rendered in-engine with fonts.
- **Music** (CC0 or free for commercial use): a low drone per chapter; almost silent in the corridor loop except one tone; chase percussion tied to the chopping; scare stingers. Silence is a tool.
- **Voices:** Piper TTS (public-domain / CC-BY voices) + per-speaker distortion. The player's name is never voiced.

---

## 12. Build phases

| Phase | Contents | Done when |
|---|---|---|
| P1 | Fix-now: look bug, joystick, audio audible + music, full class register, real models/textures | iPhone test feels playable |
| P2 | Ch1 + Ch2 (T01–T14), bigger ground floor, Long Corridor loop with 16 anomalies, real F1 | Route bots 1, 3, 4 pass |
| P3 | Ch3 (T15–T21): impossible staircase, Kavin, F2 | Route bots 6, 7 pass |
| P4 | Ch4 + Ch5 (T22–T29), signing, roll call, chase, 6 endings | All 10 route bots reach their expected ending; 20-min random-input bot, no crash/stuck |
| P5 | Polish, lightmaps, Android test on a real phone, store-signed build | ≥ 30 FPS on a budget Android |
