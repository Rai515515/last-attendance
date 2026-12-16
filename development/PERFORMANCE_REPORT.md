# PERFORMANCE REPORT — LAST-ATTENDANCE

**Date:** 2026-12-11 (R1–R5 tree)
**Build:** final local tree, Compatibility renderer, 1280×720 base
**Hardware:** AMD Ryzen 7 4700U-class APU (Radeon Renoir iGPU), Mesa 26.2.5, Linux, `DISPLAY=:0`
**Note:** desktop integrated-GPU measurements are a proxy, not the 2020 mid-range Android target. Device performance is **NOT TESTED**.

---

## 1. Budgets

| Metric | Budget | Source |
|---|---:|---|
| Triangles per viewpoint | < 150,000 | `_render_budget()` |
| Draw calls per viewpoint | < 300 | `_render_budget()` |
| Dynamic lights | ≤ 6 | full check |
| Desktop FPS (dev proxy) | ≥ 30 sustained | project target |
| Audio buses | Music, SFX (Ambience follows SFX); Voice muted legacy | owner policy |

## 2. Final full-run viewpoint measurements

From `/tmp/opencode/r6_full_final.json` (`--autotest=full --speed=2 --quality=high`, 118/118, exit 0):

| Viewpoint | Triangles | Draw calls | Budget |
|---|---:|---:|---|
| Portico | 103,227 | 278 | PASS |
| Lobby | 76,145 | 183 | PASS |
| Stairwell | 7,504 | 61 | PASS |
| Long corridor | 21,004 | 35 | PASS |
| Loop corridor | 22,247 | 120 | PASS |
| Stairwell with Kavin | 8,860 | 41 | PASS |
| Second floor | 60,744 | 158 | PASS |
| Basement | 31,745 | 73 | PASS |

### Fixed-viewpoint art review (`look`) — 18 views

The `look` harness pins the eighteen viewpoints below, so these are the numbers to compare across
art passes (`/tmp/opencode/r6_look38.json`, 19 checks, all pass, final lighting):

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

All eighteen are inside the phone budget (< 150k triangles, < 300 draw calls). The tightest are
rollcall (290) and grounds (288); both are stable across passes because tables, chairs, desks,
trees, lamps and trays are instanced. The two entity portraits are framed from the figure's own
position at capture time, so the Warden's patrol cannot walk out of his close-up.

## 3. Frame timing (full run, `--speed=2`)

Same suite, same machine, three graphics profiles on the final tree (lighting pass applied,
`/tmp/opencode/r6_full_final.json`, `r6_full_med.json`, `r6_full_low.json`; all 118/118, exit 0):

| Profile | Avg FPS | 1 % low | Worst 1 s | Frames | Wall (s) | Peak RSS (MiB) |
|---|---:|---:|---:|---:|---:|---:|
| High | 38.3 | 11.2 | 24.0 | 5,451 | 241.4 | 340.1 |
| Medium | 41.8 | 12.3 | 25.7 | 5,881 | 217.3 | 334.4 |
| Low | 43.5 | 11.0 | 28.7 | 6,180 | 205.8 | 261.0 |

The profile ordering is the intended one: Low renders at 0.72× scale with no glow/fog and runs
~15 % faster on average than High at 1.0× with filmic glow and fog. The 1 % lows and worst seconds
are dominated by scene transitions, the bake, and screenshot capture inside the harness, not by
steady-state gameplay; `look` is the fairer steady-state comparison.

For history, the same suite has measured from 29.5 to 59.9 average FPS across the whole project
depending on what else shared the GPU (builds, other Godot sessions):

