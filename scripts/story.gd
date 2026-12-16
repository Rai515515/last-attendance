extends Node
class_name Story
## The story director: everything DESIGN_V2 §4/§5/§8 says should happen, as triggers T01..T14 (Phase 2) and
## T15..T21 (Phase 3). Levels only report events ("interact"/"enter"/"exit"/"go"); this decides what they mean.
## Flags live in GameState.s (saved at checkpoints). Every trigger that fires is logged in `fired` (tests read it).

signal trigger_fired(id: String)
signal pass_finished(door: String, correct: bool, anomaly: int)

const LOOP_GOAL := 8
const LOOP_SOFT_LOSS := 2                   # plate drop for a wrong answer once the fail ramp is on
const ANOMALY_CHANCE := 0.6
const BAG_AUTO_OPEN := 20.0

var main: Node                      # Main (scenes/main.tscn)
var fired: Array[String] = []       # trigger ids in the order they fired
var rng := RandomNumberGenerator.new()
var bag_timer := -1.0
var forced_anomaly := -1            # tests: force the next pass's anomaly (-1 = roll)
var last_anomaly := 0
var _busy := false                  # a pass transition / blackout is running
var _stair_prev := ""               # the logical landing before the last Stair A move
var chase_active := false           # Phase 4 chase: hints stay quiet while it runs
var chase_t := 0.0
var chase_tick := 0.0
var rollcall_done := false
var rollcall_index := 0
var hub_shown := false
# R4 rule entities that live outside a level (roll call / proxy / invigilator)
var roll_caller := RollCallerEntity.new()
var proxy := ProxyEntity.new()
var invigilator := InvigilatorEntity.new()
const ROLL_ORDER := ["arjun", "priya", "karthik", "kavin", "player"]
const CHASE_SECONDS := 60.0
const REG_OUT := {"arjun": "11:41 PM", "priya": "11:44 PM", "karthik": "11:47 PM", "kavin": "11:52 PM"}


## Campus joined to the story (prologue and final run).  The chapter tests start inside C-Block instead.
var campus_route: bool = Autotest.mode == "" or Autotest.mode == "playthrough"


func _ready() -> void:
	rng.randomize()
	if Autotest.args.has("seed"):
		rng.seed = int(Autotest.args["seed"])
	elif Autotest.mode.begins_with("route"):
		rng.seed = 1                          # route bots are reproducible unless --seed is given
	add_child(roll_caller)
	add_child(proxy)
	add_child(invigilator)
	roll_caller.voice = _entity_voice
	proxy.voice = _entity_voice
	invigilator.voice = _entity_voice


func _entity_voice(text: String, seconds: float) -> void:
	if main != null and main.get("ui") != null:
		main.ui.message(text, seconds)


func trig(id: String) -> void:
	fired.append(id)
	print("STORY ", id)
	trigger_fired.emit(id)


func level() -> Level:
	return main.level


func objective(text: String) -> void:
	GameState.s.objective = text
	main.ui.set_objective(GameState.s.time, text)


func set_time(t: String) -> void:
	GameState.s.time = t
	main.ui.set_objective(t, GameState.s.objective)


func _process(delta: float) -> void:
	if bag_timer > 0.0 and main.mode == main.Mode.PLAY:
		bag_timer -= delta
		if bag_timer <= 0.0 and not GameState.s.bag_checked:
			main.open_inventory()           # T08: the bag opens by itself after 20 s
	if chase_active:
		_update_chase(delta)
	if main != null and main.level != null and main.level.level_id == "f1" and int(GameState.s.chapter) >= 5:
		var p: Player = main.level.player
		if p != null and GameState.s.rollcall_active and p.velocity.length() > 4.2:
			invigilator.on_noise(delta * 1.6)
		invigilator.step(delta)


# ------------------------------------------------------------------ level arrival

