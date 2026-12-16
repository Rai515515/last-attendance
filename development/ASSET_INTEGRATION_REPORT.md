# ASSET INTEGRATION REPORT — LAST-ATTENDANCE

**Date:** 2026-12-13
**What this covers:** every runtime change made to place the acquired CC0 assets, the code added to
support them, the defects found during integration, and the verification actually run.
**Register:** `EXTERNAL_ASSET_REGISTER.md`. **Gap analysis:** `ENVIRONMENT_ASSET_GAP_REPORT.md`,
`CHARACTER_ASSET_GAP_REPORT.md`.

---

## 1. Integrated assets

| Runtime asset | Level / location | Placement | Collision | Calls |
|---|---|---|---|---:|
| `clock_telephone.glb` | B1 records | North wall under RECORDS / ARCHIVE, face +Z | none (wall object) | 1 |
| `shelf_steel.glb` | B1 records | West bay, 2.14 m tall, on the floor | box | 1 |
| `pipes_records.glb` | B1 records | North wall riser, 1.45× scale, floor → 2.83 m | box | 1 |
| `bench_painted.glb` | Gate forecourt | On a 1.5×0.8 m concrete pad, clear of the lamp | box | 1 |
| `grass_tuft.glb` | Forecourt kerbs | 16 instances, 2.4–3.6× scale | none | 1 (MultiMesh) |
| `grass_clump.glb` | Boundary-wall verge | 8 instances, 3.4–4.8× scale | none | 1 (MultiMesh) |
| `nettle_clump.glb` | Gate posts / bench / wall base | 10 instances, 5.6–7.4× scale | none | 1 (MultiMesh) |
| `damp_stain.png` | B1 west wall + ceiling, F2 east wall | 3 unshaded quads, 2 cm off the surface, tinted from the baked light at the spot | none | 3 |
| 5 material sets | all levels | Same filenames, same KINDS entries, 1024 px maps | — | 0 |

Net added cost in the records viewpoint: **+8.6k triangles, +6 draw calls**
(`--autotest=full`: basement 31,749 → 40,378 tris, 73 → 79 calls). Foliage adds **3 draw calls**
for 34 instances. Nothing in any view moves outside the 150k / 300-call budget.

---

## 2. Code changes

| File | Change | Reason |
|---|---|---|
| `tools/blender/import_external.py` | New reproducible importer: open `.blend`, relink hidden LODs, join, apply rotation/scale, decimate to class budget, **re-pivot to base-centre**, set opaque/alpha materials, resize textures, export GLB | One script rebuilds all seven exports from the retained sources |
| `scripts/kit.gd` | `FOLIAGE` set, `_foliage_tint()`, `_foliage_material()`, hooks in `flush_batches()` | Per-instance baked tint and alpha-scissor cut-out for instanced vegetation |
| `scripts/levels/level.gd` | `damp_decal(parent, pos, rot, size, strength)` | Unshaded, alpha-blended stain quad lit from the baked light at its own position |
| `scripts/levels/level_b1.gd` | Shelf, riser, clock, two decals, `flush_batches(self)` | Chapter 4 archive dressing |
| `scripts/levels/level_f2.gd` | One damp decal on the east wall | 1990s leak continuity |
| `scripts/levels/level_g.gd` | 34 foliage instances, bench + pad, dumpster raised to grade | Forecourt overgrowth and waiting bench |
| `tools/asset_audit.py` | New `detail` class (6,500 tris) for the seven GLBs | Keep the audit meaningful instead of calling a 5k clock "background" |
| `development/ASSET_MANIFEST.md`, `ASSET_LICENSE_REGISTER.md`, `CREDITS.md` | Rows for every new model, texture and decal | Licence gate |

No chapter, ending, trigger, checkpoint, dialogue or subtitle was touched. Spawn points, interactables
and the six rule entities are unchanged.

---

## 3. Defects found and fixed during integration

1. **Batched instances were silently displaced.** The GLB node kept the Blender object location
   (e.g. −1.2 m on X for the grass tuft), and `flush_batches()` composes that node transform onto
   every instance. Result: grass landed on the drive, nettles off the wall. Fixed in the importer by
   re-pivoting each mesh (base at origin, centred in plan) and applying the transform, so the glTF
   node is identity.
2. **`MultiMesh.use_colors` set after `instance_count`.** Godot rejects it ("Instance count must be
   0 to toggle…"). Moved before the count is assigned.
3. **Foliage exported as `alphaMode: BLEND`.** Transparent sorting and halos on a 34-instance
   MultiMesh. Runtime override to `TRANSPARENCY_ALPHA_SCISSOR` (0.34), double-sided, vertex colour
   as albedo, specular off.
4. **Clock mounted edge-on.** First placement on the west wall was only ever seen obliquely.
   Moved to the north wall, facing the records camera, under the title.
5. **Bench intersecting the street lamp.** The first gate placement put the lamp post through the
   seat; moved 1.1 m north and re-seated on its pad.
6. **Half-buried dumpster (pre-existing).** `dumpster.glb` is centred on its origin and was placed
   at y = 0, so 0.62 m of it was underground and it read as a floating green crate. Raised to
   y = 0.62.

---

## 4. Integration checks

| Check | Result |
|---|---|
| `--autotest=bake` | 7/7, 0 errors, re-baked after the final geometry change |
| `--autotest=look --quality=high` | 19/19 shipped views pass; 0 errors |
| `--autotest=look --quality=low` | 19/19 pass (earlier run on the same build) |
| `--autotest=full` | 118/118, exit 0 |
| `--autotest=entities` | 30/30 |
| `--autotest=access` | 18/18 |
| Draw calls / triangles | Every view inside 150k / 300; tightest are rollcall 290 calls, grounds 289, portico 279 |
| Licence gate | `shipped=171 unregistered=0 broken_refs=0 voice=0` — PASS |
| Asset audit | `models=56 textures=39 problems=0` |
| Godot import | 7 GLBs + 2 decal textures imported cleanly |
| Visual regression | `f2_corridor` RMSE 0.7% vs baseline (no unintended change); portico/corridor changes are the intended texture/normal upgrade |

**Detail screenshots** (temporary local view list, not part of the shipped 18-view suite):
`/tmp/opencode/r10_look/look_x_archive.png`, `look_x_clock.png`, `look_x_bench.png`,
`look_x_verge.png`. They show the shelf, riser, clock, bench, nettles and tufts in place and lit.

---

## 5. Deliberately not integrated

* Mixamo clips — blocked by the Adobe login; no substitute animation was invented.
* Human base mesh — none met the licence + realism bar; characters stay authored
  (`CHARACTER_ASSET_GAP_REPORT.md`).
* Metal trash can, school chair, extra clocks/signs — rejected as clutter or duplicate.
* 4K material archives — rejected for phone budget.
* Vegetation on the drive or portico — would fight the wet-asphalt read and the narrative of a
  swept entrance; verge and wall bases only.
