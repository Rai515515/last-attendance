# VISUAL GAP ANALYSIS — LAST-ATTENDANCE

**Audit date:** 2026-12-11
**Auditor pass:** AAA production expansion, Phase A
**Baseline:** working tree at HEAD `712fc1a` (R0–R5 complete, uncommitted)
**Evidence:** 12 fresh screenshots at `development/evidence/baseline-2026-12-11/`
(`--autotest=look`, 2026-12-11, 1280×720, Compatibility renderer, muted).
**Measured baseline:** portico 57,040 tris / 298 calls; f1 corridor 45,942 / 284; roll call 36,610 / 266;
every view inside the existing <150k / <300 phone budget.

This register records what actually exists in the running game, not what the code intends. Nothing is
marked complete because a node or script exists.

---

## 1. Summary verdict

LAST-ATTENDANCE is mechanically complete and stable, but visually it is still a **greybox-plus**:

- the architecture is a set of untextured-in-shape boxes with a projected photo texture; there are no
  skirting boards, dado trims, door casings, cornices, conduit, vents or wall seams;
- every surface uses the same 1k texture at one scale, so the corridor and the second floor read as
  wallpaper, not plaster/brick;
- the six entities are capsule-limbed primitives or flat silhouettes, not production characters;
- the exterior is a 16 × 10 m slab with two pillars and a canopy, not grounds;
- lighting is flat ambient (0.62) plus ceiling tubes; there are no motivated pools, no practical
  spill, no wet reflections, no readable light/shadow hierarchy;
- signage is floating black plates with white text; notice boards are flat quads;
- the game therefore fails the environmental-detail, character and lighting portions of the AAA
  benchmark even though its narrative and rules are intact.

**Overall classification: INCOMPLETE against the production benchmark. Functionally VERIFIED.**

---

## 2. Environment deficiencies