func on_level_ready(lv: Level) -> void:
	if lv.level_id == "campus":
		AudioDirector.set_rain(-9.0)
		return                              # the campus keeps its own objective line
	match lv.level_id:
		"g":
			AudioDirector.set_rain(-4.0)
			if not chase_active:
				AudioDirector.play_music("drone_ch1" if GameState.s.chapter == 1 else "drone_ch2", 3.0)
			if chase_active:
				# Chapter 5: the chase is still running on the ground floor.  The glass doors end it
				# (interacting with them opens the exit hub) and Stair B still leads to Ending D.
				objective("Get out.  Don't stop.  The glass doors — or Stair B.")
			elif GameState.s.chapter >= 5:
				if GameState.s.chase_finished:
					objective("The glass doors.")
				else:
					objective("Get up to Classroom 101.")
			elif not GameState.s.name_written:
				objective("Write your name in the guard's late-entry register.")
				_after(1.2, func() -> void: Dialogue.play("guard_gate"))
			elif campus_route and GameState.s.chapter == 1 and not GameState.s.register_read:
				objective("Get your practical record notebook — Classroom 101, first floor.")
			elif GameState.s.blackout_done and not GameState.s.session_open:
				objective("Go back down... and punch OUT at the biometric machine.")
		"stair":
			AudioDirector.set_rain(-18.0)
			var st := lv as LevelStair
			if not st.moved.is_connected(_on_stair_moved):
				st.moved.connect(_on_stair_moved)
			_stair_prev = st.label
			if GameState.s.loop_done and not chase_active:
				AudioDirector.play_music("drone_ch3", 3.0)
		"f2":
			AudioDirector.set_rain(-22.0)
			AudioDirector.play_music("drone_ch3", 3.0)
			if GameState.mark("f2_arrive"):
				_after(0.8, func() -> void: Dialogue.play("f2_arrive"))
			objective("Find room 204." if not GameState.s.evidence.kavin else "Find a way down.")
		"b1":
			AudioDirector.set_rain(-30.0)
			AudioDirector.play_music("drone_ch3", 3.0, -3.0)
			if GameState.mark("b1_arrive"):
				_after(0.8, func() -> void: Dialogue.play("b1_arrive"))
			if GameState.s.chapter >= 5:
				objective("Get out.")
			elif not GameState.s.guard_met:
				objective("Someone is down here.  Find them.")
			elif not GameState.s.register_taken:
				objective("Take the Departure Register.")
			else:
				objective("The PA / CCTV room — upstairs, off the lobby.")
		"f1":
			AudioDirector.set_rain(-16.0)
			if GameState.s.corridor_mode == "real":
				AudioDirector.play_music("drone_ch3" if GameState.s.chapter >= 4 else "drone_ch2", 3.0)
			elif not GameState.s.register_read:
				objective("Get your practical record notebook — Classroom 101.")
			if GameState.s.chapter >= 5:
				if GameState.s.pa_call_done and not rollcall_done:
					objective("Classroom 101.")
					if main.current_spawn == "room101_ch5":
						_after(1.2, start_rollcall)
				elif chase_active:
					objective("Get out.  Don't stop.")
				elif rollcall_done and not GameState.s.chase_started:
					objective("Classroom 101.")
		"loop":
			AudioDirector.set_rain(-20.0)
			AudioDirector.play_music("loop_tone", 3.0, -6.0)
			if GameState.mark("loop_enter"):
				Dialogue.play("loop_enter")
			start_pass(true)
	main.ui.set_objective(GameState.s.time, GameState.s.objective)


func _after(seconds: float, f: Callable) -> void:
	await get_tree().create_timer(seconds).timeout
	f.call()


# ------------------------------------------------------------------ events from levels

func on_event(kind: String, id: String) -> void:
	var lid := level().level_id
	if kind == "interact":
		_interact(lid, id)
	elif kind == "enter":
		_enter(lid, id)
	elif kind == "exit":
		_exit(lid, id)


func _interact(lid: String, id: String) -> void:
	match id:
		# ---- ground floor
		"late_register":
			main.open_name_register()
		"turnstile":
			Dialogue.play("turnstile_locked", true)
		"guard":
			Dialogue.play("guard_gate" if GameState.s.name_written else "guard_register", true)
		"biometric":
			_biometric()
		"directory":
			t03_map()
		"notice_lobby":
			main.open_viewer("notices")
			if GameState.mark("notice_record"):
				Dialogue.play("notice_record")
		"glass_door":
			if chase_active:
				end_chase()
				_after(0.8, t29_hub)
				return
			if GameState.s.chase_finished:
				t29_hub()
				return
			AudioDirector.play_sfx("knock", -2.0, 0.9)
			_after(0.35, func() -> void: AudioDirector.play_sfx("knock", -3.0, 0.95))
			_after(0.7, func() -> void: AudioDirector.play_sfx("knock", -4.0, 0.9))
			if GameState.mark("glass_knock"):
				Dialogue.play("glass_locked")
			main.ui.message("[the rain drowns out your knocking]")
		"lift_g", "lift_f1":
			main.ui.message("The lift is out of order." if lid == "g" or not GameState.mark("lift_f1_tried")
					else "The lift only comes down from the second floor.")
		"admin_door", "kitchen_door", "door_lab", "door_hod", "door_101b":
			main.ui.message("Locked.")
		"mess_tray":
			var out: bool = level().call("toggle_mess_tray") == true
			main.ui.message("You move the tray out of place." if out else "You straighten the tray.  Six, again.", 2.0)
		"pa_door":
			main.ui.message("Locked." if not GameState.s.guard_met else "The door is open.")
		"door_102", "door_lib", "door_wc":
			main.ui.message("Locked.")
		"stair_b":
			if chase_active:
				ending_D()
			elif GameState.s.stair_b_open:
				main.ui.message("The chain is off.  But the exit is not here yet.", 3.0)
			else:
				main.ui.message("Stair B is chained shut.")
		"stair_a":
			main.go("stair", "from_any", {"label": {"g": "G", "f1": "1", "f2": "2"}.get(lid, "1")})
		"stair_door":
			_stair_door()
		# ---- first floor
		"note_01":
			GameState.add_item("note_01")
			GameState.s.note_01_visible = true
			level().apply_state()
			AudioDirector.play_sfx("paper_pickup")
			main.open_viewer("note_01")
		"register":
			t04_register()
		"note_04":
			GameState.add_item("note_04")
			GameState.s.note_04_visible = true
			level().apply_state()
			AudioDirector.play_sfx("paper_pickup")
			main.open_viewer("note_04")
		"returned_book":
			t13_priya()
		# ---- the loop
		"note_02":
			trig("T07")
			GameState.add_item("note_02")
			GameState.s.note_02_visible = true
			AudioDirector.play_sfx("paper_pickup")
			(level() as LevelLoop).note02.visible = false
			(level() as LevelLoop).note02.enabled = false
			main.open_viewer("note_02")
		"rules":
			main.open_viewer("rules")
			if GameState.mark("loop_rules"):
				Dialogue.play("loop_rules")
		# ---- the second floor (Ch3)
		"note_01_door":
			t18_note01()
		"door_201":
			main.ui.message("Locked.")
		"sheet_202":
			main.open_viewer("sheet_202")
			if GameState.mark("room202"):
				Dialogue.play("room202")
		"screen_203":
			t19_cctv()
		"kavin_id":
			t20_kavin_id()
		"lift_f2":
			Dialogue.play("lift_down", true)
			AudioDirector.play_sfx("door_close", -6.0, 0.7)
			main.go("f1", "from_lift")
		"stair_down_f2":
			t21_basement()
		# ---- basement (Ch4)
		"stair_up_b1":
			main.go("f2", "from_b1")
		"guard_records":
			Dialogue.play("guard_records", true)
		"departure_register":
			take_register()
		"generator_door":
			if GameState.s.guard_met:
				main.ui.message("The generator room.  His torch is still on.")
			else:
				main.ui.message("The generator room is locked.")
		"torch":
			t22b_torch()
		"clipboard":
			if not GameState.mark("clipboard_read"):
				Dialogue.play("clipboard")
			main.open_viewer("clipboard")
		"b1_service":
			if GameState.s.guard_met:
				main.go("g", "from_b1_service")
			else:
				main.ui.message("The service stair is bolted from this side.")
		# ---- PA / CCTV room (Ch4)
		"cctv_monitor":
			t24_monitor()
		"cctv_print":
			t24_print()
		"access_log":
			t24_access()
		"pa_playback":
			t24_playback()
		"arjun_photo":
			if not GameState.s.evidence.arjun:
				GameState.s.evidence.arjun = true
				GameState.s.arjun_photo_taken = true
				GameState.add_item("arjun_photo")
				(level() as LevelLoop).photo.visible = false
				level().set_interactable("arjun_photo", false)
				AudioDirector.play_sfx("paper_pickup")
				main.open_viewer("arjun_photo")
				trig("EVIDENCE_ARJUN")


