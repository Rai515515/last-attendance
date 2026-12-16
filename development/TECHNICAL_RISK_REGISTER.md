# TECHNICAL RISK REGISTER — LAST-ATTENDANCE

**Date:** 2026-12-10
**Scoring:** likelihood (1 low – 5 high) × impact (1 low – 5 high). Score ≥ 12 needs an owner action before release.

| ID | Category | Risk | L | I | Score | Mitigation | Status |
|---|---|---|---:|---:|---:|---|---|
| TR-01 | Device | 2020 mid-range Android cannot hold 30 FPS with alpha glass, rain and dynamic lights | 4 | 4 | 16 | Draw-call batching (done), baked light, resolution scale, particle budget; device matrix in R6 | OPEN / NOT TESTED |
| TR-02 | Web | iOS/Safari Web Audio unlock or WebGL context loss | 3 | 4 | 12 | Existing focus/visibility pause and audio resume; needs real Safari run | OPEN / NOT TESTED |
| TR-03 | Web | Large WASM (37.7 MiB) slow first load on mobile data | 3 | 3 | 9 | Brotli/gzip at host, loading UI; hosting not part of this mandate | OPEN |
| TR-04 | Assets | Unlicensed or unregistered asset reaches a build | 2 | 5 | 10 | `ASSET_LICENSE_REGISTER.md`; licence gate planned R1 | MITIGATING |
| TR-05 | Assets | CC0 pack replacement changes collision/layout and breaks routes | 3 | 4 | 12 | Keep layout contract; run full + route bots after every swap | PLANNED R2 |
| TR-06 | Narrative | A later change re-grants Ending F from the CCTV photo | 2 | 5 | 10 | Separate flags, hub re-check, endings negative tests | CONTROLLED |
| TR-07 | Narrative | Forced Arjun photo makes the fail-ramp loop unfair again | 3 | 3 | 9 | Ramp guard (D-019) + route4 timing bound | CONTROLLED |
| TR-08 | Narrative | Chase soft-locks because mode/level changes stop the timer | 2 | 5 | 10 | `finish_rollcall` restores PLAY; ch5 caught/reload test | CONTROLLED |
| TR-09 | Save | New fields break old saves or Continue | 2 | 4 | 8 | Deep-merge loader, legacy fields retained, relaunch test | CONTROLLED |
| TR-10 | Voice | A future contributor reintroduces TTS or plays archived clips | 2 | 3 | 6 | No-op `play_voice`, muted bus, script refuses, register + decisions | CONTROLLED |
| TR-11 | Perf | Portico draw calls creep back over 300 with new set dressing | 3 | 3 | 9 | Budget check in full; batching pattern documented | MONITORED |
| TR-12 | Perf | Worst frame 147 ms hitch at transitions | 3 | 2 | 6 | Preload/async scene transitions in R2 | OPEN |
| TR-13 | QA | Check counts vary by conditional branch, causing confusion | 3 | 1 | 3 | Documented; pass/fail is the contract | ACCEPTED |
| TR-14 | QA | Autotest needs a display; CI headless cannot run visuals | 3 | 2 | 6 | Documented; headless parse/boot only; Xvfb possible later | ACCEPTED |
| TR-15 | Data | JSON rewrite of dialogue could lose a line or speaker | 1 | 4 | 4 | Re-parsed, 79 events intact, full dialogue checks | CONTROLLED |
| TR-16 | Scope | R4 entities become monsters or unfair instant-fail rules | 3 | 4 | 12 | Direction C fairness contract; tell → consequence → recovery; tests | PLANNED R4 |
| TR-17 | Scope | Ending G implemented during stabilisation | 1 | 3 | 3 | Explicitly deferred in plan/board/decisions | CONTROLLED |
| TR-18 | Build | Android signing/keystore unavailable for release | 3 | 4 | 12 | Debug APK verified; release keystore is an owner/R6 dependency | BLOCKED (owner) |
| TR-19 | Build | Web export includes stale removed assets | 2 | 3 | 6 | `strings` check for `audio/voice`; clean rebuild | CONTROLLED |
| TR-20 | Environment | Another session/process changes shared Godot config or saves | 2 | 2 | 4 | Isolated `XDG_CONFIG_HOME`, no foreign process touched | ACCEPTED |
| TR-21 | Narrative | Player misses the Arjun photo and cannot reach F | 3 | 2 | 6 | Forced exposures while coping; F is secret/optional; register/silence route communicated in-world | ACCEPTED |
| TR-22 | Accessibility | Subtitle-only players miss audio-only cues | 2 | 4 | 8 | Caption pass planned R5; critical cues already have visual feedback | PLANNED R5 |
| TR-23 | Documentation | Docs drift from code after R1–R4 | 4 | 3 | 12 | Same-pass documentation rule; review packages list source anchors | OPEN |
| TR-24 | Legal | Poly Haven/ambientCG attribution requirements misunderstood | 1 | 4 | 4 | Both are CC0; register records source URL and proof | CONTROLLED |

## Release blockers (must close before R6 sign-off)

- TR-01 device performance.
- TR-02 Web Safari runtime.
- TR-04 licence gate.
- TR-16 entity fairness.
- TR-18 release signing.
- TR-22 caption coverage.

## Risk review cadence

Re-score at the end of every phase. A risk with score ≥ 12 must have a named mitigation in `MASTER_PLAN.md` before the phase can be marked complete.