| ID | Location | Current state | Problem | Target | Required assets | Files affected | Implementation | Dependencies | Acceptance criteria | Priority |
|---|---|---|---|---|---|---|---|---|---|---|
| E-01 | All interiors | Walls are `Kit.shell_box` boxes with a world-projected plaster/terrazzo texture, one UV scale | No skirting, dado rail, door casing, cornice or wall seams; the wall/floor junction is a hard line | Institutional interior: 100 mm skirting, 25 mm dado rail, 70 mm architraves around every opening, ceiling cornice, painted panel seams | None (merged procedural trim mesh) | `scripts/kit.gd`, all `scripts/levels/*.gd` | Instrument `_wall()` to record segments/gaps; `finalize_trim()` builds one merged trim mesh per material before bake | Bake must include trim | Visible trim in corridor, lobby, 101, canteen, stairs, records; no new collision; < 6 extra draw calls/level | Critical |
| E-02 | Corridors, lobby, 101, f2 | One albedo sample at one scale (`uv_scale`); f2 brick pattern stretches metres wide | Obvious repetition and wrong texel density; surfaces read as wallpaper | Multi-scale detail: macro colour variation + meso joints + micro grain, damp patches, scuffs, chips | Shader only | `shaders/baked.gdshader` | Add second-scale sample, world-space noise masks, vertical grime, damp near floor, paint-chip reveal | None | No visible tiling at 1280×720 in any `look` view | Critical |
| E-03 | All floors | Flat terrazzo texture, one scale, no joints or wear | Stretched, uniformly clean, no wet/dry differentiation | 600 mm terrazzo joints, edge grime, scuffs, wet patches with higher specular | Shader only | `shaders/baked.gdshader` | Procedural joint grid, edge-darkening via distance-to-wall approximation, puddle mask driving roughness/sheen | E-02 | Corridor/lobby screenshots show joints and varied sheen | High |
| E-04 | Portico / exterior | 16 × 10 m concrete slab, two square pillars, flat canopy, plain boundary wall; black void beyond | Not a believable campus entrance; no grounds, no depth, no wet ground, no drainage | Walled forecourt with driveway, kerbs, verges, gate, street lights, bins, bike rack, puddles, distant tree line | New Blender props + merged ground geometry | `scripts/levels/level_g.gd` (`_portico`), `scripts/kit.gd` | Extend portico to a bounded forecourt, add geometry/props, keep spawn and triggers; new `look` view | Blender assets | Forecourt reads as a place; player cannot escape boundary; portico route tests green | Critical |
| E-05 | Doors (all) | Flat 5 cm wood box leaf + tiny box handle; no panels, no frame, no vision panel | Reads as a painted slab; doors are the most repeated close-up object | Panelled door leaf with stiles/rails, inset panels, kick plate, real lever handle, frame and threshold | `door_leaf` Blender GLB | `scripts/levels/level.gd` (`swing_door`), level builds | Replace leaf visual with GLB inside existing pivot; keep collider and tween | Blender + trim | Doors read at 1 m in 101/corridor/PA; collision unchanged | High |
| E-06 | Ceilings | World-projected plaster + shader-drawn 0.6 m grid; tube fixture is a flat box | Grid is painted, not constructed; no tiles/vents/stains/beams | Suspended ceiling with real edge trim, occasional missing/stained tile, vents, beams in service areas | Shader + merged geometry | shader, `kit.gd` | Improve grid shader; add ceiling vents and beams as merged/batched geometry | E-02 | Ceiling reads as panels, not graph paper | High |
| E-07 | Signage (101, LIBRARY ANNEX, EXIT, DIRECTION) | `Label3D` on a black `dark` box | Floating text plates, no frame, no depth, no light spill | Enamel/acrylic sign plates with metal frame, slight bevel, emissive EXIT | Blender `sign_plate`, `exit_sign` | `level_f1.gd` `_plate`, `level_g.gd` texts | Use plate GLB with label on its face; emissive EXIT | Blender | Signs have thickness/bevel and substrate | Medium |
| E-08 | Lobby | Enormous empty floor, boxy ENQUIRY desk, chairs along wall, flat lighting | No spatial focus, no reception joinery, no queue furniture, no floor inlay | Reception counter with modesty panel, worktop, monitor, pigeonholes; floor inlay; benches; plants | `reception_desk` Blender GLB | `level_g.gd` `_lobby` | Replace box counter with GLB; add inlay/benches; light the desk as a pool | Blender | Lobby north/west views read as a reception | High |
| E-09 | Canteen / mess | Box counter and six trays; minimal dressing | The Mess Count mechanic lives in a visually empty room | Serving counter with sneeze guard, menu board, trays, bins, stacked chairs | `canteen_counter` GLB | `level_g.gd` `_canteen` | Replace counter, add dressing, warm practical light | Blender | Canteen identifiable as a canteen at a glance | High |
| E-10 | Records / basement | Shelves are props but the room is pitch black outside one lamp; floor/wall boundaries vanish | Cannot read the space; entity encounter has no stage | Low-key but readable: caged lamp pools, shelf silhouettes, aisle floor sheen, ceiling pipes | merged pipes + lighting | `level_b1.gd`, `kit.gd` | Add practical lamps + pipes; raise bounce ambient slightly only in this level | E-02 | Records view shows floor, shelves and guard | High |
| E-11 | PA / CCTV room | Box consoles/screens, no cable management, no operator chair detail | Security room does not read as operational | Console desks, CRT bank, cable trays, chair, wall map, LED indicators | `cctv_console` GLB | `level_g.gd` `_pa_room` | Replace boxes with GLB; add monitor glow (emission) | Blender | Room reads as a working control room | Medium |
| E-12 | Stairs | Box steps, ramp collider, no nosing, no handrail brackets, no wear | Stairs are the weakest repeated structure | Concrete stair with nosing strips, steel handrail, brackets, edge wear, under-stair darkness | merged geometry | `level.gd stairs`, `level_stair.gd` | Add nosing/handrail/bracket details; improve lighting | E-01 | Stairs read structurally; no foot clipping | High |
| E-13 | Wall/floor transitions outdoors | Portico slab edge meets void; no threshold, drain or step | Abrupt discontinuity between outside and inside | Threshold plate, drainage channel, step, wet-darkened band | merged geometry | `level_g.gd` | Add threshold/drain/step; adjust spawn heights only if tested | E-04 | No visible gap at the front doors | High |
| E-14 | Ceiling fixtures | Tube light model is small; no housing, no diffuser, no hanging rods, no cable | Lights float | Fluorescent batten with housing, diffuser, end caps, suspension | improved `tube_light` GLB | `blender_props.py`/new | Regenerate model | Blender | Fixtures read at 1 m | Medium |
| E-15 | Environmental storytelling | A few notes, bins, chairs | The evacuation/after-hours history is not visible in the architecture | Notice layers, overturned chair, abandoned bag, wet footprints, mop/bucket, fuse box left open, register pages | props + decals | levels | Add curated clusters, each checked against `DESIGN_V2.md` | E-01…E-14 | Each chapter has at least 3 narrative object clusters | High |
| E-16 | Weather / atmosphere | 600 rain particles beyond canopy, no splashes, no fog volume, no drips indoors | Rain does not affect the world | Rain streaks, ground splash rings, dripping canopy edge, wet-darkened materials, light shafts | particles + shader | `level_g.gd`, shader | Add splash particles, edge drip, wet mask; keep cost bounded | E-04 | Portico reads as raining outside, dry inside | Medium |
| E-17 | Viewpoint fidelity (`look`) | `f1_to_101` and `hub_glass` cameras look into a wall/glass at point-blank | Evidence cannot judge those areas | Cameras framed on the intended subject | harness | `scripts/autotest.gd` | Re-aim two viewpoints; add entity + grounds views | None | Both screenshots show the intended area | Medium |
| E-18 | World beyond windows | Night texture panels, no exterior depth | Windows read as black cards | Dim exterior silhouette (trees, wall, distant block) behind glass | backdrop geometry/material | levels | Add low-cost night backdrop planes/silhouettes | E-04 | Windows have depth cues | Low |

