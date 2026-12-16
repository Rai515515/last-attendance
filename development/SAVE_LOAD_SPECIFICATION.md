# SAVE / LOAD SPECIFICATION — LAST-ATTENDANCE

The design keeps the original **checkpoint-based** model (`DESIGN_V2.md` §4 and §1.6). There is no unrestricted quicksave during play; the player can quit at any time and Continue from the last chapter checkpoint.

## 1. Files

| Path | Purpose | Format |
|---|---|---|
| `user://save.cfg` | Player name, settings, **checkpoint** (level, spawn, full story dictionary, inventory, timestamp) | `ConfigFile` (Godot) |
| `user://settings.cfg` | Hint mode (`auto` / `manual` / `off`) | `ConfigFile` |
| `user://settings.cfg` (audio section) | Audio volumes / mute, written by `AudioDirector` | `ConfigFile` |

`save.cfg` sections:

```
[player]      name = "ADA LOVELACE"
[settings]    look_sensitivity, invert_y, reduce_flicker
[checkpoint]  level = "b1"
              spawn = "from_f2"
              story = "{...JSON of GameState.s...}"
              inventory = "[\"note_03\",\"kavin_id\",...]"
              saved_at = "2026-12-09T..."
```

## 2. When a checkpoint is written

| Event | Level / spawn stored |
|---|---|
| T06 (session open, Chapter 2 starts) | `g` / `biometric` |
| T11 (loop complete) | `f1` / `loop_exit` |
| T17 (F2 reached, Chapter 3) | `f2` / `from_stair` |
| T21 (B1 reached, Chapter 4) | `b1` / `from_f2` |
| After every successful signature (T23) | current level / current spawn |
| T25 (PA call, Chapter 5 starts) | `g` / `pa_room` |
| T26 (roll call begins) | `f1` / `room101_ch5` |

Being caught in the Chapter 5 chase does **not** write a checkpoint; it reloads the existing `f1/room101_ch5` checkpoint and restarts the roll call. That is the designed “you cannot lose more than one attempt” rule.

## 3. What is saved

- `player_name` (sanitised, uppercase, ≤16 chars, letters/spaces only).
- The whole `GameState.s` dictionary, including:
  - chapter, map_state, time, objective;
  - `corridor_mode`, loop counters, fail streak/ramp;
  - note read/visible flags;
  - `evidence` and `signed` per person;
  - `register_taken`, `kavin_met`, `stair_up_loops`;
  - `cctv_double_seen`, `cctv_photo_taken`, `arjun_photo_taken` (legacy `photo_taken` is stored for old saves but read by nothing);
  - Ch4: `guard_met`, `generator_unlocked`, `torch_found`, `pa_room_visited`, `pa_double_seen`, `pa_own_voice`, `pa_call_done`;
  - Ch5: `chase_started/finished/caught`, `chase_speed`, `stair_b_open`, `rollcall`, `rollcall_active`, `proxy_given`, `ending`;
  - `seen` one-shot marks.
- The inventory array (item ids).
- Settings: sensitivity, invert-Y, reduce flicker.

## 4. Loading

`GameState.load_checkpoint()`:

1. `reset_run()` restores `DEFAULTS.duplicate(true)` (so every key a newer build expects exists).
2. Reads `checkpoint.story` JSON and merges it:
   - dictionaries (`evidence`, `signed`, `rollcall`, `seen`) are **deep-merged key by key**, so a save from an older build gains new keys without losing the old ones;
   - all other values replace the default;
   - integer counters are re-coerced to `int`, `chase_speed` to `float`.
3. Restores inventory.
4. Restores `checkpoint = {level, spawn, chapter}` and the player name.
5. Emits `inventory_changed`.
6. `Main` then calls `go(checkpoint.level, checkpoint.spawn)`.

`Continue` is shown on the title only when `has_checkpoint()` is true. `checkpoint_label()` reads the story JSON to show “Chapter N”.

## 5. Compatibility rules

- **Add-only defaults:** any new flag must be added to `DEFAULTS`; old saves then load with the default.
- **Dictionary deep-merge:** nested dictionaries must be merged, never replaced, or old saves would drop new sub-keys.
- **No condition may read legacy `photo_taken`.** The audit split it into `arjun_photo_taken` and `cctv_photo_taken`; `photo_taken` is retained only so old files parse.
- **Ending saves:** `ending` is stored, but the title always starts a new run or Continue; loading an ended save is not offered (the ending screen returns to the title). This prevents an ended state from being replayed as gameplay.
- **Corrupt save:** if `ConfigFile.load()` fails, `has_checkpoint()` is false and the title offers only New game. The game never crashes on a bad save.

## 6. Verification

- `--autotest=relaunch`: starts a run, reaches a checkpoint, relaunches the process, chooses Continue and asserts the level/checkpoint restore.
- `--autotest=full` checks the Chapter 1/2 autosaves.
- `--autotest=ch3` checks the Chapter 3 and 4 checkpoint labels.
- `--autotest=ch4` checks the Chapter 5 checkpoint (`g/pa_room`).
- `--autotest=ch5` checks the `f1/room101_ch5` caught-reload checkpoint.
- `--autotest=endings` starts every ending from a warp that passes through `reset_run()` + explicit flags, exercising the same merge path used by Continue.

## 7. Known limitations

- Only one checkpoint slot, by design.
- No mid-chapter manual save, by design.
- `saved_at` is diagnostic only; it is not shown in the UI.
