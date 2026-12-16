# ENTITY DESIGN — LAST-ATTENDANCE (R4)

**As of:** 2026-12-10
**Status:** six rule entities implemented, integrated and covered by `--autotest=entities` (27 checks).
**Design rule:** an entity is a *rule the building enforces*, not a monster. It always gives a tell
first, never kills, never resets progress, and never explains itself.

---

## 1. Shared contract

| Property | Implementation |
|---|---|
| Base class | `scripts/entities/rule_entity.gd` (`RuleEntity`) |
| Host | `scripts/entities/entity_director.gd`, one per level (`Level.entity_dir`) |
| Logic-only entities | Roll-Caller, Proxy, Invigilator live on `Story` and speak through the UI |
| Scene entities | Warden, Monitor, Mess Count live in their level and speak through the director |
| Tell → consequence | every entity has an explicit `tell()` before `enforce()`; tests assert the order |
| Consequence types | record/flag change, re-seat, relocation to a real spawn, or a UI statement. **No fail state discards progress.** |
| Recovery | each entity implements `reset()` and a live recovery path (silence, restored count, leaving the cone, the third infraction walk-back) |
| Art | authored low-poly figures (Quaternius/Poly Haven) or in-engine silhouettes, plus procedural idle (`scripts/idle_figure.gd`) |
| Audio tells | UI text + existing SFX (`pen_scratch`, `chair_creak`, `camera_click`, `wrong_tone`); no voice |

## 2. The six entities

### 2.1 Roll-Caller — `scripts/entities/roll_caller.gd`
- **Rule:** names are called in order; answer only for the name being called, once.
- **Tell:** "The P.A. pauses. It did not call that name. The roll waits."
- **Consequence:** the answer is refused and the roll does not advance (no chase from this entity).
- **Recovery:** the next correct answer, or silence; `reset()` restarts the order.
- **Integration:** Chapter 5 `start_rollcall()` begins the order; `rollcall_choice()` validates every
  answer; `next_rollcall()` advances it. Existing Chapter 5 rules (silence → chase, proxy → IN again)
  are unchanged.

### 2.2 Proxy — `scripts/entities/proxy.gd`
- **Rule:** answer "Present" for a classmate only while they are still missing; never for yourself.
- **Tell:** on refusal the silhouette shakes its head / the UI states the reason.
- **Consequence:** the refusal is recorded (`proxy_denied`), the name stays unanswered.
- **Recovery:** choosing silence, or answering a student who is still out.
- **Integration:** used by `Story.rollcall_choice`; a granted proxy still increments `proxy_given`
  exactly as before, so Ending eligibility is unchanged.

### 2.3 Invigilator — `scripts/entities/invigilator.gd`
- **Rule:** in 101 you sit still; noise gets you re-seated, not thrown out.
- **Tell:** "The invigilator looks up from the register."
- **Consequence:** "You are re-seated. The roll call resumes at the same name." (`reseated` +1).
- **Recovery:** 3.5 s of silence and the invigilator returns to the register. The same roll-call line
  is resumed, so the scene cannot soft-lock.
- **Presentation:** a standing figure at the dais in 101, hidden until `rollcall_active`, with idle
  "watch" animation.

### 2.4 Monitor — `scripts/entities/monitor.gd`
- **Rule:** CAM 02 logs *movement* in its cone; standing still or leaving is safe.
- **Tell:** the red LED blinks and the UI says the light blinked.
- **Consequence:** `cctv_motion = true` and a written log entry (record, not a fail).
- **Recovery:** leave the cone or remain still for 6 s; the log closes and `cctv_motion` clears.
- **Presentation:** ceiling camera body + blinking LED in the P.A./CCTV room; the LED blinks while
  warned and stays lit while logged.

### 2.5 Warden — `scripts/entities/warden.gd`
- **Rule:** stay out of the torch beam and do not sprint near him.
- **Tell:** "The warden's torch hesitates on you."
- **Consequence:** "The warden writes you up (n/3)." (`infractions` +1). At three, you are walked
  back to the level's real entrance spawn; `infractions` resets and **no progress is lost**.
- **Recovery:** leave the beam, walk instead of sprint, wait out the 22 s cooldown. The third
  infraction is a relocation, not a death or a chapter reset.
- **Presentation:** a patrolling figure with a non-shadowed spot torch. The patrol starts in the
  canteen and is culled/inactive while the player is out on the portico (draw-call budget). The R4
  dressing group is hidden outside the glass and restored inside.

### 2.6 Mess Count — `scripts/entities/mess_count.gd`
- **Rule:** six trays, six places; the nightly count must match.
- **Tell:** "The mess count is read aloud. It does not add up."
- **Consequence:** after 3.5 s a discrepancy is written (`mess_count_bad = true`) and a silhouette
  appears in the canteen doorway.
- **Recovery:** put the tray back (`toggle_mess_tray`); the count settles, the flag clears and the
  silhouette leaves.
- **Presentation:** service table, six trays, one movable tray, doorway silhouette (2 boxes, unlit).

## 3. Fairness rules (enforced by tests)

1. **Tell before consequence** — asserted for Invigilator, Monitor, Warden and Mess Count.
2. **No instant death** — no entity touches health; none exists in this game.
3. **No lost progress** — Warden's third infraction relocates to `spawn("start")`; checkpoints untouched.
4. **Bounded** — every entity has a cooldown or a decay timer; a test cannot wait forever.
5. **No explanation** — all lines describe a rule or a record, never a ghost or a motive.
6. **No soft-lock** — Roll-Caller and Invigilator resume the same line; Mess Count and Monitor are
   optional; Proxy refusals fall through to silence.

## 4. Test coverage

`--autotest=entities` (level `g`, director paused, deterministic manual ticks):

- Roll-Caller: in-order start, out-of-turn refusal, accepted answer, double-answer refusal, advance,
  silence allowed (7 checks).
- Proxy: self refusal, already-out refusal, justified grant (3).
- Invigilator: warn before acting, re-seat on continued noise, recovery after silence (3).
- Mess Count: balanced start, warn before discrepancy, discrepancy flag, doorway silhouette,
  recovery, silhouette leaves (6).
- Monitor: ignores movement outside the cone, logs movement inside, clears when you leave (3).
- Warden: warn before infraction, write-up, third-infraction walk-back to the real spawn (4).
- Presence: all six entities exist on their hosts (1).

**Executed result (2026-12-10):** 27/27 PASS, exit 0 (`/tmp/opencode/entities3.log`).
