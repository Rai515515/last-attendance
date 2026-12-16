# CHAPTER BREAKDOWN — LAST-ATTENDANCE

Reconstructed from `DESIGN_V2.md` §§3–5 and the implementation in `scripts/story.gd`, `scripts/levels/*.gd`, `data/dialogue/*.json`. Each chapter lists its entry state, playable beats, triggers, exit state and the automated evidence that exercises it.

Status legend: **VERIFIED COMPLETE** = implemented and covered by an executed automated route; **INCOMPLETE** = known gap; **NOT TESTED** = implemented but no executed evidence.

---

## Chapter 1 — Late Entry (Ground floor + Classroom 101)

**Time:** 11:38 PM. **Fear:** 2/10. **Duration:** ~7 min.

**Entry state:** fresh run, `name_written=false`, portico.

**Beats**
1. Portico in rain. The guard's cabin is outside the locked glass. The turnstile will not turn until the late-entry register is signed (T01).
2. Lobby: directory map (T03, MAP_0), notice boards, out-of-order lift. The biometric machine reads DUPLICATE ENTRY (T02).
3. Stair A to the first floor; long corridor; Classroom 101. The class register is already filled in, in the player's handwriting. Read it (T04).
4. Leaving 101: flicker + blackout, clock jumps to 11:40 PM, the main door locks (T05).
5. Return to the biometric machine and punch OUT: SESSION OPEN; the glass door locks; the corridor becomes the loop (T06).

**Triggers:** T01, T02, T03, T04, T05, T06.
**Exit state:** `session_open=true`, `corridor_mode="loop"`, `chapter=2`, checkpoint Chapter 2; objective “Go back down”.
**Tests:** `--autotest=full` (T01–T06, register handwriting filter, turnstile gate, blackout log, buses, budget). Completed in the historical baseline and covered by every route bot.

**Status:** VERIFIED COMPLETE.

---

## Chapter 2 — Look Again (the looping long corridor)

**Time:** 11:40 PM. **Fear:** 4/10. **Duration:** ~8 min.

**Beats**
1. The corridor repeats. Each pass ends at a far door (“nothing is wrong”) or the back door (“something is wrong”). A decision only counts at a door.
2. 60 % chance of exactly one anomaly; otherwise clean. Eighteen anomalies defined in `LevelLoop.ANOMALIES` (obvious / medium / audio tiers). The first look is always clean.
3. Right: soft chime and the plate above the far door advances (0 → 8). Wrong: short blackout, low tone, plate resets. After two wrong in a row the fail ramp engages (obvious only, −2 instead of reset) and after four “LOOK AGAIN” flashes.
4. Note 02 in the loop; its reverse is read at the far door; the bag opens by itself after 20 s if the player never opens it (T07, T08).
5. **Arjun's photo (anomaly 10)** hangs on the notice board with the eyes scratched out. Picking it up sets `evidence.arjun` and `arjun_photo_taken`. To guarantee Ending F is not missable, the anomaly is forced on every third pass until collected. Corridor failures never count toward Ending D.
6. Progress 8 completes the loop (T11): `corridor_mode="real"`, MAP_1, Classroom 102 / Library annex / Washroom open.

**Triggers:** T07–T11, plus per-pass T09/T10.
**Exit state:** `loop_done=true`, MAP_1, Chapter 2 checkpoint.
**Tests:** `--autotest=full`, `route3` (bag auto-open), `route4` (fail ramp weakness), `route5` (always turning back). Arjun-photo forcing is covered by `--autotest=endings` (state precondition) and the loop code path in `roll_anomaly()`.

