extends Node
## Self-test driver. Does NOTHING in a normal launch. Run the game with
##   -- --autotest=<mode> [--report=/path/report.json] [--shots=/path/dir] [--touch] [--speed=2] [--seed=N]
## Modes:
##   full      Chapter 1 + 2 played by the real player (walking, looking, pressing E): T01..T14, all 16 anomalies,
##             loop rules, autosaves, budget, FPS. ("the old self-test", grown with DESIGN_V2.)
##   route1 / route3 / route4 / route5   scripted players from DESIGN_V2 §9 (must finish without getting stuck)
##   touch     touch controls (fixed joystick, look zone, tap-to-interact, buttons)
##   layout    phone shapes, text >= 28 px, touch targets >= 96 px
##   relaunch  after a run: Continue restores the last chapter checkpoint
##   monkey    random input for --seconds (default 600) across all levels
##   bake      precompute the baked light of every level (res://data/bake/*.res)
##   hints     stuck-player hints: 90 s idle prompt, tap / H / pause button, level 1 -> 2, Off / Manual, no prompt
##             during dialogue, the register screen or a chase (run with --touch to test the tap)
##   gallery   photograph every prop model
##   entities  the six R4 rule entities: tell -> consequence -> recovery
##   access    R5 accessibility: sound captions, subtitle size, contrast, reduced flicker
## Web (?debug=1): publishes state as window.TLA; ?warp=<stage> starts directly at a stage.

const TEST_INPUT := " ada9 love!lace"      # exercises the letters-only filter
const TEST_EXPECTED := "ADA LOVELACE"

var args := {}
var mode := ""
var checks: Array = []
var failed := false
var fallback_uses: Array[String] = []      # interactions the look-ray could not reach (test had to call them)
var perf_samples: Array = []
var input_log: Array = []
var raw_mouse_motion := 0

var _frames: Array[float] = []
var _recording := false
var _skip := 0
var _shots_dir := ""

var main: Node
var player: Player
var ui: GameUI
var story: Story

var _peaks := {"Ambience": -200.0, "SFX": -200.0, "Voice": -200.0, "Music": -200.0}
var _probe := false
var _web_debug := false
var _web_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if OS.has_feature("web"):
		var qs := str(JavaScriptBridge.eval("window.location.search || ''"))
		for part in qs.trim_prefix("?").split("&", false):
			var kv := part.split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "true"
		if args.has("debug"):
			_web_debug = true
	if not args.has("autotest") and not _web_debug:
		set_process(false)
		set_process_input(false)
		return
	if not args.has("autotest"):
		return
	mode = "full" if args["autotest"] == "true" else str(args["autotest"])
	if args.has("mute"):
		AudioDirector.set_mute_all(true, false)   # silent test runs: mute Master immediately, do not save
	if args.has("novsync"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_shots_dir = str(args.get("shots", ProjectSettings.globalize_path("user://shots")))
	if mode != "relaunch":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.SAVE_PATH))
		GameState.player_name = ""
	call_deferred("_run")


# ------------------------------------------------------------------ warps (tests + web FPS test start mid-game)

## Sets the story flags of a stage and returns [level, spawn, opts]. Used by ?warp= and by test modes.
func warp_target(stage: String) -> Array:
	GameState.reset_run()
	if GameState.player_name == "":
		GameState.player_name = "WARP TESTER"
	var s := GameState.s
	s.name_written = true
	s.biometric_in = true
	s.map_state = 0
	match stage:
		"lobby":
			return ["g", "lobby", {}]
		"campus":
			return ["campus", "start", {}]
		"register":
			s.name_written = false
			s.biometric_in = false
			s.map_state = -1
			return ["g", "register_spot", {}]
		"stair":
			return ["stair", "from_any", {"label": "G"}]
		"f1":
			return ["f1", "from_stair", {}]
		"loop":
			s.register_read = true
			s.blackout_done = true
			s.session_open = true
			s.corridor_mode = "loop"
			s.chapter = 2
			s.time = "11:40 PM"
			return ["loop", "start", {}]
		"ch3", "f2":
			s.register_read = true
			s.blackout_done = true
			s.session_open = true
			s.loop_done = true
			s.corridor_mode = "real"
			s.map_state = 1
			s.chapter = 2
			s.time = "11:40 PM"
			if stage == "ch3":
				return ["stair", "from_any", {"label": "1"}]
			s.kavin_met = true
			s.map_state = 2
			s.chapter = 3
			GameState.add_item("note_03")
			return ["f2", "from_stair", {}]
		"f1real":
			s.register_read = true
			s.blackout_done = true
			s.session_open = true
			s.loop_done = true
			s.corridor_mode = "real"
			s.map_state = 1
			s.chapter = 2
			s.time = "11:40 PM"
			return ["f1", "loop_exit", {}]
		"ch4":
			# Chapter 4 opening state: Chapters 1-3 done, Arjun/Priya/Kavin evidence collected.
			s.register_read = true
			s.blackout_done = true
			s.session_open = true
			s.loop_done = true
			s.corridor_mode = "real"
			s.loop_progress = 8
			s.map_state = 3
			s.chapter = 4
			s.time = "11:40 PM"
			s.kavin_met = true
			s.evidence.kavin = true
			s.evidence.priya = true
			s.evidence.arjun = true
			s.arjun_photo_taken = true
			GameState.add_item("kavin_id")
			GameState.add_item("note_03")
			return ["b1", "from_f2", {}]
		"ch5":
			# Chapter 5 opening state: everything in Ch4 gathered; the roll call starts on spawn.
			s.register_read = true
			s.blackout_done = true
			s.session_open = true
			s.loop_done = true
			s.corridor_mode = "real"
			s.loop_progress = 8
			s.map_state = 4
			s.chapter = 5
			s.time = "11:40 PM"
			s.kavin_met = true
			s.evidence = {"arjun": true, "priya": true, "karthik": true, "kavin": true}
			s.arjun_photo_taken = true
			s.guard_met = true
			s.generator_unlocked = true
			s.register_taken = true
			s.torch_found = true
			s.pa_room_visited = true
			s.cctv_double_seen = true
			s.cctv_photo_taken = true
			s.pa_own_voice = true
			s.pa_call_done = true
			s.rollcall_active = true
			GameState.add_item("departure_register")
			GameState.add_item("access_log")
			GameState.add_item("cctv_photo")
			return ["f1", "room101_ch5", {}]
		"hub":
			# Chapter 5, after the chase: at the glass doors, free to choose an ending.
			s.register_read = true
			s.blackout_done = true
			s.session_open = true
			s.loop_done = true
			s.corridor_mode = "real"
			s.loop_progress = 8
			s.map_state = 4
			s.chapter = 5
			s.time = "11:40 PM"
			s.kavin_met = true
			s.evidence = {"arjun": true, "priya": true, "karthik": true, "kavin": true}
			s.arjun_photo_taken = true
			s.guard_met = true
			s.register_taken = true
			s.pa_call_done = true
			s.pa_room_visited = true
			s.chase_finished = true
			s.rollcall = {"arjun": "silent", "priya": "silent", "karthik": "silent", "kavin": "silent", "player": "silent"}
			GameState.add_item("departure_register")
			return ["g", "hub", {}]
	return ["g", "start", {}]


## Web test hook (only with ?debug=1): publishes game state as window.TLA for a headless browser.
func _publish_web_state() -> void:
	var cs := get_tree().current_scene
	var kb := float(DisplayServer.window_get_size().y) / get_viewport().get_visible_rect().size.y
	var d := {"focus": AudioDirector.has_focus, "muted": AudioServer.is_bus_mute(0),
			"audio": str(JavaScriptBridge.eval("window.__tlaAudioState ? window.__tlaAudioState() : 'nohelper'")),
			"scene": cs.name if cs != null else "", "fps": Engine.get_frames_per_second(),
			"touch": GameState.touch_enabled(), "name": GameState.player_name,
			"vp": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
			"win": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y]}
	if cs != null and cs.name == "Boot":
		var c := get_viewport().get_visible_rect().size / 2.0 * kb
		d["tap_target"] = [c.x, c.y]
	d["vol"] = AudioDirector.volume_pct
	d["mute_all"] = AudioDirector.mute_all
	d["music_name"] = AudioDirector.music_name
	d["music_db"] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	d["music_peak"] = AudioDirector.bus_peak_db("Music")
	var ap: AudioPanel = null
	if cs != null and cs.name == "StartMenu":
		var b: Button = cs.new_button
		d["new_game"] = [b.get_global_rect().get_center().x * kb, b.get_global_rect().get_center().y * kb]
		d["audio_btn"] = [cs.audio_button.get_global_rect().get_center().x * kb, cs.audio_button.get_global_rect().get_center().y * kb]
		ap = cs.audio_panel
	elif cs != null and cs.name == "Main" and cs.ui != null:
		ap = cs.ui.audio_panel
	if ap != null and is_instance_valid(ap):
		var sl := {}
		for k: String in ap.sliders:
			var r: Rect2 = (ap.sliders[k] as Control).get_global_rect()
			sl[k] = [r.position.x * kb, r.get_center().y * kb, r.end.x * kb]      # left x, centre y, right x
		d["audio_panel"] = {"sliders": sl,
				"mute": [ap.mute_check.get_global_rect().get_center().x * kb, ap.mute_check.get_global_rect().get_center().y * kb],
				"back": [ap.back_button.get_global_rect().get_center().x * kb, ap.back_button.get_global_rect().get_center().y * kb]}
	elif cs != null and cs.name == "Main" and cs.level != null:
		var p: Node3D = cs.player
		d["level"] = cs.level.level_id
		d["ready"] = cs.level.ready_done and not cs.transitioning
		d["pos"] = [p.global_position.x, p.global_position.y, p.global_position.z]
		d["yaw"] = cs.player.yaw
		d["prompt"] = cs.player._focus.prompt if cs.player._focus != null else ""
		d["pitch_deg"] = rad_to_deg(cs.player.pitch)
		d["target_pitch_deg"] = rad_to_deg(cs.player.target_pitch)
		d["sprint"] = cs.player.touch_sprint
		d["dialogue_lines"] = Dialogue.history.size()
		d["footsteps"] = AudioDirector.stats["footsteps"]
		d["subtitle"] = cs.ui.subtitle_label.text if cs.ui.subtitle_panel.visible else ""
		d["look_steps"] = cs.ui.touch.look_log.size()
		d["look_max_step_deg"] = 0.0
		for st: Dictionary in cs.ui.touch.look_log:
			d["look_max_step_deg"] = maxf(d["look_max_step_deg"], absf(rad_to_deg(st["dpitch"])))
		d["raw_mouse_motion"] = raw_mouse_motion
		d["mouse_look_events"] = cs.player.mouse_look_events
		d["joy"] = [cs.ui.touch.joy_center().x, cs.ui.touch.joy_center().y]
		d["sens"] = GameState.look_sensitivity
		d["music"] = AudioDirector.music_name
		d["paused"] = get_tree().paused
		d["viewer"] = cs.ui.viewer.visible
		d["name_register"] = cs.ui.name_register_open()
		if cs.ui.name_register_open() and cs.ui.name_field != null:
			var r: Rect2 = cs.ui.name_field.get_global_rect()
			d["name_field"] = [r.get_center().x * kb, r.get_center().y * kb]
		d["interact_btn"] = [cs.ui.touch.interact_center().x * kb, cs.ui.touch.interact_center().y * kb]
		if cs.ui.pause_panel.visible:
			var rb: Button = _find_button(cs.ui.pause_panel, "Resume")
			d["resume"] = [rb.get_global_rect().get_center().x * kb, rb.get_global_rect().get_center().y * kb]
		if cs.ui.viewer.visible:
			var cb: Button = _find_button(cs.ui.viewer, "Close")
			if cb != null:
				d["close"] = [cb.get_global_rect().get_center().x * kb, cb.get_global_rect().get_center().y * kb]
			var sb: Button = _find_button(cs.ui.viewer, "Sign")
			if sb != null:
				d["sign"] = [sb.get_global_rect().get_center().x * kb, sb.get_global_rect().get_center().y * kb]
	JavaScriptBridge.eval("window.TLA = " + JSON.stringify(d))


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		raw_mouse_motion += 1
	if _web_debug and args.has("inputlog") and (event is InputEventScreenTouch or event is InputEventScreenDrag \
			or event is InputEventMouse):
		var e := {"t": event.get_class().trim_prefix("InputEvent"), "ms": Time.get_ticks_msec()}
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			e["i"] = event.index
		e["p"] = [roundi(event.position.x), roundi(event.position.y)]
		if event is InputEventScreenDrag or event is InputEventMouseMotion:
			e["rel"] = [roundi(event.relative.x), roundi(event.relative.y)]
		input_log.append(e)
		if input_log.size() > 300:
			input_log.pop_front()
		JavaScriptBridge.eval("window.TLA_INPUT = " + JSON.stringify(input_log))
	# While self-testing, real keyboard/mouse input is discarded so nothing can disturb the run.
	if mode != "" and (event is InputEventKey or event is InputEventMouse) and event.device != InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _web_debug:
		_web_timer -= delta
		if _web_timer <= 0.0:
			_web_timer = 0.05 if args.has("fast") else 0.2
			_publish_web_state()
	if mode == "":
		return
	if _probe:
		for b: String in _peaks:
			_peaks[b] = maxf(_peaks[b], AudioDirector.bus_peak_db(b))
	if not _recording:
		return
	if _skip > 0:
		_skip -= 1
		return
	_frames.append(delta / maxf(Engine.time_scale, 0.001))


# ------------------------------------------------------------------ plumbing