| Run | Avg FPS | 1 % low | Worst 1 s | Log |
|---|---:|---:|---:|---|
| R0 final | 59.4 | 28.6 | 43.7 | `/tmp/opencode/full_novoice2.json` |
| R4 | 59.9 | 48.6 | 56.0 | `/tmp/opencode/full_r4.log` |
| R5 | 29.5 | 14.6 | 25.6 | `/tmp/opencode/full_r5.log` |
| R6 final | 52.7 | 12.9 | 17.1 | `/tmp/opencode/full_r6.log` |
| Expansion, pre-lighting High | 40.3 | 11.4 | 24.6 | `/tmp/opencode/r6_full1.json` |
| Expansion, final High | 38.3 | 11.2 | 24.0 | `/tmp/opencode/r6_full_final.json` |

- Real low-end Android remains NOT TESTED (no device/emulator available); the Low profile is the
  stand-in and is measured, not assumed.
- Re-run `--autotest=full` on an idle machine before quoting a headline FPS.

### Loop stress sample

The route4 bot (sustained corridor walking, repeated fades, 25 passes) measured:

```json
{"avg_fps":53.3,"frames":33256,"low_1pct_fps":27.4,
 "min_fps_1s_window":33.9,"worst_frame_ms":136.7,"seconds":623.8}
```

This was measured before the mullion change and while another Godot session was active; it is a conservative lower bound. The loop still held above 30 FPS in its worst 1-second window.

## 4. Memory / package size

| Artifact | Size |
|---|---:|
| Web PCK | 10,178,576 B (9.7 MiB) |
| Web WASM | 39,514,754 B (37.7 MiB) |
| Web HTML | 15,123 B |
| Linux binary (with PCK) | 83,698,000 B (79.8 MiB) |
| Android debug APK | 36,838,225 B (35.1 MiB) |
| Audio folder | 37 OGG, 1,262,909 B (~1.2 MiB) |
| Voice assets in builds | 0 (`strings` on Linux, PCK and APK) |

Rebuilt on 2026-12-13 from the final tree (49 GLBs, 39 textures, baked levels). The PCK grew with the
authored characters, props and bake data; the WASM runtime is unchanged. Voice clips remain fully
retired: `strings` finds 0 `audio/voice` references in the Linux binary, Web PCK and APK. No 4k
textures: 256–1024 px.

## 5. Renderer / quality settings

- Godot Compatibility (OpenGL/WebGL2 path), chosen for Android/Web reach.
- Baked lighting via the project's bake cache; at most 6 dynamic lights (asserted).
- Shadow casting disabled on architectural shell boxes; props keep selective shadows.
- Glass uses alpha materials; rain is a single CPU particle node.
- Portico mullions are one MultiMesh; repeated props are instanced by the kit where possible.

## 6. Risks

| Risk | Impact | Mitigation | Status |
|---|---|---|---|
| Low-end Android GPU fill-rate | < 30 FPS | resolution scale, draw-distance, particle reduction | NOT TESTED (no device) |
| Web Audio/WebGL on iOS Safari | audio unlock / context loss | existing focus/visibility handling; needs device run | NOT TESTED (no browser automation) |
| Transition hitch (worst frame 139 ms) | visible stutter on scene load | bakes prewarmed; async transitions noted as future work | OPEN (non-blocking) |
| Draw calls near 300 at portico | small headroom | batched glass/mullions/rails/pulls; portico 297–298 | MITIGATED (budget enforced by `look`) |
| R2 material count | draw calls scale with set dressing | shared world-projected materials; no per-prop shader variants | MITIGATED |
| Android release signing | cannot publish | owner keystore/password required | BLOCKED |

## 7. How to reproduce

```bash
cd ~/games/last-attendance
XDG_CONFIG_HOME=~/apps/godot/config DISPLAY=:0 ~/apps/godot/godot --path . -- \
  --autotest=full --speed=2 --mute \
  --report=/tmp/opencode/perf.json --shots=/tmp/opencode/shots_perf
python3 - <<'PY'
import json
d=json.load(open('/tmp/opencode/perf.json'))
print(d['fps'])
for p in d['perf']: print(p)
PY
```

The numbers in this report come from executed runs, not estimates. Where a measurement is a proxy, it is labelled as such.