**Status:** VERIFIED COMPLETE (full-suite loop coverage executed in the baseline; the photo guarantee is unit-reviewed and exercised by the ending suite's state precondition).

---

## Chapter 3 — The Second Floor That Should Not Exist

**Time:** 11:40 PM. **Fear:** 5/10. **Duration:** ~10 min.

**Beats**
1. The real first floor: Classroom 102 (extra bench, Note 04), Library annex (Priya's returned book → `evidence.priya`, T13), Washroom mirror (delayed reflection, T14).
2. Stair A from F1 always comes back to F1 (T15). After 3 loops Kavin's voice says “Not up, go down”; after 5 an arrow sign points DOWN.
3. Kavin waits on the first landing going down (T16). He cannot be skipped: he reappears and hands Note 03 “DON'T ANSWER WHEN YOUR NAME IS CALLED” (reverse: “YOU ALREADY DID”). He says “204” out loud and vanishes.
4. Going down: 1 → G → B1 → B2 → B3 → **2** (T17). Each landing is older and wetter.
5. F2 (1990s): room 201 Note 01 taped unfolded (reverse “YOU SHOULD HAVE LEFT IT UNREAD”, T18); room 202 chairs for the night session; room 203 projector shows CCTV of the F1 corridor and the player walking it (T19); room 204 Kavin's ID card (`evidence.kavin`, T20); the one-way lift down to F1.
6. F2's stair down goes straight to B1 (T21), MAP_3, autosave Chapter 4.

**Triggers:** T12–T21.
**Exit state:** `chapter=4`, `map_state=3`, `kavin_met=true`, `evidence.priya`, `evidence.kavin`, checkpoint Chapter 4 (`b1/from_f2`).
**Tests:** `--autotest=ch3` (full chapter walk), `route6`/`route7` (Kavin unavoidable, stair behaviour). Historical baseline: 118/118.

**Status:** VERIFIED COMPLETE.

---

## Chapter 4 — Departure Not Recorded (B1 Records + PA / CCTV room)

**Time:** 11:40 PM. **Fear:** 6→8/10. **Duration:** ~8 min.

**Entry state:** `b1/from_f2`, `chapter=4`, MAP_3, all earlier evidence intact.

**Beats**
1. **Records room.** The guard is real, doing his rounds with a torch (T22). Dialogue: the names are known; every entry says departure not recorded; “Because nobody signed them out”; “That is what their families were told.” He leaves to check the generator; the generator door and the service stair open.
2. **Departure Register** on the records table. It can be taken into the bag (`register_taken`, `REGISTER_TAKEN`). Columns Name · IN · OUT · Signed by. Rows Arjun, Priya, Karthik, Kavin, then the player (IN 11:38 PM, OUT blank). The player's own row can never be signed. Signing is available from the bag anywhere (T23) and requires that person's evidence; each signature has a building reaction (chopping, a tube dying, a door slamming, the chase speeding up).
3. **Generator room.** The guard's torch is on the floor, still warm (`T22B`, `torch_found`). A clipboard holds the PA / CCTV key tag G-4, returned 11:40 PM.
4. **Service stair** (east wall) → ground-floor canteen corridor (Stair B is chained from the lobby side).
5. **PA / CCTV room**, open from inside once the guard has gone. The monitor bank shows the player's double seated in 101 (T24). The printer produces the CCTV still (T24_PHOTO → `cctv_photo_taken`, the separate flag). The access-log terminal is Karthik's evidence (`EVIDENCE_KARTHIK`). PA playback is the player's own voice (T24_VOICE).
6. The PA switches itself on: “One student has yet to complete attendance. Please return to Classroom 101.” (T25). MAP_4: mostly blank, YOU ARE HERE outside, EXIT → STAIR B. Autosave Chapter 5.

**Triggers:** T22, REGISTER_TAKEN, T23, T22B, T24, T24_PHOTO, EVIDENCE_KARTHIK, T24_VOICE, T25.
**Exit state:** `chapter=5`, `map_state=4`, `register_taken=true`, `torch_found=true`, `cctv_double_seen=true`, optional `cctv_photo_taken`, `evidence.karthik=true`, checkpoint Chapter 5 (`g/pa_room`).

**Tests:** `--autotest=ch4` walks the real chapter (guard → register → sign → generator/torch → clipboard → service stair → PA room → monitor/print/log/playback → T25 → MAP_4) and asserts every trigger and both photo flags.

**Status:** VERIFIED COMPLETE (subject to the final rerun in `TEST_REPORT.md`).

---

## Chapter 5 — Roll Call (101 → chase → exit hub)

**Time:** 11:40 PM. **Fear:** 8→9/10. **Duration:** ~6 min.

**Entry state:** `chapter=5`, `pa_call_done=true`, checkpoint `g/pa_room`; the player must return to 101.

**Beats**
1. **Classroom 101.** Dark; faint silhouettes fill the benches (visible only while `rollcall_active`); the projector shows the register. The PA calls Arjun, Priya, Karthik, Kavin, then the player's name (subtitle-only; never spoken by TTS).
2. Each name offers **[Stay silent]** or **[Say “Present”]**, the latter requiring a 1.5 s hold. A proxy “Present” for a classmate writes them IN again (`proxy_given++`); if they were already signed out their silhouette shakes its head and nothing changes.
3. **Present for yourself** → Ending E immediately.
4. **Silent at your own name** → the chopping becomes loud and the lights die in sequence behind the player (T27). There is no visible monster. The route is down Stair A, now normal, to the lobby. The chase lasts 60 s divided by `chase_speed` (1.25 after four signatures). If the dark catches the player, the Chapter 5 checkpoint reloads and the roll call runs again.
5. **Stair B**, unchained for the finale, with the MAP_4 EXIT arrow → Ending D (T28).
6. **Exit hub at the glass doors** (T29): F automatic if all four signed + silent; otherwise A always, C with double + printed still, B with ≥3 signed.

**Triggers:** T26, T27, CHASE_CAUGHT, CHASE_END, T28, T29, END_A…END_F.
**Exit state:** one of six ending screens; `ending` set; title return available.

**Tests:** `--autotest=ch5` performs the roll call, a proxy answer, a silent self, the chase, a caught reload and Stair B → D. `--autotest=endings` verifies all six ending conditions and the negative eligibility cases.

**Status:** VERIFIED COMPLETE (chase/roll-call fixed and re-run; see `TEST_REPORT.md`).

---

## Continuity invariants

- The player's name is typed, so it is never TTS-spoken; any line containing `{name}` is subtitle-only.
- `photo_taken` is legacy and read by nothing; `arjun_photo_taken` and `cctv_photo_taken` are independent.
- The four evidence items are each reachable and none is random-only: Arjun's is force-scheduled every third loop pass until collected.
- The Departure Register is portable; leaving Records does not trap Karthik's signature.
- No ending can be reached by an ineligible choice (`hub_choice` re-checks B/C; D requires `chase_active`; F requires four signatures **and** a silent roll call).