---

## 3. Character and entity deficiencies

| ID | Entity / character | Current state | Problem | Target | Required assets | Files affected | Implementation | Dependencies | Acceptance criteria | Priority |
|---|---|---|---|---|---|---|---|---|---|---|
| C-01 | Guard | `guard.glb` built from spheres/cylinders (capsule limbs, sphere head, cap), material-only face | Capsule person; no face, hands, clothing folds, shoulders | Skinned low-poly guard: coherent body, uniform shirt/trousers, cap, belt, torch, face planes | Blender skinned character | `assets/models/guard.glb`, `level_g.gd`, `idle_figure.gd` | New `skinned_figure.gd`; host AI unchanged | Blender rig pipeline | Close-up shows one continuous body, no floating parts | Critical |
| C-02 | Warden | `figure_stand.glb` + `idle_figure.walk`; capsule limbs; patrol + torch | The primary pursuer reads as a toy; walk has no knees/feet | Distinct heavy male silhouette, uniform, cap, torch, deliberate patrol walk, stops/turns | Blender skinned character + clips | `level_g.gd`, `warden.gd`, new script | Replace visual; keep `WardenEntity` control; drive animation by `stride` | C-01 pipeline | Patrol looks deliberate; no root conflict; entities tests green | Critical |
| C-03 | Invigilator | `figure_stand.glb` recoloured, appears in 101 during roll call | No identity; same body as everyone | Tall, thin, formal figure; pale head; unusual still posture; controlled head turn | Blender skinned character | `level_f1.gd`, `story.gd`, new script | Replace visual; preserve appearance rules | C-01 | Unmistakable silhouette in 101 | Critical |
| C-04 | Roll-Caller | No body; roll-call panel + PA voice text; silhouettes are black cones | The entity is only a UI panel | A figure at the dais/behind the class, or a presence implied by a silhouette and a microphone/desk; consistent with the PA | Blender figure + set piece | `level_f1.gd` `_room101` | Place a seated/standing caller at the dais, lit from below; reveal only during roll call | C-01 | Roll-call view has a readable caller presence | High |
| C-05 | Mess Count | Black cone silhouette in the canteen doorway | No visual identity; mechanic has no creature | Hunched, elongated figure at the serving hatch/door, tray relationship, glimpses only | Blender creature variant | `level_g.gd` `_canteen`, `mess_count.gd` | Replace silhouette; preserve tell/recovery rules | C-01 | Canteen view shows a distinct figure, not a cone | High |
| C-06 | Monitor | Camera prop (`security_camera_02.glb`) + LED; cone is invisible logic | Hardware is generic and static; no visible sweep | Surveillance housing with lens, mount, IR ring, servo tilt, LED; visible cone only on detection | improved camera GLB | `monitor.gd`, `level_g.gd` | New housing; animate yaw/tilt toward player when aware | C-01 | Camera visibly tracks; LED states readable | Medium |
| C-07 | Proxy | No body; panel/refusal text only | Acceptable as an identity-system entity, but no visual anchor | A presence at the register/roll call, or a signature motif on the register | optional model/decal | story/UI | Only add if it does not invent new powers | — | Proxy remains mechanically unchanged | Low |
| C-08 | Kavin's echo | `figure_stand.glb` recoloured | Same capsule body | Skinned student, thin, wet, head track | Blender variant | `level_stair.gd`, levels | Replace visual, keep echo rule | C-01 | Stairwell view shows a believable figure | High |
| C-09 | Seated students | `figure_sit.glb` primitives | Rows of capsules | Skinned/static seated students with varied clothes, slumped postures | Blender variant | `level_f1.gd`, canteen | Replace at least foreground rows; LOD for distance | C-01 | 101 reads as a class, not mannequins | Medium |
| C-10 | Character animation | `idle_figure.gd` rotates part nodes; no skeleton, no feet, no transitions | Mechanical; limbs can separate; walk has no stance/swing phases | Skeletal idle/walk/turn/look/write clips with crossfades; AI controls transform | Blender actions + Godot AnimationPlayer | `idle_figure.gd`, new `skinned_figure.gd` | Build armature + clips; crossfade idle/walk; bone head track | C-01 | No visible snapping; feet stay planted enough for the routes | Critical |
| C-11 | Faces / identity | Sphere head, no eyes/mouth; material tint only | All humans share one featureless head | Simple but readable face: eye sockets, brow, nose, mouth line, jaw; distinct hair/age | mesh detail | characters | Model facial planes; muted materials, no gore | C-01 | Close-ups are identifiable and unsettling, not comic | High |

