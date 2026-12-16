# REGRESSION REPORT — LAST-ATTENDANCE

**Period:** 2026-12-08 → 2026-12-11 (R0 stabilisation, then R1–R5 production)
**Baseline:** Git `712fc1a`, historical full suite 118/118
**Final:** full 118/118 on the R1–R5 tree; all targeted modes with executed evidence green
**Net regressions shipped:** **0**

> **Update 2026-12-12:** subsequent production-expansion runs kept `full` at 118/118, `entities` at 30/30, `access` at 18/18 and `look` at 19/19 (18 views). See `PERFORMANCE_REPORT.md` and `VISUAL_QUALITY_REPORT.md`.

---

## 1. Final regression matrix

| Suite | Final | Status |
|---|---:|---|
| full | 118/118 | PASS |
| ch3 | 28/28 | PASS |
| ch4 | 23/23 | PASS |
| ch5 | 17/17 | PASS |
| endings | 15/15 | PASS |
| route1 | 12/12 | PASS |
| route3 | 11/11 | PASS |
| route4 | 13/13 | PASS |
| route5 | 11/11 | PASS |
| route6 | 40/40 | PASS |
| route7 | 38/38 | PASS |
| hints | 20/20 | PASS |
| layout | 23/23 | PASS |
| touch | 21/21 | PASS |
| relaunch (`--expect_level=b1 "--expect=WARP TESTER"`) | 4/4 | PASS |
| entities (R4) | 27/27 | PASS |
| access (R5) | 17/17 | PASS |
| look (R2, 11 views in budget) | 11/11 | PASS |
| bake (six levels) | 6/6 | PASS |

## 2. Failures found during the pass and their resolution

### R-01 — `--autotest=layout`: 2 failures (defaults / Mute all)
**Symptom.** `defaults: Music 70, SFX 80...` failed although the dict printed correctly; `Mute all mutes Master` failed.
**Cause.** `--mute` set `AudioDirector.mute_all = true` without applying the Master mute. The panel opened with `mute_check.button_pressed = true`; assigning `true` again emitted no `toggled`, so Master was never muted. The defaults check correctly saw `mute_all == true`.
**Fix.** `--mute` now calls `set_mute_all(true, false)`. The layout test clears the temporary mute before asserting user defaults, then restores state.
**Result.** layout 22/22.

### R-02 — `--autotest=touch`: 9 failures
**Symptom.** Touch HUD invisible; joystick, look, interact, bag, pause all failed.
**Cause.** The mode was launched without `--touch`; `GameState.touch_enabled()` was false. Not a game regression.
**Fix.** Run with `--autotest=touch --touch`.
**Result.** touch 21/21.

### R-03 — `--autotest=relaunch`: 1 failure (name)
**Symptom.** Expected name `TESTER`, actual `WARP TESTER`.
**Cause.** The preceding `ch4` run uses the warp fixture name. The test accepts `--expect`.
**Fix.** Run with `"--expect=WARP TESTER"` and `--expect_level=g`.
**Result.** relaunch 4/4.

### R-04 — `--autotest=hints`: 2 failures
**Symptom.** A hint prompt appeared during the "no prompt during a chase" wait, and the manual hint reported step `in_101` instead of `to_101`.
**Cause.** The test set `story.chase_active = true` with the real `chase_t` still at 0. The production chase caught the player, fired `CHASE_CAUGHT`, and teleported to `f1/room101_ch5`.
**Fix.** Test-only: set `chase_t` and `chase_tick` to 100000 while observing. Production chase logic untouched.
**Result.** hints 20/20.

### R-05 — `--autotest=route4`: 1 failure (loop time)
**Symptom.** Weak spotter needed 80 passes / 571 s in the loop; the check requires < 480 s.
**Cause.** The forced Arjun-photo anomaly (tier "medium") was injected every third pass even after `loop_ramp` was on. The ramp promises only obvious anomalies to struggling players; the medium photo kept resetting progress and fail streaks.
**Fix.** Force anomaly 10 only while `loop_ramp == false`. This preserves the guarantee for coping players and honours the ramp contract.
**Result.** 25 passes / 180 s, route4 13/13. Recorded as `DECISIONS.md` D-019.

