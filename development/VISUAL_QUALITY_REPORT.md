# VISUAL QUALITY REPORT — LAST-ATTENDANCE

**As of:** 2026-12-12
**Tree:** production-expansion pass on Git `712fc1a` (nothing committed, reset, rebased or pushed)
**Renderer:** Godot 4.7.2 Compatibility, 1280×720, `stretch canvas_items / expand`
**Hardware:** AMD Ryzen 7 4700U-class APU (Radeon Renoir iGPU), Mesa 26.2.5, Linux, `DISPLAY=:0`
**Evidence:** executed runs only — `/tmp/opencode/r6_full_final.json`, `r6_full_med.json`,
`r6_full_low.json`, `r6_look38.json`, `r6_look_low3.json`, `r6_ent4.json`, `r6_access2.json`.
`ent` 30/30 and `access` 18/18 were re-run on the same tree. The Low `look` run reports 18 checks
rather than 19 because the boot-tap prompt is a one-time prompt already acknowledged in the saved
config; all eighteen view checks pass, and boot itself is covered by the full runs at every profile.
Screenshots are real game frames from the `look` harness (no headless, no mock-ups).

---

## 1. What this pass changed visually

| Area | Change | Where |
|---|---|---|
| Global light balance | Ambient lowered 0.62 → 0.40; baked lamp gain 1.35 → 1.38; filmic exposure 1.12; fog 0.016 | `scripts/levels/level.gd` 52–70, 175–178; `scripts/kit.gd` 16 |
| Corridor rhythm | Three working tubes plus one authored **dead fitting** (dark tube, no light) by the library door | `scripts/levels/level_f1.gd` 174–179; `scripts/kit.gd` `dead_fixture` 488 |
| Glazing | Glass material cached **per tint** (a shared cached material had silently flattened every pane to the first tint); fresnel rim 0.40 → 0.55, roughness 0.08 → 0.06 | `scripts/levels/level.gd` 210–232 |
| Classroom 101 | Practicals raised (0.95/0.95/0.90 → 1.25/1.20/1.15) so the room reads warm against the cooler corridor | `scripts/levels/level_f1.gd` 227–229 |
| Entity portraits | `warden` and `invigilator` look views framed from the figure at capture time, tight 2 m three-quarter framing | `scripts/autotest.gd` `_portrait` 2390 |
| Contact | Blob contact shadow under every authored character (already in place; visible in close-ups) | `scripts/kit.gd` `_blob_shadow` |

Before/after pairs (identical viewpoints, same harness):

| View | Before | After |
|---|---|---|
| Portico | `/tmp/opencode/r6_look31/look_portico.png` | `/tmp/opencode/r6_look38/look_portico.png` |
| Corridor | `/tmp/opencode/r6_look31/look_f1_corridor.png` | `/tmp/opencode/r6_look38/look_f1_corridor.png` |
| Roll call | `/tmp/opencode/r6_look31/look_rollcall.png` | `/tmp/opencode/r6_look38/look_rollcall.png` |
| Hub glass | `/tmp/opencode/r6_look37/look_hub_glass.png` | `/tmp/opencode/r6_look38/look_hub_glass.png` |
| Warden | `/tmp/opencode/r6_look32/look_warden.png` | `/tmp/opencode/r6_look38/look_warden.png` |
| Invigilator | `/tmp/opencode/r6_look36/look_invigilator.png` | `/tmp/opencode/r6_look38/look_invigilator.png` |

Judgement from the frames: lamp pools now sit on the floor and walls instead of an even grey wash,
the dead batten reads as a switched-off fitting rather than a black hole, and glass edges catch
light at grazing angles. Bloom, grain and chromatic aberration are deliberately absent or minimal
(glow intensity 0.55, bloom 0.06, no screen-space grain/CA).

---

## 2. Graphics profiles (Auto / High / Medium / Low)

Auto resolves to **Medium on Web/mobile and High on desktop**; the choice persists in `save.cfg`
and `--quality=` overrides it for tests (`GameState.quality`, `set_quality`, `apply_quality`).

| Setting | High | Medium | Low |
|---|---|---|---|
| 3D render scale | 1.0 | 1.0 | 0.72 |
| MSAA | 2× | off | off |
| Glow | on, 0.55 / 0.9 | on, 0.38 / 0.75 | off |
| Fog | on, 0.016 | on, 0.016 | off |
| Exposure | 1.12 | 1.12 | 1.04 |
| Shadows | on | on | on (cheaper) |

