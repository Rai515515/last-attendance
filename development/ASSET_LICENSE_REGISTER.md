# ASSET LICENSE REGISTER — LAST-ATTENDANCE

**Date:** 2026-12-11
**Rule:** every shipped asset must have a row here with source, author, licence and attribution requirement. If it is not in this register, it must not ship.
**Shipped voice:** none (see §7).

---

## 1. Licence summary

| Licence | Assets | Attribution required? | Commercial use? |
|---|---|---|---|
| CC0 1.0 | Poly Haven models, ambientCG textures, Kenney impact sounds, original Blender/code/synthesis | No | Yes |
| SIL OFL 1.1 | Kalam, Caveat fonts | Keep the OFL text with the font; no UI credit required | Yes |
| MIT | Godot Engine | Engine licence/notice in distribution | Yes |
| CC BY 4.0 | Retired Piper PA voice model (not shipped) | Historical only | Yes |

## 2. 3D models — Poly Haven (CC0 1.0)

Source: https://polyhaven.com — licence: https://polyhaven.com/license (CC0).
Processing: decimated and textures reduced to 256–512 px by `tools/blender_props.py`; no other changes.

| Asset | Author | Source URL | Proof |
|---|---|---|---|
| Binder Notebook | DaDrood | https://polyhaven.com/a/binder_notebook | Poly Haven asset page (CC0) |
| Book Encyclopedia Set 01 | John Malcolm | https://polyhaven.com/a/book_encyclopedia_set_01 | Poly Haven asset page (CC0) |
| Cardboard Box 01 | Rahul Chaudhary | https://polyhaven.com/a/cardboard_box_01 | Poly Haven asset page (CC0) |
| Ceiling Fan | Ulan Cabanilla | https://polyhaven.com/a/ceiling_fan | Poly Haven asset page (CC0) |
| Clipboard | ProgrammerOnCoffee | https://polyhaven.com/a/clipboard | Poly Haven asset page (CC0) |
| Drawer Cabinet | Ulan Cabanilla | https://polyhaven.com/a/drawer_cabinet | Poly Haven asset page (CC0) |
| Korean Fire Extinguisher 01 | UM JOORIN | https://polyhaven.com/a/korean_fire_extinguisher_01 | Poly Haven asset page (CC0) |
| Painted Wooden Table | Kirill Sannikov | https://polyhaven.com/a/painted_wooden_table | Poly Haven asset page (CC0) |
| Plastic Monobloc Chair 01 | Kuutti Siitonen | https://polyhaven.com/a/plastic_monobloc_chair_01 | Poly Haven asset page (CC0) |
| Rollershutter Door | MP | https://polyhaven.com/a/rollershutter_door | Poly Haven asset page (CC0) |
| Security Camera 02 | Garrison Gager, Yann Kervran | https://polyhaven.com/a/security_camera_02 | Poly Haven asset page (CC0) |
| Wall Clock | PierreB3D | https://polyhaven.com/a/wall_clock | Poly Haven asset page (CC0) |
| Wooden Bookshelf Worn | Ulan Cabanilla | https://polyhaven.com/a/wooden_bookshelf_worn | Poly Haven asset page (CC0) |
| Vintage Telephone Wall Clock | Bogdan Găurean | https://polyhaven.com/a/vintage_telephone_wall_clock | Poly Haven asset page (CC0) |
| Modular Industrial Pipes 01 | Kirill Sannikov | https://polyhaven.com/a/modular_industrial_pipes_01 | Poly Haven asset page (CC0) |
| Steel Frame Shelves 01 | Ulan Cabanilla | https://polyhaven.com/a/steel_frame_shelves_01 | Poly Haven asset page (CC0) |
| Painted Wooden Bench | Kirill Sannikov | https://polyhaven.com/a/painted_wooden_bench | Poly Haven asset page (CC0) |
| Grass Medium 01 | Jens Christian Nielsen | https://polyhaven.com/a/grass_medium_01 | Poly Haven asset page (CC0) |
| Nettle Plant | Jens Christian Nielsen | https://polyhaven.com/a/nettle_plant | Poly Haven asset page (CC0) |

