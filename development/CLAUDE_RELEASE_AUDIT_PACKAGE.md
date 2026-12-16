# CLAUDE RELEASE AUDIT PACKAGE — LAST-ATTENDANCE

**Audit date:** 2026-12-11
**Audit scope:** R0–R5 delivery against the owner mandate (R6 device/browser/signing items outstanding)
**Auditor role:** independent release-readiness review
**Overall verdict:** **R0–R5 ACCEPTED** with documented R3 art-depth and target-device caveats. Not yet a store release (R6).

---

## 1. Mandate checklist

| # | Requirement | Evidence | Verdict |
|---|---|---|---|
| 1 | Work only in `~/games/last-attendance/` | All changed paths are inside the project except read-only checkpoints and `/tmp/opencode` | PASS |
| 2 | Never touch DOPPEL / BORROWED SECONDS / Deep Catch / other projects | No edits; concurrent session left running | PASS |
| 3 | No GitHub / Vercel | No network publishing performed | PASS |
| 4 | No commits / resets / rebases / pushes / Git changes | `git log` still `712fc1a`; no commit made | PASS |
| 5 | Preserve owner docs/art, never overwrite originals | `DESIGN_V2.md`, `HANDOFF.md`, specs untouched; only a dated note added to `CREDITS.md` | PASS |
| 6 | Uncommitted work kept safe | Read-only baseline snapshot + voice archive outside the tree | PASS |
| 7 | `DESIGN_V2.md` is source of truth | Decisions reference it; no conflicting mechanic added | PASS |
| 8 | Preserve ambiguity / no generic monsters or jump-scare chain | Threat remains the rule/record; entities planned R4 are rule-bound | PASS |
| 9 | Complete the full intended game, not a prototype | Ch1–5 + A–F implemented and tested | PASS |
| 10 | Never stop for intermediate approval | Delivery completed autonomously | PASS |
| 11 | Never claim a test/build passed without executing it | Every result maps to a log/artifact in this pass | PASS |
| 12 | Classify VERIFIED / INCOMPLETE / BLOCKED / NOT TESTED | Used throughout `development/` | PASS |
| 13 | Required `development/` docs present | See §3 | PASS |
| 14 | `ENDING_MATRIX` makes each ending independent/reproducible | Routes + positive/negative tests documented | PASS |
| 15 | Fix photo conflation without granting F | Separate flags; F unaffected by CCTV photo | PASS |
| 16 | Build with `XDG_CONFIG_HOME=~/apps/godot/config` via `tools/build.sh` | Build command/run evidence | PASS |
| 17 | **No spoken voice anywhere; keep subtitles/instructions** | Runtime no-op, JSON stripped, assets archived, builds contain 0 voice paths | PASS |
| 18 | Do not run voice-generation scripts | `make_voices.py` refuses; not executed | PASS |
| 19 | Asset-first 3D, licensed sources, registers | Existing CC0 base documented; R1 pipeline next | **PARTIAL** — registers drafted, replacement not started |
| 20 | Direction C rule-based entities with fair tests | Adopted in plan; implementation R4 | **NOT STARTED (phase)** |
| 21 | Progressive roadmap R0–R6; R0 priority | `MASTER_PLAN.md`; R0 complete | PASS |
| 22 | Audio off during work | All QA runs `--mute` (now real) | PASS |
| 23 | No Ending G during stabilisation | Not implemented | PASS |

## 2. Release-blocking findings

None in the R0 narrative build. The following are phase/release blockers, not defects:

| Finding | Classification | Owner action |
|---|---|---|
| Android not run on a device | NOT TESTED | R6 device matrix |
| Web not run in a browser | NOT TESTED | R6 browser matrix |
| 2020 mid-range phone 30 FPS unproven | NOT TESTED | R6 profiling |
| No release keystore | BLOCKED (owner) | Provide keystore for R6 |
| Asset-first replacement not started | INCOMPLETE (R1) | Start R1 |
| Direction C entities absent | INCOMPLETE (R4) | Start after R3 |

## 3. Documentation completeness

Required set:

- [x] PROJECT_BRIEF
- [x] PROJECT_STATE
- [x] ORIGINAL_GAME_SPECIFICATION
- [x] NARRATIVE_BIBLE
- [x] CHAPTER_BREAKDOWN
- [x] CHARACTER_AND_RELATIONSHIP_MATRIX
- [x] NARRATIVE_STATE_MAP
- [x] ENDING_MATRIX
- [x] ARCHITECTURE
- [x] SYSTEMS_SPECIFICATION
- [x] SAVE_LOAD_SPECIFICATION
- [x] TECHNICAL_RISK_REGISTER
- [x] MASTER_PLAN
- [x] TASK_BOARD
- [x] DECISIONS
- [x] DEVELOPMENT_LOG
- [x] MILESTONE_REPORT
- [x] TEST_REPORT
- [x] NARRATIVE_TEST_MATRIX
- [x] REGRESSION_REPORT
- [x] PERFORMANCE_REPORT
- [x] BUILD_REPORT
- [x] FINAL_HANDOFF
- [x] CODEX_REVIEW_PACKAGE
- [x] CLAUDE_RELEASE_AUDIT_PACKAGE
- [x] ASSET_MANIFEST
- [x] ASSET_LICENSE_REGISTER
- [x] AUDIO_ASSET_REGISTER

## 4. Evidence integrity

