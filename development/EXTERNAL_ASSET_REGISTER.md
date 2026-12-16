# EXTERNAL ASSET REGISTER — LAST-ATTENDANCE

**Date:** 2026-12-13
**Scan scope:** every file downloaded for the external-art pass, whether shipped or rejected.
**Rule:** nothing ships unless it appears here with a source URL, creator, licence, original archive,
processed destination and verification status — and unless `tools/licence_gate.py` and
`tools/asset_audit.py` agree (both are run by `tools/build.sh`).

**Approved sources only:** Poly Haven (CC0), ambientCG (CC0). No purchases, no unclear licences, no
Resident Evil or other ripped assets, no generated voices or TTS.

**Source root:** `assets/source/external/` (all archives and extracted originals retained, `.gdignore`d)
**Runtime root:** `assets/models/`, `assets/textures/`, `assets/textures/ext/`

---

## 1. Summary

| Category | Assets downloaded | Assets shipped | Downloaded (archives) | Extracted on disk |
|---|---:|---:|---:|---:|
| Poly Haven models / vegetation | 6 | 7 GLBs (2 LOD variants of grass) | 37.9 MiB | 48 MiB |
| ambientCG materials | 6 | 5 texture sets upgraded + 1 decal | 91.3 MiB | 190 MiB |
| **Total** | **12** | **7 GLBs + 16 runtime maps + 2 decal maps** | **129.2 MiB (135.5 MB decimal)** | **260 MiB** |
| Mixamo animations | 0 | 0 | — | — (blocked: requires an Adobe account) |
| Human base meshes | 0 | 0 | — | — (none met the licence/quality bar) |

Every archive was retained and passed `unzip -t`. Every extracted image was checked with
`identify` (dimensions, bit depth). Tileable material sets were checked for 2048×2048.

---

## 2. Poly Haven models (CC0 1.0)

Source: https://polyhaven.com — licence: https://polyhaven.com/license (CC0 1.0).
Processing: opened from the official editable `.blend`, meshes joined, hidden LODs relinked,
decimated only where over the class budget, re-pivoted to base-centre, materials set to opaque
(or alpha-scissor foliage), textures resized, exported to GLB by
`tools/blender/import_external.py`.

| # | Asset | Author | Source URL | Archive (MiB) | Runtime file(s) | Tris | Size | Use / destination | Verified |
|---|---|---|---|---|---:|---|---:|---:|---|---|
| 1 | Vintage Telephone Wall Clock | Bogdan Găurean | https://polyhaven.com/a/vintage_telephone_wall_clock | 3.8 | `assets/models/clock_telephone.glb` | 5,999 | 787 KiB | B1 records north wall, below the archive sign; a stopped municipal clock (Ch4) | PASS |
| 2 | Steel Frame Shelves 01 | Ulan Cabanilla | https://polyhaven.com/a/steel_frame_shelves_01 | 2.3 | `assets/models/shelf_steel.glb` | 4,348 | 211 KiB | B1 records archive, west bay; stores the register boxes | PASS |
| 3 | Modular Industrial Pipes 01 | Kirill Sannikov | https://polyhaven.com/a/modular_industrial_pipes_01 | 7.8 | `assets/models/pipes_records.glb` | 5,000 | 428 KiB | B1 north wall service riser (4 modules joined: pipe02/04/06/08) | PASS |
| 4 | Painted Wooden Bench | Kirill Sannikov | https://polyhaven.com/a/painted_wooden_bench | 2.9 | `assets/models/bench_painted.glb` | 630 | 106 KiB | Gate forecourt waiting bench on a concrete pad | PASS |
| 5 | Grass Medium 01 — LOD2 large patch | Jens Christian Nielsen | https://polyhaven.com/a/grass_medium_01 | 7.6 | `assets/models/grass_clump.glb` | 1,011 | 551 KiB | Unmown verge clumps along the boundary walls | PASS |
| 6 | Grass Medium 01 — LOD2 tuft | Jens Christian Nielsen | https://polyhaven.com/a/grass_medium_01 | (same archive) | `assets/models/grass_tuft.glb` | 659 | 535 KiB | Kerb-line tufts, 16 instances | PASS |
| 7 | Nettle Plant — LOD2 | Jens Christian Nielsen | https://polyhaven.com/a/nettle_plant | 6.7 | `assets/models/nettle_clump.glb` | 852 | 506 KiB | Nettle bank at the gate posts, bench and wall base | PASS |

Per-asset checks performed: licence page, archive integrity, Blender 5.2.2 import, material list,
bounding box, base pivot, triangle count against the audit budget, GLB export open in Godot,
scale/orientation (metres, Y-up, base on the floor, faces +Z unless noted), texture decode,
collision (box collider for shelf, riser, bench; none for the clock and foliage), draw calls.

Rejected from this source: metal trash can (no visible or narrative value), school chair (the
existing monobloc chair is already convincing and instanced), additional clocks (duplicate role).

---

## 3. ambientCG materials and decal (CC0 1.0)