**Attribution:** not required by CC0; the project credits them voluntarily in `CREDITS.md`.

## 3. 3D models — original (CC0, project)

Built by `tools/blender_props.py`, `tools/blender_figures.py`, `tools/blender/props_extra.py` and
`tools/blender/characters.py`; editable `.blend` sources ship under `assets/source/blender/`.

| Assets | Author | Licence | Notes |
|---|---|---|---|
| bench_desk, water_cooler, fire_buckets, tube_light, bag_red, bag_navy, biometric, turnstile, turnstile_arms | Project (agent/owner) | CC0 1.0 | Original geometry; ambientCG textures on some surfaces |
| bike_rack, canteen_counter, cctv_console, compound_gate, door_leaf, door_leaf_green, dumpster, exit_sign, fire_hose, fluorescent_batten, locker_bank, night_tree, reception_desk, sign_plate, street_lamp, vent_grille | Project (agent/owner) | CC0 1.0 | Production-expansion props (`tools/blender/props_extra.py`) |
| guard, figure_stand, figure_sit | Project (agent/owner) | CC0 1.0 | Legacy low-poly figures, recolourable materials |
| char_warden, char_invigilator, char_kavin, char_guard, char_rollcaller, char_mess_count, char_student_sit, char_student_stand | Project (agent/owner) | CC0 1.0 | Production cast (`tools/blender/characters.py`); heroes skinned, background cast static-posed |

## 4. Textures — ambientCG (CC0 1.0)

Source: https://ambientcg.com — licence: https://docs.ambientcg.com/license/ (CC0).
Processing: `tools/prepare_textures.sh` copies at 256–1024 px.

| Texture | ambientCG asset | Licence |
|---|---|---|
| terrazzo.jpg | Terrazzo005 | CC0 |
| plaster.jpg | Plaster001 | CC0 |
| plaster_old_green.jpg | PaintedPlaster010 | CC0 |
| plaster_damp.jpg | PaintedPlaster016 | CC0 |
| wood_dark.jpg | Wood066 | CC0 |
| wood_light.jpg | Wood049 | CC0 |
| concrete.jpg | Concrete034 | CC0 |
| tiles_white.jpg | Tiles107 | CC0 |
| cork.jpg | Cork002 | CC0 |
| steel.jpg | Metal009 | CC0 |
| ext/damp_stain.png | Leaking012A (composite) | CC0 |
| ext/damp_stain_n.jpg | Leaking012A | CC0 |

Derived maps (20): `terrazzo`, `plaster`, `plaster_old_green`, `plaster_damp`, `wood_dark`,
`wood_light`, `concrete`, `tiles_white`, `cork`, `steel` each also ship `_n.jpg` (normal) and
`_r.jpg` (roughness), resized copies of the same pack's `NormalGL` and `Roughness` maps made by
`tools/prepare_maps.sh`. No new third-party content is introduced.

### 4.1 Ground textures — original (CC0, project)

`asphalt`, `grass`, `soil` and their `_n` / `_r` maps are deterministic tileable value-noise images
generated by `tools/make_ground_textures.py` (fixed seed, wrapping), converted to JPEG by ffmpeg.
Original work, CC0 1.0; no attribution required.

**Attribution:** not required; credited voluntarily.

## 5. Audio — Kenney (CC0 1.0)

Source: https://kenney.nl/assets/impact-sounds — CC0 1.0.
Mirror: https://github.com/Boyquotes/kenney-impact-sounds-for-godot
Licence text shipped: `audio/LICENSE-kenney-impact-sounds-CC0.txt`.

