# DECISIONS — LAST-ATTENDANCE

Architecture/design decision record. Newest first. Each entry states the decision, why, and the consequences. Owner-authored specs outrank everything here.

---

## D-028 — Real monsters, chases and jumpscares
**Date:** 2026-12-14
**Status:** Accepted (owner). Overrides D-003's "no generic creature, no jump-scare chain".

**Decision.** The human-looking characters stay as anomalies. Add true monsters and ghosts that look frightening, chase the player and jumpscare. First two: the Backbencher (chaser) and the Drowned One (jumpscare ghost). Still no gore.

## D-027 — Monsters roam the whole campus
**Date:** 2026-12-14
**Status:** Accepted (owner). Overrides any zone lock in earlier design documents.

**Decision.** No monster is tied to a zone; all roam the whole campus. The player sneaks, hides and moves around them to finish the chapter task, then escapes. Each keeps its own detection rule everywhere: Roll-Caller = sound while reading names (3 s safe window on a page turn); Mess Count = blind, sound, cleaver drag and Tamil counting, lured by a thrown steel tumbler; Monitor = light (3 names on boards sends the Roll-Caller); Warden = sight by torch cone, whistles to others; Invigilator = gaze within about 6 m; Proxy = visible only through phone camera/CCTV/mirrors, walks the last failed route. Caught = register-ink screen and checkpoint reload, no gore.

**Consequences.** Needs a campus-wide waypoint graph, an AI director, hiding spots and safe rooms, and a map about 4–6 times larger.

## D-026 — Accessibility is a first-class settings group (R5)
**Date:** 2026-12-11
**Status:** Accepted

**Context.** The game is subtitle-only by policy, so text legibility and non-speech sound information are not optional niceties: they *are* the narrative delivery. A player who cannot hear the tube-light flicker or who reads at a larger size must still get the same information.

**Decision.** Add a persistent accessibility group to the Audio/Settings panel: sound captions (salient one-shots only, e.g. `[a door opens]`), subtitle size (Small / Medium / Large, 31/34/41 px), high-contrast subtitle backing, and reduced flicker (one flicker instead of three). Captions are positioned dynamically above the dialogue subtitle so they can never cover it. Settings save to `user://save.cfg` and apply live.

**Consequences.**
- `AudioDirector` owns the cue→caption table; footsteps and UI clicks are deliberately not captioned (spam).
- Caption placement is computed from the live subtitle height, not a fixed offset.
- `--autotest=access` (17 checks) proves captions on/off, coexistence with dialogue, text sizes, contrast, flicker counts and persistence.
- No voice is reintroduced; captions describe *sounds*, not dialogue.

## D-025 — The segmented figures are the rig (R3)
**Date:** 2026-12-11
**Status:** Accepted

**Context.** All 25 shipped GLBs are segmented low-poly builds with 0 skins and 0 animation clips. Their limb nodes have joint origins (shoulder, elbow, hip, neck), so a skinned re-export is not required to get joint-level motion. The previous idle animated the whole figure, which silently fought the warden's patrol yaw.

**Decision.** Animate the parts directly in `scripts/idle_figure.gd`: breathing, arm sway, scanning/tracking head, writing hand and a `walk` cycle blended by a host-driven `stride`. The animation never writes the root transform. `Kit.live()` returns the node so hosts can drive it.

**Consequences.**
- The warden patrols with a walk cycle and real facing; no foot-sliding idle.
- Invigilator and Kavin's echo track the player's position with their heads (clamped), which is a readable tell rather than a scripted stare.
- No skinning cost, no new download weight, no rig-compatibility risk.
- A skinned hero character remains possible later without changing this contract.

## D-024 — Guard cabin: a real window, merged walls (R2/R3)
**Date:** 2026-12-11
**Status:** Accepted

**Context.** The guard cabin's "window" was an opaque `night` panel on a solid box, so the guard — a named character the player speaks to in T01 — was invisible from the portico. Giving the cabin real walls added draw calls to the heaviest view (portico), which sits at the 300-call phone budget.

