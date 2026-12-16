# NARRATIVE BIBLE — THE LAST ATTENDANCE

Canon for writing, dialogue and environmental storytelling. Nothing here is displayed as a rule sheet in-game; the player assembles it from evidence.

## 1. The central mystery

The college's attendance system does not record presence. It records **retention**. A student who enters is written IN. An OUT can only be written by another person who knows when and how that student left. In 1994 an unofficial night session ran in C-Block for students who had fallen short of attendance. Four of them — Arjun, Priya, Karthik, Kavin — were never signed out. The college told their families they had transferred. The building has been repeating that night ever since, and it keeps every student who answers the roll call.

The protagonist arrives on a wet November night to collect a practical record. Their name is already written IN, in their own handwriting, because a version of them has been here before.

The game never confirms whether the protagonist is the first version, the latest copy, or a copy who has forgotten. Every ending keeps that question alive.

## 2. Rule canon (developer-only)

1. IN on entry; OUT only from someone else. You cannot sign yourself out.
2. Saying "Present" at roll call writes you IN again — permanently.
3. The 1994 night session was never signed out; its students' rows remain open. Their echoes walk the stairwell and the second floor.
4. The building moves only at fixed trigger points and only unobserved (blackout, door transition, back turned, lift).
5. Each failed night leaves a copy. The CCTV double is that copy. The PA voice that sounds like the player is a past player who chose to stay.
6. On-screen data may lie: the printed map, the clock, the projector, the inventory. The saved state and the register do not.

## 3. Timeline

| When | Event |
|---|---|
| 14 Aug 1994, 11:38 PM | The night session: Arjun M., Priya S., Karthik V., Kavin R. sign IN in the old attendance sheet in 202. None sign OUT. |
| 1994–2026 | Their families are told they transferred. Rows remain open in the Departure Register (B1). Echoes remain in C-Block. |
| 26 Nov 2026, 11:38 PM | The protagonist enters for the practical record. The guard's late-entry register is signed. Biometric shows DUPLICATE ENTRY — previous IN 11:38 PM. |
| 11:40 PM | The main door locks. OUT is refused: SESSION OPEN. |
| Night | The corridor loops; the second floor is reached by going down; Kavin's echo hands over Note 03 and points to room 204. |
| Later | Records: the guard admits the departures were never recorded. The player can sign the four out. The PA room shows the double and the access log. |
| Just before dawn | The PA calls the roll in 101. The player's name is called. |
| Ending time | Depends on the ending (see ENDING_MATRIX.md). |

## 4. What each character knows

**The protagonist.** Knows their own name, the notebook deadline, that they were not in class that day, and that their handwriting is in the register. Does not know about the 1994 session, the rule, or the copies. Learns through evidence. Never says the rule aloud.

**Kavin R.** Was in the 1994 night session; the protagonist's friend in the present (the relationship is deliberately ambiguous — the protagonist remembers him as a friend, the records remember him as a 1994 student). Knows the rule ("Don't answer when your name is called"), knows where his ID is (204), knows the way is down, and knows he cannot leave until he is signed out. His echo can act only within the building's logic.

**The guard.** Has worked nights at C-Block long enough to know the building. Knows the departures were never recorded and that families were lied to. Will not say the rule directly. Leaves to "check the generator" when the Records room is opened. In the endings he is the one person outside the rule who can still write an OUT in the late-entry register.

**Arjun, Priya, Karthik.** Present only as records and traces: a scratched photo, a library card, an access log, a name in a sheet, silhouettes. Their voices are never heard. The player may free them; the game does not say what that does to them.

**The double.** The protagonist's copy from a previous failed night. Sits in 101. Appears on CCTV. In Ending C it speaks at the glass door and asks to be signed out. It is not hostile; it is tired.

**The PA voice.** In the present it is an automated system. In Ending B the player becomes it. It always sounds like someone who stayed.

## 5. Objects and their meaning

| Object | Meaning |
|---|---|
| Practical record notebook | The ordinary reason for being there; in Ending F the real notebook was with Kavin all along. Its absence drives the whole night. |
| Late-entry register (guard's) | The only book outside the building's rule; the guard can write an OUT in it. |
| Class register (101) | The protagonist's row is already P in their own hand. Proof of a previous version. |
| Note 01 | "DO NOT GO TO THE SECOND FLOOR." Its reverse can only be read once it reappears unfolded on door 201: "YOU SHOULD HAVE LEFT IT UNREAD." |
| Note 02 | "YOU HAVE ALREADY LEFT THIS ROOM." / "CHECK YOUR BAG." |
| Note 03 | Kavin's warning: "DON'T ANSWER WHEN YOUR NAME IS CALLED." / "YOU ALREADY DID." |
| Note 04 | 102's 61st bench: "THIS IS NOT THE FIRST COPY." / "THE ORIGINAL IS NOT IN THIS ROOM." |
| Departure Register | The four open rows and the player's own row. The signing mechanic. |
| Arjun's photo | Scratched eyes on the notice board; the only surviving image of him. |
| Priya's library card | Returned, not signed out. |
| Kavin's ID | Found in 204; the friend was a student here in 1994. |
| Karthik's access log | The PA room records every entry; Karthik's last entry has no exit. |
| CCTV photo | The double, sitting in 101. The key to Ending C. |
| The torch | The guard's, left on in the generator room. He does not come back for it. |
| The chopping | The canteen kitchen, night after night. It gets louder as the building wakes. |

## 6. Knowledge ladder (what the player can know, in order)

1. My name is already in the register, in my hand.
2. OUT is refused; the building thinks a session is open.
3. The corridor repeats; the second floor is reached by going down.
4. Kavin was here in 1994; his ID says so.
5. Four students entered in 1994 and never left on paper.
6. Other people can be signed out; I cannot sign myself out.
7. There is a copy of me in 101 on the CCTV.
8. At roll call, answering "Present" keeps me here forever.
9. The guard can write an OUT in his own register — at a price.
10. The only person who can sign *me* out is someone the building has already released (Kavin, Ending F).

## 7. Ambiguity rules for writers

- Never state rules 1–6 outright. Characters may say fragments ("Because nobody signed them out.") and the UI may imply.
- No monster, no chase creature. The threat is darkness, records and the roll call.
- No jump-scare chain. At most one stinger per scene.
- Contradictions are intentional only when the save data stays true: MAP_0/1/2/3/4, 11:38 → 11:40 → stopped clock, the projector's different corridor.
- Each ending answers one question and leaves one open. Do not add an epilogue that explains the building.
- The protagonist never says their own name aloud; their name is only ever read, written or called (subtitle-only).

## 8. Tone and voice

- Protagonist: dry, frightened, practical. Inner thoughts in short sentences. No exclamation marks.
- Kavin: quiet, tired, affectionate. Speaks in instructions and warnings.
- Guard: procedural, evasive, not cruel. Answers with the institutional line first.
- PA: formal, clipped, obsolete vocabulary ("attendance session", "complete attendance").
- Captions: lowercase in brackets, only for sounds the player cannot see.

## 9. Ending imagery (canon)

- **A**: glass doors opening onto rain; the guard's pen; the notebook left on a desk inside; phone: PRESENT.
- **B**: Records at night; a new row in the player's handwriting; next night, a new student at the glass; the PA speaks in the player's voice.
- **C**: the double at the door with the notebook; CCTV of 101 with one student left inside.
- **D**: portico, 11:38 PM, rain, Note 01 folded on the step; "DAY 2".
- **E**: morning light in 101; another student's name called; the player at the back, writing P.
- **F**: dawn; Kavin's echo and the guard at the gate; the real notebook; phone: ABSENT; the doors open.
