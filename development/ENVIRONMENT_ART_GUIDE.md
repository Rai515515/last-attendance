# ENVIRONMENT ART GUIDE — LAST-ATTENDANCE (R2)

**As of:** 2026-12-10
**Goal:** a night college built from a modular concrete/terrazzo kit, lit like a building that is
trying to stay open after hours. Readable on a phone, unsettling without jump scares.

---

## 1. Pipeline

```
ambientCG CC0 colour + normal + roughness  ──▶  assets/textures/*.jpg
        │                                              │
        └── shaders/baked.gdshader ◀── world-projected UVs, vertex-baked light
                                   │
              Kit.KINDS (tint / contrast / spec / relief / dirt)
                                   │
                         scripts/kit.gd, scripts/levels/*.gd
```

- One shader (`baked.gdshader`) draws walls, floors, ceilings and doors. Lighting is **baked into
  vertex colours** once (`--autotest=bake` → `data/bake/<level>.res`), so phones get console-like
  contrast at almost no runtime cost.
- Materials add normal + roughness maps sampled in **world space**, so any box size tiles correctly
  without UV work.
- Surface relief is a cheap key-light term driven by the normal map; steel/wet kinds add a sheen.
- A painted skirting shadow, floor grime gradient and a ceiling tile grid are computed in the shader,
  not modelled.

## 2. Shader knobs

| Knob | Where | Effect |
|---|---|---|
| `normal_tex` / `roughness_tex` | `kit.material()` | surface detail and specular variation |
| `relief` | `KINDS[kind]` | how strongly the normal map shapes the baked light (`0.1–0.36`) |
| `contrast` | `KINDS[kind]` | albedo contrast (`0.72–0.82`) |
| `spec` | `KINDS[kind]` | wet/steel sheen (`0.08–0.4`) |
| `tint` | `KINDS[kind]` / variants | per-surface colour (walls cream/green, floor warm grey) |
| `dirt` | `KINDS[kind]` | grime multiplier |
| `uv_scale` | material | metres per texture repeat |

The shader remains **unshaded** (`render_mode unshaded`): all light is already in the vertex colour,
so normal/roughness are used to modulate that colour rather than to run real PBR lighting.

## 3. Lighting and grade

| Parameter | Value | Reason |
|---|---|---|
| Ambient colour | `Color(0.09, 0.095, 0.11)` via `g_ambient` | cold institutional fill |
| Ambient energy | `0.62` on the Environment | readable shadows without flattening |
| `LIGHT_GAIN` | `1.35` | bake energy; raised from 1.0 in R2 |
| Tonemap | FILMIC, exposure `1.12`, white `1.4` | filmic roll-off on tubes |
| Glow | on, intensity `0.55`, strength `0.9`, bloom `0.06`, HDR threshold `0.85` | tube halation, no bloom soup |
| Fog | `fog_light_color (0.02,0.025,0.03)`, density `0.014` | depth without hiding geometry |
| Dynamic lights | max 6 nearest lamps, no shadows | phone budget |
| Stage lights | one non-shadowed spot on the warden's torch | readable beam without a shadow pass |
| Ambient scaling | `set_light_level(l)` scales `g_ambient` with `0.12 + 0.88 l` | blackouts dim fill as well as lamps |

## 4. Palette

| Surface | Colour | Notes |
|---|---|---|
| Terrazzo floor | `0.90, 0.88, 0.84` | warm grey, spec 0.16 |
| Wall (painted) | plaster, two-tone split | green dado below, cream above |
| Wall cream | `0.95, 0.91, 0.78` | portico, cabin |
| Ceiling | `0.97, 0.97, 0.95` | cold white, faint tile grid |
| Wood | dark teak | desks, registers, benches |
| Steel | `0.80, 0.82, 0.85`, spec 0.4 | mullions, rails, lift |
| Wet concrete | `0.45, 0.47, 0.48`, spec 0.3 | portico floor, rain sheen |
| Night glass | `(0.10,0.14,0.18,0.30)` metallic 0.55 | see the lit lobby from outside |
| Silhouettes | `0.012–0.018` | unlit, no faces |

## 5. Kit vocabulary

- `shell_box` — subdivided wall/floor/ceiling with baked vertex light.
- `room_slabs` — floor + ceiling pair for a room.
- `wall_x` / `wall_z` — a wall with door/window openings.
- `notice_board`, `wall_clock`, `night_window`, `text` — readable institutional detail.
- Props come from the CC0 model set (tables, chairs, coolers, shutters, buckets, extinguishers).

R2 dressings added: lobby bench/bin/notice board/"SILENCE PLEASE"; corridor bench/bin/notice board/
EXIT sign; 101 bookshelf/books/bin/wall chart; canteen service table with the mess-count trays;
portico glass wall batched into MultiMeshes, door pulls batched, mullions and queue rails batched.

R2/R3 guard cabin: the cabin is four real walls with a glazed 1.6 × 0.9 m service window, a wooden
counter and the late-entry register, so the guard is visible from the portico instead of sitting
behind an opaque panel. Its seven wall pieces are merged into **one** mesh by `Kit.shell_boxes`
(one draw call, one collision body with a box per piece). The cabin lamp was raised to 1.0 energy so
the interior reads at night. Rain is emitted beyond the canopy (z 9.3…14.1) and never indoors.

## 6. Performance contract

- Phone budget enforced by `_render_budget`: **< 150 000 triangles and < 300 draw calls**.
- Repeated thin geometry (mullions, rails, door pulls, glass panes) uses `MultiMeshInstance3D`.
- The portico view (the heaviest opening shot) is held at **297 draw calls / 56 976 tris** after R2
  (cabin window added, wall pieces merged with `Kit.shell_boxes`).
- `Kit.shell_boxes(parent, [[center, size], …], kind)` merges several static walls into one mesh and
  one draw call; use it for any new multi-piece shell (bake still resolves per-vertex light).
- Repeated dressing is culled as one group (`R4Entities`) while the player is out on the portico.
- Bake cache: `data/bake/g|stair|f1|loop|f2|b1.res`; rerun `--autotest=bake` after moving lamps,
  geometry or changing `LIGHT_GAIN`.

## 7. Review harness

`--autotest=look --shots=<dir>` warps to eleven fixed viewpoints and writes `look_*.png` plus a
draw-call/triangle sample per view. The list covers portico, guard cabin, lobby north/west, the long
corridor, 101 approach, the loop, the second floor, Records, the roll call and the exit hub. Use it
before/after any art change; the perf assertion fails the run if a view leaves the budget.

## 8. Known limits

- No baked specular or ambient occlusion map; relief is a normal-map approximation.
- No real-time shadows; contact shadows are painted/suggested by geometry and grading.
- Textures are 1K CC0 JPGs; the normal/roughness maps are derived from the same packs to keep the
  Android download small.
- Character art is low-poly authored geometry with procedural idle, not skinned rigs (see
  `ANIMATION_REGISTER.md`).
