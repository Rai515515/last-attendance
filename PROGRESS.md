# PROGRESS

## 2026-12-14
- zram: on (zstd, 5.6G, prio 100) + 6G swap partition; no change needed. zram was full (5.6G used).
- Meshy Free: 100 credits + 30 daily check-in + 5 bonus; Lite model 10 + texture 10 per monster; free downloads limited to 10 Meshy 6 Lite models/month.
- 5 monsters generated and downloaded (5 of 10 downloads used, 45 credits left, nothing paid).

## Job peak RAM
| job | peak RAM | result |
|---|---|---|
| headless Blender cleanup + turntable, Roll-Caller (first run) | 626 MB | ok |
| same, other four monsters, one at a time | 449–577 MB | ok |
| re-renders with wider frame and two mesh fixes | 475–601 MB | ok |

Brave stayed open for these (owner: "run it anyway"). Results: art_source/cleaned/*.glb (10.4k–11.8k tris, albedo + normal at 1024), docs/art/monster_turntables.png. Awaiting owner approval; game models not yet replaced.

## 2026-12-14: monsters rigged, campus map, chases, jumpscares
- Rig/animate: `tools/art/rig_monster.py` (Mixamo auto-rig failed 3x). Peak RAM 543-582 MB.
- New level `campus` (side gate on the ground-floor forecourt): 96x80 m grid, ~4300 m2 floor, 21 lockers, 2 safe rooms, Backbencher (hunter), Drowned One (moves unwatched, 8 one-off scares).
- Headless: campus 17/17, entities 30/30, route1 12/12. NOT yet seen rendered; FPS and Android unknown.

- Evening: campus dressed, 5 story characters replaced, menu entry, builds. Details in HANDOFF.md.