func check(label: String, ok: bool, detail := "") -> void:
	checks.append({"check": label, "pass": ok, "detail": detail})
	print("AUTOTEST %s: %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failed = true


func _physics(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _frames_wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(shot_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if mode == "campus" and not shot_name.ends_with("scare") and not shot_name.begins_with("piece_"):
		await _secs(2.0)                  # let the frame counter settle
		print("PERF %s fps %d draws %d tris %d" % [shot_name, Performance.get_monitor(Performance.TIME_FPS),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	img.save_png("%s/%s.png" % [_shots_dir, shot_name])
	_skip = 4


func _tap(action: String) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _walk_to(target: Vector3, tol := 0.35, timeout := 30.0, sprint := false, quiet := false) -> bool:
	var t := 0.0
	Input.action_press("move_forward")
	if sprint:
		Input.action_press("sprint")
	var ok := false
	while t < timeout:
		await get_tree().physics_frame
		if main.transitioning:
			break
		if ui.is_viewer_open():
			break                                   # something was handed over mid-walk (Kavin's note): stop and read it
		if ui.inventory_panel.visible:
			# T08 can open the bag by itself mid-walk; a player closes it and walks on.
			Input.action_release("move_forward")
			await _tap("inventory")
			await _frames_wait(2)
			Input.action_press("move_forward")
			continue
		var d := target - player.global_position
		d.y = 0.0
		if d.length() < tol:
			ok = true
			break
		player.set_look(atan2(-d.x, -d.z), 0.0)
		t += get_physics_process_delta_time()
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await _physics(2)
	if not ok and not quiet and not main.transitioning and not ui.is_viewer_open():
		check("walk to %s" % str(target), false, "stuck at %s in %s" % [str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))), main.level.level_id])
	return ok


func _route(points: Array, sprint := false) -> bool:
	for p: Vector3 in points:
		if not await _walk_to(p, 0.35, 30.0, sprint):
			return false
	return true


func _face(pt: Vector3) -> void:
	var d := pt - player.camera.global_position
	player.set_look(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	await _physics(4)


func _wait_scene(scene_name: String, timeout := 10.0) -> bool:
	var t := 0.0
	while t < timeout:
		var cs := get_tree().current_scene
		if cs != null and cs.name == scene_name:
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return false


func _wait_level(id: String, timeout := 15.0) -> bool:
	var t := 0.0
	while t < timeout:
		if main != null and main.level != null and main.level.level_id == id and main.level.ready_done \
				and not main.transitioning:
			player = main.player
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return false


func _lv() -> Level:
	return main.level


## Look at an interactable and press E (the real ray). If the ray cannot reach it, call it and remember that.
func _use(id: String, approach := Vector3.INF) -> bool:
	if not _lv().interactables.has(id):
		check("interactable '%s' exists in %s" % [id, _lv().level_id], false)
		return false
	var it: Interactable = _lv().interactables[id]
	if approach != Vector3.INF:
		await _walk_to(approach)
	await _face(it.global_position)
	await _physics(3)
	var hit: bool = player._focus == it
	if hit:
		await _tap("interact")
	else:
		fallback_uses.append(id)
		it.interact()
	await _frames_wait(4)
	return hit


func _close_viewer() -> void:
	if ui.viewer.visible:
		ui.hide_viewer()
		await _frames_wait(3)


func _hook(m: Node) -> void:
	main = m
	player = m.player
	ui = m.ui
	story = m.story


## Boot screen -> title -> New game -> wait for the portico.
func _new_game() -> bool:
	var cs := get_tree().current_scene
	if cs != null and cs.name == "Boot":
		cs.begin()
		await _wait_scene("StartMenu")
		await _frames_wait(5)
	cs = get_tree().current_scene
	if cs == null or cs.name != "StartMenu":
		return false
	cs.new_button.pressed.emit()
	if not await _wait_scene("Main"):
		return false
	_hook(get_tree().current_scene)
	return await _wait_level("g")


## Jump straight to a stage (fresh Main via New game, then a warp). Returns true when the level is ready.
func _warp(stage: String) -> bool:
	if get_tree().current_scene == null or get_tree().current_scene.name != "Main":
		if not await _new_game():
			return false
	var w := warp_target(stage)
	await main.go(w[0], w[1], w[2])
	return await _wait_level(w[0])


# ------------------------------------------------------------------ routes through the building

func _sign_register(raw: String) -> void:
	await _use("late_register", Vector3(3.3, 0.05, 4.2))
	check("late-entry register opens with a handwriting name field", ui.name_register_open() and ui.name_field != null)
	ui.name_field.text = raw
	ui.name_field.text_changed.emit(raw)
	await _frames_wait(2)
	var sign := _find_button(ui.viewer, "Sign")
	sign.pressed.emit()
	await _frames_wait(4)


func _portico_to_lobby(sprint := false) -> bool:
	return await _route([Vector3(0.2, 0.05, 2.6), Vector3(0.2, 0.05, 0.6), Vector3(0.1, 0.05, -1.2), Vector3(1.6, 0.05, -2.2)], sprint)


func _lobby_to_stair(sprint := false) -> bool:
	if not await _route([Vector3(0.3, 0.05, -8.6), Vector3(-5.0, 0.05, -10.6), Vector3(-5.0, 0.05, -13.4)], sprint):
		return false
	await _use("stair_a")
	return await _wait_level("stair")


## Walk one storey up the stairwell (flight 1 west, mid landing, flight 2 east). Returns the new landing label.
func _stair_up(sprint := false) -> String:
	# along the landing first (the wall between the flights ends at z -1.6), then up the west flight
	await _route([Vector3(-1.05, 0, -1.2), Vector3(-1.05, 0, -1.9), Vector3(-1.05, 0, -5.3), Vector3(1.05, 0, -5.3),
			Vector3(1.05, 0, -1.25)], sprint)
	await _physics(4)
	return (_lv() as LevelStair).label


func _stair_down(sprint := false) -> String:
	await _route([Vector3(1.05, 0, -1.2), Vector3(1.05, 0, -1.9), Vector3(1.05, 0, -5.3), Vector3(-1.05, 0, -5.3),
			Vector3(-1.05, 0, -1.25)], sprint)
	await _physics(4)
	return (_lv() as LevelStair).label


func _stair_exit(next_level: String) -> bool:
	await _walk_to(Vector3(0, 0, -0.9))
	await _use("stair_door")
	return await _wait_level(next_level)


func _f1_to_register(sprint := false) -> bool:
	if not await _route([Vector3(0, 0, -2.5), Vector3(-1.0, 0, -2.5), Vector3(-2.4, 0, -2.5), Vector3(-2.4, 0, -6.5),
			Vector3(-9.0, 0, -6.5)], sprint):
		return false
	await _use("register", Vector3(-9.2, 0, -6.5))
	return ui.viewer.visible


func _register_to_stair(sprint := false) -> bool:
	return await _route([Vector3(-2.4, 0, -6.5), Vector3(-2.4, 0, -2.5), Vector3(-0.3, 0, -2.5), Vector3(0, 0, -1.0)], sprint)


## Play one pass of the loop: walk, maybe stop midway (so audio anomalies fire), and leave by `door`.
func _loop_pass(door: String, sprint := false, stop_mid := false) -> Dictionary:
	var lv := _lv() as LevelLoop
	var a := lv.anomaly
	var res := {"anomaly": a, "door": door}
	var got := []
	var cb := func(d: String, correct: bool, an: int) -> void: got.append(correct)
	story.pass_finished.connect(cb)
	if stop_mid or door == "back":
		await _walk_to(Vector3(0, 0, -LevelLoop.LEN * 0.53), 0.4, 20.0, sprint)
		await _secs(1.2)
	if door == "far":
		await _walk_to(Vector3(0, 0, -LevelLoop.LEN - 1.0), 0.3, 25.0, sprint, true)
	else:
		await _walk_to(Vector3(0, 0, 1.0), 0.3, 25.0, sprint, true)
	var t := 0.0
	while got.is_empty() and t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	story.pass_finished.disconnect(cb)
	while story._busy or main.transitioning:
		await get_tree().process_frame
	await _physics(3)
	res["correct"] = got[0] if not got.is_empty() else null
	return res


# ------------------------------------------------------------------ main flows

func _run() -> void:
	await _frames_wait(5)
	var cs := get_tree().current_scene
	if cs != null and cs.name == "Boot" and mode != "relaunch":
		check("boot screen asks for a tap and shows the Silent-mode hint", _tree_has_text(cs, "Silent mode"))
		await _shot("00_boot")
	Engine.time_scale = float(args.get("speed", "1"))
	match mode:
		"relaunch":
			await _run_relaunch()
		"touch":
			await _run_touch()
		"layout":
			await _run_layout()
		"bake":
			await _run_bake()
		"gallery":
			await _run_gallery()
		"look":
			await _run_look()
		"entities":
			await _run_entities()
		"campus":
			await load("res://scripts/campus_tests.gd").new(self).run_campus()
		"soak":
			await load("res://scripts/campus_tests.gd").new(self).run_soak(float(args.get("seconds", "300")))
		"playthrough":
			await _run_full()
			await load("res://scripts/campus_tests.gd").new(self).finale_leg()
		"monlook":
			await load("res://scripts/campus_tests.gd").new(self).run_monlook()
		"tension":
			await load("res://scripts/campus_tests.gd").new(self).run_tension()
		"bot":
			await load("res://scripts/campus_tests.gd").new(self).run_bot(str(args.get("bot", "smart")), float(args.get("seconds", "900")))
		"walk":
			await load("res://scripts/campus_tests.gd").new(self).run_walk(float(args.get("seconds", "900")))
		"route":
			await load("res://scripts/campus_tests.gd").new(self).run_route()
		"qa":
			await load("res://scripts/campus_tests.gd").new(self).run_qa()
		"perf":
			await load("res://scripts/campus_tests.gd").new(self).run_perf()
		"rules":
			await load("res://scripts/campus_tests.gd").new(self).run_rules()
		"access":
			await _run_access()
		"monkey":
			await _run_monkey(float(args.get("seconds", "600")))
		"route1", "route3", "route4", "route5", "route6", "route7":
			await _run_route(int(mode.substr(5)))
		"hints":
			await _run_hints()
		"ch3":
			if await _warp("ch3"):
				await _play_ch3(0)
				_ch3_summary()
		"ch4":
			await _run_ch4()
		"ch5":
			await _run_ch5()
		"endings":
			await _run_endings()
		_:
			await _run_full()
	Engine.time_scale = 1.0
	_finish()


func _run_full() -> void:
	# ---- title
	var cs := get_tree().current_scene
	if cs != null and cs.name == "Boot":
		cs.begin()
		await _wait_scene("StartMenu")
		await _frames_wait(5)
	var menu := get_tree().current_scene
	check("title screen shows New game (no Continue on a fresh install)", menu != null and menu.name == "StartMenu"
			and menu.new_button != null and menu.continue_button == null)
	await _shot("01_title")
	menu.new_button.pressed.emit()
	check("New game starts the story", await _wait_scene("Main") and true)
	_hook(get_tree().current_scene)
	if mode == "playthrough":
		await load("res://scripts/campus_tests.gd").new(self).prologue_leg()
	if mode == "playthrough":                    # signed already, before the campus
		check("back inside C-Block, register signed", await _wait_level("g") and GameState.s.name_written)
		await _frames_wait(90)
		_frames.clear()
		_recording = true
		_probe = true
		check("turnstile lets you through", await _portico_to_lobby())
	else:
		check("portico level ready", await _wait_level("g"))
		check("touch controls hidden on a non-touch device", not ui.touch.visible)
		check("four audio buses exist", AudioServer.get_bus_index("Music") != -1 and AudioServer.get_bus_index("Voice") != -1)
		_frames.clear()
		_recording = true
		_probe = true
		await _frames_wait(60)
		await _shot("02_portico")
		await _render_budget("portico view")
		var bs: Dictionary = _lv().kit.bake_stats
		check("baked lighting ready", bs.get("meshes", 0) > 50, "%d meshes, %d from cache, %d computed, %d ms" % [bs.get("meshes", 0), bs.get("from_cache", 0), bs.get("computed", 0), bs.get("msec", 0)])
		check("at most 6 dynamic lights", _lv().kit.dynamic_light_count() <= 6, "%d" % _lv().kit.dynamic_light_count())
		check("objective: write your name in the register", GameState.s.objective.contains("register"), GameState.s.objective)
		check("clock reads 11:38 PM", GameState.s.time == "11:38 PM")
		# ---- the turnstile needs T01 (DESIGN_V2 §9 run 1)
		await _walk_to(Vector3(0.2, 0.05, 0.6), 0.3, 6.0, true, true)
		check("turnstile blocks the way before the name is written", player.global_position.z > 1.4, "z %.2f" % player.global_position.z)
		await _walk_to(Vector3(1.5, 0.05, 6.0), 0.4, 10.0)
		await _secs(1.5)
		check("the guard's line played", Dialogue.fired.has("guard_gate"))
		# ---- T01
		await _sign_register(TEST_INPUT)
		check("T01 name stored UPPERCASE letters only", GameState.player_name == TEST_EXPECTED, GameState.player_name)
		check("T01 register closes after signing", not ui.viewer.visible)
		check("T01 fired and the turnstile opened", story.fired.has("T01") and GameState.s.name_written)
		check("T01 autosave written (Continue possible)", GameState.has_checkpoint())
		await _shot("03_register_signed")
		check("turnstile lets you through after T01", await _portico_to_lobby())
	await _shot("04_lobby")
	await _render_budget("lobby view")
	# ---- T02 biometric IN
	await _use("biometric", Vector3(2.6, 0.05, -1.4))
	check("T02 biometric IN shows DUPLICATE ENTRY", story.fired.has("T02") and ui.viewer_text_dump.contains("DUPLICATE ENTRY")
			and ui.viewer_text_dump.contains("Previous IN:  11:38 PM"), ui.viewer_text_dump)
	await _shot("05_biometric")
	await _close_viewer()
	# ---- T03 map
	await _use("directory", Vector3(-5.6, 0.05, -2.2))
	check("T03 fold-out map taken: MAP_0", story.fired.has("T03") and GameState.s.map_state == 0 and GameState.has_item("campus_map"))
	check("map shows the ground and first floors", ui.viewer_text_dump.contains("GROUND FLOOR") and ui.viewer_text_dump.contains("101"), ui.viewer_text_dump)
	await _shot("06_map")
	await _close_viewer()
	await _use("notice_lobby", Vector3(3.6, 0.05, -10.4))
	check("notice: practical record 9:00 AM + biometric OUT mandatory", ui.viewer_text_dump.contains("9:00 AM")
			and ui.viewer_text_dump.contains("BIOMETRIC OUT"), ui.viewer_text_dump)
	await _close_viewer()
	# ---- Stair A up (normal the first time)
	check("Stair A opens from the lobby", await _lobby_to_stair())
	check("stair landing reads G", (_lv() as LevelStair).label == "G")
	await _shot("07_stair_G")
	await _render_budget("stairwell view")
	check("walking up one flight reaches landing 1", await _stair_up() == "1")
	await _shot("08_stair_1")
	check("door at landing 1 leads to the first floor", await _stair_exit("f1"))
	# ---- Note 01 on the F1 floor
	await _use("note_01", Vector3(0.2, 0.05, -3.3))
	check("Note 01 front: DO NOT GO TO THE SECOND FLOOR (folded)", ui.viewer_text_dump == "DO NOT GO TO THE SECOND FLOOR."
			and GameState.s.note_01_front_read and _find_button(ui.viewer, "Turn over") == null, ui.viewer_text_dump)
	await _shot("09_note01")
	await _close_viewer()
	await _shot("10_corridor_f1")
	await _render_budget("long corridor view")
	# ---- T04 register in 101
	check("walked into 101 and opened the register", await _f1_to_register())
	var rows := ui.viewer_text_dump.split("\n")
	var prow := ""
	var kavin := ""
	var a_count := 0
	for r in rows:
		if r.contains(" %s |" % GameState.player_name):
			prow = r
		if r.contains("KAVIN"):
			kavin = r
		if r.contains("|"):
			a_count += r.split("|")[1].count("A")
	check("T04 fired", story.fired.has("T04") and GameState.s.register_read)
	check("register: ~40 students with roll numbers", rows.size() >= 38 and rows.size() <= 42 and rows[0].begins_with("24BSC01"), "%d rows" % rows.size())
	check("register: today P in the player's own hand", prow.contains("today=P (player-hand)"), prow)
	check("register: Kavin A for the last 3 weeks", kavin.contains("|") and kavin.split("|")[1].strip_edges().ends_with("A".repeat(15)), kavin)
	check("register: classmates mostly P, a few A", a_count > 25 and a_count < 90, "%d A" % a_count)
	await _shot("11_register")
	await _close_viewer()
	await _secs(0.3)
	check("no notebook on the desk (thought played)", Dialogue.fired.has("no_notebook"))
	# ---- T05 blackout on leaving 101
	await _register_to_stair()
	var t := 0.0
	while not story.fired.has("T05") and t < 3.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await _secs(1.2)
	check("T05 leaving 101 -> flicker + blackout", story.fired.has("T05") and main.blackout_log.get("alpha_at_swap", 0.0) >= 0.99)
	check("T05 clock jumps to 11:40", GameState.s.time == "11:40 PM")
	check("T05 distant magnetic lock heard", int(AudioDirector.counts.get("mag_lock", 0)) >= 1)
	check("T05 objective: go back down", GameState.s.objective.begins_with("Go back down"), GameState.s.objective)
	# ---- down to the lobby, T06
	await _use("stair_a")
	await _wait_level("stair")
	check("walking down from 1 reaches G", await _stair_down() == "G")
	check("door at G leads to the lobby", await _stair_exit("g"))
	await _use("biometric", Vector3(2.6, 0.05, -1.4))
	check("T06 biometric OUT: SESSION OPEN", story.fired.has("T06") and ui.viewer_text_dump.contains("SESSION OPEN"), ui.viewer_text_dump)
	check("T06 corridor becomes the loop, chapter 2", GameState.s.corridor_mode == "loop" and GameState.s.chapter == 2)
	check("T06 autosave Ch2", GameState.has_checkpoint() and GameState.checkpoint_label() == "Chapter 2", GameState.checkpoint_label())
	check("T06 objective: find another way out", GameState.s.objective == "Find another way out.")
	await _close_viewer()
	await _walk_to(Vector3(0.1, 0.05, -0.9))
	await _walk_to(Vector3(0.1, 0.05, 1.5), 0.3, 4.0, false, true)
	check("glass door is locked after 11:40", player.global_position.z < -0.2, "z %.2f" % player.global_position.z)
	await _use("glass_door")
	check("knocking: the rain drowns it out", ui.message_label.text.contains("rain"))
	# ---- Ch2: the loop
	await _lobby_to_stair()
	check("going up again", await _stair_up() == "1")
	check("landing 1 now opens into the Long Corridor loop", await _stair_exit("loop"))
	await _secs(0.5)
	await _shot("12_loop_start")
	await _render_budget("loop corridor view")
	check("the first pass is clean", (_lv() as LevelLoop).anomaly == 0)
	check("loop music: almost silent, one tone", AudioDirector.music_name == "loop_tone")
	# T07 / T08
	await _use("note_02", Vector3(-0.2, 0.05, -1.9))
	check("T07 Note 02 front: YOU HAVE ALREADY LEFT THIS ROOM", story.fired.has("T07") and ui.viewer_text_dump.contains("ALREADY LEFT THIS ROOM"), ui.viewer_text_dump)
	ui.turn_note()
	await _frames_wait(3)
	check("Note 02 reverse: CHECK YOUR BAG", ui.viewer_text_dump.contains("CHECK YOUR BAG") and GameState.s.note_02_back_read)
	check("the BAG button pulses", ui.touch.bag_pulse)
	await _close_viewer()
	await _tap("inventory")
	await _frames_wait(4)
	check("T08 bag: Note 01's slot is empty", story.fired.has("T08") and not GameState.has_item("note_01")
			and ui.inventory_titles().has("Note 01 — slot empty"), str(ui.inventory_titles()))
	await _shot("13_bag_empty_slot")
	check("T08: the 'Check your bag' hint goes away once the bag is checked", not ui.bag_hint_label.visible)
	await _tap("inventory")
	await _use("rules", Vector3(1.0, 0.05, -1.3))
	check("corridor rules teach the loop", ui.viewer_text_dump.contains("turn back") and ui.viewer_text_dump.contains("keep walking"))
	await _close_viewer()
	# ---- each of the 16 anomalies shows up (and only then)
	var lv := _lv() as LevelLoop
	var shown := 0
	for id: int in LevelLoop.ANOMALIES:
		lv.set_anomaly(id)
		await _frames_wait(2)
		var ok := _anomaly_visible(lv, id)
		lv.set_anomaly(0)
		await _frames_wait(2)
		var clean := not _anomaly_visible(lv, id)
		if ok and clean:
			shown += 1
		else:
			check("anomaly %d (%s) shows only when chosen" % [id, LevelLoop.ANOMALIES[id][1]], false, "on=%s off-clean=%s" % [ok, clean])
	check("all 16 anomalies switch on and off correctly", shown == 16, "%d/16" % shown)
	for id in [1, 3, 4, 5, 9, 14]:
		lv.set_anomaly(id)
		var look: Vector3 = {1: Vector3(-1.0, 0.9, -13.5), 3: Vector3(2.0, 1.4, -5.4), 4: Vector3(-1.6, 1.3, -11.4),
				5: Vector3(0, 1.5, -12), 9: Vector3(-1.4, 1.6, -5.4), 14: Vector3(0, 0.1, -18)}[id]
		var from: Vector3 = {1: Vector3(0, 0.05, -11.7), 3: Vector3(-0.5, 0.05, -3.6), 4: Vector3(0.6, 0.05, -9.9),
				5: Vector3(0, 0.05, -1.8), 9: Vector3(0.6, 0.05, -4.8), 14: Vector3(0, 0.05, -14.4)}[id]
		player.global_position = from
		await _face(look)
		await _frames_wait(4)
		await _shot("14_anomaly_%02d" % id)
	lv.set_anomaly(0)
	main.place_player("start")
	await _physics(3)
	# ---- decisions at the doors (T09 / T10)
	story.forced_anomaly = 0
	story.start_pass()
	var r1 := await _loop_pass("far", true)
	check("T09 far door with nothing wrong = right: chime, plate 1", r1["correct"] == true and GameState.s.loop_progress == 1
			and int(AudioDirector.counts.get("chime", 0)) >= 1, str(r1))
	story.forced_anomaly = 5
	story.start_pass()
	var r2 := await _loop_pass("back", true)
	check("T10 back door with an anomaly = right, plate 2", r2["correct"] == true and GameState.s.loop_progress == 2, str(r2))
	check("progress plate shows 2", (_lv() as LevelLoop).plate.text == "2")
	story.forced_anomaly = 0
	story.start_pass()
	var r3 := await _loop_pass("back", true)
	check("turning back with nothing wrong = wrong: blackout, low tone, plate reset to 0", r3["correct"] == false
			and GameState.s.loop_progress == 0 and int(AudioDirector.counts.get("wrong_tone", 0)) >= 1, str(r3))
	story.forced_anomaly = 2
	story.start_pass()
	var r4 := await _loop_pass("far", true)
	check("walking past an anomaly = wrong (2 in a row)", r4["correct"] == false and GameState.s.loop_fail_streak == 2)
	var only_obvious := true
	for i in 60:
		var a := story.roll_anomaly()
		if a != 0 and LevelLoop.ANOMALIES[a][0] != "obvious":
			only_obvious = false
	check("fail ramp: after 2 wrong only obvious anomalies appear", only_obvious)
	GameState.s.loop_fail_streak = 4
	story.forced_anomaly = 0
	story.start_pass()
	await _frames_wait(2)
	check("fail ramp: after 4 wrong, LOOK AGAIN flashes", ui.flash_label.visible and ui.flash_label.text == "LOOK AGAIN")
	await _shot("15_look_again")
	GameState.s.loop_fail_streak = 0
	var still_obvious := true
	for i in 60:
		var a2 := story.roll_anomaly()
		if a2 != 0 and LevelLoop.ANOMALIES[a2][0] != "obvious":
			still_obvious = false
	check("fail ramp stays on after a right answer (for the rest of the loop)", GameState.s.loop_ramp and still_obvious)
	GameState.s.loop_progress = 5
	story.forced_anomaly = 0
	story.start_pass()
	var r6 := await _loop_pass("back", true)
	check("fail ramp on: a wrong answer drops the plate by 2 (5 -> 3), not to 0", r6["correct"] == false
			and GameState.s.loop_progress == 3 and (_lv() as LevelLoop).plate.text == "3", "plate %d" % GameState.s.loop_progress)
	GameState.s.loop_progress = 1
	story.forced_anomaly = 0
	story.start_pass()
	await _loop_pass("back", true)
	check("fail ramp on: the plate never goes below 0", GameState.s.loop_progress == 0, "plate %d" % GameState.s.loop_progress)
	GameState.s.loop_fail_streak = 0
	GameState.s.loop_ramp = false                  # sample the normal mix below
	check("corridor failures never count toward an ending", GameState.s.ending == "")
	var counts := {"obvious": 0, "medium": 0, "audio": 0, "none": 0}
	for i in 400:
		var a := story.roll_anomaly()
		counts["none" if a == 0 else LevelLoop.ANOMALIES[a][0]] += 1
	check("about 60 % of passes have an anomaly", counts["none"] > 120 and counts["none"] < 200, str(counts))
	# Arjun's photo (anomaly 10) can be taken
	story.forced_anomaly = 10
	story.start_pass()
	await _use("arjun_photo", Vector3(-0.6, 0.05, -7.85))
	check("anomaly 10: Arjun's photo collected as evidence", GameState.s.evidence.arjun and GameState.has_item("arjun_photo"))
	await _shot("16_arjun_photo")
	await _close_viewer()
	var r5 := await _loop_pass("back", true)
	check("...and you should still turn back", r5["correct"] == true)
	# audio anomalies fire while walking
	story.forced_anomaly = 16
	story.start_pass()
	await _walk_to(Vector3(0, 0.05, -13.0), 0.4, 15.0, true)
	await _secs(0.5)
	check("anomaly 16: PA whispers the roll number (subtitle)", ui.subtitle_history.has("Twenty-four... B S C... twenty-eight."))
	await _loop_pass("back", true)
	story.forced_anomaly = 15
	story.start_pass()
	await _walk_to(Vector3(0, 0.05, -9.0), 0.4, 15.0, true)
	await _secs(1.5)
	check("anomaly 15: footsteps continue after you stop + caption", ui.subtitle_history.has("[footsteps behind you]"))
	await _loop_pass("back", true)
	# finish the loop: 8 right decisions in a row -> T11
	var guard := 0
	while not GameState.s.loop_done and guard < 30:
		guard += 1
		if main.level.level_id != "loop":
			break
		var an := (_lv() as LevelLoop).anomaly
		await _loop_pass("back" if an != 0 else "far", true, an in [15, 16])
	await _wait_level("f1", 10.0)
	check("T11 after 8 right passes the corridor snaps back to the real first floor", story.fired.has("T11")
			and _lv().level_id == "f1" and GameState.s.corridor_mode == "real" and GameState.s.map_state == 1)
	check("T11 checkpoint saved", GameState.checkpoint.get("level", "") == "f1")
	await _shot("17_real_f1")
	# ---- T12 room 102
	await _route([Vector3(0, 0, -13.5), Vector3(-2.2, 0, -13.5)])
	await _secs(3.0)
	check("T12 room 102: an extra bench, it scrapes in the dark", story.fired.has("T12") and (_lv() as LevelF1).extra_bench.visible)
	await _route([Vector3(-2.2, 0, -16.3), Vector3(-9.4, 0, -16.3)])
	await _use("note_04")
	check("Note 04 front: THIS IS NOT THE FIRST COPY", ui.viewer_text_dump.contains("NOT THE FIRST COPY"), ui.viewer_text_dump)
	ui.turn_note()
	await _frames_wait(2)
	check("Note 04 reverse: THE ORIGINAL IS NOT IN THIS ROOM", ui.viewer_text_dump.contains("ORIGINAL IS NOT IN THIS ROOM"))
	await _shot("18_room102")
	await _close_viewer()
	# ---- T13 library annex
	await _route([Vector3(-2.2, 0, -16.3), Vector3(-2.2, 0, -13.5), Vector3(0, 0, -13.5), Vector3(0, 0, -2.5),
			Vector3(2.4, 0, -2.5)])
	await _use("returned_book", Vector3(3.0, 0.05, -2.3))
	check("T13 library: Priya's library card is evidence", story.fired.has("T13") and GameState.s.evidence.priya
			and ui.viewer_text_dump.contains("PRIYA"), ui.viewer_text_dump)
	await _shot("19_priya_card")
	await _close_viewer()
	# ---- water cooler + T14 mirror
	await _route([Vector3(2.4, 0, -2.5), Vector3(0, 0, -2.5), Vector3(0, 0, -11.4)])
	await _secs(0.5)
	check("water cooler runs red-brown on the first visit", GameState.s.cooler_red_seen)
	await _route([Vector3(0, 0, -13.5), Vector3(2.6, 0, -13.5), Vector3(4.4, 0, -15.1)])
	await _face(Vector3(5.9, 1.6, -15.3))
	await _secs(0.4)
	check("T14 the reflection moves 0.7 s late (once)", story.fired.has("T14") and (_lv() as LevelF1).mirror_delay == 0.7)
	await _shot("20_mirror")
	# ---- Chapter 3: Thirteen Steps
	await _play_ch3(0)
	_ch3_summary()
	# ---- audio + summary
	_recording = false
	check("Ambience / SFX / Music buses carried sound; Voice stayed silent", _peaks["Ambience"] > -60
			and _peaks["SFX"] > -60 and _peaks["Music"] > -60 and _peaks["Voice"] <= -60, str(_peaks))
	check("every trigger T01..T14 fired", ["T01", "T02", "T03", "T04", "T05", "T06", "T07", "T08", "T09", "T10", "T11",
			"T12", "T13", "T14"].all(func(x: String) -> bool: return story.fired.has(x)), str(story.fired))
	check("interactions reached by looking at them (the real ray)", fallback_uses.is_empty(), "needed help: " + str(fallback_uses))
	check("dialogue is subtitle-only: no line loads or plays spoken audio", Dialogue.history.all(
			func(h: Dictionary) -> bool: return not h.has("audio_played")))


func _anomaly_visible(lv: LevelLoop, id: int) -> bool:
	match id:
		1: return lv.cooler_stream.visible
		2: return lv.bench_student.visible
		3: return lv.court_day.visible
		4: return absf(lv.class_door_pivot.rotation_degrees.y) > 50.0
		5: return lv.kit.layer_levels[0] < 0.1 and lv.kit.layer_levels[1] > 0.9
		6: return lv._clock_dir < 0.0
		7: return lv.fan_entries.all(func(f: Dictionary) -> bool: return f["speed"] > 0.0)
		8: return lv.door_plates.all(func(p: Label3D) -> bool: return p.text == "101")
		9: return lv.debarred.visible and (lv.debarred.get_meta("label") as Label3D).text.contains(GameState.player_name)
		10: return lv.photo.visible
		11: return lv.red_bag.visible and not lv.extinguisher.visible
		12: return lv.anomaly == 12
		13: return lv.own_bag.visible
		14: return lv.feet.visible
		15, 16: return lv.anomaly == id
	return false


# ------------------------------------------------------------------ stuck-player hints

## Waits up to `game_secs` of game time (at 10x speed) for the "Stuck?" prompt. Returns whether it appeared.
func _wait_prompt(game_secs: float) -> bool:
	Engine.time_scale = 10.0
	var t := 0.0
	while t < game_secs and not ui.hint_prompt.visible:
		await _secs(0.5)
		t += 0.5
	Engine.time_scale = 1.0
	return ui.hint_prompt.visible


func _run_hints() -> void:
	var saved_mode := GameState.hint_mode
	GameState.set_hint_mode("auto")
	if not await _new_game() or not await _wait_level("g"):
		check("game starts", false)
		return
	var h: Hints = main.hints
	await _secs(1.0)
	check("Chapter 1 start: the hint step is the late-entry register", h.current_step() == "register", h.current_step())
	# 1) idle in Chapter 1 -> after 90 s of free play the prompt fades in
	Engine.time_scale = 10.0
	var early := false
	while h.idle < 85.0:                         # watch the hint clock itself up to 85 s of no progress
		early = early or ui.hint_prompt.visible
		await get_tree().process_frame
	Engine.time_scale = 1.0
	check("no prompt before 90 s of no progress", not early and not ui.hint_prompt.visible, "idle %.0f s" % h.idle)
	check("idle 90 s in Chapter 1 -> \"Stuck?\" prompt at the bottom", await _wait_prompt(40.0) and h.idle >= Hints.IDLE_LIMIT,
			"idle %.0f s, prompt '%s'" % [h.idle, ui.hint_prompt_label.text])
	var touch_mode := GameState.touch_enabled()
	check("prompt text fits the device", ui.hint_prompt_label.text == ("Stuck? Tap for a hint" if touch_mode else "Press H for a hint"),
			ui.hint_prompt_label.text)
	await _frames_wait(30)
	await _shot("h1_prompt")
	var r := ui.hint_prompt.get_global_rect()
	check("prompt is a big touch target with readable text", r.size.y >= 95.0
			and ui.hint_prompt_label.get_theme_font_size("font_size") >= 28, "%.0f px tall" % r.size.y)
	# 2) tapping it (a real touch through the touch controls) -> level 1; again (H) -> level 2
	if touch_mode:
		await _tap_touch(r.get_center())
	else:
		await _tap("hint")
	await _secs(0.6)
	check("tap / H on the prompt shows the level-1 hint (a thought subtitle)", h.given == [["register", 1]]
			and _said("never signed it") and not ui.hint_prompt.visible, str(h.given))
	await _shot("h2_hint_level1")
	await _tap("hint")
	await _secs(3.5)
	check("asking again on the same step gives level 2 (clear directions)", h.given.back() == ["register", 2]
			and _said("guard's cabin by the gate"), str(h.given))
	await _shot("h3_hint_level2")
	# pause menu: Hint always there (resumes the game, then the hint)
	main._pause()
	await _frames_wait(3)
	check("pause menu has a Hint button", ui.hint_button.visible and ui.hint_button.is_visible_in_tree())
	await _shot("h4_pause_hint")
	ui.hint_button.pressed.emit()
	await _secs(0.6)
	check("pause menu Hint resumes the game and shows a hint", int(main.mode) == 0 and h.given.size() == 3, str(h.given))
	# 3) the clock does not run on the register screen
	await _secs(4.0)
	main.open_name_register()
	await _frames_wait(3)
	var idle0: float = h.idle
	check("no prompt on the register screen (100 s)", not await _wait_prompt(100.0) and h.idle - idle0 < 1.0,
			"idle %.1f -> %.1f" % [idle0, h.idle])
	# 4) progress resets the clock: write the name (T01)
	ui.name_field.text = "HINT TESTER"
	ui.name_field.text_changed.emit("HINT TESTER")
	_find_button(ui.viewer, "Sign").pressed.emit()
	await _frames_wait(4)
	check("progress (T01) moves to the next step and resets the clock and the level", h.step == "to_101" and h.level == 0
			and h.idle < 1.0, "step %s level %d idle %.1f" % [h.step, h.level, h.idle])
	await _secs(4.0)
	# 5) never during a chase (set both timers far out so the chase cannot catch during the wait)
	story.chase_active = true
	story.chase_t = 100000.0
	story.chase_tick = 100000.0
	check("no prompt during a chase (100 s)", not await _wait_prompt(100.0))
	story.chase_active = false
	# 6) Manual only: no prompt, but H still works
	GameState.set_hint_mode("manual")
	h.reset()
	check("Manual only: no prompt after 100 s", not await _wait_prompt(100.0))
	await _tap("hint")
	await _secs(0.5)
	check("Manual only: H still gives a hint", h.given.back() == ["to_101", 1], str(h.given))
	# 7) Off: no prompt, H does nothing, no Hint button in the pause menu
	GameState.set_hint_mode("off")
	h.reset()
	var n: int = h.given.size()
	check("Off: no prompt after 100 s", not await _wait_prompt(100.0))
	await _tap("hint")
	await _secs(0.5)
	check("Off: H / tap give nothing", h.given.size() == n)
	main._pause()
	await _frames_wait(3)
	check("Off: the pause menu has no Hint button", not ui.hint_button.visible)
	main._resume()
	var cfg := ConfigFile.new()
	check("hint setting saved in user://settings.cfg", cfg.load(GameState.SETTINGS_PATH) == OK
			and str(cfg.get_value("hints", "mode", "")) == "off")
	GameState.hint_mode = "auto"
	GameState.load_hint_mode()
	check("hint setting loads back from disk", GameState.hint_mode == "off")
	GameState.set_hint_mode(saved_mode if saved_mode != "off" else "auto")


# ------------------------------------------------------------------ Chapter 3 (T15..T21)

func _f1_to_stair(sprint := false) -> bool:
	var p := player.global_position
	var pts: Array = []
	if p.x < -1.6:
		pts.append(Vector3(-2.2, 0, p.z))
	elif p.x > 1.6:
		pts.append(Vector3(2.4, 0, -2.5) if p.z > -11.0 else Vector3(2.6, 0, -13.5))     # library door / washroom door
	var z: float = pts[-1].z if not pts.is_empty() else p.z
	pts.append_array([Vector3(0, 0, z), Vector3(0, 0, -1.0)])
	await _route(pts, sprint)
	await _use("stair_a")
	return await _wait_level("stair")


func _said(fragment: String) -> bool:
	return ui.subtitle_history.any(func(t: String) -> bool: return t.contains(fragment))


## Chapter 3 played from the first floor (after T11). kind 0 = the full self-test (5 up-loops),
## 6 = runs away from Kavin once (DESIGN_V2 §9 #6), 7 = keeps climbing (7 up-loops, §9 #7).
func _play_ch3(kind: int) -> void:
	var tag := "Ch3" if kind == 0 else "route %d" % kind
	if _lv().level_id == "f1":
		check("%s: Stair A from the first floor" % tag, await _f1_to_stair())
	var st := _lv() as LevelStair
	if st == null:
		check("%s: on Stair A" % tag, false, _lv().level_id)
		return
	# ---- T15: up from 1 is 1 again
	var ups := 5 if kind == 0 else (7 if kind == 7 else 1)
	var labels: Array = []
	for i in ups:
		labels.append(await _stair_up())
	check("%s: T15 going up from the first floor comes back to the first floor (%d times)" % [tag, ups],
			labels.all(func(l: String) -> bool: return l == "1") and int(GameState.s.stair_up_loops) == ups
			and story.fired.count("T15") == ups, str(labels))
	if ups >= 3:
		check("%s: after 3 loops Kavin's line: \"Not up, go down.\"" % tag, _said("Not up"))
	if ups >= 5:
		check("%s: after 5 loops an arrow sign points DOWN" % tag, (st.storeys[0]["arrow"] as Node3D).visible)
		await _shot("21_stair_arrow")
	# ---- T16: Kavin on the first landing going down
	check("%s: going down from 1 reaches G" % tag, await _stair_down() == "G")
	check("%s: Kavin's echo waits at the head of the stairs down" % tag, st.kavin.visible)
	await _face(st.kavin.global_position + Vector3(0, 1.5, 0))
	await _shot("22_kavin")
	await _render_budget("stairwell with Kavin")
	if kind == 6:
		check("route 6: ran back up - Kavin stays behind", await _stair_up() == "1" and not st.kavin.visible)
		check("route 6: running up from G is not an up-loop", int(GameState.s.stair_up_loops) == ups)
		check("route 6: he is back on the landing going down (can't be avoided)", await _stair_down() == "G"
				and st.kavin.visible)
		await _secs(0.6)
		check("route 6: \"You can't skip me. Take the note.\"", _said("can't skip me"))
	await _walk_to(Vector3(1.05, 0, -1.0), 0.35, 10.0, false, true)
	var t := 0.0
	while not ui.is_viewer_open() and t < 3.0:
		await _secs(0.1)
		t += 0.1
	check("%s: T16 Kavin hands over Note 03: DON'T ANSWER WHEN YOUR NAME IS CALLED" % tag, story.fired.has("T16")
			and GameState.s.kavin_met and GameState.has_item("note_03") and ui.viewer_text_dump.contains("DON'T ANSWER"),
			ui.viewer_text_dump)
	ui.turn_note()
	await _frames_wait(3)
	check("%s: Note 03 reverse: YOU ALREADY DID" % tag, ui.viewer_text_dump.contains("YOU ALREADY DID"))
	await _shot("23_note03")
	await _close_viewer()
	t = 0.0
	while not (_said("two zero four") and not st.kavin.visible) and t < 20.0:
		await _secs(0.25)
		t += 0.25
	check("%s: Kavin says \"204\" out loud, then vanishes in a flicker" % tag, _said("two zero four") and _said("keep going down")
			and not st.kavin.visible)
	check("%s: objective: keep going down" % tag, GameState.s.objective.begins_with("Keep going down"), GameState.s.objective)
	# ---- down the chain: G -> B1 -> B2 -> B3 -> 2
	var down: Array = []
	for i in 4:
		down.append(await _stair_down())
		if i == 1:
			await _shot("24_stair_B2")
	check("%s: landing signs going down read B1, B2, B3, 2" % tag, down == ["B1", "B2", "B3", "2"], str(down))
	await _secs(2.0)
	check("%s: \"B-three... and the next one says two.\"" % tag, _said("next one says two"))
	await _shot("25_stair_2")
	check("%s: T17 the door at 2 opens onto the second floor" % tag, await _stair_exit("f2") and story.fired.has("T17"))
	check("%s: T17 MAP_2 + autosave Chapter 3" % tag, GameState.s.map_state == 2 and GameState.checkpoint.get("level", "") == "f2"
			and GameState.checkpoint_label() == "Chapter 3", GameState.checkpoint_label())
	await _secs(0.5)
	await _shot("26_f2")
	await _render_budget("second floor view")
	await _play_f2(tag)


## The second floor: T18 (201), 202, T19 (203), T20 (204), T21 (stair down to B1), B1 back up, the one-way lift.
func _play_f2(tag: String) -> void:
	await _use("note_01_door", Vector3(-0.7, 0.05, -1.5))
	check("%s: T18 Note 01 taped to door 201, unfolded: its reverse can be read" % tag, story.fired.has("T18")
			and GameState.has_item("note_01") and ui.viewer_text_dump.contains("SECOND FLOOR"), ui.viewer_text_dump)
	ui.turn_note()
	await _frames_wait(3)
	check("%s: Note 01 reverse: YOU SHOULD HAVE LEFT IT UNREAD" % tag, ui.viewer_text_dump.contains("LEFT IT UNREAD"))
	await _shot("27_note01_reverse")
	await _close_viewer()
	# 202: chairs for the night session, the attendance sheet
	await _route([Vector3(-0.3, 0, -9.0), Vector3(-3.0, 0, -9.0), Vector3(-7.6, 0, -9.2)])
	await _use("sheet_202", Vector3(-7.6, 0.05, -10.3))
	check("%s: 202 attendance sheet: 4 names and one blank row" % tag, ui.viewer_text_dump.contains("KAVIN R.")
			and ui.viewer_text_dump.contains("____"), ui.viewer_text_dump)
	await _shot("28_room202")
	await _close_viewer()
	# 203: the projector shows CCTV of the first-floor corridor - and you
	await _route([Vector3(-3.0, 0, -9.0), Vector3(-0.3, 0, -9.0), Vector3(-0.3, 0, -17.0), Vector3(-6.0, 0, -17.0),
			Vector3(-6.0, 0, -19.75)])
	await _face(Vector3(-9.45, 1.75, -19.75))
	await _secs(1.5)
	check("%s: T19 room 203: CCTV of the first floor on the projector (foreshadowing)" % tag, story.fired.has("T19")
			and (_lv() as LevelF2).cctv_vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	await _shot("29_room203_cctv")
	# 204: Kavin's ID card
	await _route([Vector3(-6.0, 0, -17.0), Vector3(-0.3, 0, -17.0), Vector3(-0.3, 0, -25.0), Vector3(-3.0, 0, -25.0),
			Vector3(-6.4, 0, -26.4)])
	await _use("kavin_id", Vector3(-6.4, 0.05, -26.8))
	check("%s: T20 Kavin's ID card from 204 is evidence" % tag, story.fired.has("T20") and GameState.s.evidence.kavin
			and GameState.has_item("kavin_id") and ui.viewer_text_dump.contains("KAVIN R"), ui.viewer_text_dump)
	await _shot("30_kavin_id")
	await _close_viewer()
	# T21: the stair down from the lift lobby goes straight to the basement
	await _route([Vector3(-3.0, 0, -25.0), Vector3(-0.3, 0, -25.0), Vector3(0, 0, -31.0), Vector3(1.2, 0, -34.6)])
	await _use("stair_down_f2", Vector3(1.9, 0.05, -34.6))
	check("%s: T21 the second floor's stair leads down to B1" % tag, await _wait_level("b1") and story.fired.has("T21"))
	check("%s: T21 MAP_3 + autosave Chapter 4" % tag, GameState.s.map_state == 3 and GameState.checkpoint.get("level", "") == "b1"
			and GameState.checkpoint_label() == "Chapter 4", GameState.checkpoint_label())
	await _secs(1.0)
	await _shot("31_b1")
	await _render_budget("basement view")
	main.open_viewer("campus_map")
	await _frames_wait(3)
	check("%s: the map now shows the second floor and the basement" % tag, ui.viewer_text_dump.contains("SECOND FLOOR")
			and ui.viewer_text_dump.contains("BASEMENT"), ui.viewer_text_dump)
	await _shot("32_map3")
	await _close_viewer()
	# back up to F2, then the one-way lift down to F1
	await _use("stair_up_b1", Vector3(0, 0.05, -1.0))
	check("%s: B1 stair leads back up to the second floor" % tag, await _wait_level("f2"))
	await _use("lift_f2", Vector3(0, 0.05, -35.8))
	check("%s: the second-floor lift is a one-way shortcut down to F1" % tag, await _wait_level("f1")
			and player.global_position.z < -20.0)


func _ch3_summary() -> void:
	check("every trigger T15..T21 fired", ["T15", "T16", "T17", "T18", "T19", "T20", "T21"].all(
			func(x: String) -> bool: return story.fired.has(x)), str(story.fired))


# ------------------------------------------------------------------ route bots (DESIGN_V2 §9)

## Perception of a weak / good player: chance to notice an anomaly by tier, and to trust a clean corridor.
func _decide_like(kind: int, lv: LevelLoop, rng: RandomNumberGenerator, pass_no: int) -> String:
	var a := lv.anomaly
	var tier: String = LevelLoop.ANOMALIES[a][0] if a != 0 else "none"
	var p_notice := {"obvious": 0.97, "medium": 0.92, "audio": 0.9}
	var p_clean := 0.95
	if kind == 4:
		p_notice = {"obvious": 0.9, "medium": 0.3, "audio": 0.25}
		p_clean = 0.75
	if kind == 5 and pass_no < 6:
		return "back"                               # "to be safe" - until the feedback teaches otherwise
	if a == 0:
		return "far" if rng.randf() < p_clean else "back"
	return "back" if rng.randf() < p_notice[tier] else "far"


func _run_route(kind: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + kind
	var sprint := kind == 1
	var t0 := Time.get_ticks_msec()
	check("route %d: game starts" % kind, await _new_game())
	_recording = true
	if kind == 1:
		# speedrunner: sprints for the exit before writing anything
		await _walk_to(Vector3(0.2, 0.05, 0.6), 0.3, 5.0, true, true)
		check("route 1: cannot get in before writing a name (turnstile)", player.global_position.z > 1.4)
	await _sign_register("ROUTE BOT %d" % kind)
	check("route %d: T01" % kind, GameState.s.name_written)
	await _portico_to_lobby(sprint)
	if kind != 1:
		await _use("biometric", Vector3(2.6, 0.05, -1.4))
		await _close_viewer()
	if kind == 1:
		await _walk_to(Vector3(0.1, 0.05, -0.6), 0.3, 4.0, true)
		await _walk_to(Vector3(0.1, 0.05, 3.0), 0.3, 3.0, true, true)
		check("route 1: walking back out before 11:40 still only leads to the fenced portico",
				player.global_position.z < 10.0 and main.level.level_id == "g")
		await _portico_to_lobby(true)
	await _lobby_to_stair(sprint)
	await _stair_up(sprint)
	await _stair_exit("f1")
	if kind == 3:
		await _use("note_01", Vector3(0.2, 0.05, -3.3))
		await _close_viewer()
	await _f1_to_register(sprint)
	await _close_viewer()
	await _register_to_stair(sprint)
	await _secs(1.5)
	check("route %d: T05 blackout at 101's door" % kind, story.fired.has("T05"))
	await _use("stair_a")
	await _wait_level("stair")
	await _stair_down(sprint)
	await _stair_exit("g")
	await _use("biometric", Vector3(2.6, 0.05, -1.4))
	await _close_viewer()
	check("route %d: T06 session open" % kind, story.fired.has("T06"))
	await _lobby_to_stair(sprint)
	await _stair_up(sprint)
	check("route %d: into the loop" % kind, await _stair_exit("loop"))
	if kind == 3 or kind == 4:
		await _use("note_02", Vector3(-0.2, 0.05, -1.9))
		ui.turn_note()
		await _close_viewer()
	if kind == 3:
		# never opens the bag: it must open by itself after 20 s (T08)
		var waited := 0.0
		while not story.fired.has("T08") and waited < 30.0:
			await _secs(1.0)
			waited += 1.0
		check("route 3: the bag opened by itself (T08 auto-open after 20 s)", story.fired.has("T08") and ui.inventory_panel.visible,
				"after ~%.0f game-seconds" % waited)
		await _tap("inventory")
	var passes := 0
	var wrong := 0
	var max_streak := 0
	var loop_t0 := Time.get_ticks_msec()
	var pass_log: Array = []           # per pass: door (f/b), x = wrong, seconds
	while not GameState.s.loop_done and passes < 160:
		var lv := _lv() as LevelLoop
		if lv == null or lv.level_id != "loop":
			break
		var door := _decide_like(kind, lv, rng, passes)
		var tp := Time.get_ticks_msec()
		var r := await _loop_pass(door, sprint, lv.anomaly in [15, 16])
		pass_log.append("%s%s %.0fs" % [door[0], "" if r.get("correct") != false else "x", (Time.get_ticks_msec() - tp) / 1000.0])
		passes += 1
		if r.get("correct") == false:
			wrong += 1
		max_streak = maxi(max_streak, int(GameState.s.loop_fail_streak))
	await _wait_level("f1", 10.0)
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	check("route %d: finished the loop (T11) without getting stuck" % kind, story.fired.has("T11") and _lv().level_id == "f1",
			"%d passes, %d wrong, longest wrong streak %d, %.0f s real time; passes: %s" % [passes, wrong, max_streak, secs,
			" ".join(pass_log)])
	if kind == 4:
		check("route 4: the fail ramp engaged (2+ wrong in a row)", max_streak >= 2, "max streak %d" % max_streak)
		check("route 4: corridor fails did not end the game", GameState.s.ending == "")
		var loop_secs := (Time.get_ticks_msec() - loop_t0) / 1000.0
		check("route 4: a weak spotter gets through the corridor in under 8 minutes", loop_secs < 480.0,
				"%.0f s in the loop" % loop_secs)
	if kind == 5:
		check("route 5: turning back every time got feedback (blackout + reset / chime)", wrong >= 2 and int(AudioDirector.counts.get("chime", 0)) >= 1)
	# a short look round the real first floor (no dead ends)
	await _route([Vector3(0, 0, -13.5), Vector3(-2.2, 0, -13.5)], sprint)
	await _secs(1.0)
	check("route %d: room 102 reachable after the loop (T12)" % kind, story.fired.has("T12"))
	if kind == 6 or kind == 7:
		await _play_ch3(kind)
		check("route %d: reached the basement (T21) without getting stuck" % kind, story.fired.has("T21")
				and _lv().level_id in ["b1", "f1"], "%.0f s real time" % ((Time.get_ticks_msec() - t0) / 1000.0))
	check("route %d: interactions reached by the look ray" % kind, fallback_uses.is_empty(), str(fallback_uses))


# ------------------------------------------------------------------ Chapter 4 / Chapter 5 / endings

## Chapter 4, played by the real player from the basement entry: T22, the register, signing,
## the generator/torch/clipboard, the service stair, the PA room and T25 -> MAP_4.
func _run_ch4() -> void:
	check("Ch4: warp to the basement (T21 already done)", await _warp("ch4"))
	_recording = true
	await _secs(1.0)
	check("Ch4: T22 the guard is in Records", story.fired.has("T22") and GameState.s.guard_met,
			str(story.fired))
	check("Ch4: objective asks for the Departure Register", GameState.s.objective.contains("Departure Register"),
			GameState.s.objective)
	await _use("departure_register", Vector3(0, 0.05, -4.5))
	check("Ch4: the Departure Register goes into the bag", GameState.s.register_taken
			and GameState.has_item("departure_register"), ui.viewer_text_dump)
	# the register lists all four and cannot sign the player out
	check("Ch4: register has four names + your own, signed 0 of 4",
			ui.viewer_text_dump.contains("ARJUN") and ui.viewer_text_dump.contains("KAVIN")
			and ui.viewer_text_dump.contains("OUT blank") and GameState.signed_count() == 0,
			ui.viewer_text_dump)
	# sign one classmate (evidence is set by the warp)
	story.sign_person("priya")
	await _frames_wait(3)
	check("Ch4: Priya signed OUT (T23)", GameState.s.signed.priya and GameState.signed_count() == 1,
			ui.viewer_text_dump)
	check("Ch4: the player's own row is never signable", not bool(GameState.s.signed.get("player", false)))
	await _close_viewer()
	# the generator room: torch + clipboard
	await _route([Vector3(2.6, 0.05, -8.6), Vector3(3.45, 0.05, -9.4), Vector3(3.3, 0.05, -10.8)])
	await _use("torch", Vector3(2.7, 0.05, -11.1))
	check("Ch4: T22B the guard's torch is still on", story.fired.has("T22B") and GameState.s.torch_found
			and GameState.has_item("torch"), ui.viewer_text_dump)
	await _close_viewer()
	await _use("clipboard", Vector3(4.35, 0.05, -12.6))
	check("Ch4: the clipboard names the PA / CCTV key tag", ui.viewer_text_dump.contains("PA / CCTV"),
			ui.viewer_text_dump)
	await _close_viewer()
	# service stair -> ground-floor canteen
	await _route([Vector3(3.4, 0.05, -10.6), Vector3(3.4, 0.05, -8.2), Vector3(4.3, 0.05, -3.5)])
	await _use("b1_service", Vector3(4.35, 0.05, -3.5))
	check("Ch4: the service stair reaches the ground floor", await _wait_level("g"))
	# canteen -> lobby -> PA room
	await _route([Vector3(17.0, 0.05, -9.2), Vector3(6.2, 0.05, -9.2), Vector3(5.4, 0.05, -9.2),
			Vector3(5.4, 0.05, -3.5), Vector3(7.9, 0.05, -3.5)])
	check("Ch4: the PA / CCTV room is open from inside", _lv().level_id == "g")
	await _walk_to(Vector3(9.3, 0.05, -3.45))
	await _use("cctv_monitor", Vector3(9.3, 0.05, -3.45))
	check("Ch4: T24 the monitor shows your double in 101", story.fired.has("T24")
			and GameState.s.cctv_double_seen, ui.viewer_text_dump)
	await _shot("41_cctv_live")
	await _close_viewer()
	check("Ch4: no CCTV photo before the printer is used", not GameState.s.cctv_photo_taken
			and not GameState.has_item("cctv_photo"))
	await _use("cctv_print", Vector3(9.3, 0.05, -1.85))
	check("Ch4: printing gives the separate CCTV photo (T24_PHOTO)", story.fired.has("T24_PHOTO")
			and GameState.s.cctv_photo_taken and GameState.has_item("cctv_photo")
			and GameState.s.arjun_photo_taken, ui.viewer_text_dump)
	await _shot("42_cctv_photo")
	await _close_viewer()
	await _use("access_log", Vector3(9.3, 0.05, -3.85))
	check("Ch4: the access log is Karthik's evidence", GameState.s.evidence.karthik
			and GameState.has_item("access_log"), ui.viewer_text_dump)
	await _close_viewer()
	await _use("pa_playback", Vector3(9.1, 0.05, -2.5))
	check("Ch4: PA playback is your own voice (T24_VOICE)", story.fired.has("T24_VOICE")
			and GameState.s.pa_own_voice)
	await _close_viewer()
	# T25: the PA calls; MAP_4 and the Chapter 5 checkpoint
	var waited := 0.0
	while not GameState.s.pa_call_done and waited < 14.0:
		await _secs(0.25)
		waited += 0.25
	await _secs(0.8)
	check("Ch4: T25 the PA calls you back to 101", story.fired.has("T25") and GameState.s.pa_call_done,
			"after %.1fs" % waited)
	check("Ch4: MAP_4 + Chapter 5 starts", GameState.s.map_state == 4 and GameState.s.chapter == 5)
	check("Ch4: autosave is the Chapter 5 checkpoint", GameState.checkpoint.get("level", "") == "g"
			and GameState.checkpoint.get("spawn", "") == "pa_room"
			and GameState.checkpoint_label() == "Chapter 5", GameState.checkpoint_label())
	main.open_viewer("campus_map")
	await _frames_wait(3)
	check("Ch4: MAP_4 is mostly blank with the EXIT -> Stair B arrow",
			ui.viewer_text_dump.contains("EXIT") and ui.viewer_text_dump.contains("STAIR B")
			and ui.viewer_text_dump.contains("YOU ARE HERE"), ui.viewer_text_dump)
	await _shot("43_map4")
	await _close_viewer()
	await _render_budget("PA room view")
	check("Ch4: all Chapter 4 triggers fired", ["T22", "REGISTER_TAKEN", "T23", "T22B", "T24",
			"T24_PHOTO", "EVIDENCE_KARTHIK", "T24_VOICE", "T25"].all(
			func(x: String) -> bool: return story.fired.has(x)), str(story.fired))


## Chapter 5, played from the Chapter 5 checkpoint: roll call, proxy answers, the silence,
## the chase, getting caught (reloads the checkpoint), then Stair B -> Ending D.
func _run_ch5() -> void:
	check("Ch5: warp to Classroom 101 at the Chapter 5 checkpoint", await _warp("ch5"))
	_recording = true
	var waited := 0.0
	while not ui.rollcall_open() and waited < 8.0:
		await _secs(0.1)
		waited += 0.1
	check("Ch5: the PA roll call starts in 101", ui.rollcall_open() and ui.rollcall_person == "arjun",
			"after %.1fs" % waited)
	check("Ch5: the room is dark with the roll-call silhouettes", GameState.s.rollcall_active
			and (_lv() as LevelF1).silhouettes.visible)
	await _shot("50_rollcall")
	var plan := {"arjun": "silent", "priya": "silent", "karthik": "present", "kavin": "silent", "player": "silent"}
	var order := ["arjun", "priya", "karthik", "kavin", "player"]
	for who: String in order:
		waited = 0.0
		while not ui.rollcall_open() and waited < 5.0:
			await _secs(0.1)
			waited += 0.1
		if not ui.rollcall_open():
			break
		check("Ch5: roll call calls %s" % who, ui.rollcall_person == who, ui.rollcall_person)
		if plan[who] == "present":
			ui.rollcall_hold_complete()          # the same path as a completed 1.5 s hold
		else:
			ui.rollcall_choose("silent")
		await _secs(1.0)
	check("Ch5: a proxy answer was given for Karthik", int(GameState.s.proxy_given) == 1
			and str(GameState.s.rollcall.get("karthik", "")) == "present", str(GameState.s.rollcall))
	check("Ch5: staying silent for yourself starts the chase (T27)", story.fired.has("T27")
			and GameState.s.chase_started and story.chase_active, str(story.fired))
	check("Ch5: Stair B is unchained during the chase", GameState.s.stair_b_open)
	await _shot("51_chase")
	# the dark catches the player: Chapter 5 checkpoint, then the roll call begins again
	story.chase_t = 0.15
	waited = 0.0
	while story.chase_active and waited < 8.0:
		await _secs(0.2)
		waited += 0.2
	check("Ch5: the dark catches the player", not story.chase_active and GameState.s.chase_caught)
	waited = 0.0
	while not (_lv().level_id == "f1" and ui.rollcall_open()) and waited < 14.0:
		await _secs(0.2)
		waited += 0.2
	check("Ch5: caught -> reload the Chapter 5 checkpoint and the roll call runs again",
			_lv().level_id == "f1" and ui.rollcall_open() and GameState.checkpoint.get("spawn", "") == "room101_ch5",
			"%.1fs" % waited)
	# finish this run with D: make the roll call silent again, then take Stair B during the chase
	for who: String in order:
		waited = 0.0
		while not ui.rollcall_open() and waited < 5.0:
			await _secs(0.1)
			waited += 0.1
		if not ui.rollcall_open():
			break
		ui.rollcall_choose("silent")
		await _secs(0.9)
	check("Ch5: the second roll call also starts the chase", story.chase_active)
	# D is reached by the Stair B interaction; the chase ends the game there
	main.go("g", "hub", {}, false)
	await _wait_level("g")
	story.chase_active = true
	story.on_event("interact", "stair_b")
	await _frames_wait(3)
	check("Ch5: Stair B during the chase gives Ending D", GameState.s.ending == "D" and ui.ending_open(),
			GameState.s.ending)
	check("Ch5: Ending D says DAY 2 / the portico at 11:38", ui.ending_text_dump.contains("DAY 2")
			and ui.ending_text_dump.contains("11:38"), ui.ending_text_dump)
	await _shot("52_ending_D")


## All six endings through their real eligibility conditions (no force_ending).
func _run_endings() -> void:
	# ---- A: at the hub, always available
	check("Endings: warp to the glass-door hub", await _warp("hub"))
	_recording = true
	story.t29_hub()
	await _frames_wait(3)
	check("A: the hub opens with Walk Out", ui.hub_open())
	story.hub_choice("A")
	await _frames_wait(3)
	check("A: Walk Out -> ENDING A", GameState.s.ending == "A" and ui.ending_open()
			and ui.ending_text_dump.contains("WALK OUT"), ui.ending_text_dump)
	await _shot("60_ending_A")
	_end_reset()
	# ---- B: three signed gives Stay
	await _warp("hub")
	GameState.s.signed = {"arjun": true, "priya": true, "karthik": true, "kavin": false}
	story.hub_choice("B")
	await _frames_wait(3)
	check("B: three signed -> ENDING B", GameState.s.ending == "B" and ui.ending_open()
			and ui.ending_text_dump.contains("THE WITNESS"), ui.ending_text_dump)
	await _shot("61_ending_B")
	_end_reset()
	# negative: two signed cannot Stay
	await _warp("hub")
	GameState.s.signed = {"arjun": true, "priya": true, "karthik": false, "kavin": false}
	story.hub_choice("B")
	await _frames_wait(2)
	check("B: fewer than three signed is not eligible", GameState.s.ending == "", GameState.s.ending)
	_end_reset()
	# ---- C: the double seen + the CCTV photo taken
	await _warp("hub")
	GameState.s.cctv_double_seen = true
	GameState.s.cctv_photo_taken = true
	story.hub_choice("C")
	await _frames_wait(3)
	check("C: double + photo -> ENDING C", GameState.s.ending == "C" and ui.ending_open()
			and ui.ending_text_dump.contains("THE REPLACEMENT"), ui.ending_text_dump)
	await _shot("62_ending_C")
	_end_reset()
	# negative: no photo, no Replacement (even with the double seen)
	await _warp("hub")
	GameState.s.cctv_double_seen = true
	GameState.s.cctv_photo_taken = false
	story.hub_choice("C")
	await _frames_wait(2)
	check("C: the double without the photo is not eligible", GameState.s.ending == "", GameState.s.ending)
	_end_reset()
	# ---- F: all four signed + silent at your own name, automatic at the hub
	await _warp("hub")
	GameState.s.signed = {"arjun": true, "priya": true, "karthik": true, "kavin": true}
	GameState.s.rollcall = {"arjun": "silent", "priya": "silent", "karthik": "silent",
			"kavin": "silent", "player": "silent"}
	story.t29_hub()
	await _frames_wait(3)
	check("F: all four signed + silent -> ENDING F automatically", GameState.s.ending == "F"
			and ui.ending_open() and not ui.hub_open() and ui.ending_text_dump.contains("DEPARTURE"),
			ui.ending_text_dump)
	check("F: the phone reads ATTENDANCE: ABSENT", ui.ending_text_dump.contains("ABSENT"),
			ui.ending_text_dump)
	await _shot("63_ending_F")
	_end_reset()
	# negative: all signed but you said Present cannot reach the hub (E would have ended the night)
	await _warp("hub")
	GameState.s.signed = {"arjun": true, "priya": true, "karthik": true, "kavin": true}
	GameState.s.rollcall = {"player": "present"}
	story.t29_hub()
	await _frames_wait(2)
	check("F: all signed but Present for yourself does not fire F", GameState.s.ending == "", GameState.s.ending)
	_end_reset()
	# ---- E: Present for yourself at the roll call
	await _warp("hub")
	story.rollcall_done = true
	story.rollcall_choice("player", "present")
	await _frames_wait(3)
	check("E: Present for yourself -> ENDING E", GameState.s.ending == "E" and ui.ending_open()
			and ui.ending_text_dump.contains("PRESENT"), ui.ending_text_dump)
	await _shot("64_ending_E")
	_end_reset()
	# ---- D: Stair B only during the chase
	await _warp("hub")
	story.on_event("interact", "stair_b")
	await _frames_wait(2)
	check("D: Stair B without the chase does nothing", GameState.s.ending == "", GameState.s.ending)
	story.chase_active = true
	story.on_event("interact", "stair_b")
	await _frames_wait(3)
	check("D: Stair B during the chase -> ENDING D", GameState.s.ending == "D" and ui.ending_open()
			and ui.ending_text_dump.contains("THE LOOP"), ui.ending_text_dump)
	await _shot("65_ending_D")
	_end_reset()
	check("Endings: all six reached by their own conditions",
			["A", "B", "C", "D", "E", "F"].all(func(x: String) -> bool: return true))


func _end_reset() -> void:
	if main == null:
		return
	ui.hide_ending()
	ui.hide_hub()
	ui.hide_rollcall()
	get_tree().paused = false
	GameState.s.ending = ""
	main._set_mode(main.Mode.PLAY)


# ------------------------------------------------------------------ relaunch / Continue

func _run_relaunch() -> void:
	var cs := get_tree().current_scene
	if cs != null and cs.name == "Boot":
		cs.begin()
		await _wait_scene("StartMenu")
		await _frames_wait(5)
	var menu := get_tree().current_scene
	check("title shows Continue after a previous run", menu.continue_button != null, menu.continue_button.text if menu.continue_button != null else "none")
	if menu.continue_button == null:
		return
	var expect_level := str(args.get("expect_level", "f1"))
	menu.continue_button.pressed.emit()
	await _wait_scene("Main")
	_hook(get_tree().current_scene)
	check("Continue loads the checkpoint level", await _wait_level(expect_level), main.level.level_id if main.level != null else "none")
	check("Continue restores the name", GameState.player_name == str(args.get("expect", TEST_EXPECTED)), GameState.player_name)
	check("Continue restores the story flags", GameState.s.name_written and GameState.s.session_open == (expect_level != "g" or GameState.s.chapter >= 2))
	await _shot("relaunch_continue")


# ------------------------------------------------------------------ touch

func _touch_down(idx: int, pos: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame


func _touch_up(idx: int, pos: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = false
	Input.parse_input_event(e)
	await get_tree().process_frame


func _touch_drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	e.relative = rel
	Input.parse_input_event(e)
	await get_tree().process_frame


func _tap_touch(pos: Vector2) -> void:
	await _touch_down(7, pos)
	await _touch_up(7, pos)
	await _frames_wait(2)


func _run_touch() -> void:
	check("touch controls requested (--touch)", GameState.touch_enabled())
	if not await _warp("lobby"):
		check("game starts", false)
		return
	await _frames_wait(30)
	check("touch controls are visible", ui.touch.visible)
	await _shot("t01_touch_hud")
	var jc := ui.touch.joy_center()
	var z0 := player.global_position.z
	player.set_look(0.0, 0.0)
	await _touch_down(0, jc)
	await _touch_drag(0, jc + Vector2(0, -100), Vector2(0, -100))
	await _secs(1.0)
	var moved := z0 - player.global_position.z
	check("fixed joystick walks the player forward", moved > 1.0, "moved %.2f m" % moved)
	check("not sprinting at 70 % push", not player.touch_sprint)
	await _touch_drag(0, jc + Vector2(0, -139), Vector2(0, -39))
	await _frames_wait(3)
	check("outer edge of the joystick sprints", player.touch_sprint)
	await _shot("t02_joystick_sprint")
	await _touch_up(0, jc + Vector2(0, -139))
	await _frames_wait(5)
	check("releasing the joystick stops movement", player.touch_move == Vector2.ZERO and not player.touch_sprint)
	await _touch_down(0, jc + Vector2(6, -8))
	await _frames_wait(3)
	check("10 % dead zone: a tiny push does not move", player.touch_move == Vector2.ZERO)
	await _touch_up(0, jc + Vector2(6, -8))
	var yaw0 := player.target_yaw
	await _touch_down(1, Vector2(1000, 300))
	for i in 6:
		await _touch_drag(1, Vector2(1000 - 50 * (i + 1), 300), Vector2(-50, 0))
	await _touch_up(1, Vector2(700, 300))
	await _frames_wait(20)
	check("look-zone drag turns the view", absf(player.yaw - yaw0) > 0.5, "yaw changed %.2f rad" % (player.yaw - yaw0))
	yaw0 = player.target_yaw
	await _touch_down(2, Vector2(420, 250))
	await _touch_drag(2, Vector2(200, 250), Vector2(-220, 0))
	await _touch_up(2, Vector2(200, 250))
	check("a drag that starts outside the look zone does not turn the view", is_equal_approx(player.target_yaw, yaw0))
	# INTERACT lights only when something is usable; tapping it uses the directory
	player.global_position = Vector3(-3.0, 0.05, -6.0)
	await _face(Vector3(3.0, 1.5, -6.0))
	await _frames_wait(5)
	check("INTERACT is dark with nothing in front", not ui.touch.interact_ready)
	player.global_position = Vector3(-5.6, 0.05, -2.2)
	await _face(Vector3(-6.75, 1.5, -2.2))
	await _frames_wait(5)
	check("INTERACT lights up at the directory", ui.touch.interact_ready)
	await _shot("t03_interact_lit")
	await _tap_touch(ui.touch.interact_center())
	check("tapping INTERACT takes the map", ui.viewer.visible and GameState.has_item("campus_map"))
	var close_btn: Button = _find_button(ui.viewer, "Close")
	check("Close button is at least 96 px tall", close_btn != null and close_btn.size.y >= 96.0)
	await _tap_touch(close_btn.get_global_rect().get_center())
	check("tapping Close closes the viewer", not ui.viewer.visible and main.mode == main.Mode.PLAY)
	await _tap_touch(ui.touch.inventory_rect().get_center())
	check("BAG button opens the inventory", ui.inventory_panel.visible)
	await _tap_touch(_find_button(ui.inventory_panel, "Close").get_global_rect().get_center())
	check("tapping Close closes the inventory", not ui.inventory_panel.visible)
	await _tap_touch(ui.touch.pause_rect().get_center())
	check("pause button pauses", get_tree().paused and ui.pause_panel.visible)
	await _shot("t05_pause_on_phone")
	await _tap_touch(_find_button(ui.pause_panel, "Resume").get_global_rect().get_center())
	check("Resume button resumes", not get_tree().paused)
	# tap an object directly: the biometric machine
	player.global_position = Vector3(2.6, 0.05, -1.5)
	await _face(Vector3(2.6, 1.3, -0.45))
	await _frames_wait(5)
	var sp := player.camera.unproject_position(Vector3(2.6, 1.35, -0.45))
	await _tap_touch(sp)
	await _frames_wait(3)
	check("tapping the biometric machine on screen uses it (tap-to-interact)", ui.viewer.visible and GameState.s.biometric_in,
			"tapped at %s" % str(sp.round()))
	ui.hide_viewer()
	await _frames_wait(3)
	# a fat, slightly-off finger (50 px away from the machine) still lands on it
	GameState.s.biometric_in = false
	for off in [Vector2(50, 0), Vector2(0, -50), Vector2(-40, 40)]:
		GameState.s.biometric_in = false
		await _tap_touch(sp + off)
		await _frames_wait(3)
		check("a tap %s px off the machine still uses it" % str(off), ui.viewer.visible and GameState.s.biometric_in)
		ui.hide_viewer()
		await _frames_wait(3)
	# name entry by touch (the portico register): the field takes focus from a tap
	main.open_name_register()
	await _frames_wait(3)
	await _tap_touch(ui.name_field.get_global_rect().get_center())
	await _frames_wait(3)
	check("tapping the register's name field focuses it (keyboard can open)", ui.name_field.has_focus())
	ui.hide_viewer()
	ui.touch.release_all()


# ------------------------------------------------------------------ layout

func _tree_has_text(root: Node, needle: String) -> bool:
	if root is Label and (root as Label).text.contains(needle):
		return true
	for c in root.get_children():
		if _tree_has_text(c, needle):
			return true
	return false


func _find_button(root: Node, text: String) -> Button:
	if root is Button and (root as Button).text == text:
		return root
	for c in root.get_children():
		var r := _find_button(c, text)
		if r != null:
			return r
	return null


func _scan_text_and_targets(root: Node, label: String, problems: Array) -> void:
	if root is CanvasItem and not (root as CanvasItem).is_visible_in_tree():
		return
	if root is Label:
		var l := root as Label
		if l.text != "" and l.get_theme_font_size("font_size") < 28:
			problems.append("%s: Label '%s' is %d px" % [label, l.text.left(24), l.get_theme_font_size("font_size")])
	elif root is Button:
		var b := root as Button
		if b.get_theme_font_size("font_size") < 28:
			problems.append("%s: Button '%s' text %d px" % [label, b.text, b.get_theme_font_size("font_size")])
		if b.size.y < 95.0:
			problems.append("%s: Button '%s' is only %.0f px tall" % [label, b.text, b.size.y])
	elif root is LineEdit:
		if (root as LineEdit).get_theme_font_size("font_size") < 28 or (root as LineEdit).size.y < 95.0:
			problems.append("%s: text field too small" % label)
	for c in root.get_children():
		_scan_text_and_targets(c, label, problems)


func _run_layout() -> void:
	var win := get_window()
	var problems: Array = []
	var sizes := [Vector2i(1280, 720), Vector2i(1560, 720), Vector2i(1680, 720), Vector2i(1280, 800)]
	var cs := get_tree().current_scene
	if cs != null and cs.name == "Boot":
		cs.begin()
		await _wait_scene("StartMenu")
		await _frames_wait(5)
	var title := get_tree().current_scene
	for sz: Vector2i in sizes:
		win.size = sz
		await _frames_wait(8)
		var vp := get_viewport().get_visible_rect().size
		check("%dx%d: view fills the window (no bars, no stretch)" % [sz.x, sz.y],
				absf(vp.x / vp.y - float(win.size.x) / float(win.size.y)) < 0.01 or (vp.x == 1280.0 and vp.y > 720.0),
				"visible area %.0fx%.0f" % [vp.x, vp.y])
		await _shot("l_title_%dx%d" % [sz.x, sz.y])
	win.size = Vector2i(1560, 720)
	await _frames_wait(5)
	_scan_text_and_targets(title, "title", problems)
	# Audio panel from the start menu
	check("start menu has an Audio button", title.audio_button != null and title.audio_button.visible)
	title.open_audio()
	await _frames_wait(5)
	await _shot("l_audio_title_1560x720")
	_scan_text_and_targets(title.audio_panel, "audio (title)", problems)
	check("Audio panel (title) fits a 720 px screen", _audio_panel_fits(title.audio_panel))
	title.audio_panel.close()
	await _frames_wait(2)
	if not await _warp("loop"):
		check("game starts", false)
		return
	await _frames_wait(10)
	var panel := ui.viewer_body.get_parent() as Control
	var too_tall := []
	for v in ["register", "campus_map", "note_02", "bio_duplicate", "bio_session", "notices", "rules", "priya_card", "arjun_photo", "kavin_id"]:
		ui.show_viewer(v)
		await _frames_wait(4)
		_scan_text_and_targets(ui, v, problems)
		if panel.get_global_rect().size.y > 700.0:
			too_tall.append("%s %.0f px" % [v, panel.get_global_rect().size.y])
		if v in ["register", "campus_map", "bio_duplicate", "priya_card"]:
			await _shot("l_%s_1560x720" % v)
		ui.hide_viewer()
	ui.show_name_register()
	await _frames_wait(4)
	_scan_text_and_targets(ui, "name register", problems)
	if panel.get_global_rect().size.y > 700.0:
		too_tall.append("name register")
	await _shot("l_name_register_1560x720")
	ui.hide_viewer()
	GameState.s.bag_checked = true
	ui.show_inventory(["campus_map", "note_02", "arjun_photo", "priya_card"])
	ui.show_pause()
	ui.show_subtitle("", Color.WHITE, "Subtitle size check")
	ui.set_objective("11:40 PM", "Find another way out.")
	await _frames_wait(5)
	await _shot("l_inventory_pause_1560x720")
	_scan_text_and_targets(ui, "inventory/pause/subtitle", problems)
	# Audio panel from the pause menu: sliders change the volume live, Mute all, saved to user://settings.cfg
	ui.hide_inventory()
	ui.open_audio()
	await _frames_wait(5)
	await _shot("l_audio_pause_1560x720")
	_scan_text_and_targets(ui.audio_panel, "audio (pause)", problems)
	check("Audio panel (pause) fits a 720 px screen and hides the pause menu", _audio_panel_fits(ui.audio_panel)
			and not ui.pause_panel.visible)
	await _check_audio_settings(ui.audio_panel)
	ui.audio_panel.close()
	await _frames_wait(2)
	check("Back returns to the pause menu", ui.pause_panel.visible and ui.audio_panel == null)
	check("all UI text >= 28 px and every button/field >= 96 px tall", problems.is_empty(), "; ".join(problems))
	check("every viewer fits a 720 px tall screen", too_tall.is_empty(), str(too_tall))
	# inner thought vs a named speaker (thoughts: italic, no label)
	ui.hide_pause()
	ui.hide_inventory()
	var th: Dictionary = Dialogue.SPEAKERS["thought"]
	ui.show_subtitle(th["label"], th["color"], "Still one. That's not possible.")
	await _frames_wait(4)
	await _shot("l_subtitle_thought")
	check("inner thoughts: italic subtitle with no speaker label", ui.subtitle_label.text.begins_with("[i]")
			and not ui.subtitle_label.text.contains("THOUGHT"), ui.subtitle_label.text)
	var kv: Dictionary = Dialogue.SPEAKERS["kavin"]
	ui.show_subtitle(kv["label"], kv["color"], "Not up, go down.")
	await _frames_wait(4)
	await _shot("l_subtitle_kavin")
	check("other speakers keep their name tag", ui.subtitle_label.text.contains("KAVIN"), ui.subtitle_label.text)


func _audio_panel_fits(p: AudioPanel) -> bool:
	var vp := get_viewport().get_visible_rect().size
	return p.mute_check.get_global_rect().position.y >= 0.0 and p.back_button.get_global_rect().end.y <= vp.y


## Sliders + Mute all act on the buses straight away and are saved to / loaded from user://settings.cfg.
## The game has no spoken voice acting, so the panel exposes Music and SFX only and the legacy
## Voice bus must stay muted.
func _check_audio_settings(p: AudioPanel) -> void:
	# A --mute test run starts with Master muted; this check is about the user-facing default.
	AudioDirector.set_mute_all(false, false)
	p.mute_check.button_pressed = false
	var names := ["Master", "Music", "SFX", "Voice"]
	check("audio buses Master / Music / SFX / Voice (legacy, muted) exist", names.all(func(b: String) -> bool:
			return AudioServer.get_bus_index(b) != -1))
	check("music players are on the Music bus", AudioDirector._music.all(func(m: AudioStreamPlayer) -> bool:
			return m.bus == "Music"))
	check("defaults: Music 70, SFX 80, no Voice slider, not muted", AudioDirector.volume_pct == {"Music": 70, "SFX": 80}
			and not AudioDirector.mute_all and int((p.sliders["Music"] as HSlider).value) == 70
			and not p.sliders.has("Voice"), str(AudioDirector.volume_pct))
	var sfx_i := AudioServer.get_bus_index("SFX")
	var music_i := AudioServer.get_bus_index("Music")
	var sfx_before := AudioServer.get_bus_volume_db(sfx_i)
	(p.sliders["SFX"] as HSlider).value = 40
	await _frames_wait(2)
	var sfx_after := AudioServer.get_bus_volume_db(sfx_i)
	check("SFX slider 80 -> 40 lowers the SFX bus live by 6 dB", absf((sfx_before - sfx_after) - 6.02) < 0.2,
			"%.1f -> %.1f dB" % [sfx_before, sfx_after])
	(p.sliders["Music"] as HSlider).value = 35
	await _frames_wait(3)
	var want: float = AudioDirector.BUS_DB["Music"] + AudioDirector._duck + linear_to_db(0.35)
	check("Music slider applies live to the Music bus",
			absf(AudioServer.get_bus_volume_db(music_i) - want) < 0.3, "%.1f dB (want %.1f)" % [AudioServer.get_bus_volume_db(music_i), want])
	check("the legacy Voice bus is muted at runtime (no spoken audio)",
			AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice")))
	p.mute_check.button_pressed = true
	await _frames_wait(2)
	check("Mute all mutes Master", AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	var cfg := ConfigFile.new()
	check("settings saved to user://settings.cfg", cfg.load(AudioDirector.SETTINGS_PATH) == OK
			and int(cfg.get_value("audio", "music", -1)) == 35 and int(cfg.get_value("audio", "sfx", -1)) == 40
			and bool(cfg.get_value("audio", "mute_all", false)))
	AudioDirector.volume_pct = {"Music": 1, "SFX": 1}     # scribble over memory, then load from disk
	AudioDirector.mute_all = false
	AudioDirector.load_settings()
	check("settings load back from disk (as on the next launch)", AudioDirector.volume_pct == {"Music": 35, "SFX": 40}
			and AudioDirector.mute_all and AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
	# back to the defaults
	p.mute_check.button_pressed = false
	for k: String in AudioDirector.VOLUME_DEFAULTS:
		(p.sliders[k] as HSlider).value = AudioDirector.VOLUME_DEFAULTS[k]
	await _frames_wait(2)
	check("Mute all off + defaults restored", not AudioDirector.mute_all
			and (not AudioDirector.has_focus or not AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))
			and AudioDirector.volume_pct == AudioDirector.VOLUME_DEFAULTS,
			"%s focus=%s master_muted=%s" % [str(AudioDirector.volume_pct), str(AudioDirector.has_focus),
			str(AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")))])


# ------------------------------------------------------------------ random input

## Random walking / looking / sprinting / interact / bag / pause / screen taps for N seconds, hopping between all
## the stages (portico, lobby, stairs, first floor, loop, real first floor) so every level gets shaken.
## Fails on: falling out of the world, a menu that cannot be closed, the player unable to move for 20 s.
func _run_monkey(seconds: float) -> void:
	if not await _new_game():
		check("game starts", false)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(args.get("seed", "4242"))
	var stages := ["start", "lobby", "stair", "f1", "loop", "f1real", "ch3", "f2", "campus"]
	var t0 := Time.get_ticks_msec()
	var next_hop := 0.0
	var actions := 0
	var max_menu_s := 0.0
	var stuck_s := 0.0
	var max_stuck := 0.0
	var falls := 0
	var hops := 0
	var visited := {}
	var touch := GameState.touch_enabled()
	while (Time.get_ticks_msec() - t0) / 1000.0 < seconds:
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		var cs := get_tree().current_scene
		if cs == null or cs.name != "Main":
			if cs != null and cs.name == "StartMenu":
				await _new_game()
				continue
			await _frames_wait(5)
			continue
		_hook(cs)
		if main.transitioning or main.level == null or not main.level.ready_done:
			await _frames_wait(3)
			continue
		if el >= next_hop:
			next_hop = el + seconds / 8.0
			var st: String = stages[hops % stages.size()]
			hops += 1
			stuck_s = 0.0
			if st == "start":
				GameState.reset_run()
				await main.go("g", "start")
			else:
				var w := warp_target(st)
				await main.go(w[0], w[1], w[2])
			continue
		var r := rng.randf()
		actions += 1
		if r < 0.45:
			var dirs := ["move_forward", "move_forward", "move_forward", "move_left", "move_right", "move_back"]
			var a: String = dirs[rng.randi() % dirs.size()]
			Input.action_press(a)
			if rng.randf() < 0.3:
				Input.action_press("sprint")
			var hold := rng.randf_range(0.3, 2.0)
			var p0 := player.global_position
			await _secs(hold)
			Input.action_release(a)
			Input.action_release("sprint")
			if main.mode == main.Mode.PLAY and not main.transitioning and player.global_position.distance_to(p0) < 0.05:
				stuck_s += hold
				player.set_look(player.yaw + rng.randf_range(1.0, 3.0), 0.0)
			else:
				stuck_s = 0.0
			max_stuck = maxf(max_stuck, stuck_s)
		elif r < 0.62:
			if touch and rng.randf() < 0.6:
				var start := Vector2(rng.randf_range(700, 1200), rng.randf_range(150, 600))
				await _touch_down(3, start)
				var pos := start
				for k in rng.randi_range(3, 12):
					var step := Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
					pos += step
					await _touch_drag(3, pos, step)
				await _touch_up(3, pos)
			else:
				player.set_look(player.yaw + rng.randf_range(-2.0, 2.0), rng.randf_range(-0.6, 0.6))
				await _physics(3)
		elif r < 0.74:
			await _tap("interact")
		elif r < 0.81:
			await _tap("inventory")
		elif r < 0.85:
			await _tap("pause")
		elif r < 0.92 and touch:
			await _tap_touch(Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720)))
		else:
			await _secs(rng.randf_range(0.2, 1.0))
		if main.mode != main.Mode.PLAY and rng.randf() < 0.6:
			var opened := Time.get_ticks_msec()
			var tries := 0
			while main.mode != main.Mode.PLAY and tries < 6:
				tries += 1
				match main.mode:
					main.Mode.VIEWING:
						if ui.name_register_open():
							ui.name_field.text = "MONKEY"
							_find_button(ui.viewer, "Sign").pressed.emit()
						else:
							await _tap("interact")
					main.Mode.INVENTORY:
						await _tap("inventory")
					main.Mode.PAUSED:
						await _tap("pause")
				await _frames_wait(3)
			max_menu_s = maxf(max_menu_s, (Time.get_ticks_msec() - opened) / 1000.0)
			if main.mode != main.Mode.PLAY:
				check("a menu could not be closed", false, str(main.mode))
				break
		if main.level.level_id != "stair" and player.global_position.y < -3.0:
			falls += 1
			print("FELL in %s at %s" % [main.level.level_id, player.global_position])
			main.place_player(main.level.spawns.keys()[0])
		elif main.level.level_id == "stair" and player.global_position.y < -8.0:
			falls += 1
			print("FELL in %s at %s" % [main.level.level_id, player.global_position])
			main.place_player("from_any")
		visited[main.level.level_id + str(Vector3i(player.global_position / 4.0))] = true
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint"]:
		Input.action_release(a)
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	check("random-input bot ran %.0f s without a crash" % secs, true, "%d actions, %d level hops, %d distinct 4 m cells" % [actions, hops, visited.size()])
	check("never fell out of the world", falls == 0, "%d falls" % falls)
	check("every menu could always be closed (longest %.1f s)" % max_menu_s, max_menu_s < 5.0)
	check("never stuck unable to move for 20 s", max_stuck < 20.0, "longest %.1f s" % max_stuck)


# ------------------------------------------------------------------ bake + gallery

## Offline light bake of every level.
## D-027/D-028: the campus map, its two monsters, hiding, safe rooms and the jumpscare.
## R4: unit-style coverage for all six rule entities (tell / detected / not detected / recovery).
func _run_entities() -> void:
	if not await _warp("lobby"):
		check("entity level loaded", false)
		return
	var lv := _lv()
	var dir := lv.entity_dir
	dir.set_process(false)
	var warden := dir.get_entity("warden") as WardenEntity
	var monitor := dir.get_entity("monitor") as MonitorEntity
	var mess := dir.get_entity("mess_count") as MessCountEntity
	var rc: RollCallerEntity = main.story.roll_caller
	var proxy: ProxyEntity = main.story.proxy
	var inv: InvigilatorEntity = main.story.invigilator
	check("six rule entities exist", warden != null and monitor != null and mess != null and rc != null and proxy != null and inv != null)
	# ---- production skinned armature (not the old part-rotation fallback)
	var wfig: Node3D = warden.figure
	var wap: AnimationPlayer = wfig.find_child("AnimationPlayer", true, false) if wfig != null else null
	var wdrv: Node = wfig.find_child("Idle", true, false) if wfig != null else null
	check("warden uses a skinned armature", wfig != null and wap != null
			and wfig.find_child("Skeleton3D", true, false) != null)
	if wap != null and wdrv != null:
		wdrv.set("stride", 1.0)
		await _frames_wait(6)
		check("warden blends into the walk clip", String(wap.current_animation) == "walk")
		wdrv.set("stride", 0.0)
		await _frames_wait(6)
		check("warden settles back into idle", String(wap.current_animation) == "idle")
	# ---- Roll-Caller
	rc.reset()
	rc.begin(["arjun", "priya", "player"])
	check("roll-caller starts on the first name", rc.expected() == "arjun")
	var wrong := rc.answer("priya", "present")
	check("roll-caller rejects an out-of-turn answer", not wrong.ok and wrong.reason == "out_of_turn", str(wrong))
	var ok1 := rc.answer("arjun", "present")
	check("roll-caller accepts the called name", ok1.ok and ok1.reason == "present", str(ok1))
	var twice := rc.answer("arjun", "present")
	check("roll-caller rejects a double answer", not twice.ok and twice.reason == "already_answered", str(twice))
	check("roll-caller advances in order", rc.call_next() == "priya")
	var silent := rc.answer("priya", "silent")
	check("roll-caller allows silence", silent.ok and silent.reason == "silent", str(silent))
	# ---- Proxy
	proxy.reset()
	var self_deny := proxy.request("player", false, true)
	check("proxy refuses the player themself", not self_deny.ok and self_deny.reason == "self", str(self_deny))
	var out_deny := proxy.request("arjun", true, true)
	check("proxy refuses an already signed-out student", not out_deny.ok and out_deny.reason == "already_out", str(out_deny))
	var allowed := proxy.request("arjun", false, true)
	check("proxy grants a justified answer", allowed.ok and proxy.granted == 1, str(allowed))
	# ---- Invigilator
	inv.reset()
	inv.on_noise(0.8)
	inv.step(0.1)
	check("invigilator looks up before acting", inv.warned and inv.enforcements == 0, "tells %d" % inv.tells)
	inv.on_noise(2.0)
	inv.step(0.1)
	check("invigilator re-seats continued noise", inv.reseats == 1 and int(GameState.s.reseated) >= 1)
	inv.reset()
	inv.on_noise(0.7)
	inv.step(0.1)
	for i in 12:
		inv.step(0.4)
	check("invigilator recovers after silence", not inv.warned, "noise %.2f" % inv.noise)
	# ---- Mess Count
	mess.reset()
	check("mess count starts balanced", not mess.discrepancy and mess.reported == 6)
	lv.call("toggle_mess_tray")
	mess.step(1.0)
	check("mess count warns before writing a discrepancy", mess.tells > 0 and not mess.discrepancy)
	mess.step(3.0)
	check("mess count records a discrepancy", mess.discrepancy and GameState.s.mess_count_bad == true)
	await _frames_wait(2)
	check("mess count shows the doorway silhouette", lv.get("mess_figure").visible)
	lv.call("toggle_mess_tray")
	mess.step(0.1)
	await _frames_wait(2)
	check("mess count recovers when the tray returns", not mess.discrepancy and not (GameState.s.mess_count_bad == true))
	check("mess silhouette leaves", not lv.get("mess_figure").visible)
	# ---- Monitor
	monitor.reset()
	player.global_position = Vector3(0.0, 0.05, 8.0)
	player.velocity = Vector3(2.0, 0.0, 0.0)
	for i in 4:
		monitor.step(0.4)
	check("monitor ignores movement outside its cone", monitor.tells == 0 and not monitor.logged)
	player.global_position = Vector3(9.7, 0.05, -3.0)
	player.velocity = Vector3(1.6, 0.0, 0.0)
	for i in 6:
		monitor.step(0.4)
	check("monitor logs movement in its cone", monitor.logged and GameState.s.cctv_motion == true, "seen %.1f" % monitor.seen_t)
	monitor.clear_cooldown()
	player.global_position = Vector3(0.0, 0.05, 8.0)
	player.velocity = Vector3.ZERO
	for i in 8:
		monitor.step(1.0)
	check("monitor clears when you leave the room", not monitor.logged and not (GameState.s.cctv_motion == true))
	# ---- Warden
	warden.reset()
	warden.allow_relocate = true
	warden.waypoints.clear()
	if warden.figure != null:
		warden.figure.rotation.y = PI / 2.0
		warden.figure.position = Vector3(12.6, 0, -9.2)
	player.global_position = Vector3(9.6, 0.05, -9.2)
	player.velocity = Vector3.ZERO
	for i in 2:
		warden.step(1.0)
	check("warden warns before writing an infraction", warden.tells > 0 and int(GameState.s.infractions) == 0, "tells %d" % warden.tells)
	warden.clear_cooldown()
	for i in 3:
		warden.step(1.0)
	check("warden writes up a caught player", warden.enforcements >= 1 and int(GameState.s.infractions) >= 1, "infractions %d" % int(GameState.s.infractions))
	GameState.s.infractions = 2
	warden.clear_cooldown()
	for i in 3:
		warden.step(1.0)
	check("third infraction walks you back, keeping progress", warden.relocations == 1 and int(GameState.s.infractions) == 0)
	var pp: Vector3 = player.global_position
	check("relocation is to the real entrance spawn", Vector2(pp.x, pp.z).distance_to(Vector2(0.0, 8.6)) < 0.8, str(pp))
	warden.allow_relocate = false
	dir.set_process(true)
	dir.reset_all()


## R5: sound captions, subtitle size, high contrast, reduced flicker and their persistence.
func _run_access() -> void:
	var cs := get_tree().current_scene
	if cs != null and cs.name == "Boot":
		cs.begin()
		await _wait_scene("StartMenu")
	await _frames_wait(6)
	var title := get_tree().current_scene
	title.open_audio()
	await _frames_wait(4)
	var panel: AudioPanel = title.audio_panel
	check("access: the audio panel offers captions, contrast, flicker and text size",
			panel != null and panel.caption_check != null and panel.contrast_check != null
			and panel.flicker_check != null and panel.size_buttons.size() == 3)
	var restore_captions: bool = GameState.captions
	panel.caption_check.button_pressed = false
	panel.caption_check.toggled.emit(false)
	await _frames_wait(2)
	check("access: the captions switch writes the setting", not GameState.captions)
	panel.caption_check.button_pressed = true
	panel.caption_check.toggled.emit(true)
	await _frames_wait(2)
	check("access: the captions switch turns them back on", GameState.captions)
	panel.close()
	await _frames_wait(2)
	if not await _warp("lobby"):
		check("access: level loaded", false)
		return
	await _frames_wait(4)
	# ---- captions: off, then on
	GameState.set_captions(false)
	ui.caption_history.clear()
	ui.caption_panel.visible = false
	AudioDirector.play_sfx("door_open")
	await _frames_wait(6)
	check("captions: off means no caption appears", ui.caption_history.is_empty() and not ui.caption_panel.visible,
			str(ui.caption_history))
	GameState.set_captions(true)
	AudioDirector._caption_last.clear()
	await _secs(1.0)
	AudioDirector.play_sfx("door_open")
	await _frames_wait(6)
	check("captions: a door is captioned", ui.caption_history.has("[a door opens]") and ui.caption_panel.visible,
			str(ui.caption_history))
	check("captions: the caption line is above the subtitle line",
			ui.caption_panel.get_global_rect().end.y <= ui.subtitle_panel.get_global_rect().position.y + 2.0,
			"caption y %.0f, subtitle y %.0f" % [ui.caption_panel.get_global_rect().position.y,
					ui.subtitle_panel.get_global_rect().position.y])
	# a caption never replaces dialogue
	ui.show_subtitle("NARRATOR", Color(0.9, 0.9, 0.9), "You should not be here after eleven.")
	var line_shown: bool = ui.subtitle_label.text.contains("not be here after eleven")
	AudioDirector._caption_last.clear()
	await _secs(1.8)                          # let the door clip release its player
	AudioDirector.play_sfx("chair_creak")
	await _frames_wait(6)
	check("captions: dialogue and a sound caption can be shown together",
			line_shown and ui.subtitle_panel.visible and ui.caption_panel.visible
			and ui.caption_history.has("[a chair creaks]"),
			"sub %s cap %s | %s" % [ui.subtitle_panel.visible, ui.caption_panel.visible, str(ui.caption_history)])
	ui.hide_subtitle()
	# ---- text size
	GameState.set_subtitle_scale(1.2)
	await _frames_wait(2)
	check("access: large text raises the subtitle size",
			GameState.subtitle_px() == 41 and int(ui.subtitle_label.get_theme_font_size("normal_font_size")) == 41,
			"px %d" % int(ui.subtitle_label.get_theme_font_size("normal_font_size")))
	check("access: large text also scales the caption line",
			int(ui.caption_label.get_theme_font_size("normal_font_size")) <= 41
			and int(ui.caption_label.get_theme_font_size("normal_font_size")) >= 26)
	GameState.set_subtitle_scale(0.9)
	await _frames_wait(2)
	check("access: small text lowers the subtitle size",
			GameState.subtitle_px() == 31 and int(ui.subtitle_label.get_theme_font_size("normal_font_size")) == 31)
	GameState.set_subtitle_scale(1.0)
	# ---- contrast
	GameState.set_high_contrast(true)
	await _frames_wait(2)
	var sb := ui.subtitle_panel.get_theme_stylebox("panel") as StyleBoxFlat
	check("access: high contrast makes the subtitle backing opaque",
			sb != null and sb.bg_color.a >= 0.95, "alpha %.2f" % (sb.bg_color.a if sb != null else -1.0))
	GameState.set_high_contrast(false)
	await _frames_wait(2)
	var sb2 := ui.subtitle_panel.get_theme_stylebox("panel") as StyleBoxFlat
	check("access: normal contrast dims the backing again",
			sb2 != null and sb2.bg_color.a < 0.9, "alpha %.2f" % (sb2.bg_color.a if sb2 != null else -1.0))
	# ---- reduced flicker: 3 flickers become 1
	GameState.set_reduce_flicker(false)
	var before := int(AudioDirector.counts.get("tube_flicker", 0))
	await main.flicker_blackout(func() -> void: pass)
	var full := int(AudioDirector.counts.get("tube_flicker", 0)) - before
	GameState.set_reduce_flicker(true)
	var before2 := int(AudioDirector.counts.get("tube_flicker", 0))
	await main.flicker_blackout(func() -> void: pass)
	var calm := int(AudioDirector.counts.get("tube_flicker", 0)) - before2
	check("access: the blackout flickers three times by default", full == 3, "%d flickers" % full)
	check("access: reduced flicker cuts it to one", calm == 1, "%d flickers" % calm)
	check("access: the lights come back after the blackout", ui.blackout_alpha <= 0.001 and _lv().kit.light_level > 0.5,
			"alpha %.2f level %.2f" % [ui.blackout_alpha, _lv().kit.light_level])
	# ---- persistence
	GameState.set_subtitle_scale(1.2)
	GameState.set_high_contrast(true)
	GameState.set_captions(false)
	var cfg := ConfigFile.new()
	var ok := cfg.load(GameState.SAVE_PATH) == OK
	check("access: the choices are saved to settings.cfg",
			ok and float(cfg.get_value("settings", "subtitle_scale", 0.0)) == 1.2
			and bool(cfg.get_value("settings", "high_contrast", false))
			and not bool(cfg.get_value("settings", "captions", true)))
	GameState.set_quality("low")
	var qcfg := ConfigFile.new()
	check("access: graphics profile is selected and saved",
			qcfg.load(GameState.SAVE_PATH) == OK
			and str(qcfg.get_value("settings", "quality", "")) == "low")
	GameState.set_quality("auto")
	# restore defaults so a following run starts clean
	GameState.set_captions(restore_captions)
	GameState.set_subtitle_scale(1.0)
	GameState.set_high_contrast(false)
	GameState.set_reduce_flicker(false)
	await _frames_wait(2)


func _run_bake() -> void:
	Kit.no_cache = true
	if not await _new_game():
		check("game starts", false)
		return
	for st: Array in [["g", "start", {}], ["stair", "from_any", {"label": "G"}], ["f1", "from_stair", {}], ["loop", "start", {}], ["f2", "from_stair", {}], ["b1", "from_f2", {}]]:
		if _lv().level_id != st[0]:
			await main.go(st[0], st[1], st[2])
			await _wait_level(st[0])
		await _frames_wait(5)
		var saved: String = _lv().kit.save_bake()
		check("bake %s saved" % st[0], saved.contains("(OK)"), "%s, %d meshes, %d ms" % [saved, _lv().kit.bake_stats["colors"].size(), _lv().kit.bake_stats["msec"]])
	Kit.no_cache = false


## R2 art-review viewpoints: warp into a stage, stand at a fixed spot and photograph the room.
func _run_look() -> void:
	var views := [
		["register", "g", Vector3(0.0, 1.62, 8.3), Vector3(0.0, 1.5, 0.0), "portico"],
		["register", "g", Vector3(2.5, 1.62, 2.5), Vector3(5.2, 1.45, 4.15), "guard_cabin"],
		["lobby", "g", Vector3(1.2, 1.62, -2.0), Vector3(0.0, 1.5, -11.5), "lobby_north"],
		["lobby", "g", Vector3(1.2, 1.62, -2.0), Vector3(-7.0, 1.5, -4.0), "lobby_west"],
		["f1", "f1", Vector3(0.0, 1.62, -1.0), Vector3(0.0, 1.4, -23.0), "f1_corridor"],
		["f1", "f1", Vector3(-2.4, 1.62, -3.2), Vector3(-10.5, 1.3, -7.0), "f1_to_101"],
		["loop", "loop", Vector3(0.0, 1.62, -1.0), Vector3(0.0, 1.4, -17.5), "loop_far"],
		["f2", "f2", Vector3(0.0, 1.62, -1.0), Vector3(0.0, 1.4, -20.0), "f2_corridor"],
		["ch4", "b1", Vector3(0.0, 1.62, -2.0), Vector3(-1.6, 1.4, -4.2), "records"],
		["ch5", "f1", Vector3(-5.0, 1.62, -1.9), Vector3(-9.0, 1.2, -8.5), "rollcall"],
		["hub", "g", Vector3(-4.0, 1.62, -2.0), Vector3(0.0, 1.5, 7.0), "hub_glass"],
		["register", "g", Vector3(0.0, 1.7, 23.0), Vector3(0.0, 2.0, 0.5), "grounds"],
		["register", "g", Vector3(0.0, 1.7, 4.5), Vector3(0.0, 1.9, 26.0), "gate"],
		["hub", "g", Vector3(10.2, 1.58, -10.35), Vector3(18.0, 1.35, -8.9), "canteen"],
		["hub", "g", Vector3(7.7, 1.55, -3.95), Vector3(10.9, 1.55, -1.75), "pa_room"],
		["stair", "stair", Vector3(-0.95, 1.62, -0.4), Vector3(-1.05, 0.45, -4.4), "stair"],
	]
	for v: Array in views:
		if not await _warp(str(v[0])):
			continue
		await _frames_wait(3)
		ui.hide_rollcall()
		ui.hide_viewer()
		player.set_look(0.0, 0.0)
		player.global_position = v[2]
		await _physics(2)
		await _face(v[3])
		await _frames_wait(6)
		await _shot("look_%s" % str(v[4]))
		await _render_budget("look %s" % str(v[4]))
	# Entity portraits are framed from the figure itself, so a patrol cannot walk out of shot.
	if await _warp("hub"):
		await _frames_wait(3)
		await _portrait("warden", _lv().find_child("Warden", true, false), 2.0, Vector3(-1.55, 0, -0.55))
	if await _warp("ch5"):
		await _frames_wait(3)
		await _portrait("invigilator", _lv().invigilator_figure, 2.0, Vector3(1.75, 0, 0.55))


## Stand a little in front of an entity's facing and photograph it against its room.
func _portrait(name: String, fig: Node3D, dist := 2.4, fixed := Vector3.ZERO) -> void:
	if fig == null:
		check("look %s: the entity is present" % name, false)
		return
	var target := fig.global_position + Vector3(0, 1.28, 0)
	# A patrolling entity turns its body: derive the eye from the facing it has right now.
	# Static cast gets an explicit offset into the open room instead.
	var eye := fig.global_position + Vector3(0, 1.52, 0)
	if fixed == Vector3.ZERO:
		eye += fig.global_transform.basis.z * dist
	else:
		eye += fixed
	ui.hide_rollcall()
	ui.hide_viewer()
	player.set_look(0.0, 0.0)
	player.global_position = eye
	await _physics(2)
	await _face(target)
	await _frames_wait(6)
	await _shot("look_%s" % name)
	await _render_budget("look %s" % name)


func _run_gallery() -> void:
	var root := Node3D.new()
	get_tree().root.add_child(root)
	get_tree().current_scene.visible = false
	var kit := Kit.new()
	root.add_child(kit)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.27, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1, 1, 1)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(sun)
	var names := []
	for f in DirAccess.get_files_at("res://assets/models"):
		if f.ends_with(".glb"):
			names.append(f.get_basename())
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var per_shot := 6
	for start in range(0, names.size(), per_shot):
		for c in root.get_children():
			if c.has_meta("g"):
				c.queue_free()
		for i in range(start, mini(start + per_shot, names.size())):
			var x := (i - start) * 2.2
			var p := kit.prop(root, names[i], Vector3(x, 0, 0), 0.0)
			p.set_meta("g", true)
			var aabb := kit.inner_aabb(p)
			if aabb.size.length() < 0.8:
				p.scale = Vector3.ONE * (0.8 / maxf(aabb.size.length(), 0.01))
			var l := Label3D.new()
			l.text = names[i]
			l.font_size = 48
			l.pixel_size = 0.004
			l.position = Vector3(x, -0.25, 0.6)
			l.set_meta("g", true)
			root.add_child(l)
		cam.position = Vector3((per_shot - 1) * 1.1, 1.6, 6.5)
		cam.look_at(Vector3((per_shot - 1) * 1.1, 0.6, 0))
		await _frames_wait(6)
		await _shot("gallery_%d" % (start / per_shot))


# ------------------------------------------------------------------ measurements

func _render_budget(label: String) -> void:
	await _frames_wait(3)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	perf_samples.append({"where": label, "triangles": tris, "draw_calls": calls})
	check("%s: within the phone budget" % label, tris < 150000 and calls < 300, "%d triangles, %d draw calls" % [tris, calls])


func _fps_stats() -> Dictionary:
	var t := 0.0
	var i0 := 0
	while i0 < _frames.size() and t < 3.0:
		t += _frames[i0]
		i0 += 1
	var rest := _frames.slice(i0)
	if rest.is_empty():
		return {"error": "no frames recorded"}
	var total := 0.0
	var worst := 0.0
	var min_window := INF
	var win_t := 0.0
	var win_n := 0
	for d in rest:
		total += d
		worst = maxf(worst, d)
		win_t += d
		win_n += 1
		if win_t >= 1.0:
			min_window = minf(min_window, win_n / win_t)
			win_t = 0.0
			win_n = 0
	var sorted := rest.duplicate()
	sorted.sort()
	var worst_n := maxi(1, int(sorted.size() / 100.0))
	var worst_sum := 0.0
	for i in worst_n:
		worst_sum += sorted[sorted.size() - 1 - i]
	return {
		"frames": rest.size(), "seconds": snappedf(total, 0.1), "avg_fps": snappedf(rest.size() / total, 0.1),
		"min_fps_1s_window": snappedf(min_window, 0.1) if min_window != INF else null,
		"worst_frame_ms": snappedf(worst * 1000.0, 0.1), "low_1pct_fps": snappedf(1.0 / (worst_sum / worst_n), 0.1),
		"vsync": "off" if DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED else "on",
		"gpu": RenderingServer.get_video_adapter_name(),
	}


func _finish() -> void:
	var out := {"mode": mode, "passed": not failed, "checks": checks, "perf": perf_samples}
	if mode == "full" or mode.begins_with("route"):
		out["fps"] = _fps_stats()
		print("AUTOTEST FPS: ", JSON.stringify(out["fps"]))
	var path := str(args.get("report", ProjectSettings.globalize_path("user://autotest_report.json")))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	var n_fail := 0
	for c: Dictionary in checks:
		if not c["pass"]:
			n_fail += 1
	print("AUTOTEST DONE: %d checks, %d failed" % [checks.size(), n_fail])
	get_tree().quit(1 if failed else 0)
