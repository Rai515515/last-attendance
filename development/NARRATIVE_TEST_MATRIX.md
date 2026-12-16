# NARRATIVE TEST MATRIX — LAST-ATTENDANCE

Maps every story trigger, state gate and ending to the automated evidence that exercises it. A trigger listed as covered is asserted by name or by its resulting state in the named mode.

---

## 1. Chapter / trigger coverage

| Chapter | Trigger | Story beat | Covered by | Status |
|---|---|---|---|---|
| 1 | T01 | Sign the late-entry register; turnstile opens | full (register filter, turnstile), routes | VERIFIED |
| 1 | T02 | Biometric IN → DUPLICATE ENTRY | full | VERIFIED |
| 1 | T03 | Directory map → MAP_0 | full | VERIFIED |
| 1 | T04 | 101 register already in the player's hand | full | VERIFIED |
| 1 | T05 | Blackout at 101's door; 11:40; door locks | full, routes | VERIFIED |
| 1 | T06 | Biometric OUT → SESSION OPEN; corridor becomes loop | full, routes | VERIFIED |
| 2 | T07 | First Look Again pass (clean) | full | VERIFIED |
| 2 | T08 | Bag auto-opens after Note 02 reverse | full, route3 | VERIFIED |
| 2 | T09 | Far door / "nothing is wrong" | full, routes | VERIFIED |
| 2 | T10 | Back door / "something is wrong" | full, routes | VERIFIED |
| 2 | T11 | 8 correct passes → real first floor, MAP_1 | full, route4, route6 | VERIFIED |
| 3 | T12 | Room 102 | full, ch3 | VERIFIED |
| 3 | T13 | Priya | full, ch3 | VERIFIED |
| 3 | T14 | Mirror moves 0.7 s late | full, ch3 | VERIFIED |
| 3 | T15 | Stairwell up to the loop landing | ch3, route6/7 | VERIFIED |
| 3 | T16 | Kavin on the stairs | ch3, route6 | VERIFIED |
| 3 | T16B | Kavin's "Not up, go down" | ch3 | VERIFIED |
| 3 | T17 | Second floor, MAP_2, Chapter 3 checkpoint | ch3, full | VERIFIED |
| 3 | T18 | Note 01 | ch3, route3 | VERIFIED |
| 3 | T19 | CCTV / camera corridor | ch3 | VERIFIED |
| 3 | T20 | Kavin's ID (204) | ch3 | VERIFIED |
| 3 | T21 | Basement access, MAP_3, Chapter 4 checkpoint | ch3 | VERIFIED |
| 4 | T22 | Guard in Records; Departure Register | ch4 | VERIFIED |
| 4 | T22B | Generator room: torch + clipboard | ch4 | VERIFIED |
| 4 | T23 | Records → service stair | ch4 | VERIFIED |
| 4 | T24 | PA room, monitor double | ch4 | VERIFIED |
| 4 | T24_PHOTO | CCTV still printed (`cctv_photo_taken`) | ch4, endings | VERIFIED |
| 4 | T24_VOICE | PA playback in the player's own voice (`pa_own_voice`) | ch4 (subtitle-only) | VERIFIED |
| 4 | T25 | PA call → MAP_4 → Chapter 5 checkpoint | ch4 | VERIFIED |
| 5 | T26 | Roll call in 101 | ch5 | VERIFIED |
| 5 | T27 | Chase starts | ch5 | VERIFIED |
| 5 | CHASE_CAUGHT | Caught → Chapter 5 checkpoint reload | ch5 | VERIFIED |
| 5 | T29 | Exit hub | ch5, endings | VERIFIED |

## 2. State gates

| Gate | Meaning | Positive test | Negative test | Status |
|---|---|---|---|---|
| `name_written` | T01 signed | full T01 | full pre-T01 turnstile | VERIFIED |
| `session_open` | Ch2 loop condition | full T06 | full pre-T06 | VERIFIED |
| `loop_done` | 8 correct passes | full, route4 | wrong-answer/ramp tests | VERIFIED |
| `guard_met` | Ch4 PA room open | ch4 | ch4 pre-T22 door | VERIFIED |
| `arjun_photo_taken` | Ch2 notice-board photo | full loop photo test | ch4 asserts it stays false unless collected | VERIFIED |
| `cctv_photo_taken` | Ch4 printer still | ch4 | endings C negative without it | VERIFIED |
| `pa_own_voice` | T24 playback heard | ch4 | — | VERIFIED |
| `signed[4]` | Departure Register signatures | ch4 signs 1; endings sets 3/4 | endings B/F negatives | VERIFIED |
| `rollcall.player` | Present/silent for self | ch5 present; endings E | endings F requires silent | VERIFIED |
| `chase_finished` | Glass doors reached | ch5 | endings D requires no chase | VERIFIED |
| `stair_b_open` | Stair B during chase | ch5 D | endings D negative | VERIFIED |

## 3. Ending coverage

| Ending | Required state | Positive | Negative | Independent route |
|---|---|---|---|---|
| A — Walk Out | hub reached, no other ending | endings | — (default) | Glass doors → ask the guard |
| B — The Witness | chase finished, ≥ 3 signed | endings | fewer than 3 fails | Hub → Stay |
| C — The Replacement | double seen + CCTV photo | endings | double without photo fails | Hub → Sign him out |
| D — The Loop | chase active + Stair B | ch5, endings | without chase does nothing | Stair B during chase |
| E — Present | roll call + Present for self | ch5 flow, endings | F does not fire if present | Hold Present for yourself |
| F — Departure | all 4 signed + silent at self | endings | all signed but present does not fire | Register all four, stay silent, reach doors |

Exact reproducible steps and expected screens are in `ENDING_MATRIX.md`.

## 4. Narrative invariants asserted

| Invariant | Assertion | Mode |
|---|---|---|
| Photo states are independent | `arjun_photo_taken` and `cctv_photo_taken` asserted separately | ch4 |
| F is never granted by CCTV photo | F negative cases + hub re-check | endings |
| All six endings have a negative guard | negative eligibility checks | endings |
| No spoken dialogue | dialogue history has no `audio_played` | full |
| Player name never spoken | subtitle-only policy; name substituted only in text | full |
| Chase cannot be escaped by entering G | `chase_active` persists into G | ch5 |
| Stair B only during the chase gives D | guarded interaction | ch5/endings |
| Caught reload is recoverable | checkpoint reload + roll call re-runs | ch5 |
| Hints do not fire during chase | blocked() assertion with real timers | hints |
| Progress resets the hint clock | T01 moves step + idle < 1 s | hints |

## 5. Gaps

- No automated assertion of *player understanding* of the story; the matrix verifies state and reachability, not comprehension.
- Ending F discoverability is guaranteed by anomaly/photo availability and the register/silence route, but no first-time-player study has been run.
- R4 rule-entity narratives (Roll-Caller, Mess Count, Monitor, Warden, Invigilator, Proxy) do not exist yet; their tests will extend this matrix.
