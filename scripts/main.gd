extends Node3D
## Main game scene: the player, the UI, the Story director and ONE level at a time (DESIGN_V2 §3: one scene per floor;
## swaps only through stair doors or blackouts). Levels report events; Story decides what they mean.

enum Mode { PLAY, VIEWING, INVENTORY, PAUSED, ENDING }

signal level_changed(id: String)

const LEVELS := {
	"g": "res://scripts/levels/level_g.gd",
	"stair": "res://scripts/levels/level_stair.gd",
	"f1": "res://scripts/levels/level_f1.gd",
	"loop": "res://scripts/levels/level_loop.gd",
	"f2": "res://scripts/levels/level_f2.gd",
	"b1": "res://scripts/levels/level_b1.gd",
	"campus": "res://scripts/levels/level_campus.gd",
}

var mode: Mode = Mode.PLAY
var level: Level
var player: Player
var ui: GameUI
var story: Story
var hints: Hints
var transitioning := false
var blackout_log := {}

var _viewer_return: Mode = Mode.PLAY
var _viewer_item := ""
var current_spawn := "start"


var dread: Dread

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # so Esc can un-pause; children below are pausable
	Dialogue.reset()

	player = Player.new()
	player.name = "Player"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)

	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)
	ui.touch.player = player

	story = Story.new()
	story.name = "Story"
	story.main = self
	add_child(story)
	dread = Dread.new()
	dread.main = self
	add_child(dread)

	hints = Hints.new()
	hints.name = "Hints"
	hints.main = self
	add_child(hints)

	player.focus_changed.connect(ui.set_prompt)
	ui.inventory_item_chosen.connect(_on_inventory_item_chosen)
	ui.inventory_close_requested.connect(_close_inventory)
	ui.viewer_closed.connect(_on_viewer_closed)
	ui.resume_requested.connect(_resume)
	ui.title_requested.connect(_go_title)
	ui.quit_requested.connect(func() -> void: get_tree().quit())
	ui.name_submitted.connect(_on_name_submitted)
	ui.note_turned.connect(func(id: String) -> void: story.on_note_turned(id))
	ui.sign_requested.connect(func(person: String) -> void: story.sign_person(person))
	ui.rollcall_chosen.connect(func(person: String, choice: String) -> void: story.rollcall_choice(person, choice))
	ui.hub_chosen.connect(func(choice: String) -> void: story.hub_choice(choice))
	ui.ending_finished.connect(_go_title)
	ui.hint_requested.connect(func() -> void:          # pause menu "Hint": back to the game, then the hint
		_resume()
		hints.request())
	AudioDirector.focus_lost.connect(_on_focus_lost)

	AudioDirector.start_ambience()
	ui.set_blackout(1.0)
	if Autotest.args.has("warp") and Autotest.mode == "":
		var w: Array = Autotest.warp_target(str(Autotest.args["warp"]))      # web tests: ?debug=1&warp=f1real
		await go(w[0], w[1], w[2], false)
	elif GameState.boot_mode == "campus" and GameState.load_checkpoint("hunted"):
		await go("campus", GameState.checkpoint["spawn"], {}, false)
	elif GameState.boot_mode == "campus":
		GameState.reset_run()
		GameState.s["campus_phase"] = "hunted"
		GameState.s.name_written = true
		if GameState.player_name == "":
			GameState.player_name = "NEW STUDENT"
		await go("campus", "start", {}, false)
	elif GameState.boot_mode == "continue" and GameState.load_checkpoint():
		await go(GameState.checkpoint["level"], GameState.checkpoint["spawn"], {}, false)
	else:
		GameState.reset_run()
		await go("g", "start", {}, false)


## The first minute: how to move and what you are up against, while nothing is hunting yet.
## Story opening, part two: you have signed in, and the night takes C-Block away from you.
func _lights_out_on_the_register() -> void:
	await get_tree().create_timer(2.6, false).timeout
	if not is_inside_tree() or level == null or level.level_id != "g":
		return
	await flicker_blackout(func() -> void: GameState.s["campus_phase"] = "story")
	AudioDirector.play_sfx("scream", -4.0, 0.8)
	Dialogue.reset()
	await go("campus", "c_block")
	_prologue()