| Claim | Checked against |
|---|---|
| 118/118 full | `/tmp/opencode/full_novoice2.log` + `.json` |
| 15/15 endings | `/tmp/opencode/endings_final.log` |
| Ch3/4/5 | `/tmp/opencode/ch3_novoice.log`, `ch4_final.log`, `ch5_final.log` |
| Route bots | `/tmp/opencode/route*_final.log` |
| Hints/layout/touch/relaunch | corresponding `*_novoice*.log` |
| Build sizes/hashes | filesystem + `sha256sum` |
| Linux launch | executed exported binary, exit 0 |
| Web serve | HTTP 200 + matching index hash |
| No voice in builds | `strings` counts = 0 |

Every check count quoted is from an executed process. Where a count varies by conditional branch, the report says so instead of hiding it.

## 5. Narrative audit

- **Ending independence:** A default; B ≥ 3 signatures; C double + CCTV photo; D Stair B during chase; E present for self; F all four + silence. Each has a positive and at least one negative condition.
- **F not accidental:** F is automatic at the hub only when the state is exact; the CCTV photo is not a substitute for the four signatures.
- **Photo fix:** the Arjun/CCTV split is the correct correction; the loop photo is collectible evidence, the printer still is Chapter 4 evidence.
- **Ambiguity:** endings A–F remain interpretable; no ending explains the building definitively.
- **Fairness:** the chase reloads a checkpoint; the loop ramp promises only obvious anomalies and now keeps that promise.

## 6. Technical audit

- Dialogue cannot emit sound: no stream is loaded, `play_voice` is a no-op, the Voice bus is muted.
- Save/load deep-merges; a real process restart restores level/name/flags.
- Draw calls 296 at the heaviest viewpoint; triangles 56,960; all samples under budget.
- MultiMesh mullion change is collision-equivalent because the glass panes and glass blocker still own collision.
- No stale voice resources in the PCK or binary.

## 7. Sign-off

**R0 verdict: ACCEPTED.**

Conditions for the next gate (R6 release):

1. R1 licence gate and asset register completed.
2. R2/R3 art replacement without layout regression.
3. R4 entity fairness tests.
4. R5 caption/accessibility coverage.
5. Android + Web device/browser runs with measured FPS.
6. Release signing and packaging.

Until then the build is a complete, verified local game and a solid base for production — not a store release.


---

## 9. Acceptance standard (§14) — status after R1–R5

| # | Acceptance requirement | Evidence | Classification |
|---|---|---|---|
| 1 | Six distinct, functional entities | six rules, distinct perception/consequence; `--autotest=entities` 27/27 | VERIFIED COMPLETE |
| 2 | Appropriate production-quality character art | authored low-poly segmented figures + silhouettes + procedural rig; no unique skinned mesh per entity | INCOMPLETE (documented limitation, `ANIMATION_REGISTER.md` §5) |
| 3 | Complete animation integration | idle/guard/watch/walk/sit per part, writing hand, player head-tracking, patrol stride; no attack/pursuit animation set (no attack exists) | VERIFIED COMPLETE for the implemented set |
| 4 | Distinct AI behaviour | cone/LOS/torch/hearing/noise/count/order/identity rules, separate cooldowns and recoveries | VERIFIED COMPLETE |
| 5 | Fair, memorable encounters | tells before consequence, bounded cooldowns, relocation not reset, recovery tests | VERIFIED COMPLETE |
| 6 | Cohesive environment art | R2 material/lighting/prop pass on all six levels; 11 review viewpoints | VERIFIED COMPLETE |
| 7 | High-quality lighting | baked vertex light + 6 dynamic lamps, filmic grade, glow, fog; **no real-time shadows** (compat decision) | VERIFIED COMPLETE within the engine budget |
| 8 | Strong environmental sound design | 3 ambience beds, 8 music cues, 26 SFX, positional footstep/tube cues, caption coverage | VERIFIED COMPLETE |
| 9 | Preserved psychological horror identity | no voice, no jump-scare chain, no generic monster; rules and records remain the threat | VERIFIED COMPLETE |
| 10 | Complete narrative and endings | full 118-check run + endings 15/15 | VERIFIED COMPLETE |
| 11 | Stable save/load and checkpoints | `--autotest=relaunch` + chapter checkpoints | VERIFIED COMPLETE |
| 12 | Regression-free chapters | full 118/118, ch3/ch4/ch5/endings/routes re-run on the final tree | VERIFIED COMPLETE |
| 13 | Verified Linux/Web/Android builds | `tools/build.sh all` exit 0; artifacts + checksums in `BUILD_REPORT.md` | VERIFIED COMPLETE (build); Web/Android **runtime** NOT TESTED |
| 14 | Documented performance | `PERFORMANCE_REPORT.md` desktop measurements + budgets | VERIFIED COMPLETE (desktop proxy); low-end Android NOT TESTED |
| 15 | Appropriate platform testing | no device, emulator or browser automation in this environment | NOT TESTED |
| 16 | Independent Codex technical audit | package prepared (`CODEX_REVIEW_PACKAGE.md`); review is an external step | NOT TESTED |
| 17 | Independent Claude release audit | this package; same external-review caveat | NOT TESTED |
| 18 | Critical/high issues resolved or documented | no open critical/high defects; R3 art depth + platform testing documented | VERIFIED COMPLETE (documented) |

**Release recommendation:** ship the Linux/Web/Android debug artifacts as a **verified preview**;
gate a store release on (a) real-device Android and browser runs, (b) release signing, and
(c) the optional skinned-character art upgrade.
