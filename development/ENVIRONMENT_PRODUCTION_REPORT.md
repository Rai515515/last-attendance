# ENVIRONMENT PRODUCTION REPORT — LAST-ATTENDANCE

**Date:** 2026-12-12
**Scope:** the playable environment after the production-expansion pass (Phases B–D)
**Evidence:** `/tmp/opencode/r6_look31/` (18 fixed views), `development/evidence/`, `--autotest=full`
118/118, `--autotest=bake` 6/6.
**Status key:** VERIFIED COMPLETE / PARTIAL / INCOMPLETE / BLOCKED / NOT TESTED.

---

## 1. Strategy

The R0–R5 shell was kept (D-020): a modular concrete/terrazzo kit with world-projected CC0 PBR maps
and baked vertex light. The expansion did **not** replace it with imported building modules, because
that would have cost draw calls and coherence. Instead it added, in order of visual return:

1. **Architectural trim** merged into the same wall mesh (no extra draw calls).
2. **Surface shader v3** (multi-scale, grime, damp, chips, seams, wet) — detail without geometry.
3. **A bounded forecourt and front facade** — the first thing the player sees.
4. **Authored Blender props and characters** in every room.
5. **Instancing** for every repeated prop, to pay for the density in draw calls.

Trims are tagged in `UV2.x` (1 skirting, 2 dado, 3 cornice, 4 architrave) and painted by
`shaders/baked.gdshader`, so a corridor with skirting, dado, cornice and door architraves costs the
same draw calls as a bare corridor.

---

## 2. Built environment

| Area | What exists now | Status |
|---|---|---|
| Forecourt (G-FORECOURT) | 28 × 26 m slab, asphalt driveway, grass verges, kerbs, drain, puddles, compound wall + coping + posts, chained gate, gate sign, two street lamps, bike rack, dumpster, tree silhouettes, rain moved beyond the canopy | VERIFIED COMPLETE |
| Front facade | Upper storey with six window bays (two lit panes), cornice, parapet, pilasters, lower wings, gate-wall piers and wider gate lamps | VERIFIED COMPLETE |
| Portico / lobby | Reception joinery (lobby + admin), CCTV console, locker bank, notice board, wall clock, benches, fire hose, exit signage, batten fixtures | VERIFIED COMPLETE |
| Guard cabin | Authored guard in a seated writing pose, desk, register, window frame | VERIFIED COMPLETE |
| PA / CCTV room | Console cabinet with CRT bank, operator chair, wall map, camera housing with LED, monitor glow | VERIFIED COMPLETE |
| Canteen | Serving counter (front correctly facing the room), menu board, sneeze guard, tables and chairs (instanced), trays (batched), lockers, vent, hose, exit sign | VERIFIED COMPLETE |
| Corridors (F1/F2/loop) | Trim, door leaves, vent grilles, fire hose, exit signs, notice boards, bins, bags | VERIFIED COMPLETE |
| Room 101 | Teacher desk and chair, bookshelf, books, bin, wall chart, bench rows, foreground seated students, dais with Invigilator and Roll-Caller | VERIFIED COMPLETE |
| Basement records | Shelves, boxes, caged practicals, guard | PARTIAL (pipe runs and aisle sheen outstanding) |
| Stairs | Concrete flights, landings, signs, handrail; nosing/bracket detail outstanding | PARTIAL |
| Ceilings | Shader panel grid, stains, authored batten fixtures; missing-tile/vents/beams outstanding | PARTIAL |
| Windows | Night panels; exterior depth behind glass outstanding | INCOMPLETE |

---

## 3. Asset production (Blender first-class)

- 24 editable `.blend` sources under `assets/source/blender/{environments,architecture,props,
  creatures,characters,terrain,materials}`; 49 shipped GLBs.
- Reproducible scripts: `tools/blender/props_extra.py` (25 props incl. doors, counter, console,
  reception joinery, lamps, gate, trees) and `tools/blender/characters.py` (8 characters).
- Ground textures (asphalt/grass/soil + normal/roughness) are generated deterministically by
  `tools/make_ground_textures.py` (original, CC0).
- Licence gate: `licence_gate: PASS — shipped=162 unregistered=0 broken_refs=0 voice=0`.
- Asset audit: `models=49 textures=39 problems=0`.

---

## 4. Materials and lighting

- **Materials:** one world-projected PBR shader; multi-scale albedo, normal and roughness; per-kind
  tint/contrast/spec/relief/dirt; wet mask; trim painting; no per-prop shader variants.
- **Lighting:** baked vertex light from a fixed lamp set (≤ 6 dynamic lights at runtime), filmic
  tonemap, glow, fog, emissive practicals (EXIT, biometric, CCTV LEDs, monitor, generator), and a
  cheap screen-space vignette below the UI layer.
- **Profiles:** persisted Auto / High / Medium / Low adjust 3D render scale, MSAA, glow, fog and
  exposure live (see `VISUAL_QUALITY_REPORT.md`).
- **Open:** global ambient/`LIGHT_GAIN` rebalance, corridor working/dead rhythm, glass fresnel and
  records caged pools (documented in `VISUAL_GAP_ANALYSIS.md` §8).

---

## 5. Performance (measured)

| View | Triangles | Draw calls |
|---|---:|---:|
| portico | 111,135 | 279 |
| grounds | 108,134 | 286 |
| warden close-up | 111,332 | 266 |
| f1 corridor | 72,472 | 259 |
| roll call | 87,566 | 290 |
| lobby north | 64,339 | 105 |
| canteen | 49,192 | 90 |
| PA room | 62,934 | 108 |
| stair | 7,290 | 76 |

All 18 views are inside the phone budget (< 150,000 tris, < 300 calls). Grounds is the tightest at
286/300; instancing (chairs, tables, desks, trees, lamps, trays) recovered ~30 calls from the
forecourt/dressing pass. Full-suite frame timing and profiles are in `PERFORMANCE_REPORT.md`.

---

## 6. How to reproduce

```bash
cd ~/games/last-attendance
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- \
  --autotest=look --mute --report=/tmp/opencode/look.json --shots=/tmp/opencode/look
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- \
  --autotest=bake --mute --report=/tmp/opencode/bake.json
python3 tools/licence_gate.py
python3 tools/asset_audit.py
```

Screenshots are rendered in the real game window (`DISPLAY=:0`); no headless visual testing.