### R-06 — `--autotest=full`: 1 failure (portico draw calls)
**Symptom.** 57,316 triangles, 303 draw calls vs the 300 draw-call budget.
**Cause.** Eight identical steel mullions were eight separate `MeshInstance3D` draw calls.
**Fix.** One `MultiMeshInstance3D` with eight instances (one draw call); glass panes/blockers retain collision.
**Result.** 296 draw calls / 56,960 triangles; full 118/118.

### R-07 — `--autotest=relaunch`: 2 failures on the first R6 invocation
**Symptom.** Run without arguments, the mode defaulted to `expect_level=f1` / `expect=TESTER`; the
checkpoint on disk was `b1` / `WARP TESTER`, so "Continue loads the checkpoint level" and "restores
the name" failed.
**Cause.** Harness invocation, not a game regression: the checkpoint contents depend on which chapter
run last saved. The mode is parameterised for exactly this reason.
**Fix.** Re-ran with `--expect_level=b1 "--expect=WARP TESTER"` → 4/4. Documented in `TEST_REPORT.md`.
**Result.** relaunch 4/4.

## 3. Changes that could have regressed narrative (and did not)

| Change | Risk | Evidence |
|---|---|---|
| Voice playback removed | Dialogue timing/queue changes could desync triggers | full 118/118; all chapters green |
| `audio` keys stripped from JSON | Malformed JSON or lost lines | JSON re-parsed; 79 events intact; full dialogue checks pass |
| Voice bus muted / ducking removed | Music/SFX balance or tests relying on ducking | full bus-peak check passes; layout slider checks pass |
| Forced photo bounded by ramp | Ending F evidence could become unreachable | endings 15/15; ch4 photo flags; loop photo test |
| Chase level-entry change | Escaping G or soft-lock | ch5 caught/reload + Stair B D + endings |
| Roll-call mode restore | Chase timer freeze | ch5 green |
| Mullion MultiMesh | Collision gap at the front glass | full portico movement/turnstile route green |
| Per-part rig rewrite (`idle_figure.gd`) | Character transforms / warden facing | entities 27/27 (warden patrol/torch), full movement routes |
| Cabin rebuild (`shell_boxes`, glazed window) | Blocked entry, portico budget | portico 297 look calls, guard-cabin view 44 calls, full route green |
| Rain emitter move | Rain missing at the front, indoor rain | look portico/guard-cabin/lobby shots reviewed |
| New accessibility defaults | Dialogue unreadable or covered | access 17/17, layout 23/23 |
| New entity flags in `GameState` | Save/load or chapter logic drift | full 118/118, ch3/ch4/ch5/endings/routes green |

## 4. Save/load compatibility

- `GameState.load` deep-merges defaults, so saves written before the new Chapter 4/5 and photo fields load without error.
- The legacy `photo_taken` field is retained but read by nothing, preventing old saves from granting the wrong ending.
- `user://settings.cfg` still loads old `voice=` values harmlessly (ignored); new saves omit the key.
- Relaunch test proves a real process restart restores level, name and flags.

## 5. Known non-regressions / accepted differences

- Check counts can differ by 1 between runs when a conditional viewer/route branch is taken. Pass/fail is the contract.
- `route1` reported 11 checks in one run and 12 in the next; both 0 failed.
- `ch4` similarly reported 22 then 23; both 0 failed.
- `layout` gained a check when the accessibility rows were added (22 → 23); 0 failed.
- The full suite's portico perf sample varies with spawn/camera framing (296–298 calls, 49.9k–57.0k
  triangles). Both are inside the budget; the `look` harness fixes the viewpoint for comparisons.
- Audio is intentionally silent in QA (`--mute`); bus peaks are still measured per bus.

## 6. Conclusion

No known regression remains open. Every failure encountered in this pass is either fixed in production code (layout mute, loop fairness, draw calls) or was a harness invocation/setup error (touch flag, relaunch name, hints chase timers), documented above so the next reviewer can reproduce the correct command.
