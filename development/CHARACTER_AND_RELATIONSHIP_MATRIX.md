# CHARACTER AND RELATIONSHIP MATRIX — LAST-ATTENDANCE

The game has no trust meter and no dialogue wheel. Relationships are expressed through **records**: who entered, who was signed out, who answers for whom. This document tracks what each character is, what they know, and how the player's actions redefine them.

---

## Principal characters

### The player (name typed by the player)

- **Role:** Second-year student; practical-record notebook due 9:00 AM. Returns at 11:38 PM.
- **Wants:** the notebook; then to leave; then to understand why the building has a record of them already.
- **Knows at the start:** their own name, the deadline, the guard's routine.
- **Learns:** the 11:40 lock; the loop; the 1990s second floor; the missing departures; the double on CCTV; that the PA has their voice.
- **Never learns for certain:** whether the double is a copy made from a failed night, a prior self, or the building's account of them. The player's own name is never spoken aloud, so identity remains the one thing the institution cannot pronounce.
- **Ending role:** signs others out but can never sign themself; the whole game is the attempt to find a book that will accept their OUT.

### Arjun M.

- **Role:** Former senior. The first name on the Departure Register. Missing longest.
- **Record:** IN 11:38 PM, OUT not recorded. His photo is on the loop's notice board, eyes scratched out.
- **Evidence:** the photo itself (`evidence.arjun`), which the player can pick up during the Chapter 2 loop. The anomaly is forced every third pass until collected, so he cannot be silently missed.
- **Relationship:** the player only knows him as “a senior”; the guard confirms “that is what their families were told”. Signing him out is the first act that treats the register as a thing that can be corrected.
- **Ending relevance:** Arjun's evidence is one of four signatures required for Ending F, and the photo is thematically the first proof that a student can be reduced to a record.

### Priya S.

- **Role:** Used to be in the library. Second name on the register.
- **Record:** IN 11:38 PM, OUT 11:44 PM once signed; “departure not recorded” before.
- **Evidence:** her returned library book in the Library annex (`returned_book`, T13), with the card still inside.
- **Relationship:** the gentlest evidence — a book she returned, not a body. Signing her is the player's first chance to give someone a clean OUT.
- **Ending relevance:** required for F; contributes to B's three-signature threshold.

### Karthik V.

- **Role:** “Heard he moved away.” Third name on the register.
- **Record:** IN 11:41 PM in the PA-room access log; no OUT. The log is dated 14/08/1994, which contradicts the present.
- **Evidence:** the access-log printout in the PA / CCTV room (`access_log`, Ch4). This is the evidence that proves the player must *leave* Records to complete the register — and the reason the register was made portable.
- **Relationship:** the administrative victim. His evidence is the one that ties the 1994 second floor to the present night.
- **Ending relevance:** required for F; contributes to B.

### Kavin R.

- **Role:** The friend whose trustworthiness is uncertain. Fourth name on the register. Already `kavin_met` before the register is found.
- **Record:** IN 11:38 PM, OUT 11:52 PM once signed.
- **Evidence:** his ID card in room 204 (`kavin_id`, T20).
- **What he knows:** that you must go down to go up; that the next landing says 2; that you must not answer when your name is called; that room 204 matters. He gives Note 03 and says “204” out loud so the clue cannot be missed by running away.
- **Trust:** ambiguous by design. He helps at every step, but he is also the echo who appears at the gate in Ending F and signs the player out “because nobody signed them out”. Whether he is a memory, a copy, or the building's negotiator is never stated.
- **Ending relevance:** required for F; his echo is the final image of the true ending; his ID contributes to B.

### The guard

- **Role:** Real, present, mortal-seeming night guard. Keeps his own **late-entry register**, which is outside the building's rule.
- **Knows:** the departures were never recorded; “that is what their families were told”; the generator; the PA room.
- **Arc:** Chapter 1 he lets the player in and warns about the 11:40 lock. Chapter 4 he admits the record is incomplete and leaves to “check the generator”, leaving his torch still on. In Chapter 5 he is outside the glass again. In Ending A he writes OUT in his own book and the lock opens; in Ending F he stands beside Kavin's echo while Kavin signs.
- **Relationship:** the only authority figure who can write outside the system. He is not an antagonist; he is complicit by paperwork and tired of it.

### The double

- **Role:** The figure on the PA-room monitor, seated in 101 at 11:38 PM while the player stands in the CCTV room.
- **Origin (deliberately unresolved):** the design note says every failed night leaves a copy; the double may be that copy or the player's own record. The game never confirms which.
- **Evidence:** `cctv_double_seen`; printing the still sets `cctv_photo_taken`.
- **Ending relevance:** Ending C, where the double asks to be signed out and leaves with the notebook; the camera later shows one student still seated. In Ending F the double is not the focus — the player's own absence is.

### The PA voice

- **Role:** The tannoy. Calls the roll; plays the last announcement in the player's own voice.
- **Truth:** the design note says the PA voice that sounds like the player is a past player who chose to stay (Ending B). The game lets the player infer this; it never says it outright.
- **Ending relevance:** Ending B's final line is the PA calling the next student in the player's voice. Ending E is the player answering the PA with their own body instead.

---

## Relationship matrix

Rows are the player's stance/action; columns are characters. “Sign” means writing OUT in the Departure Register; “proxy” means answering Present for them at the roll call.

| | Arjun | Priya | Karthik | Kavin | Guard | Double | PA |
|---|---|---|---|---|---|---|---|
| **Evidence source** | loop photo | returned book | access log | ID card | his own register | CCTV monitor | playback |
| **Sign OUT** | T23 (needs photo) | T23 (needs book) | T23 (needs log) | T23 (needs ID) | never signable | not in the register | — |
| **Proxy Present** | writes him IN again | writes her IN again | writes him IN again | writes him IN again | — | — | — |
| **Silent** | leaves him missing | leaves her missing | leaves him missing | leaves him missing | — | — | — |
| **Ending A** | unresolved | unresolved | unresolved | unresolved | writes the player OUT | absent | final phone line |
| **Ending B** | — | — | — | — | outside | — | the player becomes the voice |
| **Ending C** | — | — | — | — | outside | leaves with the notebook | CAM 04 |
| **Ending D** | — | — | — | — | resets to 11:38 | — | — |
| **Ending E** | — | — | — | — | — | — | the player answers |
| **Ending F** | signed | signed | signed | signs the player | beside Kavin | — | — |

---

## What each character knows (epistemic matrix)

| Fact | Player (start) | Player (Ch4) | Guard | Kavin | Double | PA |
|---|---|---|---|---|---|---|
| The 11:40 lock | no | yes | yes | implied | yes | yes |
| The corridor loops | no | yes | no | yes | yes | yes |
| The second floor is 1990s | no | yes | no | yes | yes | yes |
| Departures were never recorded | no | yes | yes | yes | yes | yes |
| The player has a double | no | yes (CCTV) | no | no | yes | yes |
| The PA uses the player's voice | no | yes (playback) | no | no | no | yes |
| A student can be signed out by another | no | yes (register) | yes | yes | yes | yes |
| The player cannot sign themself | no | yes (footer) | yes | yes | yes | yes |

---

## Writing rules

- No character explains the supernatural. They describe paperwork, routines and what families were told.
- The player's name is never spoken by TTS; any line containing `{name}` is subtitle-only.
- Kavin is never fully trusted or fully explained; his help is always slightly too convenient.
- The guard is tired, not evil. He is the one who writes outside the book, and that is why Ending A works.
- The double never speaks in the player's voice on screen; it is seen, printed, and signed.