---

## 4. Lighting, material and presentation deficiencies

| ID | Location | Current state | Problem | Target | Implementation | Acceptance criteria | Priority |
|---|---|---|---|---|---|---|---|
| L-01 | Global | Ambient 0.62 + flat tube lights; baked vertex light | Low contrast, no pools, no shadow hierarchy; everything evenly visible | Ambient 0.30–0.38, stronger local pools, motivated warm/cool mix, dark but navigable | `level.gd` env + lamp energies/colours | Screenshots show clear light/shadow structure | Critical |
| L-02 | Corridors | 4 tubes at 0.9/7.5 m, no falloff shaping | Uniform white wash | Alternating working/dead fixtures, one weak emergency light, pools on floor | level lamps + one flicker | Corridor has rhythm, not a white tunnel | High |
| L-03 | Portico | 2 warm + 1 cool lamp | Flat, no wet reflection, no exterior practicals | Sodium/mercury exterior lamps, wet slab sheen, light through glass | E-04 + lamp colours + shader wet mask | Portico has warm/cool separation and reflections | High |
| L-04 | Records / basement | One lamp, ambient near zero | Unreadable black | Caged bulkhead lamps, aisle pools, pipe silhouettes | level_b1 lamps + pipes | Space readable, still oppressive | High |
| L-05 | Glass | Single alpha material, no reflections | Glass reads as a grey film (hub shot) | Tinted glass with fresnel rim, interior visible, rain streaks | `glass_material`, shader | Glass separates inside/outside | High |
| L-06 | Post-processing | Filmic, glow 0.55, fog 0.014, no AO | Flat, no contact darkening | Add SSAO if supported, tighter glow, distance fog, subtle vignette overlay | env settings + optional overlay | Scene has depth; no bloom haze | Medium |
| L-07 | Shadows | All geometry `cast_shadow = OFF`; ≤6 unshadowed dynamic lights | Objects float; no contact shadows | Baked contact darkening at wall/floor (trim + AO term) + optional one shadowed key lamp | shader AO from vertex light + trim | Objects feel grounded in screenshots | High |
| L-08 | Practicals | Tube fixtures only | No indicator LEDs, exit signs, screen glow, emergency strips | Emissive materials for EXIT, biometric, CCTV LEDs, generator | `emission` uniforms / StandardMaterial3D emission | Emissive points guide the eye | Medium |

