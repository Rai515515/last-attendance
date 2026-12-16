# ENTITY AI SPECIFICATION — LAST-ATTENDANCE (R4)

**As of:** 2026-12-10
**Scope:** the detection and decision code for the six rule entities. All values are metres/seconds.
**Source of truth:** `scripts/entities/*.gd`.

---

## 1. Common state machine

```
IDLE ──(rule input)──▶ SUSPECT ──(tell threshold)──▶ WARNED ──(consequence threshold)──▶ ENFORCED
  ▲                         │                              │                                  │
  └──── recovery ───────────┴──────── recovery ────────────┴──────── cooldown ────────────────┘
```

- `tick(delta)` is called by `EntityDirector._process` (scene entities) or by `Story._process`
  (logic-only entities).
- `step(delta)` wraps `tick`: it decrements the cooldown but **never suppresses the tick**; entities
  decide themselves whether the cooldown blocks the consequence. This keeps recovery running while
  cooling down.
- `tell()` and `enforce()` emit signals and push text to the UI (`GameUI.message`).
- `reset()` returns the entity to IDLE and clears its flags. The director exposes `reset_all()`.

## 2. Roll-Caller

| Parameter | Value |
|---|---|
| Order | `ROLL_ORDER = [arjun, priya, karthik, kavin, player]` |
| State | `order`, `cursor`, `answered{}`, `violations` |
| Input | `answer(who, choice)` from the roll-call panel |
| Transition | wrong name → `out_of_turn`, refused; duplicate → `already_answered`, refused; silent → accepted |
| Output | `{ok, reason, expected}`; Story decides the scene consequence |
| Cooldown | none (turn-based) |
| Recovery | next answer, silence, or `reset()` |

Deterministic: no RNG, no timing window. The player can always choose silence; the entity never
invents a name.

## 3. Proxy

| Input | Result |
|---|---|
| `person == "player"` | denied, `self` |
| `signed_out == true` | denied, `already_out` |
| `grounds == false` | denied, `no_grounds` |
| otherwise | granted, `granted++` |

`grounds` is supplied by Story (the student is missing and the player has reached the roll call).
Refusals never advance the roll; the UI falls through to the silent branch. No cooldown.

## 4. Invigilator

| Parameter | Value |
|---|---|
| Noise input | `on_noise(amount)`, capped at 3.0 |
| Decay | `0.45 / s` |
| Warn threshold | `noise > 0.65` |
| Consequence threshold | `noise > 1.9` |
| Quiet recovery | `noise < 0.15` for `3.5 s` |
| Re-seat cost | `reseated += 1`, `GameState.s.reseated += 1`, cooldown `5 s` |
| Sprint feed | Story adds `1.6 × delta` while the player sprints with the roll call active |

The re-seat text explicitly states that the roll resumes at the same name; `Story` does not advance
`rollcall_index`, so no name can be skipped and no soft-lock is possible.

## 5. Monitor

| Parameter | Value |
|---|---|
| Cone origin | `(11.32, 2.92, -4.02)` in the P.A./CCTV room |
| Direction | `(-1, 0, 0.18)`, half-angle `54°`, range `8 m` |
| Motion threshold | player speed `≥ 0.7 m/s` |
| Warn threshold | `0.7 s` in cone with line of sight |
| Consequence | `1.8 s` → `cctv_motion = true`, log entry, cooldown `15 s` |
| Recovery | out of cone or still for `6 s` → flag clears, log closes |

Line of sight is a physics ray from the camera to the player's eye (`has_line_of_sight`), excluding
the player's own RID. The LED tell is rendered in `LevelG._process` (blink while warned, solid while
logged).

## 6. Warden

| Parameter | Value |
|---|---|
| Patrol | waypoint loop through the canteen → lobby, speed `0.85 m/s` |
| Beam | half-angle `34°`, range `8.5 m`, origin at the figure's head |
| Hearing | `4.5 m`; sprint speed `> 4.2 m/s` |
| Warn threshold | `1.0 s` in the beam with line of sight |
| Consequence | `2.6 s` → `infractions += 1`, cooldown `22 s` |
| Third infraction | relocate to `level.spawn("start")`, `infractions = 0`, cooldown `40 s` |
| Recovery | leave the beam (decay `0.8 / s`) or stop sprinting (hearing timer clears) |

The relocation uses the real spawn table and writes an explicit UI line; it does not clear flags,
inventory, checkpoints or chapter state. While the player is out on the portico, the R4 dressing
group (warden, torch, table, camera body) is hidden and the warden is set inactive, which also keeps
the portico under the 300-draw-call phone budget.

## 7. Mess Count

| Parameter | Value |
|---|---|
| Expected | `6` trays |
| Input | `report(n)` from `toggle_mess_tray()` |
| Warn | first mismatch → read-aloud line |
| Consequence | mismatch persists `3.5 s` → `mess_count_bad = true`, cooldown `20 s` |
| Recovery | `report(6)` → flag clears immediately, silhouette leaves |
| Presentation | `LevelG._process` mirrors `discrepancy` onto the doorway silhouette |

## 8. Invariants tested

- Every consequence is preceded by at least one `tell`.
- No entity can decrease `loop_progress`, change `chapter`, clear inventory or write a checkpoint.
- Every recovery path returns the entity to an observable neutral state.
- Cooldowns are finite and can be cleared by tests (`clear_cooldown`) without changing gameplay.
- The logic-only entities are deterministic; only the loop anomaly roll uses RNG, unchanged from R0.