**Decision.** Build the cabin from four real walls with a 1.6 × 0.9 m glazed opening, a counter and the late-entry register; merge all seven wall pieces into one mesh with the new `Kit.shell_boxes()` (one draw call, one collision body with a box per piece). Raise the cabin lamp to 1.0 energy so the interior reads at night.

**Consequences.**
- Portico: 297 draw calls / 56,976 tris (budget < 300 / < 150k).
- The guard is visible through glass from the portico and from the counter.
- `shell_boxes` is the standard way to add multi-piece shell geometry without paying a draw call per piece.

## D-023 — Rain only outside the canopy
**Date:** 2026-12-11
**Status:** Accepted

**Context.** The particle emitter covered z 5.8–10.2, which is under the portico roof: rain fell indoors.

**Decision.** Emit at z 9.3–14.1 (beyond the canopy). Rain is visible at the open front and through the glass, never inside.

**Consequences.** No indoor rain in the portico, lobby or hub shots; the particle count and cost are unchanged.

## D-022 — Entities are rules, not monsters (R4)
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** Each of the six entities enforces a discoverable rule with a tell, a bounded consequence and a live recovery. None has a health bar, an instant kill or a progress reset. This preserves D-003 and the established psychological register.

**Consequences.** Encounters are learnable and testable; failure changes the record (infraction, discrepancy, re-seat, log entry, refusal) rather than erasing progress. `--autotest=entities` asserts tell-before-consequence for every entity.

## D-021 — Entity ownership: scene vs Story
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** Warden, Monitor and Mess Count are scene entities hosted by `Level.entity_dir` (they need a position, a cone and a figure). Roll-Caller, Proxy and Invigilator are Story-owned logic plus presentation (roll-call panel, invigilator figure in 101), because their state is narrative, not spatial.

**Consequences.** One director ticks and resets scene entities; Story drives the roll-call sequence it already owns. No entity duplicates Story state.

## D-020 — Upgrade the procedural shell, do not replace it (R2)
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** Keep the world-projected shell + baked vertex light and add CC0 normal/roughness maps, relief/specular terms, detail geometry and grading. Do not replace the architecture with imported modular kits.

**Consequences.** Phone budget and the compatibility renderer stay intact; the look improves without a new art pipeline. Any imported kit would have to beat this on draw calls *and* coherence, which the current pack does not.

---

## D-019 — Bound the Arjun-photo guarantee by the fail ramp
**Date:** 2026-12-10
**Status:** Accepted