func _enter(lid: String, id: String) -> void:
	match id:
		"lobby":
			if GameState.s.name_written and GameState.mark("lobby_enter"):
				Dialogue.play("lobby_enter")
		"near_cabin":
			if not GameState.s.name_written:
				Dialogue.play("guard_register")
		"far_exit":
			decide("far")
		"back_exit":
			decide("back")
		"room102":
			t12_room102()
		"room101":
			if GameState.s.chapter >= 5 and GameState.s.pa_call_done and not rollcall_done:
				start_rollcall()
		"records":
			t22_records()
		"pa_room":
			if GameState.s.guard_met and not GameState.s.pa_room_visited:
				GameState.s.pa_room_visited = true
				Dialogue.play("pa_room")
				objective("Look at the monitors.  Print what you find.")
		"mirror_spot":
			t14_mirror()
		"kavin":
			t16_kavin()
		"room202":
			if GameState.mark("room202"):
				Dialogue.play("room202")
		"room203":
			t19_cctv()
		"near_cooler":
			if GameState.s.corridor_mode == "real" and not GameState.s.cooler_red_seen:
				GameState.s.cooler_red_seen = true
				(level() as LevelF1).cooler_red()
				Dialogue.play("cooler_red")


func _exit(lid: String, id: String) -> void:
	if lid == "f1" and id == "room101":
		t05_blackout()


func _stair_door() -> void:
	var st := level() as LevelStair
	match st.label:
		"G":
			main.go("g", "from_stair")
		"1":
			if GameState.s.corridor_mode == "loop":
				main.go("loop", "start")
			else:
				main.go("f1", "from_stair")
		"2":
			t17_f2()
		_:
			main.ui.message("The door is bricked up.")


# ------------------------------------------------------------------ Chapter 1

## T01: the late-entry register (name entry as handwriting). Called by Main when the player signs.
func t01_name(raw: String) -> bool:
	if not GameState.set_player_name(raw):
		return false
	GameState.s.name_written = true
	trig("T01")
	level().apply_state()
	AudioDirector.play_sfx("page_flip")
	_after(0.6, func() -> void: AudioDirector.play_sfx_at("door_open", level(), Vector3(0, 1, 1.6), -6.0, 1.4))
	objective("Get your practical record notebook — Classroom 101, first floor.")
	GameState.save_checkpoint("g", "start")
	return true


func _biometric() -> void:
	if GameState.s.blackout_done and not GameState.s.session_open:
		# T06 needs only T05: a player who skipped IN before the blackout still gets SESSION OPEN on the first punch.
		GameState.s.biometric_in = true
		t06_session_open()
	elif not GameState.s.biometric_in:
		GameState.s.biometric_in = true
		trig("T02")
		AudioDirector.play_sfx("ui_click")
		main.open_viewer("bio_duplicate")
		Dialogue.play("biometric_dup")
	elif GameState.s.session_open:
		main.open_viewer("bio_session")
	else:
		main.open_viewer("bio_already")
	level().apply_state()