| Files | Use |
|---|---|
| `k_footstep_concrete_000..004.ogg` | footsteps |
| `k_impact_wood_light_000.ogg` | latch click layered into `door_open.ogg` |
| `k_impact_wood_heavy_001.ogg` | source for `door_close.ogg` |
| `k_impact_soft_medium_001.ogg` | inventory open |
| `k_impact_plate_light_001.ogg` | UI click (reserved) |
| `k_impact_metal_light_002.ogg`, `k_impact_plank_medium_001.ogg`, `k_impact_wood_heavy_003.ogg`, `k_impact_wood_medium_002.ogg` | downloaded, currently unused |

Unused files are still in `audio/sfx`; they are CC0 and may be removed at R1 to shrink the payload.

## 6. Audio — original (CC0, project)

| Source | Files | Licence |
|---|---|---|
| `tools/make_audio.sh` (ffmpeg synthesis) | ambience beds, paper, page, tubes, chair, door layers | CC0 1.0 |
| `tools/make_music.py` (numpy synthesis) | drones, loop tone, chase, stingers, chime, wrong tone, chop, mag lock | CC0 1.0 |

No third-party recordings or samples are used.

## 7. Voice — RETIRED (not shipped)

| Item | Detail | Status |
|---|---|---|
| Engine | Piper TTS (GPL engine; generated audio not GPL) | Retired with the plan |
| Models | en_US-joe (CC0), en_GB-alba (CC BY 4.0), en_US-norman (PD), en_US-john (PD) | Not shipped |
| Files | 46 OGG | Archived at `~/games/last-attendance-checkpoints/voice-archive-2026-12-10/voice/` |
| Attribution | PA voice Alba CC BY 4.0 was previously required | **No longer required in builds** |

The historical section remains in `CREDITS.md` with a dated note. No voice file is referenced by code, JSON or export filters.

## 8. Fonts — SIL Open Font License 1.1

| Font | Copyright | Licence file |
|---|---|---|
| Kalam Regular | Indian Type Foundry | `assets/fonts/OFL-Kalam.txt` |
| Caveat | The Caveat Project Authors | `assets/fonts/OFL-Caveat.txt` |

Requirement: the OFL text must accompany the font files in a distribution; the fonts may be bundled with the game. No on-screen credit required.

## 9. Engine

