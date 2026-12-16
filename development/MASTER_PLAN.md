# MASTER PLAN — LAST-ATTENDANCE

**As of:** 2026-12-10
**Purpose:** delivery roadmap from the stabilised narrative build (R0) to a complete asset-first, entity-driven release (R6+).
**Rule:** a phase is complete only when its exit criteria are met **and** the R0 regression suite still passes.

Status: **DONE** / **ACTIVE** / **NEXT** / **DEFERRED**.

> **Update 2026-12-12:** a production-expansion pass ran on top of R0–R5 (trim, shader v3, forecourt, authored props/characters, profiles). R1–R5 counts below describe the earlier tree; current state is `PROJECT_STATE.md`.

---

## Phase summary

| Phase | Name | Goal | Status |
|---|---|---|---|
| R0 | Stabilise | Finish Chapters 1–5 + endings A–F, fix photo/chase/loop defects, remove voice, full QA, builds, docs | **DONE** |
| R1 | Asset audit & pipeline | Know every asset, its licence and its replacement priority; define the Blender/import contract | **DONE** |
| R2 | Environment art pass | Upgrade the procedural shell with CC0 materials, relief, props and lighting (D-020) without changing layout | **DONE** |
| R3 | Character & entity art | Authored segmented figures, per-part procedural rig, idle/watch/walk/hand animation, entity presentation | **DONE** (unique skinned hero: INCOMPLETE) |
| R4 | Rule-based entities (Direction C) | Roll-Caller, Mess Count, Monitor, Warden, Invigilator, Proxy; fair detection/survival/recovery; automated tests | **DONE** |
| R5 | Audio, captions & accessibility | Sound-cue captions, subtitle size, contrast, reduced flicker; no speech | **DONE** |
| R6 | Release hardening | Device performance, store packaging, full regression, release audit | **IN PROGRESS** — desktop QA/builds done; Android/Web runtime + release signing BLOCKED/NOT TESTED |
| X | Ending G | Expansion content; explicitly **not** part of R0–R6 | **DEFERRED** |

---

## R0 — Stabilise (DONE)

**Objective:** a complete, testable game with all six canonical endings, no voice, and reproducible local builds.

**Delivered**

- Chapter 4: Records, guard, Departure Register, generator/torch/clipboard, service stair, PA/CCTV room, monitor, print, access log, playback, T25, MAP_4.
- Chapter 5: 101 roll call, hold-to-confirm "Present", silence route, timed chase, caught reload, Stair B, exit hub.
- Endings A–F with hub conditions re-checked; F is automatic at the hub when all four are signed and the player was silent.
- Photo split: `arjun_photo_taken` ≠ `cctv_photo_taken`; legacy `photo_taken` unread.
- Anomaly-10 guarantee bounded by the fail ramp.
- Chase mode/level fixes.
- Voice removal (runtime, data, UI, tools, assets).
- Draw-call reduction in the portico.
- QA: 118/118 full; all chapter/route/endings/hints/layout/touch/relaunch modes green.
- Builds: Linux, Web, Android debug.
- Documentation set.

**Exit criteria**

- [x] All six endings reachable through real game conditions.
- [x] Automated suites green.
- [x] Linux binary runs; Web + Android artifacts exist.
- [x] No spoken voice or voice assets in builds.
- [x] `development/` complete enough for external review.

**Residual risk:** Android/Web runtime and low-end phone performance are not device-tested (see `TECHNICAL_RISK_REGISTER.md`).

---

## R1 — Asset audit & pipeline (DONE)

**Objective:** replace ad-hoc asset growth with a controlled, licence-clean pipeline.

**Delivered (2026-12-11).** All deliverables are in place: `ASSET_MANIFEST.md` (118 shipped files,
per-pack rows, 20 derived maps), `ASSET_LICENSE_REGISTER.md` (source page per pack), `tools/licence_gate.py`
(runs inside `tools/build.sh`; 118 shipped, 0 unregistered, 0 broken refs, 0 voice),
`tools/asset_audit.py` (25 models, 30 textures, 0 problems), `tools/prepare_maps.sh`,
`--autotest=gallery` exists for contact sheets. The Blender contract below is the standard the shipped
props were prepared to; no asset exceeds its class budget.

**Deliverables**

