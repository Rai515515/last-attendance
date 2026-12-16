# MAP EXPANSION PLAN — LAST-ATTENDANCE

**Date:** 2026-12-11
**Scope:** Phase B/F of the AAA production expansion.
**Constraint:** every new space must serve navigation, storytelling, exploration, suspense, entity
interaction or gameplay variation — and must not move a critical trigger without proving the full
route again.

---

## 1. Design principles

1. The campus must read as a **place**, not a set: gate → forecourt → portico → lobby → institutional
   corridors → specialised rooms.
2. Expansion is **bounded by the fiction**: a Government Arts & Science College at 23:38, after the
   late-entry register, during rain. No new wing may imply staff/students are present who the story
   says are absent.
3. New geometry is built as **merged modules** so the phone draw-call budget survives.
4. Existing spawns, triggers, entity patrols and chapter order are unchanged unless a test proves the
   move.

---

## 2. Implemented expansion — the forecourt (Ground floor G)

**Area ID:** `G-FORECOURT`
**Narrative purpose:** the threshold. The player arrives late, in rain, and the register is the only
way in. The forecourt establishes the college's scale, neglect and isolation before the door.
**Physical dimensions:** 28 m × 26 m (x −14…14, z 0…26), existing portico retained at z 0…10.
**Connection:** portico slab is the eastern half of the forecourt; the front glass wall at z = 0 is
unchanged. Spawn `start` stays at (0, 0.05, 8.6).
**Entry/exit:** the compound gate at z = 24.5 is visually present but chained for the night; the only
functional route is the portico doors. The boundary is solid (no escape into unbuilt space).
**Elevation:** flat, 0.0 m; a 120 mm kerb separates driveway from verge.
**Sightlines:**
- from spawn: the lit portico and the college sign, framed by gate piers;
- from the gate: the full facade, guard cabin lamp, rain in the lamp cones;
- side verges: bike rack, dumpster, notice board, dark tree line.
**Lighting design:** two sodium/mercury exterior lamps (warm gate lamp, cool wall lamp), the existing
portico warm lamps, guard-cabin practical; wet asphalt sheen; no additional dynamic lights beyond the
6-light cap (the new fixtures are baked, the nearest two become dynamic).
**Environmental assets:** gate piers + steel gate, compound wall, kerbs, driveway slabs, puddle
decals, drainage grates, bike rack, dumpster, bins, wet-leaf debris, notice board, college sign,
distant tree silhouettes, street lamp heads.
**Gameplay purpose:** atmosphere, orientation, environmental storytelling (chained gate, abandoned
bike, water damage). No new interactable is required; the gate answers "why can't I leave?".
**Entity interaction:** none new. The Warden's patrol remains inside; his torch can be seen through
the front glass, reinforcing inside/outside.
**Performance budget:** ≤ 18 added draw calls for the whole forecourt, ≤ 45k added triangles;
reuse one concrete material and one metal material across merged pieces; MultiMesh for repeated kerb
segments, wall caps and rain splashes.

**Implementation files:** `scripts/levels/level_g.gd` (`_portico`, new `_forecourt`),
`scripts/kit.gd` (trim/merge helpers), `assets/models/*` (new Blender props),
`scripts/autotest.gd` (new `look_grounds` viewpoint).

---

## 3. Implemented environmental expansion — service layer

These are not new walkable rooms; they are **architectural layers** that make the existing rooms
believable without touching navigation:

| Area | Addition | Purpose | Budget |
|---|---|---|---|
| All corridors | skirting, dado rail, door architraves, cornice | completes the institutional shell | 3 merged meshes/level |
| Ceilings | real panel trim, vents, service beams in back-of-house | scale and maintenance history | 1–2 merged meshes |
| Stairwells | nosing strips, handrail + brackets, under-stair store silhouette | structural credibility | 1–2 merged meshes |
| Canteen | serving counter, sneeze guard, menu board, stacked chairs | makes the Mess Count room a canteen | 1 GLB + props |
| Lobby | reception joinery, floor inlay, pigeonholes, bench | spatial focus and human trace | 1 GLB + merged inlay |
| Records | caged lamps, ceiling pipes, aisle sheen | readable staging for the guard encounter | merged pipes + lamps |
| PA room | console bank, cable trays, chair, wall map | operational security room | 1 GLB + props |

No collision changes except the forecourt boundary; every other addition is visual or non-blocking.

---

## 4. Proposed but NOT built in this pass (documented, requires narrative sign-off)

| Area ID | Proposal | Why deferred |
|---|---|---|
| `G-MAINT` | Maintenance passage behind the canteen, connecting the washroom to the generator room | Would change the Chapter 4 route and the Warden's patrol; must be designed with story/route tests, not added as decoration |
| `F1-STAFF` | Staff room / HOD interior behind the locked HOD door | Currently a deliberate locked door; opening it invents story content and a new room's worth of art |
| `F2-DORM` | Abandoned dormitory/hostel annex on the second floor | Strong horror potential but would need narrative justification and a chapter trigger |
| `EXT-HOSTEL` | Distant hostel block silhouette beyond the gate | Cheap backdrop only; if built as geometry it competes with the facade for draw calls. A painted silhouette is included in the tree line instead |

These are **INCOMPLETE / NOT STARTED** and must not be described as shipped. They remain candidates
for a future expansion after owner narrative approval.

---

## 5. Navigation and regression rules

- The only functional exits from the forecourt are the existing front glass doors and the gate
  interaction text (locked). No new level transition.
- Invisible boundary at x = ±14 and z = 25.6 prevents leaving the built area; the compound wall is
  the visible boundary.
- Rain emitters stay outside the canopy; the new forecourt is open to rain.
- Every existing route test (`route1/3/4/5/6/7`) and `full` must remain green after the geometry is
  added; the portico view must stay < 300 draw calls.

---

## 6. Acceptance criteria

1. From spawn, the player sees a gate, wet driveway, verges, boundary wall and lit facade.
2. Walking the full forecourt perimeter never reveals an unbuilt void or a fall.
3. Rain falls in the forecourt, never under the canopy.
4. Portico + forecourt view is < 300 draw calls and < 150k triangles.
5. No existing trigger, spawn or ending changes.

---

## 7. Verification (executed 2026-12-12)

| Criterion | Result | Evidence |
|---|---|---|
| Gate, driveway, verges, wall, facade visible from spawn | PASS | `look_grounds`, `look_gate`, `look_portico` |
| Perimeter has no void or fall | PASS | forecourt collision wandered by the full route; boundary blockers at x = ±14, z ≈ 25.6 |
| Rain outside, dry under the canopy | PASS | rain emitter at z ≈ 17.5, canopy cover |
| Portico/grounds inside budget | PASS | grounds 286 calls / 108,134 tris; portico 279 / 111,135 |
| No trigger/spawn/ending changed | PASS | `--autotest=full` 118/118, exit 0 |
| Visual additions built as merged/batched geometry | PASS | instanced trees/lamps; merged kerbs/walls/trim |

Service-layer rows in §3 are VERIFIED COMPLETE except: ceiling missing-tile/vents/beams (PARTIAL),
stair nosing/handrail brackets (PARTIAL), records pipes/aisle sheen (PARTIAL). They are visual-only
and tracked in `VISUAL_GAP_ANALYSIS.md` §8.

