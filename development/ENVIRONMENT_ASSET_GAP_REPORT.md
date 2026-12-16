# ENVIRONMENT ASSET GAP REPORT — LAST-ATTENDANCE

**Date:** 2026-12-13
**Benchmark:** Resident Evil 2 Remake interior art — bespoke, location-specific dressing, believable
material wear, layered storytelling props, moody but legible light.
**Basis:** the shipped levels (`scripts/levels/level_*.gd`), the `look` screenshots in
`/tmp/opencode/r10_look/` (High), `/tmp/opencode/r6_look38/` (previous baseline) and
`development/VISUAL_GAP_ANALYSIS.md` §8.
**Rule:** every object must be justified by the location it stands in. Decoration without a story
or a sightline is not added.

---

## 1. Where the game stands

The environment is a night-time, rain-soaked government arts and science college: portico, gate
forecourt, lobby, first-floor corridor and classrooms, the forbidden second floor, the records
basement and a canteen/PA wing. Walls, floors and ceilings are one merged shell per room with
world-projected photo materials and baked vertex light; props are separate GLBs, instanced where
repeated.

What already reads well: the shell silhouettes, door leaves, corridor tube rhythm, glass, gate and
rain, classroom 101, canteen counter, PA room, lobby joinery.

What does not yet read well (this pass addresses the first four):

| Gap | Location | Problem in frames | This pass |
|---|---|---|---|
| E-10 records | B1 | Empty bays, no services, no time cue; the room read as "boxes in a dark hall" | **CLOSED (dressing)** — steel shelving, pipe riser, stopped clock, damp decals |
| L-04 records lighting | B1 | Flat warm wash, no pools | Still open |
| E-15 storytelling | gate, B1 | Surface detail is thin at human distance | **IMPROVED** |
| E-04 forecourt | gate verge | Verge reads as a flat green strip | **IMPROVED** — overgrowth, bench |
| E-06 ceilings | all interiors | No missing tiles, vents or beams beyond the texture grid | Open |
| E-12 stairs | stairwell | No nosing or handrail brackets | Open |
| E-16 weather | portico | No edge drip or splash rings | Open |
| E-18 world beyond windows | hub/101 | Night panels are flat | Open |
| E-07 signage | some rooms | A few plates are still flat Label3D | Open |

---

## 2. What this batch added, and why each object belongs there

### B1 Records / Archive (Chapter 4 — "Departure Not Recorded")

| Object | Placement | Justification |
|---|---|---|
| Steel frame shelving (`shelf_steel`) | West bay beside the title wall | An archive room stores files on steel shelving, not domestic bookcases; it also gives the room a vertical rhythm the camera can read |
| Service pipe riser (`pipes_records`) | North wall, floor to 2.8 m | Basement archives sit under the building's services; the riser explains the damp and gives a silhouette against the lit wall |
| Vintage telephone wall clock (`clock_telephone`) | North wall under the RECORDS / ARCHIVE sign | A stopped municipal clock is a classic institutional time cue and a quiet story beat (11:40 PM, the register's last entry) |
| Damp decals (`Leaking012A`) | West wall by the clock, ceiling over the aisle | The room is explicitly damp; the decals make the leak the *reason* the register is damaged |
| Steel/wood material upgrade | whole room | Sharper steel and wood grain at reading distance |

Result in `look_x_archive` / `look_x_clock`: the shelf, riser and clock all read at eye level, the
clock's dial is legible, and the room now has a back wall instead of a void.

### Gate forecourt (Chapter 1 — register)

| Object | Placement | Justification |
|---|---|---|
| Painted wooden bench (`bench_painted`) | On a concrete pad inside the gate, clear of the lamp post | People wait at a gate; a worn bench is the cheapest, most truthful piece of set dressing. The pad is the repair the college would actually make |
| Grass tufts (`grass_tuft`, 16) | Both kerb lines | Unmown verge grass between kerb and wall |
| Grass clumps (`grass_clump`, 8) | Along the boundary walls | Coarser growth where the mower cannot reach |
| Nettle bank (`nettle_clump`, 10) | Gate posts, bench legs, wall base | Nettles grow exactly where foot traffic and mowers do not go |
| Dumpster grounded | East verge | It was 0.62 m below grade and read as a floating green box; now it sits on the ground |

Foliage is instanced (three MultiMeshes, three draw calls) and per-instance tinted from the baked
light at its footprint, so it reads as vegetation against the wet asphalt instead of a black blob.
At night it is deliberately subtle; the silhouettes are clearest at the lamp pools.

### F2 corridor (Chapter 3)

A single damp decal where the east window has leaked since the 1990s — consistent with the "1990s
version of the first floor" art direction and the peeling paint already there.

### Materials

Five existing material families were replaced by higher-resolution versions of the **same CC0
asset IDs**: plaster, terrazzo, concrete, dark wood, steel. Screenshots show the change best where
light actually falls: the portico soffit, the bright corridor, the lobby. The surfaces gain
micro-relief and lose the flat "painted gradient" look. The concrete formwork seams in
Concrete034 now read at architectural scale, which is physically correct for the cast structure.

---

## 3. Still missing for the benchmark, and how to close it

| Priority | Gap | Route | Why not this pass |
|---|---|---|---|
| 1 | L-04 records lighting: caged pools over the aisle and table | **Code + bake** (two low-energy lamps + edited occlusion), not assets | Changing lamps requires a re-bake and a lighting review; deliberately kept out of an asset pass |
| 1 | E-06 ceiling variety: missing tiles, vents, beams, cable trays | **Custom Blender** + reuse of the pipe kit | Needs modelled variants and placement per room; the shell shader already draws stains |
| 2 | E-12 stair nosing + handrail brackets | **Custom Blender** (simple, high value in close-up) | Stair is a small view; better done with the stair code pass |
| 2 | E-16 rain edge drip and splash rings | **Shader/particles** | Weather is code, not an asset |
| 3 | E-18 world beyond windows: lit rooms, tree line, distant block | **Night-panel planes + silhouettes** | Cheap but needs a consistent skyline design |
| 3 | E-15 chapter clusters: one storytelling prop per chapter beat (broken umbrella at the gate, wet footprints in the lobby, a dropped ID by 204) | **Custom, small props**; any external additions must be CC0 and justified | Avoids clutter and keeps the authored narrative readable |
| 4 | More vegetation volume (ferns/weeds in gutters, moss on kerbs) | External CC0 (Poly Haven) if disk allows | Three clump types already carried the verge; more is diminishing return at this light level |

Acquisition alone will not close E-06, E-12, E-16, E-18 or L-04: they are geometry, weather and
lighting problems. The remaining external value is in small, specific props, not more libraries.