1. `ASSET_MANIFEST.md` completed with every model, texture, font, audio file, material and their level usage.
2. `ASSET_LICENSE_REGISTER.md` completed with source URL, author, licence, attribution requirement, proof file.
3. Placeholder register: every procedural mesh/material that is still final art, with priority (P0 hero, P1 mid, P2 background).
4. Blender import contract:
   - 1 unit = 1 m; +Z up in Blender, -Z forward in Godot.
   - Feet/pivot at origin, collision proxies named, lightmap UV2 present, no n-gons on hero assets.
   - Triangle budgets per class: hero prop ≤ 8k, corridor module ≤ 4k, background ≤ 1k.
   - Texture budget: 512 px default, 1024 px hero, ORM packed, no 4k.
5. Licence gate in `tools/`: a check that fails the build if a model/texture has no register entry.
6. Screenshot gallery (`--autotest=gallery`) refreshed as the asset contact sheet.

**Exit criteria**

- 100 % of shipped assets have a register row and a compatible licence.
- No asset over budget; no unlicensed source.
- R0 suite green after the audit.

## R2 — Environment art pass (DONE — D-020)

**Deviation (D-020).** The original plan was to replace the procedural architecture with imported
modular environments. On inspection that would have cost draw calls, coherence and the baked-light
pipeline the Compatibility renderer depends on. The delivered pass keeps the shell and upgrades it:
world-projected CC0 normal/roughness maps, relief/specular terms, painted skirting/ceiling detail,
`LIGHT_GAIN` 1.35, filmic exposure 1.12/white 1.4, glow, fog 0.014, ambient 0.62, detail props in
every chapter, batched glass/mullions/rails/door-pulls, a real guard-cabin window and rain moved
outside the canopy. Evidence: `--autotest=look` 11 views, portico 297 calls / 56,976 tris.

**Objective:** make the six levels read as a real Indian arts & science college at night.

**Work**

- Modular corridor/stair/classroom kit from licensed CC0 packs (Poly Haven, Quaternius, Kenney) or Blender-built modules.
- Real terrazzo, green dado, plaster, tiles, steel, wood; consistent texel density; baked lighting preserved.
- Portico/front glass/guard cabin as the hero shot; 101, PA room and basement as set pieces.
- Rain, wet ground, tube-light pools, ceiling fans, notice boards, canteen shutters.
- Remove or hide procedural geometry that cannot meet the bar.
- Do not move interactables, spawns, blockers or volumes without updating the level contract and tests.

**Exit criteria**

- Screenshot gallery approved against DESIGN_V2 §12 art direction.
- Draw calls ≤ 300 and triangles ≤ 150k on every tested viewpoint.
- Collision/navigation identical to R0; all route bots green.

## R3 — Character & entity art (DONE)

**Objective:** characters that support the rule horror without becoming monsters.

**Delivered (2026-12-11).** Inspiration for the roster stays as written, but the delivered rig is the
authored segmented figure: every shipped GLB has joint-origin part nodes, so `idle_figure.gd` animates
the parts directly (breathing, scan, player-tracking head, writing hand, walk cycle) with no skinning.
Recolourable material groups are preserved. See D-025 and `ANIMATION_REGISTER.md`. A skinned hero
character remains an optional art upgrade, not a functional gap.

**Work**

- Guard, Kavin, Arjun/Priya/Karthik/Kavin doubles, seated students, roll-call silhouettes.
- Licensed rigs (Mixamo-compatible) or Blender rigs; idle, walk, sit, turn, guard-write, roll-call beckon.
- Recolourable materials (`skin`, `cloth_top`, `cloth_bottom`, `hair`, `shoes`) preserved or extended.
- Face/eye treatment stays restrained and ambiguous.

**Exit criteria**

- No T-pose, no foot sliding in the tested routes.
- Character draw/material budget respected.
- Narrative tests for Kavin, guard and doubles still pass.

## R4 — Rule-based entities (Direction C) (DONE)

**Objective:** make the building's rules tangible without turning the game into a monster chase.

**Entities**

