# ASSET ACQUISITION REPORT — LAST-ATTENDANCE

**Date:** 2026-12-13
**Scope:** external CC0 art for the visual-quality pass (environment, furniture, props, vegetation,
materials, one decal). Characters and animations are covered separately in
`CHARACTER_ASSET_GAP_REPORT.md`.
**Register:** `development/EXTERNAL_ASSET_REGISTER.md` (per-file provenance).

---

## 1. Pre-flight

| Check | Value | Decision |
|---|---|---|
| Disk free before | 12 GB of 125 GB (91% used) | Enough for a curated batch only — no large library |
| RAM before | 5.7 GB total, ≈0.6–1.2 GB available | One Blender or Godot process at a time; small scenes |
| Blender | `/usr/bin/blender` — 5.2.2 LTS | Already installed and newer than the pipeline needs; **no installation performed** |
| Godot | `~/apps/godot/godot` 4.7.2 (Compatibility) | Unchanged |
| Network | Poly Haven and ambientCG reachable | Proceeded |
| Existing pipeline | `tools/blender/props_extra.py`, `tools/blender/characters.py` | New importer follows the same conventions |

No purchase, account or credential was used. No file outside `~/games/last-attendance/` was
touched, and DOPPEL / BORROWED SECONDS / DEEP CATCH were left alone.

---

## 2. What was acquired

**12 assets, 129.2 MiB of archives (135.5 MB decimal), 260 MiB extracted.**

### Poly Haven — 6 assets (37.9 MiB, 1K `.blend` bundles, CC0)

| Asset | Category | Why this one |
|---|---|---|
| Vintage Telephone Wall Clock | props | A municipal wall clock that can be *stopped at 11:40* — plot-relevant in the records room |
| Steel Frame Shelves 01 | furniture | Institutional archive shelving; matches the college's steel-framed furniture language |
| Modular Industrial Pipes 01 | architecture | Service riser for the basement archive; the pipe kit is modular, so four modules give one plausible run |
| Painted Wooden Bench | furniture | Waiting bench at the gate — a believable, worn public bench, not a park prop |
| Grass Medium 01 | vegetation | Kerb/verge overgrowth; LOD2 variants keep the triangle cost tiny |
| Nettle Plant | vegetation | Nettles at wall bases and gate posts are exactly what an unkempt Indian campus verge grows |

### ambientCG — 6 packs (91.3 MiB, 2K JPG, CC0)

Chosen as **higher-resolution downloads of the five asset IDs the game already used**, not as new
materials. This keeps palette, colour drift and every material parameter identical while the
surfaces gain real fine detail: Plaster001, Terrazzo005, Concrete034, Wood066, Metal009, plus the
Leaking012A decal set.

2K was chosen over 4K deliberately: runtime maps are derived at 1024 px (512 for the decal), which
is already 2× the previous 512/256 px set, and 4K archives would have cost ~4× the disk for detail
that the phone target cannot afford to sample.

---

## 3. Acquisition method

1. Resolved the exact file list for each Poly Haven asset through its public file index and
   downloaded the **1K `.blend` bundle** (editable source) plus the preview; ambientCG packs were
   downloaded as **`<Asset>_2K-JPG.zip`**.
2. Downloads were **sequential, one at a time**, to keep RAM and bandwidth predictable.
3. Each archive was recorded in `/tmp/opencode/external_downloads.json` with URL, creator, licence,
   byte size and **SHA-256**, then verified with `unzip -t`.
4. Archives were extracted into `assets/source/external/<category>/<asset>/` and the archive kept
   beside the extracted files (`original_1k.zip`, `<Asset>_2K-JPG.zip`).
5. Every extracted image was checked with `identify`: 2048×2048 for the 2K sets, 1024×1024 PBR maps
   inside the Poly Haven bundles.

### Source tree created

```
assets/source/external/
  environment/ architecture/ furniture/ props/ vegetation/
  materials/ decals/ characters/ animations/ reference/
```

`characters/`, `animations/` and `reference/` remain empty on purpose — nothing licensing-clean and
quality-appropriate was found for them (see `CHARACTER_ASSET_GAP_REPORT.md`). `environment/` is
empty because the grounds were already built from the authored kit; the useful additions landed in
`vegetation/` and `architecture/`.

---

## 4. Processing and export

`tools/blender/import_external.py` is the reproducible importer. For each Poly Haven asset it:

* opens the official `.blend` with factory settings;
* relinks hidden LOD variants that the pack keeps in excluded collections;
* joins the selected meshes into one object (one material family, one runtime node);
* applies rotation and scale; decimates only when over the audit class budget;
* **re-pivots the mesh** so the bounding-box base sits at the origin, centred in plan, and the glTF
  node transform is identity — this caught a real bug where batched foliage inherited the Blender
  object offset and landed off the kerb;
* sets opaque materials for solids and alpha for foliage, strips normal/roughness from foliage
  (invisible at night, ~2 MB per clump on the web build), resizes textures;
* exports `assets/models/ext_*.glb` (flat, same loader contract as every other asset).

Material packs are not imported into Blender at all: the 2K JPGs are resized straight to the runtime
1024 px maps, so no `.blend`/`.tres` shader graphs enter the game.

---

## 5. Integrity and licence verification

| Check | Result |
|---|---|
| Archives tested | 12/12 pass `unzip -t` |
| SHA-256 recorded | 12/12 |
| Image dimensions | 2048×2048 sources; 1024×1024 runtime materials; 512×512 decal |
| Licence pages checked | Poly Haven CC0, ambientCG CC0 — both allow commercial use and modification without attribution |
| Attribution recorded anyway | Creator and URL in `EXTERNAL_ASSET_REGISTER.md`, `ASSET_MANIFEST.md`, `ASSET_LICENSE_REGISTER.md`, `CREDITS.md` |
| Voice/audio | none downloaded, none added (gate reports `voice=0`) |

---

## 6. What was refused or failed

| Item | Outcome | Reason |
|---|---|---|
| Mixamo animation clips | **Blocked** | Adobe login/session required; public endpoints return the sign-in page. No clip downloaded, nothing faked. |
| Realistic human base mesh | **Not found** | Open options at this quality/poly level are stylised; Human Generator is paid. Characters stay authored. |
| Metal trash can | Rejected | Existing bins already cover the read; extra draw call for no visible gain. |
| School chair | Rejected | Existing monobloc chair is instanced and convincing. |
| 4K material sets | Rejected | No budget headroom on the phone target; 2K → 1024 runtime is the justified level. |
| Additional clocks/signs | Rejected | Duplicate narrative role; clutter risk. |

---

## 7. Cost

| Metric | Value |
|---|---:|
| Download volume | 129.2 MiB (135.5 MB) |
| Source tree on disk | 260 MiB (including archives, 2K originals and the previous runtime maps) |
| Shipped GLB weight added | 3.1 MiB across 7 files (foliage albedo+alpha at 256 px) |
| Shipped texture weight added | 0 (replaced at the same filenames) + 96 KiB decal |
| Disk still free after all builds | ≈11 GB |

The source tree is `.gdignore`d, so none of the 260 MiB reaches an export. Only the seven GLBs and
two decal textures ship.