func t03_map() -> void:
	if GameState.s.map_state < 0:
		GameState.s.map_state = 0
		trig("T03")
	GameState.add_item("campus_map")
	AudioDirector.play_sfx("paper_unfold")
	main.open_viewer("campus_map")


func t04_register() -> void:
	var first: bool = not GameState.s.register_read
	GameState.s.register_read = true
	if first:
		trig("T04")
	AudioDirector.play_sfx("page_flip")
	main.open_viewer("register")
	Dialogue.play("register_open")


## Called when the class register viewer closes (the desk is empty: no notebook).
func after_register_closed() -> void:
	if GameState.mark("no_notebook"):
		Dialogue.play("no_notebook")


## T05: leaving 101 after reading the register: flicker, blackout, the clock jumps to 11:40, a magnetic lock
## clunks somewhere far below. Objective: go back down.
func t05_blackout() -> void:
	if not GameState.s.register_read or GameState.s.blackout_done or _busy:
		return
	GameState.s.blackout_done = true
	trig("T05")
	_busy = true
	await main.flicker_blackout(func() -> void:
		set_time("11:40 PM")
		level().apply_state())
	_busy = false
	AudioDirector.play_sfx("mag_lock", -9.0, 0.8)
	AudioDirector.stinger(1)
	Dialogue.play("after_blackout")
	objective("Go back down.")


## T06: biometric OUT -> SESSION OPEN; the glass door is locked; the corridor becomes the loop; autosave Ch2.
func t06_session_open() -> void:
	GameState.s.session_open = true
	GameState.s.corridor_mode = "loop"
	GameState.s.chapter = 2
	trig("T06")
	AudioDirector.play_sfx("wrong_tone", -8.0)
	main.open_viewer("bio_session")
	Dialogue.play("session_open")
	_after(3.5, func() -> void: Dialogue.play("glass_locked"))
	objective("Find another way out.")
	AudioDirector.play_music("drone_ch2", 4.0)
	GameState.save_checkpoint("g", "biometric")


# ------------------------------------------------------------------ Chapter 2: the Look Again corridor

## Rolls the next pass (DESIGN_V2 §5): 60 % one anomaly, else none; once 2 wrong in a row have happened, only obvious ones
## for the rest of the loop (loop_ramp).
func roll_anomaly(first := false) -> int:
	if forced_anomaly >= 0:
		var f := forced_anomaly
		forced_anomaly = -1
		return f
	if first and GameState.s.loop_passes == 0:
		return 0                              # the very first look at the corridor is always clean
	# Audit fix (DESIGN_V2 §5 anomaly 10): Arjun's photo is evidence for Ending F and must never be missed.
	# Until it is collected it is forced into the pool every third pass - but only while the player is
	# still coping. Once the fail ramp is on, the corridor promises "only obvious ones", and injecting a
	# medium anomaly would break that promise and stretch a struggling player's loop indefinitely.
	if not GameState.s.evidence.arjun and not first and not GameState.s.loop_ramp \
			and int(GameState.s.loop_passes) >= 2 and (int(GameState.s.loop_passes) - 2) % 3 == 0:
		return 10
	if rng.randf() >= ANOMALY_CHANCE:
		return 0
	var pool: Array = []
	for id: int in LevelLoop.ANOMALIES:
		var tier: String = LevelLoop.ANOMALIES[id][0]
		if GameState.s.loop_ramp and tier != "obvious":
			continue
		if id == 10 and GameState.s.evidence.arjun:
			continue
		if id == last_anomaly:
			continue
		pool.append(id)
	return pool[rng.randi() % pool.size()]


func start_pass(first := false) -> void:
	var lv := level() as LevelLoop
	var a := roll_anomaly(first)
	last_anomaly = a
	lv.set_anomaly(a)
	if int(GameState.s.loop_fail_streak) >= 4:
		main.ui.flash_text("LOOK AGAIN", 1.0)


## T09 (far door: "nothing is wrong") / T10 (back door: "something is wrong").
func decide(door: String) -> void:
	if _busy or level().level_id != "loop":
		return
	_busy = true
	var lv := level() as LevelLoop
	var anomaly := lv.anomaly
	var correct := (door == "back") == (anomaly != 0)
	trig("T09" if door == "far" else "T10")
	GameState.s.loop_passes += 1
	if correct:
		GameState.s.loop_progress += 1
		GameState.s.loop_fail_streak = 0
		AudioDirector.play_sfx("chime", -6.0)
	else:
		# struggling players (fail ramp on) lose 2 instead of everything; everyone else resets to 0
		GameState.s.loop_progress = maxi(0, int(GameState.s.loop_progress) - LOOP_SOFT_LOSS) if GameState.s.loop_ramp else 0
		GameState.s.loop_fail_streak += 1
		if int(GameState.s.loop_fail_streak) >= 2:
			GameState.s.loop_ramp = true
		GameState.s.loop_fails_total += 1
	pass_finished.emit(door, correct, anomaly)
	if int(GameState.s.loop_progress) >= LOOP_GOAL:
		await t11_loop_complete()
		_busy = false
		return
	if correct:
		await main.fade(1.0, 0.25)
	else:
		AudioDirector.play_sfx("wrong_tone", -3.0)
		await main.fade(1.0, 0.08)
		await get_tree().create_timer(0.6).timeout        # short blackout
	main.place_player("start")
	start_pass()
	await main.fade(0.0, 0.3)
	_busy = false


