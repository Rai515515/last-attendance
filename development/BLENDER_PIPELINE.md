# BLENDER PIPELINE — LAST-ATTENDANCE

**Date:** 2026-12-11
**Blender:** 5.2.2 LTS (verified: `blender -b --factory-startup -P` exports GLB in this environment)
**Interchange:** glTF 2.0 binary (`.glb`), +Y up, metres, materials embedded
**Godot:** 4.7.2, Compatibility renderer, GLB imported as a scene

---

## 1. Toolchain facts (measured, not assumed)

| Item | Value |
|---|---|
| Blender | `/usr/bin/blender`, 5.2.2 LTS, headless scripting works |
| Exporter | `bpy.ops.export_scene.gltf(export_format="GLB", export_apply=True, export_yup=True)` |
| Test export | 1 cube + material → 1,956 B GLB at `/tmp/opencode/blender_test.glb` |
| Godot | 4.7.2.stable, GL Compatibility |
| GPU | AMD Lucienne/Renoir iGPU, 5.6 GiB RAM (1.4 GiB free) — keep Blender scenes small |
| Disk | 25 GiB free |
| Existing props | 49 GLB: 13 Poly Haven (CC0), 25 authored props, 11 characters (8 production + 3 legacy) |
| Existing characters | Warden, Invigilator, Kavin skinned (17 bones, 7 clips); Guard, Roll-Caller, Mess Count, students exported as static posed surfaces |
| Measured character cost | 5,264–5,952 tris, 7–9 materials, 175–383 KB GLB |

---

## 2. Directory contract

The project stores all runtime models flat in `assets/models/` (the loader expects
`assets/models/<id>.glb`) and generators in `tools/blender/`. Current layout:

```text
assets/
  models/                     # 49 shipped GLB (flat)
  textures/                   # albedo + normal + roughness (flat, as Kit expects)
  source/
    blender/
      characters/             # 8 character .blend sources
      props/                  # authored prop .blend sources
      .gdignore               # keep Godot from importing .blend as scenes
tools/
  blender/
    characters.py             # canonical character generator
    props_extra.py            # canonical production-prop generator
```

**Rule:** the generator script is canonical; the `.blend` and `.glb` are reproducible outputs.
Every new asset is registered in `ASSET_MANIFEST.md` / `ASSET_LICENSE_REGISTER.md` before build.

---

## 3. Modelling standards

- 1 Blender unit = 1 metre; character feet at Z=0; props origin at their floor-contact centre unless
  documented (doors: hinge edge; wall signs: back plate centre).
- +Z up in Blender, −Y facing (Godot +Z facing after export), matching the existing convention.
- Clean quads/tris, no n-gons on deforming meshes, applied scale/rotation.
- Smooth shading with auto-smooth/sharp edges; flat faces kept where they read as sheet metal.
- Triangle budgets: architectural module ≤ 1,200; prop ≤ 2,500; hero character ≤ 9,000; distant
  silhouette ≤ 400.
- One or two materials per asset; 512 px textures embedded (original 1k CC0 sources remain in
  `assets/textures/`); no 4k.
- Collision is **not** exported for most props; Godot builds box colliders (`Kit.prop(..., solid)`),
  because gameplay needs simple, predictable shapes. Characters never collide as physics bodies.
- LOD: a `_lod` variant may be generated for repeated characters later; it is not required to ship
  this pass (documented as INCOMPLETE where absent).

---

## 4. Character rig contract

| Bone | Parent | Purpose |
|---|---|---|
| `root` | — | gameplay transform (never animated by clips) |
| `pelvis` | root | hip sway / bob |
| `spine` | pelvis | torso bend |
| `chest` | spine | breathing |
| `neck` | chest | head base |
| `head` | neck | scan / track |
| `shoulder.L/R` | chest | clavicle |
| `upperarm.L/R` | shoulder | arm swing |
| `forearm.L/R` | upperarm | elbow |
| `hand.L/R` | forearm | writing / carry |
| `thigh.L/R` | pelvis | stride |
| `shin.L/R` | thigh | knee |
| `foot.L/R` | shin | plant / toe-off |

- Skinning: deterministic vertex-group weights by bone-segment distance (2-bone blend at joints),
  not automatic heat weights, so headless exports are reproducible and cannot fail on overlapping
  primitive unions.
- Actions: `idle`, `walk`, `scan`, `still`, `sit`, `hunch`, `write` (the full set is exported for the
  hero characters; the static background cast carries none).
- Two production classes:
  - **skinned hero** — one armature, weighted mesh, clips, runtime crossfade (Warden, Invigilator, Kavin);
  - **static background** — the posed mesh is baked into a single surface with no armature/animation
    (Guard, Roll-Caller, Mess Count, seated/standing students), saving rigs, clips and draw calls.
- No root motion. The host AI (`WardenEntity`, Story, etc.) owns position/facing.
- Export: one GLB per character with all actions; Godot imports an `AnimationPlayer`; a small
  `skinned_figure.gd` crossfades `idle`/`walk` from a `stride` value and rotates the `head` bone for
  tracking **composed with the clip's own head pose** (so breathing/walk head motion is preserved).
  `kit.prop()` adds a one-quad blob contact shadow under every `char_*` prop to ground it in the
  baked-lighting shell.

---

## 5. Reproducible commands

```bash
cd ~/games/last-attendance

# props (writes .blend under assets/source/blender/props and .glb under assets/models)
blender -b --factory-startup -P tools/blender/props_extra.py

# characters (writes .blend under assets/source/blender/characters and .glb under assets/models)
blender -b --factory-startup -P tools/blender/characters.py

# Godot import + one visual run
XDG_CONFIG_HOME=~/apps/godot/config ~/apps/godot/godot --headless --path . --import
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- --autotest=look --mute

# gates
python3 tools/licence_gate.py
python3 tools/asset_audit.py
```

---

## 6. Export verification checklist

1. `.blend` saved in `assets/source/blender/<class>/`.
2. `.glb` opens in a fresh Blender session; tri count printed and within budget.
3. Materials present, textures resolved (embedded), no magenta.
4. Scale/orientation checked in Godot (a 1.8 m figure measures 1.8 m next to a 2.4 m door).
5. Normals face outward; no black inside-out surfaces.
6. Skeletal meshes have exactly one armature, no unweighted vertices, no >4 influences.
7. Actions appear in Godot's AnimationPlayer with the expected names.
8. In-game visual check from a fixed `look` viewpoint.
9. Manifest + licence register updated; `tools/licence_gate.py` PASS; `tools/asset_audit.py` 0 problems.

---

## 7. Recovery

Before regenerating an existing asset, copy it to
`~/games/last-attendance-checkpoints/production-expansion-2026-12-11/assets-backup/`.
Never overwrite a production GLB without a copy.