**Context.** Anomaly 10 (Arjun's photo) was forced every third pass until collected, to guarantee Ending F evidence. Route 4 showed that this injected a *medium* anomaly after `loop_ramp` was on, breaking the corridor's promise that a struggling player only sees obvious anomalies. A weak spotter needed 80 passes / 571 s to finish.

**Decision.** Force anomaly 10 every third pass **only while `loop_ramp == false`**. Once the ramp is on, the pool is restricted to obvious anomalies exactly as documented.

**Consequences.**
- Route 4: 571 s → 180 s, 80 → 25 passes.
- A player who has triggered the fail ramp may leave the loop without the photo and therefore without Ending F this run. That is acceptable: F is the secret "true" ending for observant players, and the alternative was an unfair, unbounded corridor.
- The photo remains guaranteed for every player who is coping (three+ exposures before any ramp).

## D-018 — No spoken voice acting anywhere
**Date:** 2026-12-10 (owner directive)
**Status:** Accepted, implemented

**Decision.** Remove voice playback from the runtime. Dialogue is subtitle-only. Keep all written lines, instructions and captions.

**Implementation.**
- `Dialogue._run()` no longer reads `audio`, loads streams or calls `play_voice()`; reading time is text-length based.
- `AudioDirector.play_voice()` is a no-op; `stop_voice()` is a no-op; the legacy Voice bus is muted at startup; music ducking removed.
- The Audio panel exposes Music and SFX only.
- `"audio"` keys stripped from all `data/dialogue/*.json` (67 removed).
- 46 voice OGGs moved to `~/games/last-attendance-checkpoints/voice-archive-2026-12-10/voice/` (outside the project and builds).
- `tools/make_voices.py` immediately exits with a deprecation notice.
- `--autotest` asserts subtitle-only history and a silent Voice bus.

**Consequences.** No TTS dependency, no voice-licence attribution in shipped builds, smaller PCK. `CREDITS.md` retains the historical record with a dated note.

## D-017 — Native `--mute` must actually mute
**Date:** 2026-12-10
**Status:** Accepted

**Context.** The harness flag only set `AudioDirector.mute_all = true` without applying the Master mute, while tests that inspect the audio panel expected an unmuted default.

**Decision.** `--mute` calls `AudioDirector.set_mute_all(true, false)` (live mute, not saved). The layout test explicitly clears the temporary mute before asserting defaults and restores them afterwards.

**Consequences.** All automated runs are silent; audio-bus peak assertions still work because they measure per-bus peaks, not Master output.

## D-016 — Fix the hints chase test rather than the chase
**Date:** 2026-12-10
**Status:** Accepted

**Context.** `_run_hints()` set `story.chase_active = true` with the default `chase_t = 0`, so the chase immediately caught the player and fired `CHASE_CAUGHT`, teleporting the test to Chapter 5.

**Decision.** Set `chase_t` and `chase_tick` far in the future while asserting that hints are blocked. The production chase logic is unchanged.

**Consequences.** `--autotest=hints` is 20/20 and still proves the "no prompt during a chase" rule.

## D-015 — Batch mullions to meet the phone draw-call budget
**Date:** 2026-12-10
**Status:** Accepted

**Context.** The portico sample measured 303 draw calls against a 300 budget. Eight identical steel mullions were eight draw calls.

**Decision.** Replace them with one `MultiMeshInstance3D` (one draw call) and keep the glass panes/blockers for collision.

**Consequences.** Portico: 296 draw calls, 56,960 triangles. Visual result unchanged at gameplay distance.

## D-014 — Separate Arjun's photo from the CCTV photo
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** `GameState.s.arjun_photo_taken` records the Chapter 2 notice-board photo (Arjun evidence). `cctv_photo_taken` records the Chapter 4 printer still. The old `photo_taken` field is retained for save compatibility but read by nothing.

**Consequences.** Ending C requires the CCTV double + CCTV photo; Ending F requires the four signatures + silence, independent of either photo. No ending is granted by the wrong photo.

## D-013 — Guarantee anomaly 10 in the loop
**Date:** 2026-12-10
**Status:** Accepted (bounded by D-019)

**Decision.** Until `evidence.arjun` is collected, force anomaly 10 every third pass (passes 2, 5, 8, …), so a player who explores the anomaly can always obtain Ending F evidence.

**Consequences.** Photo evidence is reachable without random-pool starvation. The guarantee does not itself grant anything; the player must interact with the photo.

## D-012 — Entering the ground floor does not end the chase
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** `on_level_ready("g")` keeps `chase_active` while the chase timer runs. The glass-door interaction calls `end_chase()` and opens the exit hub. Stair B during the chase gives Ending D. Only the glass doors (or being caught) resolve the chase on the ground floor.

**Consequences.** The chase cannot be escaped by simply reaching the lobby; the player must choose the doors or the stairwell. Tested by `ch5` and `endings`.

## D-011 — `finish_rollcall()` restores `Mode.PLAY` before the chase
**Date:** 2026-12-10
**Status:** Accepted

**Context.** The roll-call UI left `Main.mode == VIEWING`; the chase timer only ticks in `PLAY`, so the chase froze.

**Decision.** Call `main._set_mode(Main.Mode.PLAY)` at the end of `finish_rollcall()`, before `t27_chase()`.

**Consequences.** The chase starts and can catch the player; verified by `ch5`.

## D-010 — Ending priority at the hub
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** E/D resolve before the hub. At the hub: F fires automatically when all four are signed and the player was silent; otherwise the menu offers A always, C when the double was seen and the CCTV still printed, B when ≥ 3 are signed. Conditions are re-checked inside `hub_choice()`; `force_ending` exists only for tests.

**Consequences.** No accidental F; each ending has a reproducible route and a negative test.

## D-009 — Chapter 5 roll call: 1.5 s hold, silence is a valid answer
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** Each name requires a 1.5 s hold on "Present"; doing nothing keeps the student silent. Proxy answers are allowed for classmates; answering for yourself triggers Ending E. Silence for yourself is required for F.

**Consequences.** Touch and mouse use the same hold interaction; the UI exposes the timing; tests drive `rollcall_hold_complete()`.

## D-008 — Chapter 4 route and checkpoints
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** B1 records → portable Departure Register (4 classmates + player row) → generator (torch, clipboard) → service stair → canteen → PA/CCTV room (monitor, print, access log, playback) → auto PA call → MAP_4 → Chapter 5. Checkpoint `g/pa_room`, label "Chapter 5".

**Consequences.** A single linear-but-explorable route; every interactable is reachable by the real look ray (`fallback_uses` empty).

## D-007 — Autosave/checkpoint format
**Date:** 2026-12-10
**Status:** Accepted

**Decision.** `user://save.cfg`, checkpoint section stores JSON `story` + `inventory`. Loading deep-merges defaults so new fields in later builds do not invalidate old saves. `user://settings.cfg` holds audio/hints separately.

**Consequences.** Forward-compatible saves; relaunch test proves Continue restores level, name and flags.

## D-006 — Autotest must run without `--headless`
**Date:** 2026-12-09
**Status:** Accepted

**Decision.** Screenshot/visual checks await `RenderingServer.frame_post_draw`; the suite runs on `DISPLAY=:0` with the Compatibility renderer.

**Consequences.** CI-style headless runs are limited to parse/boot checks; full QA needs a display.

## D-005 — Touch-first interaction contract
**Date:** 2026-12-09
**Status:** Accepted

**Decision.** Fixed joystick (10 % dead zone), right-side look zone, tap-to-interact, bag/pause buttons, minimum 96 px targets, 28 px text. Keyboard/mouse mirrors the same actions.

**Consequences.** `--autotest=touch` and `--autotest=layout` enforce the contract at 1280×720 and 1560×720.

## D-004 — Six endings A–F, no G during R0
**Date:** 2026-12-09
**Status:** Accepted

**Decision.** Ship A–F; Ending G is expansion content and must not be implemented during stabilisation.

**Consequences.** Keeps the release scope closed and testable; G remains possible on the existing state model later.

## D-003 — The threat is the rule, not a monster
**Date:** 2026-12-09
**Status:** Accepted

**Decision.** Preserve psychological ambiguity. No generic creature, no jump-scare chain, no definitive supernatural explanation. Entities added in R4 are rule-bound and fair.

**Consequences.** Art/audio direction stays institutional; endings remain interpretable.

## D-002 — Compatibility renderer, 1280×720
**Date:** 2026-12-09
**Status:** Accepted

**Decision.** Use Godot's Compatibility renderer for Android/Web reach; 1280×720 base with `canvas_items`/`expand`.

**Consequences.** Lower-end visual ceiling; phone draw-call/triangle budgets apply; baked lighting is required.

## D-001 — Engine and project location
**Date:** 2026-12-08
**Status:** Accepted

**Decision.** Godot 4.7.2 stable at `~/games/last-attendance/`. Never touch DOPPEL, BORROWED SECONDS, Deep Catch or other projects; no GitHub/Vercel; no Git-state changes.

**Consequences.** All work is local and reversible via the read-only source snapshot and file archive.