## T08: the bag is opened after Note 02's reverse ("CHECK YOUR BAG"): Note 01's slot is empty.
func on_inventory_opened() -> void:
	if GameState.s.note_02_back_read and not GameState.s.bag_checked:
		GameState.s.bag_checked = true
		GameState.s.note_01_visible = false
		GameState.remove_item("note_01")
		bag_timer = -1.0
		main.ui.touch.bag_pulse = false
		main.ui.bag_hint(false)
		trig("T08")
		Dialogue.play("note_vanished")


## A note was turned over in the viewer.
func on_note_turned(id: String) -> void:
	match id:
		"note_02":
			if not GameState.s.note_02_back_read:
				GameState.s.note_02_back_read = true
				Dialogue.play("note02_back")
				main.ui.touch.bag_pulse = true
				main.ui.bag_hint(true)
				bag_timer = BAG_AUTO_OPEN
		"note_04":
			GameState.s.note_04_back_read = true


## T11: 8 correct passes - the corridor snaps back to the real first floor (MAP_1).
func t11_loop_complete() -> void:
	trig("T11")
	GameState.s.loop_done = true
	GameState.s.corridor_mode = "real"
	GameState.s.map_state = 1
	AudioDirector.play_sfx("chime", -2.0, 0.8)
	objective("Find another way out.")
	await main.go("f1", "loop_exit")
	Dialogue.play("loop_done")
	GameState.save_checkpoint("f1", "loop_exit")


# ------------------------------------------------------------------ the real first floor (T12..T14)

func t12_room102() -> void:
	if GameState.s.corridor_mode != "real" or GameState.s.room102_seen:
		return
	GameState.s.room102_seen = true
	trig("T12")
	var lv := level() as LevelF1
	_after(1.4, func() -> void:
		AudioDirector.play_sfx_at("scrape", lv, lv.extra_bench.global_position + Vector3(0, 0.4, 0), 4.0, 0.55)
		var tw := lv.create_tween()
		tw.tween_property(lv.extra_bench, "position:x", lv.extra_bench.position.x + 0.35, 0.5))
	_after(2.6, func() -> void: Dialogue.play("room102"))


func t13_priya() -> void:
	if GameState.s.evidence.priya:
		return
	GameState.s.evidence.priya = true
	GameState.add_item("priya_card")
	trig("T13")
	AudioDirector.play_sfx("page_flip")
	level().apply_state()
	main.open_viewer("priya_card")
	Dialogue.play("priya_card")


func t14_mirror() -> void:
	if GameState.s.corridor_mode != "real" or GameState.s.mirror_seen:
		return
	GameState.s.mirror_seen = true
	trig("T14")
	(level() as LevelF1).mirror_late(2.5)
	_after(1.6, func() -> void: Dialogue.play("mirror"))


# ------------------------------------------------------------------ Chapter 3: Thirteen Steps (T15..T21)

## Stair A reports every landing change (+1 up / -1 down, new logical landing).
func _on_stair_moved(dir: int, lbl: String) -> void:
	if not GameState.s.loop_done or level().level_id != "stair":
		return
	var st := level() as LevelStair
	var prev := _stair_prev
	_stair_prev = lbl
	if dir > 0:
		st.show_kavin(false)                  # he only waits on the way DOWN
		if prev == "1" and lbl == "1":
			t15_up_loop()
		return
	if not GameState.s.kavin_met:
		st.show_kavin(true)
		if GameState.mark("kavin_seen"):
			AudioDirector.stinger(2)
			GameState.s.chapter = 3
		else:
			Dialogue.play("kavin_again", true)  # ran away? he is back, on the next landing
	if lbl == "B3" and GameState.mark("stair_signs"):
		Dialogue.play("stair_signs")


## T15: going up from the first floor comes back to the first floor. Voice hint at 3 loops, arrow sign at 5.
func t15_up_loop() -> void:
	GameState.s.stair_up_loops = int(GameState.s.stair_up_loops) + 1
	trig("T15")
	var n: int = GameState.s.stair_up_loops
	if n == 1:
		Dialogue.play("stair_still_one")
	elif n == 3:
		Dialogue.play("kavin_not_up", true)
		objective("Not up. Go down.")
	(level() as LevelStair).relabel()      # the arrow appears at 5


## T16: Kavin's echo on the first landing going down: Note 03, "204", then he is gone in a flicker.
func t16_kavin() -> void:
	if GameState.s.kavin_met:
		return
	GameState.s.kavin_met = true
	GameState.s.chapter = 3
	GameState.s.note_03_visible = true
	trig("T16")
	GameState.add_item("note_03")
	AudioDirector.play_sfx("paper_pickup")
	Dialogue.play("kavin_meet")
	main.open_viewer("note_03")
	objective("Keep going down.")
	var st := level() as LevelStair
	while main.ui.is_viewer_open():             # reading the note
		await get_tree().process_frame
	await get_tree().create_timer(1.8).timeout
	if level() != st:
		return
	await main.flicker_blackout(func() -> void:
		st.show_kavin(false)
		st.relabel())


