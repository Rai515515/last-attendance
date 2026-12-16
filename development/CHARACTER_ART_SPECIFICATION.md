# CHARACTER ART SPECIFICATION — LAST-ATTENDANCE

**Date:** 2026-12-11
**Benchmark:** production survival-horror character readability at 1–4 m, within a phone budget.
**Constraint:** the six entity *mechanics* are frozen. This document changes presentation only.

---

## 1. Visual language

- **Institution, not gore.** Stained khaki, faded green paint, worn laminate, wet hair. Blood is
  almost absent; the wrongness is posture, proportion and stillness.
- **Silhouette first.** Each character must be identifiable as a black shape at 8 m:
  - Warden — broad, capped, heavy shoulders, torch hand.
  - Invigilator — tall, narrow, long coat, hands folded, head slightly too high.
  - Guard — compact, seated, cap, ledger posture.
  - Roll-Caller — upright at the dais, clipboard/register, face lost to the dark.
  - Mess Count — hunched, elongated arms, tray-line posture, head low.
  - Proxy — no body; a signature presence on the register.
- **Faces restrained.** Eye sockets, brow, nose bridge, mouth line, jaw. No exaggerated teeth, no
  gore, no cartoon eyes.
- **Materials:** skin (desaturated), cotton uniform, wool trousers, steel/brass, leather shoes, paper.
  Roughness varies; skin is not plastic.

---

## 2. Technical target per character

| Item | Target |
|---|---|
| Height | Guard 1.72 m, Warden 1.84 m, Invigilator 1.92 m, Roll-Caller 1.78 m, Mess Count 2.05 m (hunched to 1.75 m) |
| Triangles | 4,000–9,000 (hero), 1,500–3,000 (background seated) |
| Materials | 4–6 per character, shared where possible |
| Textures | 512 px embedded; skin/cloth can be flat colour + roughness variation |
| Rig | 17-bone humanoid (`root` … `foot.L/R`), no root motion |
| Actions | `idle`, `walk`, `scan`, `write`, `sit` as appropriate |
| LOD | optional `_lod` at 35–50 % tris; not shipped this pass if it risks quality |
| Collision | none on the character body; gameplay uses triggers/logic |
| Integration | replace the visual under an existing host node; host owns transform and AI |

---

## 3. Per-character art direction

### Warden (hero priority 1)
- Heavy cotton uniform, dark olive/khaki, belt with torch and register pouch, peaked cap.
- Broad chest, thick neck, slightly forward head; hands large.
- Idle: weight on one leg, slow scan, torch hand steady.
- Walk: deliberate, 1.0 m/s, long stance, minimal arm swing (authority, not hurry).
- Tell: the torch beam hesitates; the head turns before the body.
- Do not give him a monster face; he is a man doing his job.

### Invigilator (hero priority 1)
- Tall, narrow, long charcoal coat, pale shirt, thin tie; shoes polished.
- Head slightly small for the body, held too still; hands folded at the waist.
- Idle: almost no sway; head tracks the player in discrete, delayed increments.
- Appearance: only during roll call in 101; lit from the dais, face mostly shadow.
- No supernatural distortion beyond proportion and stillness.

### Guard (priority 2)
- Seated behind the cabin counter; khaki shirt, cap, ledger, pen.
- Idle: writing hand, occasional glance through the window.
- Must read through the glazed service window from the portico.

### Roll-Caller (priority 2)
- Stands at the dais beside the blackboard, register open; face downlit and unreadable.
- Only present while the roll-call sequence is active; otherwise absent.
- Silhouette: upright, narrow, one hand on the register.

### Mess Count (priority 2)
- Hunched figure at the canteen serving hatch/doorway; elongated forearms, head low, tray relationship.
- Mostly seen at the edge of the light; never a full frontal monster reveal.
- Preserve the rule: count discrepancy → warning → silhouette/leave → recovery.

### Proxy (priority 3)
- No new body. The identity motif is the register signature: the player's own handwriting appearing
  where it should not. Optional future: a figure at the far end of the roll call, never approachable.

---

## 4. Animation state contract

| Character | States |
|---|---|
| Warden | idle ⇄ walk; scan overlay; torch hand; no attack |
| Invigilator | still/idle; head-track overlay; appear/disappear |
| Guard | write/idle; glance; seated only |
| Roll-Caller | still; register hand; head-down |
| Mess Count | hunched idle; slow shift; leave (fade/step back) |
| Background students | seated idle variants (breathing, head down) |

Transitions: 0.25–0.4 s crossfade; no root writes; walk speed driven by host `stride` (0–1).
Animation must never fight the AI's `position`/`rotation.y`.

---

## 5. Acceptance criteria

1. At 1.5 m, a character has a continuous body: no visible gaps at shoulders/hips/knees.
2. At 8 m, the silhouette is identifiable without colour.
3. No T-pose, no limb snapping, no foot sliding in the tested routes.
4. Head tracking is clamped and delayed, never an instant snap.
5. The Warden's patrol facing still works (no root-animation conflict); `--autotest=entities` green.
6. No voice, no new narrative content, no new powers.
7. Licence register updated; builds contain no unregistered assets.
