extends Node
class_name Hints
## Stuck-player hints. A child of Main.
## - The current story step is worked out from the story flags (current_step()); each step has two hint lines in
##   data/dialogue/hints.json: hint_<step>_1 (a vague nudge) and hint_<step>_2 (clear directions). They are the
##   protagonist's own thoughts and play through Dialogue, so they show as the usual italic subtitle.
## - Auto mode: after IDLE_LIMIT seconds without progress, a small fading prompt appears at the bottom of the screen
##   ("Stuck? Tap for a hint" / "Press H for a hint"). The clock only runs during free play: never during dialogue,
##   a viewer (notes, register...), menus, level fades, the name register or a chase.
## - Progress = any story trigger, a new objective, a level change or a new step: each resets the clock.
## - request(): 1st request on a step gives level 1, every later one level 2. Pause menu "Hint" and H / the prompt.
## - Setting (Audio & hints panel, user://settings.cfg): GameState.hint_mode = "auto" / "manual" / "off".

const IDLE_LIMIT := 90.0
const PROMPT_SECONDS := 10.0

var main: Node
var idle := 0.0
var step := ""
var level := 0                      # highest hint level already given on this step
var prompted := false               # the prompt was shown for this stretch of no progress
var given: Array = []               # [step, level] of every hint shown (tests)

var _fired_n := -1
var _objective := ""
var _level_node: Node = null


## The story step the player is on, from the flags (DESIGN_V2 §8 order).
func current_step() -> String:
	var s := GameState.s
	var lv: Level = main.level
	var lid: String = lv.level_id if lv != null else ""
	if not s.name_written:
		return "register"
	if not s.register_read:
		return "in_101" if lid == "f1" and lv.player_volumes.has("room101") else "to_101"
	if not s.blackout_done:
		return "leave_101"
	if not s.session_open:
		return "punch_out"
	if not s.loop_done:
		if s.note_02_back_read and not s.bag_checked:
			return "bag"
		return "loop" if lid == "loop" else "to_loop"
	if not s.kavin_met:
		return "stairs"
	if int(s.map_state) < 2:
		return "keep_down"
	if not s.evidence.kavin:
		return "room_204"
	if int(s.map_state) < 3:
		return "f2_down"
	return "b1"


## True while the stuck clock must not run (and the prompt must not appear).
func blocked() -> bool:
	# int(main.mode) != 0: not Mode.PLAY (menus, viewer, inventory, pause)
	if main.level != null and main.level.level_id == "campus":
		return true
	return int(main.mode) != 0 or main.transitioning or Dialogue.busy or main.ui.name_register_open() \
			or main.ui.is_viewer_open() or main.story.chase_active


func reset() -> void:
	idle = 0.0
	prompted = false
	main.ui.hide_hint_prompt()


func _process(delta: float) -> void:
	if main == null or main.level == null:
		return
	# progress events: a new step, story trigger, objective or level
	var st := current_step()
	if st != step:
		step = st
		level = 0
		reset()
	if main.story.fired.size() != _fired_n or GameState.s.objective != _objective or main.level != _level_node:
		_fired_n = main.story.fired.size()
		_objective = GameState.s.objective
		_level_node = main.level
		reset()
	if GameState.hint_mode != "auto" or prompted or blocked():
		return
	idle += delta
	if idle >= IDLE_LIMIT:
		prompted = true
		main.ui.show_hint_prompt(PROMPT_SECONDS)


## Show the next hint for the current step (level 1, then 2). Returns false when hints are off.
func request() -> bool:
	if GameState.hint_mode == "off" or main.level == null:
		return false
	var st := current_step()
	if st != step:
		step = st
		level = 0
	level = mini(level + 1, 2)
	Dialogue.play("hint_%s_%d" % [step, level], true)
	given.append([step, level])
	reset()
	return true