func _prologue() -> void:
	var lines := [["The lights die.  The guard is gone.  C-Block is bound shut behind you.", 3.5],
		["C-Block will not open until the register has three of its pages.", 3.5],
		["MAP shows where the pages lie.  It does not show what is looking for them.", 3.5],
		["Keep your torch low and your feet quiet.  Lockers, beds and counters hide you.", 3.5],
		["DUCK to stay quiet.  THROW to draw them away.  Slam doors behind you.", 3.5]]
	for l in lines:
		if not is_inside_tree() or level == null or level.level_id != "campus":
			return
		ui.message(l[0], l[1])
		await get_tree().create_timer(float(l[1]) + 0.2, false).timeout


func _exit_tree() -> void:
	AudioDirector.stop_ambience()
	AudioDirector.stop_music(0.5)


# ------------------------------------------------------------------ levels

## Swap to another level through a fade (the player never sees geometry change).
func go(id: String, spawn_name: String, opts := {}, fade_out := true) -> void:
	if transitioning:
		return
	transitioning = true
	_set_mode(Mode.PLAY)
	player.input_enabled = false
	if fade_out:
		await fade(1.0, 0.3)
	if level != null:
		level.event.disconnect(story.on_event)
		remove_child(level)
		level.queue_free()
		level = null
	var lv: Level = load(LEVELS[id]).new()
	lv.name = "Level_" + id
	lv.player = player
	if opts.has("label"):
		lv.set("label", opts["label"])
	level = lv
	add_child(lv)
	while not lv.ready_done:
		await get_tree().process_frame
	lv.event.connect(story.on_event)
	place_player(spawn_name)
	await get_tree().physics_frame
	story.on_level_ready(lv)
	level_changed.emit(id)
	await fade(0.0, 0.35)
	transitioning = false
	_set_mode(Mode.PLAY)


func place_player(spawn_name: String) -> void:
	current_spawn = spawn_name
	var sp: Array = level.spawn(spawn_name)
	player.velocity = Vector3.ZERO
	player.global_position = sp[0]
	player.set_look(sp[1], 0.0)
	player.refresh_focus()


func fade(alpha: float, seconds: float) -> void:
	var start := ui.blackout_alpha
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		ui.set_blackout(lerpf(start, alpha, clampf(t / seconds, 0.0, 1.0)))
	ui.set_blackout(alpha)


## Lights flicker three times, then total darkness for ~0.4 s (during which `during` runs), then lights return.
func flicker_blackout(during: Callable) -> void:
	var calm := GameState.reduce_flicker
	for i in (1 if calm else 3):
		AudioDirector.play_sfx("tube_flicker", -2.0, randf_range(0.9, 1.15))
		level.set_light_level(0.05)
		await get_tree().create_timer(randf_range(0.05, 0.09)).timeout
		level.set_light_level(1.0)
		await get_tree().create_timer(randf_range(0.10, 0.20)).timeout
	AudioDirector.play_sfx("tube_blackout")
	level.set_light_level(0.0)
	ui.set_blackout(1.0)
	var t0 := Time.get_ticks_msec()
	await get_tree().create_timer(0.12).timeout
	blackout_log["alpha_at_swap"] = ui.blackout_alpha
	during.call()
	await get_tree().create_timer(0.28).timeout
	AudioDirector.play_sfx("tube_pop")
	level.set_light_level(1.0)
	ui.set_blackout(0.0)
	blackout_log["black_msec"] = Time.get_ticks_msec() - t0


# ------------------------------------------------------------------ modes

