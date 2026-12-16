# CHARACTER ASSET GAP REPORT — LAST-ATTENDANCE

**Date:** 2026-12-13
**Benchmark:** Resident Evil 2 Remake — readable anatomy, sculpted faces with expression, skin with
subsurface response, believable cloth folds and thickness, distinct silhouettes, rigs that carry
weight, and per-character movement signatures.
**Basis:** `scripts/skinned_figure.gd`, the authored generators in `tools/blender/characters.py`,
`development/CHARACTER_PRODUCTION_REGISTER.md`, `look_warden` / `look_invigilator` frames in
`/tmp/opencode/r10_look/`, `--autotest=entities` (30/30).
**Verdict:** **the single largest remaining visual gap.** The environment is now materially closer
to the benchmark; the two heroes are not.

---

## 1. What exists (verified)

| Item | Warden | Invigilator | Others |
|---|---|---|---|
| Mesh | `char_warden.glb`, 5,748 tris, single skinned mesh | `char_invigilator.glb`, 5,952 tris | 6 more authored figures, 3 skinned, 5 static-posed |
| Rig | 17-bone humanoid | 17-bone humanoid | same |
| Clips | idle, walk, scan, still, sit, hunch, write | same | same (skinned only) |
| Blending | `AnimationPlayer.play(clip, 0.3 s)` crossfade + head-track composed onto the clip's head pose | same | — |
| Face | sphere cranium, box jaw, box nose, sphere eyes, sphere ears, hair/age variants | same, older/hunched proportions | same |
| Skin | flat `StandardMaterial3D`, roughness 0.62, one colour per character | same | same |
| Clothing | modelled as part of the single mesh, simple limb volumes, no normal-mapped folds | same | same |
| Silhouette | distinct by uniform, posture and age; both read at 2.4 m | same | background cast silhouettes differ |
| States | 7 clips, one per situation | same | poses only |

Measured: 57,690 tris / 61 draw calls in the Warden portrait; 23,964 / 52 for the Invigilator —
well inside budget, so the limitation is **art fidelity, not poly budget**.

---

## 2. Where it falls short of the benchmark

| Dimension | RE2R standard | Current | Gap |
|---|---|---|---|
| Head anatomy | Sculpted brow, socket, cheekbone, philtrum, lips, lids, jawline | Sphere + jaw box + nose box; eyes are plain spheres with no lids or lashes | Severe |
| Skin | Subsurface scattering, pore/tone variation, specular breakup | One flat colour, constant roughness, no texture at all | Severe |
| Eyes | Wet specular, iris/pupil geometry, lids that close | Matte dark spheres | Severe |
| Hands | Fingers, knuckles, nails | Boxes | Severe |
| Cloth | Simulated/sculpted folds, thickness, seams, normal maps | Smooth limb volumes | Severe |
| Rig | 60–120 bones incl. fingers, facial bones, twist bones | 17 bones, no fingers, no face | Large |
| Animation | Layered state machine, additive breathing/head, weapon/object interaction | 7 clips, one crossfade, no additive layer, no AnimationTree | Large |
| Expression | Morph or bone-driven brow/eye/mouth | none | Large |
| Movement signature | Per-character gait, weight shift, idle business | Different clip choices; same base walk | Moderate |

At portrait distance the characters read as **clean stylised mannequins**, not as people. Nothing in
this pass changed that: no external character asset was acquired (below).

---

## 3. Why no external character asset was integrated

| Route | Result | Detail |
|---|---|---|
| Mixamo | **Blocked** | Download requires an Adobe account/session; public endpoints return sign-in. No clip downloaded, nothing faked. |
| Openly licensed realistic base meshes | **No shippable mesh found** | Licence-clean options are either stylised at this level of detail, or a paid product (Human Generator). MakeHuman's CC0 base was considered; its default head is a smooth generic form with no face detail, no clothing, and would still require full sculpting plus a new rig and animation set. No base mesh was downloaded. |
| Scanned/photogrammetry people | **Refused** | No source with a clear licence and usable topology at a game-ready budget. |
| Generated faces/voices | **Not permitted** | Owner policy: no AI-generated voices; no generated likenesses used. |

Conclusion: the character route must be **custom Blender sculpting**, not acquisition.

---

## 4. Recommended custom-modelling plan (priority order)

1. **Head module first (both heroes).** Sculpt a single head at ~4–6k tris with proper lids,
   brows, lips and cheekbones; bake a 1024 normal + albedo from a multires sculpt; add a wet eye
   shader and separate iris/pupil discs. Replace the sphere/box assembly only — keep the armature
   and every clip working by re-skinning the head to the existing `head`/`neck` bones.
2. **Hands.** Model a low-poly hand with four fingers + thumb (≈300 tris) and a rest pose that
   matches the current grip for the register/pen. Re-skin to hand bones; add finger bones only if
   the grips need them.
3. **Skin material.** One shared `skin` StandardMaterial3D with an albedo/normal pair, roughness
   variation and a modest rim — Compatibility has no SSS, so fake the warm edge with rim + baked
   light rather than pretending to subsurface scatter.
4. **Cloth.** Add sculpted fold bands at elbows, knees, waist and collar, plus a stitch/seam
   normal; give the uniform a thin collar and cuff geometry so the silhouette breaks.
5. **Rig extension.** 17 → ~26 bones (toes, clavicles, upper/lower spine, two finger roots per
   hand, jaw). Keep the clip names and the `skinned_figure.gd` contract.
6. **Animation.** Keep seven clips, add an additive breathing layer and a second idle variant;
   move to an `AnimationTree` only where two clips must truly blend (walk ⇄ limp, idle ⇄ writing).
   Individual signatures: Warden = heavy, slow, hands behind back; Invigilator = short steps, head
   leads, clipboard arm.
7. **Expression.** Jaw + brow bones plus two blink morphs are enough at 2 m; no facial rig beyond
   that.

Budget: head 4–6k, hands 0.6k, cloth detail 1–2k, rig overhead negligible — the heroes go from
~5.8k to ~10–12k tris, still under the 8k *hero* audit ceiling if it is raised to 12k, and the
portrait views stay far below 150k.

---

## 5. What must not regress

* `--autotest=entities` (30/30): armature, idle⇄walk blend, head track, per-entity presence.
* The portrait framing in `_portrait()` and the `look_warden` / `look_invigilator` viewpoints.
* The face/age differentiation already in the register (warden older/heavier, invigilator leaner).
* No change to any chapter, ending, trigger or checkpoint.