## T17: the landing after B3 says 2 - the second floor, reached by going down. Autosave Ch3.
func t17_f2() -> void:
	if not GameState.s.kavin_met:
		main.ui.message("The door won't open.")
		return
	if GameState.mark("t17"):
		trig("T17")
	GameState.s.map_state = maxi(int(GameState.s.map_state), 2)
	GameState.s.chapter = 3
	GameState.save_checkpoint("f2", "from_stair")
	main.go("f2", "from_stair")


## T18: Note 01, taped unfolded to door 201 - its reverse can finally be read.
func t18_note01() -> void:
	GameState.s.note_01_back_read = true
	GameState.s.note_01_visible = true
	GameState.add_item("note_01")
	trig("T18")
	AudioDirector.play_sfx("paper_pickup")
	level().apply_state()
	main.open_viewer("note_01")
	Dialogue.play("room201")


## T19: room 203's projector shows CCTV of the first-floor corridor - and you, walking it.
func t19_cctv() -> void:
	if not GameState.mark("t19"):
		return
	trig("T19")
	AudioDirector.stinger(1)
	_after(1.2, func() -> void: Dialogue.play("room203"))


## T20: Kavin's ID card in room 204 (evidence).
func t20_kavin_id() -> void:
	if GameState.s.evidence.kavin:
		return
	GameState.s.evidence.kavin = true
	GameState.add_item("kavin_id")
	trig("T20")
	AudioDirector.play_sfx("paper_pickup")
	level().apply_state()
	main.open_viewer("kavin_id")
	Dialogue.play("room204")
	objective("Find a way down.")


## T21: the second floor's stair goes straight down to the basement. MAP_3, autosave Ch4.
func t21_basement() -> void:
	if GameState.mark("t21"):
		trig("T21")
	GameState.s.map_state = maxi(int(GameState.s.map_state), 3)
	GameState.s.chapter = 4
	GameState.save_checkpoint("b1", "from_f2")
	main.go("b1", "from_f2")


# ------------------------------------------------------------------ Chapter 4: Departure Not Recorded (T22..T25)

## T22: the guard in Records. He admits the departures were never recorded, then goes to "check the generator".
func t22_records() -> void:
	if GameState.s.guard_met:
		return
	GameState.s.guard_met = true
	GameState.s.generator_unlocked = true
	GameState.s.chapter = 4
	GameState.s.map_state = maxi(int(GameState.s.map_state), 3)
	trig("T22")
	if level() != null:
		level().apply_state()
	Dialogue.play("guard_records")
	objective("Take the Departure Register.")
	_after(11.0, func() -> void:
		if level() != null and level().level_id == "b1":
			AudioDirector.play_sfx_at("door_open", level(), Vector3(3.4, 1.0, -10.0), -3.0)
			level().apply_state()
			Dialogue.play("guard_leaves")
			objective("The PA / CCTV room — upstairs, off the lobby."))


## The Departure Register can be taken into the bag (it is portable: sign in any order).
func take_register() -> void:
	if not GameState.s.guard_met:
		main.ui.message("The guard is still in the room.")
		return
	if not GameState.s.register_taken:
		GameState.s.register_taken = true
		GameState.add_item("departure_register")
		trig("REGISTER_TAKEN")
		AudioDirector.play_sfx("paper_pickup")
		objective("The PA / CCTV room — upstairs, off the lobby.")
		Dialogue.play("register_taken")
	main.open_viewer("departure_register")


## T22B: the guard's torch in the generator room, still on.
func t22b_torch() -> void:
	if GameState.s.torch_found:
		main.open_viewer("torch")
		return
	GameState.s.torch_found = true
	GameState.add_item("torch")
	trig("T22B")
	AudioDirector.play_sfx("ui_click")
	level().apply_state()
	Dialogue.play("torch_found")
	main.open_viewer("torch")


## T23: sign one person out. Signing needs their evidence and the register in the bag.
func sign_person(person: String) -> void:
	if bool(GameState.s.signed.get(person, false)):
		return
	if not GameState.s.register_taken:
		main.ui.message("You need the Departure Register.")
		return
	if not GameState.evidence_held(person):
		main.ui.message("You don't know when they left.")
		return
	GameState.s.signed[person] = true
	var n := GameState.signed_count()
	trig("T23")
	AudioDirector.play_sfx("page_flip")
	main.ui.message("OUT recorded.  Signed by %s." % GameState.player_name, 3.0)
	main.ui.refresh_register()
	GameState.save_checkpoint(main.level.level_id, main.current_spawn)
	_sign_reaction(n)


func _sign_reaction(n: int) -> void:
	match n:
		1:
			AudioDirector.play_sfx("chop", -12.0)
			main.ui.message("Far away, in the kitchen, something begins to chop.", 3.2)
		2:
			level().set_light_level(0.55)
			AudioDirector.play_sfx("tube_blackout", -8.0, 0.8)
			main.ui.message("Somewhere above you, a tube light dies.", 3.2)
		3:
			AudioDirector.play_sfx("door_close", -3.0, 0.7)
			main.ui.message("A door slams shut on the route out.", 3.2)
		4:
			GameState.s.chase_speed = 1.25
			AudioDirector.stinger(3)
			main.ui.message("The building has stopped pretending.", 3.2)