Measured on the final tree with `--autotest=full --speed=2`, all 118/118, exit 0:

| Profile | Avg FPS | 1 % low | Worst 1 s | Frames | Wall (s) | Peak RSS (MiB) |
|---|---:|---:|---:|---:|---:|---:|
| High | 38.3 | 11.2 | 24.0 | 5,451 | 241.4 | 340.1 |
| Medium | 41.8 | 12.3 | 25.7 | 5,881 | 217.3 | 334.4 |
| Low | 43.5 | 11.0 | 28.7 | 6,180 | 205.8 | 261.0 |

The intended ordering holds: Low is ~15 % faster than High on average. The 1 % lows and worst
seconds are dominated by transitions, the bake and screenshot capture inside the harness, not by
steady-state play; the fixed `look` views are the fairer comparison.

---

## 3. Per-viewpoint budget (final lighting)

From `/tmp/opencode/r6_look38.json` (19 checks, 0 failed). Budget is < 150,000 triangles and
< 300 draw calls per view.

| View | Triangles | Draw calls |
|---|---:|---:|
| portico | 111,135 | 279 |
| guard_cabin | 57,676 | 66 |
| lobby_north | 64,339 | 105 |
| lobby_west | 66,908 | 88 |
| f1_corridor | 72,472 | 259 |
| f1_to_101 | 41,638 | 176 |
| loop_far | 23,556 | 126 |
| f2_corridor | 62,388 | 165 |
| records | 28,801 | 84 |
| rollcall | 87,566 | 290 |
| hub_glass | 57,341 | 87 |
| grounds | 108,134 | 286 |
| gate | 20,274 | 31 |
| canteen | 49,188 | 90 |
| pa_room | 60,935 | 93 |
| stair | 7,290 | 74 |
| warden close-up | 56,665 | 60 |
| invigilator close-up | 23,954 | 52 |

Roll call (290) and grounds (288) are the tightest and are unchanged by art additions because
tables, chairs, desks, trees, lamps and trays are instanced (`kit.batch_prop` / `flush_batches`).

---

## 4. Full-suite visual run (final)

`--autotest=full --speed=2 --quality=high` on the final tree:

| Metric | Value |
|---|---|
| Checks | 118 passed, 0 failed |
| Avg FPS | 38.3 |
| 1 % low | 11.2 |
| Worst 1 s | 24.0 |
| Frames / seconds | 5,451 / 142.9 s gameplay |
| Wall time | 241.4 s |
| Peak RSS | 340.1 MiB |
| Portico budget | 103,227 tris / 278 calls |

The run exercises chapters 1–5, endings A–F, the loop, the chase, six rule entities, saves,
relaunch, accessibility, subtitle-only dialogue and the graphics controls, capturing frames at
every checkpoint.

---

## 5. Character art quality

- Eight authored characters from `tools/blender/characters.py` (editable `.blend` sources in
  `assets/source/blender/`, GLBs in `assets/models/`). Not primitives, not placeholders.
- Warden, Invigilator and Kavin are **skinned** to a 17-bone rig with seven clips; `skinned_figure.gd`
  crossfades idle ⇄ walk and composes head tracking on top of the clip's base pose.
- Guard, Roll-Caller, Mess Count and seated students are authored posed meshes baked static to save
  rigs, clips and draw calls; they are posed from the same generator, not simplified stand-ins.
- Faces have modelled brow, socket, nose, mouth and jaw planes plus hair/age variants; palettes are
  muted institutional colours (olive warden, grey invigilator, khaki guard).
- Every character carries a blob contact shadow so figures sit on the floor under baked lighting.
- Close-ups are framed from the figure's own transform, so a patrolling Warden stays in shot.

## 6. Environment quality (summary)

Merged architectural trim inside each wall mesh (UV2.x channel: 1 skirting, 2 dado, 3 cornice,
4 architrave) — detail with **zero extra draw calls**; shader v3 multi-scale surfaces (macro/micro
albedo, grime, damp, chips, seams, wet mask, floor joints); authored furniture, fixtures, doors,
signage; a bounded 28×26 m forecourt with gate, lamps, drain, trees, bins and bike rack; interior/
exterior transitions at the portico and front glass. Full item status is in
`ENVIRONMENT_PRODUCTION_REPORT.md` and `VISUAL_GAP_ANALYSIS.md` §8.