---

## 5. Performance / technical baseline

| Measure | Baseline | Note |
|---|---:|---|
| Portico | 57,040 tris / 298 calls | 2 calls from the 300 budget |
| f1 corridor | 45,942 / 284 | 16 calls headroom |
| Lobby north | 25,737 / 108 | fine |
| Roll call | 36,610 / 266 | 34 headroom |
| Full suite FPS (R6) | 52.7 avg, 1 % low 12.9, worst 1 s 17.1 | shared dev APU; transitions dominate the tail |
| Dynamic lights | ≤ 6 | hard rule, no shadows |
| Build | Linux/Web/Android exit 0; 0 voice strings | R6 device/browser runs NOT TESTED |

**Implication:** the production pass must buy visual density with **merged geometry, shader detail and
instancing**, not by adding one draw call per prop. The portico has almost no headroom; the forecourt
must be built as merged meshes/MultiMeshes and must move or replace existing portico batches.

---

## 6. What must not change

- Chapter triggers, spawns, endings A–F, roll-call timing, chase rules, photo flags, save format.
- Subtitle-only narrative, no voice/TTS, captions and accessibility settings.
- Entity rules: tell → consequence → recovery; no instant death; no health.
- Six dynamic-light ceiling on the Compatibility renderer.
- Existing uncommitted work and recovery checkpoints; no Git commits.

---

## 7. Production order (highest visual return first)

1. **Global surface + trim pass** (E-01, E-02, E-03, L-01, L-07) — affects every screenshot.
2. **Forecourt and exterior** (E-04, E-13, E-16, L-03) — the first thing the player sees.
3. **Door/sign/ceiling detail** (E-05, E-06, E-07, E-14) — repeated close-ups.
4. **Hero characters** (C-01, C-02, C-03, C-10, C-11) — Warden and Invigilator first.
5. **Set-piece rooms** (E-08, E-09, E-10, E-11, E-12) — lobby, canteen, records, PA, stairs.
6. **Remaining entities** (C-04, C-05, C-06, C-08, C-09).
7. **Atmosphere/audio polish** (E-15, E-16, L-02, L-04, L-05, L-06, L-08).
8. **Profiles, optimization, QA, builds, docs.**

---

## 8. Phase B/C progress register (2026-12-12)

Verified against the running game, the `look` screenshots in `/tmp/opencode/r6_look31/`
(and later passes), `--autotest=entities` 30/30, `--autotest=full` 118/118.