| Component | Licence | Requirement |
|---|---|---|
| Godot Engine 4.7.2 | MIT | Include the engine licence/notice in the distribution (Godot's standard export does this in the binary/notice) |

## 10. Register maintenance

1. Add a row **before** an asset enters `assets/`, `audio/` or `data/`.
2. Record the exact source URL, author, licence and where the proof lives.
3. If a licence requires attribution, add it to `CREDITS.md` in the same pass.
4. Run the R1 licence gate; a missing row fails the build.
5. Never commit or publish; this register is a local delivery artifact.

## Added 2026-12-14 (campus)
| Files | Source | Licence |
|---|---|---|
| mon_backbencher.glb, mon_drowned_one.glb, mon_monitor.glb, char_rollcaller.glb, char_mess_count.glb, char_warden.glb, char_invigilator.glb (and their _Image_*.jpg textures) | Meshy 6 Lite image-to-3D from ChatGPT concept art; rigged with tools/art/rig_monster.py | CC BY 4.0 (credit Meshy; see CREDITS.md) |
| vintage_day_bed, painted_wooden_cabinet, painted_wooden_cabinet_02, worn_metal_rack, brass_pot_01, large_iron_gate (assets/models/ph/*.gltf, *.bin, textures) | Poly Haven | CC0 |
| scream.ogg, heartbeat.ogg, ghost_breath.ogg | synthesised locally with ffmpeg | original |

Poly Haven files (CC0): large_iron_gate.gltf large_iron_gate.bin painted_wooden_cabinet.gltf painted_wooden_cabinet.bin painted_wooden_cabinet_02.gltf painted_wooden_cabinet_02.bin brass_pot_01.gltf brass_pot_01.bin vintage_day_bed.gltf vintage_day_bed.bin worn_metal_rack.gltf worn_metal_rack.bin painted_wooden_cabinet_arm_1k.jpg painted_wooden_cabinet_nor_gl_1k.jpg large_iron_gate_nor_gl_1k.jpg large_iron_gate_diff_1k.jpg large_iron_gate_arm_1k.jpg painted_wooden_cabinet_diff_1k.jpg painted_wooden_cabinet_02_arm_1k.jpg painted_wooden_cabinet_02_nor_gl_1k.jpg painted_wooden_cabinet_02_diff_1k.jpg brass_pot_01_nor_gl_1k.jpg brass_pot_01_diff_1k.jpg brass_pot_01_arm_1k.jpg vintage_day_bed_nor_gl_1k.jpg vintage_day_bed_diff_1k.jpg vintage_day_bed_arm_1k.jpg worn_metal_rack_nor_gl_1k.jpg worn_metal_rack_diff_1k.jpg worn_metal_rack_arm_1k.jpg 

## Added 2026-12-15 (campus)

Poly Haven files (CC0): korean_fire_extinguisher_01.bin korean_fire_extinguisher_01_body_arm_1k.jpg korean_fire_extinguisher_01_body_diff_1k.jpg korean_fire_extinguisher_01_body_nor_gl_1k.jpg korean_fire_extinguisher_01_glass_arm_1k.jpg korean_fire_extinguisher_01_glass_diff_1k.jpg korean_fire_extinguisher_01_glass_nor_gl_1k.jpg korean_fire_extinguisher_01.gltf korean_fire_extinguisher_01_paper_arm_1k.jpg korean_fire_extinguisher_01_paper_diff_1k.jpg korean_fire_extinguisher_01_paper_nor_gl_1k.jpg metal_office_desk_arm_1k.jpg metal_office_desk.bin metal_office_desk_diff_1k.jpg metal_office_desk.gltf metal_office_desk_nor_gl_1k.jpg metal_trash_can_arm_1k.jpg metal_trash_can.bin metal_trash_can_diff_1k.jpg metal_trash_can.gltf metal_trash_can_nor_gl_1k.jpg metal_trash_can_rust_arm_1k.jpg metal_trash_can_rust_diff_1k.jpg metal_trash_can_rust_nor_gl_1k.jpg painted_wooden_bench_arm_1k.jpg painted_wooden_bench.bin painted_wooden_bench_diff_1k.jpg painted_wooden_bench.gltf painted_wooden_bench_nor_gl_1k.jpg plastic_monobloc_chair_01_arm_1k.jpg plastic_monobloc_chair_01.bin plastic_monobloc_chair_01_diff_1k.jpg plastic_monobloc_chair_01.gltf plastic_monobloc_chair_01_nor_gl_1k.jpg SchoolChair_01_arm_1k.jpg SchoolChair_01.bin SchoolChair_01_diff_1k.jpg SchoolChair_01.gltf SchoolChair_01_nor_gl_1k.jpg standing_chalkboard_01.bin standing_chalkboard_01_board_arm_1k.jpg standing_chalkboard_01_board_diff_1k.jpg standing_chalkboard_01_board_nor_gl_1k.jpg standing_chalkboard_01_frame_arm_1k.jpg standing_chalkboard_01_frame_diff_1k.jpg standing_chalkboard_01_frame_nor_gl_1k.jpg standing_chalkboard_01.gltf wall_clock_arm_1k.jpg wall_clock.bin wall_clock_diff_1k.jpg wall_clock_glass_arm_1k.jpg wall_clock.gltf wall_clock_nor_gl_1k.jpg 

CC0 1.0 sounds by rubberduck (opengameart.org), audio/sfx/cc0/: keys.ogg glass.ogg clang.ogg tick.ogg cleaver.ogg knock.ogg door_slam.ogg roar.ogg scream.ogg breath.ogg chain.ogg growl.ogg

### Added 2026-12-15: monster footfalls (original synthesis, CC0 1.0)
`tools/make_footsteps.py`: invigilator.ogg, messcount.ogg, monitor.ogg, rollcaller.ogg, warden.ogg
`tools/make_hide_audio.py`: audio/sfx/hide_breath.ogg (breath + heartbeat loop, original synthesis, CC0)