## 7. Honest limitations

- **Android on-device:** NOT TESTED (no device/emulator). Low profile stands in for weak hardware.
- **Web in a browser:** NOT TESTED (no browser automation).
- **Density controls per tier** (dynamic-light cap, rain particle count, visibility ranges) remain
  outstanding — the profiles cover render scale, MSAA, glow, fog and exposure only.
- Still-life ceiling variety (missing tiles, vents, beams), stair nosing/handrail brackets, records
  aisle sheen, rain splashes/edge drip and the world beyond windows remain partial (E-06/E-10/E-12/
  E-16/E-18 in `VISUAL_GAP_ANALYSIS.md`).
- SSAO is unsupported on the Compatibility renderer; contact darkening relies on the bake plus blob
  shadows, and that is stated rather than faked.

---

## 8. External CC0 asset pass (2026-12-13)

**Evidence:** `/tmp/opencode/r6_look38/` (before, High), `/tmp/opencode/r10_look/` (after, High),
`/tmp/opencode/look_high4.json` (23/23 including four temporary detail views), plus the shipped
19-check `look` run. Sources, licences and per-file verification: `EXTERNAL_ASSET_REGISTER.md`.

### 8.1 What changed in the frames

| View | Change | Read in the screenshot |
|---|---|---|
| `f1_corridor` | Plaster/concrete/wood/steel maps 512 → 1024 with real normal maps | Ceiling grid, wall panels, door and sign edges are crisp instead of hazy; the corridor reads as built, not painted |
| `portico` | Same material upgrade on the soffit, columns and floor | Concrete formwork seams and plaster micro-relief appear; the wet slab gains texture under the lights |
| `records` | Archive shelf, pipe riser, stopped clock, two damp stains | The record room has a back wall, services and a time cue instead of boxes in a void |
| `gate` | Bench, overgrowth, dumpster grounded | A waited-on bench at the gate; nettles/grass break the verge silhouette |
| `lobby_north/west` | 1024 plaster/terrazzo | Subtle: sharpening of terrazzo chips and wall grain |

### 8.2 Identical-viewpoint before/after pairs

| View | Before | After |
|---|---|---|
| Portico | `/tmp/opencode/r6_look38/look_portico.png` | `/tmp/opencode/r10_look/look_portico.png` |
| Long corridor | `/tmp/opencode/r6_look38/look_f1_corridor.png` | `/tmp/opencode/r10_look/look_f1_corridor.png` |
| Records | `/tmp/opencode/r6_look38/look_records.png` | `/tmp/opencode/r10_look/look_records.png` |
| Gate | `/tmp/opencode/r6_look38/look_gate.png` | `/tmp/opencode/r10_look/look_gate.png` |
| Grounds | `/tmp/opencode/r6_look38/look_grounds.png` | `/tmp/opencode/r10_look/look_grounds.png` |
| F2 corridor | `/tmp/opencode/r6_look38/look_f2_corridor.png` | `/tmp/opencode/r10_look/look_f2_corridor.png` |

Measured pixel deltas (RMSE, 1344×725): portico 6.2%, f1 corridor 8.9%, records 1.3%, gate 1.7%,
grounds 2.1%, f2 corridor 0.7%. The two corridor/portico numbers are the intended material-detail
change; f2 is essentially unchanged, which confirms the pass did not silently relight rooms.

### 8.3 Detail views for the new assets

`/tmp/opencode/r10_look/look_x_archive.png`, `look_x_clock.png`, `look_x_bench.png`,
`look_x_verge.png` — captured with a temporary four-view addition to the harness (not part of the
shipped 18-view suite) so the new dressing can be judged at reading distance rather than from the
corridor's far end.

### 8.4 What this pass does **not** fix

The characters are unchanged (see `CHARACTER_ASSET_GAP_REPORT.md`); records lighting is still flat
(L-04); ceilings, stairs, rain splash and the world beyond windows remain partial (E-06/E-12/E-16/
E-18). The vegetation is deliberately low-contrast at night — it reads at the lamp pools and as a
silhouette, not as a lantern-lit garden.
