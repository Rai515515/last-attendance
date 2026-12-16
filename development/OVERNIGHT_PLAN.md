# Overnight plan (2026-12-14 night)

Order. Each step: build, test headless, look at screenshots, commit locally. Never push, never delete (archive).

1. [x] Screenshots + FPS of campus in a window (needs >= 1.5 GB available). Fix what looks broken.
2. [x] Campus look: zone props (existing models + Poly Haven CC0 from art_source/downloads), signs, doors, grime; readable lighting.
3. [x] Horror feel: breathing/heartbeat/footsteps per monster with direction subtitles, chase music, camera effects, vignette.
4. [x] Game loop in campus: objective (collect register pages, open the way out), ending, pause/death flow, touch controls check.
5. [x] AI polish: director calm period, no spawn camping, door/corner behaviour, stuck detection; monkey/soak test.
6. [x] The other five monsters: rig with tools/art/rig_monster.py, check, use in campus/levels where they fit.
7. [x] Unified look (grain, crushed blacks, palette) + perf pass (<=150k tris, <=6 lights).
8. [ ] All autotests green, web export + Android build attempt, HANDOFF.md with open licence questions.

Limits: no spending, no accounts, no pushing to the web link. "Production ready" cannot be certified without the owner playing it on a real phone.