| Entity | Rule | Detection | Survival | Recovery |
|---|---|---|---|---|
| Roll-Caller | Calls names in order; answering as someone else is a violation | Name/response mismatch, silence timing | Stay silent for yourself, answer proxies only when allowed | Checkpoint reload, re-run roll call |
| Mess Count | Counts bodies/objects in a room; a wrong count opens a consequence | Discrepancy between expected and observed | Avoid leaving/adding objects, restore the count | Reset the room state at loop/checkpoint |
| Monitor | Watches a cone/screen; movement in view is logged | Line of sight + motion | Break line of sight, use cover, wait for sweep | Checkpoint reload / screen reset |
| Warden | Patrols a route; being seen out of place is an infraction | Patrol path + light cone + noise | Timing, hiding, not sprinting on wet floor | Warning → relocation, not a fail |
| Invigilator | Enforces silence/attendance in 101 | Noise, absence, wrong seat | Sit, stay silent, present the right record | Re-seat / re-run scene |
| Proxy | Answers for an absent student | Signature/name ownership | Only sign those you can justify | Register correction, ending eligibility changes |

**Fairness rules**

- Every detection has a visible/audible tell before consequence.
- No instant death; consequences are record changes, relocation, or checkpoint reload.
- Recovery is always possible from a checkpoint and is stated in the objective text.
- Entities do not resolve the central ambiguity and are never explained as ghosts.

**Delivered (2026-12-11).** All six entities are implemented (`scripts/entities/`), with the scene/Story
ownership split recorded as D-021 and the fair-consequence contract as D-022. `--autotest=entities`
runs 27 checks and asserts tell-before-consequence for every entity; docs `ENTITY_DESIGN.md` and
`ENTITY_AI_SPECIFICATION.md` are current.

**Tests**

- Unit-style state tests per entity (detected / not detected / recovery).
- Route bots that deliberately violate each rule and assert a recoverable outcome.
- No entity can soft-lock a chapter; timeouts are bounded.

**Exit criteria**

- All six entities implemented and covered.
- No new fail state discards progress.
- R0 suite green.

## R5 — Audio, captions & accessibility (DONE)

**Objective:** a subtitle-first, captioned, options-complete release.

**Delivered (2026-12-11).** Sound captions for 16 salient cues, subtitle size Small/Medium/Large
(31/34/41 px), high-contrast backing, reduced flicker (3 → 1) and reduced-motion-friendly fade
handling; captions auto-place above the live subtitle. Settings persist in `user://save.cfg`.
`--autotest=access` 17/17. Details in D-026 and `AUDIO_ASSET_REGISTER.md` §7.

- Subtitle timing/size, speaker colours, background legibility.
- Captions for non-speech cues (`[tube light flickers]`, `[PA clicks]`, `[lock engages]`, `[chair creaks]`).
- No speech, no TTS, no voice bus output.
- Options: mute, Music, SFX, subtitle size, contrast, reduced motion, hints mode.
- Haptics (touch) optional; never required.

**Exit criteria**

- Every story-critical sound has a caption or a visual equivalent.
- No spoken audio in any build.
- Options persist and reload.

## R6 — Release hardening (IN PROGRESS)

**Delivered so far (2026-12-11).** Linux/Web/Android debug artifacts rebuilt from the final tree with
the licence gate and asset audit enforced first; `strings` finds 0 `audio/voice` in all three; full
suite and all targeted modes green. **Outstanding:** the device/browser matrices and release signing
below.

- Android device matrix (low/mid/high), 30 FPS target, thermal check.
- Web: Chrome/Firefox/Safari, audio unlock, touch, fullscreen, save persistence.
- Store packaging, icon/splash, privacy manifest if required.
- Final regression (full, ch3, ch4, ch5, endings, all routes, hints, layout, touch, relaunch, monkey).
- Release audit package signed off.

**Exit criteria**

- All target platforms pass on real devices.
- No P0/P1 defects open.
- Builds reproducible from the tagged tree.

---

## Dependency order

```
R0 ──▶ R1 ──▶ R2 ──┬─▶ R3 ──▶ R4 ──▶ R5 ──▶ R6
                   └─▶ (assets feed R3/R4)
```

R1 can start immediately. R2 and R3 may overlap once the pipeline is fixed. R4 depends on R3 only for presentation; its logic tests can start earlier.

## Guardrails

- No purchases, no GitHub/Vercel, no external publishing.
- No Git-history changes.
- No voice generation or reintroduction.
- No Ending G in R0–R6.
- Every phase must leave the game playable and the R0 suite green.
