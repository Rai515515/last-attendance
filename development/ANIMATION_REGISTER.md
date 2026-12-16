# ANIMATION REGISTER — LAST-ATTENDANCE

**As of:** 2026-12-11
**Status:** all authored figures are animated per body part; no skinned mesh ships (none of the CC0 models
has an armature, and adding one would change the art contract for no gameplay gain).
**Authoritative code:** `scripts/idle_figure.gd`, `scripts/kit.gd`, `scripts/entities/warden.gd`,
`scripts/levels/*.gd`.

---

## 1. How the figures move

The 25 shipped GLBs are segmented Blender builds: head, neck, torso, pelvis, upper arms, forearms,
legs (or thigh/shin for seated figures) are separate nodes whose **origins sit at the joints**
(verified: `guard.glb` 740 tris / 16 nodes, `figure_stand.glb` 672 / 13, `figure_sit.glb` 744 / 15;
all with 0 animations and 0 skins). `scripts/idle_figure.gd` therefore acts as a tiny procedural rig:

| Kind | What moves | Period | Use |
|---|---|---|---|
| `stand` | torso breathing, pelvis weight shift, shoulder/elbow sway, slow glance | 5.0 s / 14 s | generic student |
| `guard` | torso lean, scanning head, writing right forearm | 5.5 s / 17 s | guard in the cabin and in Records |
| `watch` | head and torso track the player (clamped ±0.85 rad yaw, −0.18…+0.22 rad pitch); slow scan otherwise | live | Kavin's echo, invigilator |
| `walk` | hip swing, knee/foot follow-through, counter-swinging arms, torso bob; `stride` 0…1 blends to standing | 4.4 rad/s | the warden's patrol |
| `sit` | breathing torso, small head motion | 6.0 s | seated figures |
| `still` | nothing (explicitly frozen) | — | anything that must not move |

Rules:
- The animation **never writes the figure's root transform**. A host that patrols (the warden) keeps
  full control of position and facing; the animation only poses the limbs. (R4 initially animated the
  whole body, which fought the warden's patrol yaw — fixed in R3/R4 integration.)
- Base rotations are captured on `_ready`; the level's placement is never overridden.
- Phase is seeded from world position, so a crowd does not breathe in sync.
- `walk` uses `thigh/shin` when the model has them and the single hip `leg` node otherwise.
- `Kit.live(figure, kind, amount, tracked)` returns the animation node, so a host can drive `stride`.

## 2. Figures currently animated

| Figure | Kind | Location | Driver |
|---|---|---|---|
| Guard (cabin) | `guard` | ground-floor guard cabin | `level_g.gd` |
| Guard (Records) | `guard` | basement Records room | `level_b1.gd` |
| Warden | `walk` | canteen → lobby patrol | `level_g.gd` + `warden.gd` (`stride`) |
| Kavin's echo | `watch` (tracks player) | Stair A landing | `level_stair.gd` |
| Invigilator | `watch` (tracks player) | Classroom 101 dais, visible during the roll call | `level_f1.gd` |

The classroom roll-call silhouettes are deliberately still (they are attendance, not people).
The loop's courtyard crowd uses static figures to protect the phone budget.

## 3. Environmental animation

| Element | Motion | Owner |
|---|---|---|
| Ceiling fans | blade rotation, `speed` rad/s, stop when the power is off; anomaly 7 spins them with the power off | `Kit.fan`, level loop |
| Wall clocks | second hand ticks; anomaly 6 runs it backward | `LevelLoop._process`, `wall_clock` |
| Doors | hinge tween `0 ↔ 100°`; auto doors open within 1.4 m and close beyond 2.6 m | `Level.doors`, `swing_door` |
| Turnstile arms | rotate `60°` after T01 | `LevelG.apply_state` |
| Glass leaves | static until the chase/hub beats | `level_g.gd` |
| Rain | `CPUParticles3D`, 600 drops, 0.8 s lifetime, gravity 30, emitted **beyond the canopy** (z 9.3…14.1) so it never falls indoors | `level_g.gd` |
| Anomaly 15 footsteps | four positional footstep cues behind the player after they stop | `LevelLoop._footsteps_behind` |
| Anomaly 12 CCTV | camera yaw tracks the player | `LevelLoop._process` |
| Mirror (T14) | reflection delayed by 0.7 s using a transform history | `level_f1.gd` |
| Roll call | silhouettes fade in; invigilator appears; PA line sequence | `Story.start_rollcall` |
| Chase | stamina-free run, timer-driven stinger ticks, light decay | `Story._update_chase` |
| Monitor LED | blink while warned, solid while logged | `LevelG._process` |
| Mess silhouette | appears only while the count is wrong | `LevelG._process` |

## 4. Timing rules

- All motion is frame-rate independent (`_process(delta)`), including the walk cycle.
- No animation owns gameplay state; stopping an animation cannot break a trigger.
- `--speed=2` QA runs the same animations at double rate without changing logic durations.
- Animations never run during `Mode.VIEWING` except ambient ones (fans, rain, clocks).

## 5. Not shipped (documented, not promised)

- A skinned guard/student with an `AnimationPlayer` and a Mixamo-compatible skeleton. The segmented
  rig above already gives joint-level motion at zero skinning cost, which is the better trade for a
  40 MB phone download.
- Hand/finger animation for the register and roll-call panels is UI, not 3D.
