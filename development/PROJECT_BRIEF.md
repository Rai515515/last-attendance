# LAST-ATTENDANCE — Project Brief

**Product:** *The Last Attendance* — a first-person psychological-horror narrative game.
**Engine:** Godot 4.7.2 stable (verified: `/usr/bin/godot`, 4.7.2.stable.arch_linux.ed1daf0bf; the project also exports with the official 4.7.2 binary in `~/apps/godot/godot`).
**Project root:** `~/games/last-attendance/`
**Orientation:** Android phone first, desktop/web also supported (touch + keyboard/mouse).
**Source of truth for design:** `DESIGN_V2.md` (owner-authored, 26 Nov 2026), then the Phase 2/3 handoff and the implemented behaviour.

## One-sentence pitch

A second-year student walks back into their college at 11:38 PM for a forgotten practical-record notebook, and finds the building still running an old attendance session — one that has already recorded them, and that has never recorded anyone leaving.

## Tagline

> It records who is present. It never records who leaves.

## Design pillars

1. **Institutional horror, not a haunted school.** The threat is a rule, not a monster: every entry is an IN; leaving needs an OUT written by someone else. No combat, no jump-scare chain, no visible creature.
2. **Records and handwriting as dread.** Registers, attendance sheets, ID cards, access logs, CCTV, PA announcements. The horror is clerical and personal at once.
3. **Perception that cannot be trusted, data that can.** Corridors move only when unobserved; the map, clocks and CCTV may lie; the save file and the register never do.
4. **Two mechanics tied to the theme.** The Look Again corridor (notice what is wrong and turn back) and signing people out of the Departure Register (you can free others, never yourself).
5. **Restrained Indian-college realism.** Terrazzo floors, green dado paint, bench-desks, tube lights, ceiling fans, rain, a night guard, a biometric punch machine, a PA room. Horror through the ordinary.

## Player experience targets

- One complete run: 35–45 minutes.
- Six endings, each independently reachable, none accidental.
- Mobile: 30 FPS target on a 2020 mid-range Android phone; touch-first controls; subtitles always on; autosave per chapter and after each signature.
- No fail state that discards the run: the chase restarts from the Chapter 5 checkpoint; the corridor loop is a puzzle, not a death.

## Scope of the delivery mandate

Complete the original game: Chapters 1–5, all six endings (A–F), the secret Ending F route and its discoverability, save/load across chapters, full presentation (art/audio/UI), automated narrative and regression tests, local Linux/Web/Android builds, and the review packages for Codex and Claude.

## Non-goals

- No new mechanics invented outside the design.
- No replacement of the established art direction with generic assets.
- No resolution of the central ambiguity: the game must end without a definitive explanation of the building.