## T24: the monitor bank shows the player's double, sitting in 101.
func t24_monitor() -> void:
	if not GameState.s.guard_met:
		return
	if not GameState.s.cctv_double_seen:
		GameState.s.cctv_double_seen = true
		GameState.s.pa_room_visited = true
		trig("T24")
		AudioDirector.stinger(1)
		main.open_viewer("cctv_live")
		Dialogue.play("pa_monitor")
		objective("Print the still.  Then go back to Classroom 101.")
		_after(8.0, t25_pa_call)
	else:
		main.open_viewer("cctv_live")


## Optional: print the CCTV still (the key to Ending C).
func t24_print() -> void:
	if not GameState.s.cctv_double_seen:
		main.ui.message("The printer has nothing to print.")
		return
	if not GameState.s.cctv_photo_taken:
		GameState.s.cctv_photo_taken = true
		GameState.add_item("cctv_photo")
		trig("T24_PHOTO")
		AudioDirector.play_sfx("paper_pickup")
		Dialogue.play("cctv_photo")
	main.open_viewer("cctv_photo")


## Karthik's evidence: the access log printout. Karthik entered; there is no OUT.
func t24_access() -> void:
	if not GameState.s.evidence.karthik:
		GameState.s.evidence.karthik = true
		GameState.add_item("access_log")
		trig("EVIDENCE_KARTHIK")
		AudioDirector.play_sfx("page_flip")
		Dialogue.play("karthik_log")
	main.open_viewer("access_log")


## The last PA announcement plays back in the player's own voice.
func t24_playback() -> void:
	if not GameState.s.pa_own_voice:
		GameState.s.pa_own_voice = true
		trig("T24_VOICE")
		Dialogue.play("pa_own_voice")
	else:
		Dialogue.play("pa_own_voice", true)


## T25: the PA switches itself on. MAP_4 appears: mostly blank, an EXIT arrow to Stair B.
func t25_pa_call() -> void:
	if GameState.s.pa_call_done:
		return
	GameState.s.pa_call_done = true
	GameState.s.map_state = 4
	GameState.s.chapter = 5
	GameState.s.chase_finished = false
	trig("T25")
	AudioDirector.play_music("drone_ch3", 3.0, -2.0)
	Dialogue.play("pa_call")
	objective("Return to Classroom 101.")
	GameState.save_checkpoint("g", "pa_room")


# ------------------------------------------------------------------ Chapter 5: Roll Call (T26..T29)

## T26: 101 is dark; silhouettes fill the benches; the PA calls the roll.
func start_rollcall() -> void:
	if rollcall_done or not GameState.s.pa_call_done:
		return
	if level() == null or level().level_id != "f1":
		return
	rollcall_done = true
	rollcall_index = 0
	GameState.s.chapter = 5
	GameState.s.rollcall_active = true
	GameState.s.rollcall = {}
	GameState.s.proxy_given = 0
	GameState.s.chase_started = false
	GameState.s.chase_finished = false
	trig("T26")
	roll_caller.begin(ROLL_ORDER)
	proxy.reset()
	invigilator.reset()
	level().apply_state()
	level().set_light_level(0.30)
	AudioDirector.play_music("loop_tone", 2.0, -9.0)
	GameState.save_checkpoint("f1", "room101_ch5")
	Dialogue.play("ch5_arrive")
	_after(2.6, func() -> void:
		if rollcall_done and rollcall_index == 0 and not chase_active:
			main.open_rollcall("arjun"))


func rollcall_choice(person: String, choice: String) -> void:
	if not rollcall_done or chase_active:
		return
	var rc := roll_caller.answer(person, choice)
	if not rc.ok and rc.reason == "out_of_turn":
		return
	if person == "player":
		if choice == "present":
			GameState.s.rollcall["player"] = "present"
			ending_E()
		else:
			GameState.s.rollcall["player"] = "silent"
			finish_rollcall()
		return
	var signed_out: bool = GameState.s.signed.get(person, false) == true
	if choice == "present":
		var res := proxy.request(person, signed_out, true)
		if not res.ok:
			GameState.s.proxy_denied = int(GameState.s.get("proxy_denied", 0)) + 1
			main.ui.message("The silhouette shakes its head.  %s is already out." % person.capitalize(), 2.6)
			GameState.s.rollcall[person] = "silent"
		else:
			GameState.s.rollcall[person] = "present"
			GameState.s.proxy_given = int(GameState.s.proxy_given) + 1
			main.ui.message(res.line, 2.2)
	else:
		GameState.s.rollcall[person] = "silent"
	_after(0.9, next_rollcall)


func next_rollcall() -> void:
	if not rollcall_done or chase_active:
		return
	roll_caller.call_next()
	rollcall_index += 1
	if rollcall_index >= ROLL_ORDER.size():
		finish_rollcall()
		return
	main.open_rollcall(ROLL_ORDER[rollcall_index])


## Silent at your own name: the chopping starts, the lights begin to die. No monster, just the dark.
func finish_rollcall() -> void:
	if chase_active:
		return
	GameState.s.rollcall_active = false
	if level() != null:
		level().apply_state()
	# The roll-call panel took the game into VIEWING; the chase is played again.
	main._set_mode(main.Mode.PLAY)
	t27_chase()