func _set_mode(m: Mode) -> void:
	mode = m
	player.input_enabled = (m == Mode.PLAY) and not transitioning
	TouchBridge.gameplay_active = (m == Mode.PLAY)
	get_tree().paused = (m == Mode.PAUSED or m == Mode.ENDING)
	if GameState.touch_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if m == Mode.PLAY else Input.MOUSE_MODE_VISIBLE
	ui.set_hud_visible(m == Mode.PLAY)
	if m == Mode.PLAY:
		player.refresh_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fps"):
		ui.toggle_fps()
		return
	if event is InputEventMouseButton and event.pressed and mode == Mode.PLAY \
			and not GameState.touch_enabled() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	match mode:
		Mode.PLAY:
			if transitioning:
				return
			if event.is_action_pressed("pause"):
				_pause()
			elif event.is_action_pressed("inventory"):
				open_inventory()
			elif event.is_action_pressed("hint"):          # H, or a tap on the "Stuck?" prompt
				hints.request()
		Mode.VIEWING:
			if ui.name_register_open() or ui.rollcall_open() or ui.hub_open():
				return                       # typing / the roll call: E / Tab must not close it
			if event.is_action_pressed("interact") or event.is_action_pressed("pause") \
					or event.is_action_pressed("inventory"):
				ui.hide_viewer()
		Mode.INVENTORY:
			if event.is_action_pressed("inventory") or event.is_action_pressed("pause"):
				_close_inventory()
		Mode.PAUSED:
			if event.is_action_pressed("pause"):
				_resume()
		Mode.ENDING:
			pass


func _pause() -> void:
	ui.show_pause()
	_set_mode(Mode.PAUSED)


func _resume() -> void:
	ui.hide_pause()
	_set_mode(Mode.PLAY)


func _on_focus_lost() -> void:
	if mode == Mode.PLAY and Autotest.mode == "":
		_pause()


# ------------------------------------------------------------------ viewers / inventory

func open_viewer(item_id: String, return_to := Mode.PLAY) -> void:
	_viewer_item = item_id
	_viewer_return = return_to
	if item_id.begins_with("note_"):
		AudioDirector.play_sfx("paper_unfold")
		var front_key := item_id + "_front_read"
		if not GameState.s.get(front_key, false):
			GameState.s[front_key] = true
			match item_id:
				"note_01":
					Dialogue.play("note_read")
				"note_02":
					Dialogue.play("note02_front")
				"note_04":
					Dialogue.play("note04_front")
	ui.show_viewer(item_id)
	_set_mode(Mode.VIEWING)


func open_name_register() -> void:
	_viewer_item = "name_register"
	_viewer_return = Mode.PLAY
	ui.show_name_register()
	_set_mode(Mode.VIEWING)


## Chapter 5: the PA calls a name; the player must choose.
func open_rollcall(person: String) -> void:
	ui.show_rollcall(person)
	_set_mode(Mode.VIEWING)


## Chapter 5: the exit hub at the glass doors.
func open_hub(options: Array) -> void:
	ui.show_hub(options)
	_set_mode(Mode.VIEWING)


## An ending takes over the screen and freezes the world.
func show_ending(id: String) -> void:
	Dialogue.reset()
	AudioDirector.stop_voice()
	AudioDirector.stop_music(1.2)
	ui.hide_viewer()
	ui.hide_rollcall()
	ui.hide_hub()
	ui.show_ending(id)
	_set_mode(Mode.ENDING)


func _on_name_submitted(raw: String) -> void:
	if story.t01_name(raw):
		ui.hide_viewer()
		if story.campus_route:
			_lights_out_on_the_register()
	else:
		ui.name_error("Please write your name (letters only).")


func _on_viewer_closed() -> void:
	if _viewer_item == "register":
		story.after_register_closed()
	if _viewer_return == Mode.INVENTORY:
		open_inventory()
	else:
		_set_mode(Mode.PLAY)


func open_inventory() -> void:
	if mode == Mode.VIEWING or transitioning:
		return
	AudioDirector.play_sfx("inventory_open")
	ui.show_inventory(GameState.inventory)
	_set_mode(Mode.INVENTORY)
	story.on_inventory_opened()
	ui.show_inventory(GameState.inventory)       # refresh (T08 may have just emptied Note 01's slot)


func _close_inventory() -> void:
	ui.hide_inventory()
	_set_mode(Mode.PLAY)


func _on_inventory_item_chosen(id: String) -> void:
	ui.hide_inventory()
	open_viewer(id, Mode.INVENTORY)


func _go_title() -> void:
	TouchBridge.gameplay_active = false
	get_tree().paused = false
	AudioDirector.stop_ambience()
	get_tree().change_scene_to_file("res://scenes/start_menu.tscn")