| ID | Status | What changed / what remains | Evidence |
|---|---|---|---|
| E-01 trim | VERIFIED COMPLETE | Trim merged into each wall mesh, tagged in UV2.x (skirting/dado/cornice/architrave); zero extra calls | corridor/lobby/101/rollcall shots |
| E-02 multi-scale surfaces | VERIFIED COMPLETE | Shader v3: macro+micro albedo, grime, damp, chips, seams, wet mask; blotch bug fixed | all `look` views |
| E-03 floor joints | VERIFIED COMPLETE | Procedural joint grid + varied sheen in shader | corridor/lobby shots |
| E-04 forecourt | VERIFIED COMPLETE | 28×26 m bounded forecourt, gate, lamps, verges, drain, trees, bins, bike rack, facade | `look_grounds`, `look_gate`, `look_portico` |
| E-05 doors | VERIFIED COMPLETE | Panelled Blender leaves under existing pivots | full doors/chase |
| E-06 ceilings | PARTIAL | Grid + stains in shader; batten fixtures authored; missing-tile/vents/beams not built | ceiling in shots |
| E-07 signage | PARTIAL | Exit signs and notice boards dressed; some plates still flat Label3D | 101/PA shots |
| E-08 lobby | VERIFIED COMPLETE | Reception joinery (lobby + admin), CCTV console, lockers, benches, clocks | `look_lobby_*` |
| E-09 canteen | VERIFIED COMPLETE | Serving counter (correctly oriented), menu board, tables/chairs instanced, trays batched | `look_canteen`, `look_warden` |
| E-10 records | PARTIAL | Lamps + shelf props; pipes/aisle sheen outstanding | `look_records` |
| E-11 PA room | VERIFIED COMPLETE | Console GLB, monitor wall, CRT bank, chair, LED glow, camera housing | `look_pa_room` |
| E-12 stairs | PARTIAL | Structure reads; nosing/handrail brackets outstanding | `look_stair` |
| E-13 threshold/drain | VERIFIED COMPLETE | Kerbs, drain, threshold at the front doors, wet-darkened band | `look_portico`, `look_gate` |
| E-14 fixtures | VERIFIED COMPLETE | Authored fluorescent batten (housing/diffuser/end caps) used as standard fixture | all interiors |
| E-15 storytelling | PARTIAL | Notes, bins, bags, lockers, clocks, boxes dressed; curated per-chapter clusters still thin | chapter shots |
| E-16 weather | PARTIAL | Rain moved outside the canopy; splashes/edge drip still pending | `look_portico` |
| E-17 look views | VERIFIED COMPLETE | 18 views incl. entity close-ups, grounds, gate, canteen, PA, stair | `r6_look31.json` 19/19 |
| E-18 world beyond windows | NOT DONE | Night panels still flat | — |
| C-01…C-09 entities | VERIFIED COMPLETE | Eight authored characters; heroes skinned (warden/invigilator/kavin), background cast static-posed; blob contact shadows | `look_warden`, `look_invigilator`, `look_rollcall`, entity suite |
| C-10 animation | VERIFIED COMPLETE | 17-bone rigs, 7 clips, idle⇄walk crossfade, head track composing with the clip base pose | entity suite (armature/walk/idle) |
| C-11 faces | VERIFIED COMPLETE | Modelled head planes (brow/socket/nose/mouth/jaw), hair/age variants, muted palette | close-up shots |
| L-01 global lighting | VERIFIED COMPLETE | Ambient 0.40 / `LIGHT_GAIN` 1.38 / exposure 1.12 / fog 0.016; re-baked | `r6_look38`, before/after in `VISUAL_QUALITY_REPORT.md` |
| L-02 corridor rhythm | VERIFIED COMPLETE | Three working tubes + one authored dead batten by the library door; dark stretch between pools | `look_f1_corridor` |
| L-03 portico wet light | PARTIAL | Street/gate practicals + lower ambient give wet ground sheen; dedicated puddle/specular pass still open | `look_portico` |
| L-04 records lighting | PARTIAL | Readable but flat; caged pools pending | `look_records` |
| L-05 glass | VERIFIED COMPLETE | Per-tint material (shared-cache bug fixed), roughness 0.06, metallic 0.6, fresnel rim 0.55 | `look_hub_glass`, `look_guard_cabin` |
| L-06 post | PARTIAL | Filmic + tightened glow/fog + screen-space vignette (layer 1, below UI); no SSAO (unsupported on Compatibility) | code + shots |
| L-07 contact shadows | PARTIAL | Blob contact shadow under every character; architecture still relies on baked term | `look_warden` |
| L-08 practicals | VERIFIED COMPLETE | Emissive EXIT, biometric, CCTV LEDs, monitor glow, generator | shots |
| F-01 profiles | PARTIAL | Persisted Auto/High/Med/Low with live render scale/MSAA/glow/fog/exposure; measured High/Med/Low matrix in `VISUAL_QUALITY_REPORT.md`; density controls outstanding | `access` 18/18, `--quality=low` look 19/19, three full runs |

**Next visual pass (in order):** portico wet specular (L-03), E-06 ceiling variety, E-12 stair
nosing/brackets, E-16 rain splashes/edge drip, E-18 night panels beyond windows, then F-01 per-tier
density controls (dynamic-light cap, rain count, visibility ranges).

**Lighting pass closed 2026-12-12:** L-01, L-02 and L-05 are verified with re-baked lighting and
`look` 19/19; measured profile matrix and before/after pairs are in `VISUAL_QUALITY_REPORT.md`.