func t27_chase() -> void:
	if GameState.s.chase_started:
		return
	GameState.s.chase_started = true
	GameState.s.chase_finished = false
	GameState.s.chase_caught = false
	GameState.s.stair_b_open = true
	GameState.s.chapter = 5
	trig("T27")
	chase_active = true
	chase_t = CHASE_SECONDS / clampf(float(GameState.s.chase_speed), 1.0, 2.0)
	chase_tick = 0.0
	objective("Get out.  Don't stop.")
	Dialogue.play("after_rollcall")
	AudioDirector.play_music("chase", 1.0)
	AudioDirector.stinger(3)
	if level() != null:
		level().set_light_level(0.45)


func _update_chase(delta: float) -> void:
	if not chase_active or main.mode != main.Mode.PLAY or main.transitioning:
		return
	chase_t -= delta
	chase_tick -= delta
	if chase_tick <= 0.0:
		chase_tick = 1.5
		AudioDirector.play_sfx("chop", -7.0, randf_range(0.92, 1.05))
		if level() != null:
			level().set_light_level(clampf(chase_t / CHASE_SECONDS, 0.12, 1.0) * 0.55)
	if chase_t <= 0.0:
		chase_caught()


## The dark catches the player: restart from the Chapter 5 checkpoint (the roll call runs again).
func chase_caught() -> void:
	if not chase_active:
		return
	chase_active = false
	GameState.s.chase_started = false
	GameState.s.chase_caught = true
	GameState.s.stair_b_open = false
	trig("CHASE_CAUGHT")
	AudioDirector.stop_music(0.8)
	AudioDirector.stinger(2)
	rollcall_done = false
	rollcall_index = 0
	GameState.s.rollcall = {}
	GameState.s.rollcall_active = false
	objective("Classroom 101.  Again.")
	main.ui.message("[the dark catches up]", 2.5)
	await main.flicker_blackout(func() -> void: pass)
	await main.go("f1", "room101_ch5")


## The player reaches the lobby: the chase is over; the guard is outside the glass again.
func end_chase() -> void:
	if not chase_active:
		return
	chase_active = false
	GameState.s.chase_finished = true
	GameState.s.chase_started = false
	GameState.s.stair_b_open = false
	trig("CHASE_END")
	AudioDirector.stop_music(2.0)
	AudioDirector.play_music("drone_ch1", 3.0, -3.0)
	objective("The glass doors.")
	if level() != null:
		level().set_light_level(1.0)
		level().apply_state()
	GameState.save_checkpoint("g", "lobby")
	Dialogue.play("chase_end")


## T28: during the chase, Stair B (the MAP_4 EXIT arrow) leads out - into 11:38 PM again.
func ending_D() -> void:
	if not chase_active:
		return
	chase_active = false
	_ending("D")


## T29: the exit hub at the glass doors.
func t29_hub() -> void:
	if not GameState.s.chase_finished:
		return
	if GameState.all_signed() and str(GameState.s.rollcall.get("player", "")) == "silent":
		ending_F()
		return
	if main.ui.hub_open():
		return
	var opts: Array = [{"id": "A", "label": "Ask the guard to write you out",
			"detail": "He has his late-entry register.  It is the only book outside the building's rule."}]
	if GameState.s.cctv_double_seen and GameState.s.cctv_photo_taken:
		opts.append({"id": "C", "label": "Sign him out",
				"detail": "Your double is at the glass, holding your practical record."})
	if GameState.signed_count() >= 3:
		opts.append({"id": "B", "label": "Stay",
				"detail": "Go back down to Records.  Someone has to write the next line."})
	main.open_hub(opts)


func hub_choice(id: String) -> void:
	match id:
		"A":
			ending_A()
		"B":
			if GameState.signed_count() >= 3:
				ending_B()
		"C":
			if GameState.s.cctv_double_seen and GameState.s.cctv_photo_taken:
				ending_C()


func ending_A() -> void:
	_ending("A")


func ending_B() -> void:
	_ending("B")


func ending_C() -> void:
	_ending("C")


func ending_E() -> void:
	_ending("E")


func ending_F() -> void:
	_ending("F")


## The three ways out of the building still have to get across the grounds.
func _final_run(id: String) -> void:
	GameState.s["final_ending"] = id
	GameState.s["campus_phase"] = "final"
	GameState.s["campus_piece"] = -1
	chase_active = false
	Dialogue.reset()
	main.ui.hide_hub()
	await main.go("campus", "final")
	GameState.save_checkpoint("campus", "final")


func finish_final_run() -> void:
	var id := str(GameState.s.get("final_ending", "A"))
	GameState.s.ending = id
	trig("END_" + id)
	main.show_ending(id)


func _ending(id: String) -> void:
	if GameState.s.ending != "":
		return
	if campus_route and id in ["A", "C", "F"] and str(GameState.s.get("campus_phase", "")) != "final" \
			and main.level.level_id != "campus":
		_final_run(id)
		return
	GameState.s.ending = id
	chase_active = false
	trig("END_" + id)
	main.show_ending(id)


## Tests only: render any ending screen directly (never reachable from gameplay).
func force_ending(id: String) -> void:
	GameState.s.ending = ""
	_ending(id)