Source: https://ambientcg.com — licence: https://docs.ambientcg.com/licensing/ (CC0 1.0).
The five material packs are **higher-resolution downloads of the exact asset IDs the game already
used**, so the palette and colour drift stay identical; only the detail increases. Archived at 2K,
derived to 1024 px at runtime with ImageMagick (`-resize 1024x1024 -quality 90`). The previous
runtime maps are kept at `assets/source/external/materials/previous_runtime_512/`.

| # | Asset | Author | Source URL | Archive (MiB) | Runtime map(s) | Runtime px | Use | Verified |
|---|---|---|---|---|---:|---|---:|---|---|
| 8 | Plaster001 | Lennart Demes | https://ambientcg.com/view?id=Plaster001 | 24.9 | `textures/plaster.jpg`, `plaster_n.jpg`, `plaster_r.jpg` | 1024 | painted walls, ceilings, paper, doors | PASS |
| 9 | Terrazzo005 | Lennart Demes | https://ambientcg.com/view?id=Terrazzo005 | 21.3 | `textures/terrazzo.jpg`, `terrazzo_n.jpg`, `terrazzo_r.jpg` | 1024 | floor and floor_old | PASS |
| 10 | Concrete034 | Lennart Demes | https://ambientcg.com/view?id=Concrete034 | 10.1 | `textures/concrete.jpg`, `concrete_n.jpg`, `concrete_r.jpg` | 1024 | concrete, concrete_wet, kerb | PASS |
| 11 | Wood066 | Lennart Demes | https://ambientcg.com/view?id=Wood066 | 22.1 | `textures/wood_dark.jpg`, `wood_dark_n.jpg`, `wood_dark_r.jpg` | 1024 | wood, door, architrave | PASS |
| 12 | Metal009 | Lennart Demes | https://ambientcg.com/view?id=Metal009 | 15.9 | `textures/steel.jpg`, `steel_n.jpg`, `steel_r.jpg` | 1024 | steel, drain, fittings | PASS |
| 13 | Leaking012A | Lennart Demes | https://ambientcg.com/view?id=Leaking012A | 3.8 | `textures/ext/damp_stain.png` (512 RGBA), `textures/ext/damp_stain_n.jpg` (512) | 512 | damp/leak decals in B1 and F2 | PASS |

Decal processing (art-directed from the CC0 maps, documented so it is reproducible):
`Color → grayscale → negate → auto-level` gives the stain body; a blurred radial gradient gives
the soft oval; the two are screened with a 0.42 base so the centre is opaque and the rim falls to
zero alpha; the result is used as the alpha of a near-black RGB layer. The NormalGL map is resized
to 512 and kept for lit decals. 2K originals and the archive remain under
`assets/source/external/decals/Leaking012A/`.

Colour-space check: albedo maps are sRGB, normal/roughness linear, per the existing import settings;
the 1K upgrade kept the same filenames, so no material resource had to change.

---

## 4. Not acquired (honest gaps)

| Source | Item | Status | Reason |
|---|---|---|---|
| Mixamo | Any animation clip | **NOT ACQUIRED** | Requires an Adobe account and interactive login; the public download endpoints are session-gated. No clip was downloaded; no substitute was faked. |
| Mixamo | Retargeted walk/idle/fidget set | NOT ACQUIRED | As above. Character animation remains the authored in-engine idle/pose system. |
| Open human base meshes | Realistic head/body (e.g. MakeHuman, Human Generator) | **NOT ACQUIRED** | MakeHuman assets are CC0 but the available builds are stylised/low-detail at this poly budget; Human Generator is paid. No mesh met the anatomical bar in the time available. |
| Poly Haven | Metal trash can, school chair | REJECTED | Existing props already cover the read; extra draw calls without visual value. |

Characters therefore remain on the authored Blender route — see `CHARACTER_ASSET_GAP_REPORT.md`.

---

## 5. Verification log

| Gate | Command | Result |
|---|---|---|
| Archive integrity | `unzip -t` on all 12 archives | 0 errors |
| Image integrity | `identify` on every extracted colour/normal/roughness/displacement map | 2048×2048 (sources), 1024/512 (runtime) |
| Blender import | `blender -b --factory-startup --python tools/blender/import_external.py` | 7/7 exported |
| GLB export | `EXTERNAL_EXPORT_JSON` in the Blender log | min base Y = 0.000 on all 7 |
| Godot import | `godot --headless --path . --import` | 7 `.glb.import` + 2 texture imports created |
| Foliage weight | albedo+alpha at 256 px per clump (normal/roughness dropped as invisible at night) | 1.55 MiB for three clump models instead of 5.6 MiB |
| Triangle budget | `tools/asset_audit.py` | `models=56 textures=39 problems=0` |
| Licence gate | `tools/licence_gate.py` | `shipped=171 unregistered=0 broken_refs=0 voice=0`, PASS |
| Runtime errors | `--autotest=look`, `--autotest=bake` | 0 `ERROR` / `SCRIPT ERROR` lines |
| Draw calls / tris | `_render_budget()` in the look harness | every viewpoint < 150k tris, < 300 calls |

Original download records with SHA-256, byte size, URL and creator:
`/tmp/opencode/external_downloads.json` (12 entries). Archive filenames:
`original_1k.zip` (Poly Haven 1K bundles) and `<Asset>_2K-JPG.zip` (ambientCG 2K packs).
