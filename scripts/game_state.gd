extends Node
## Global game state. Autoload name: GameState.
## The protagonist's name lives ONLY here (player_name). Nothing else may hard-code it.

signal inventory_changed
signal flags_changed
signal accessibility_changed

const SAVE_PATH := "user://save.cfg"
const NAME_MAX := 16

## Bag items (DESIGN_V2 §6 evidence included). Titles shown in the inventory.
const ITEM_TITLES := {
	"campus_map": "Campus map",
	"note_01": "Note 01 (folded)",
	"note_02": "Note 02",
	"note_03": "Note 03",
	"note_04": "Note 04",
	"arjun_photo": "Photo — Arjun (scratched)",
	"priya_card": "Library card — Priya",
	"kavin_id": "ID card — Kavin R",
	"departure_register": "Departure Register",
	"access_log": "Access log — Karthik V",
	"cctv_photo": "CCTV still — Classroom 101",
	"torch": "Guard's torch",
	"notebook": "Practical record notebook",
}

## Story flags (DESIGN_V2 §8) plus the trigger bookkeeping the story needs. Saved at every checkpoint.
const DEFAULTS := {
	"chapter": 1,
	"map_state": -1,                # -1 = no map yet; 0..4 = MAP_0..MAP_4
	"corridor_mode": "normal",      # normal / loop / real
	"loop_progress": 0,
	"loop_fail_streak": 0,
	"loop_ramp": false,              # set after 2 wrong in a row; stays on until the loop is done
	"loop_passes": 0,
	"loop_fails_total": 0,
	"note_01_front_read": false, "note_01_back_read": false, "note_01_visible": false,
	"note_02_front_read": false, "note_02_back_read": false, "note_02_visible": false,
	"note_03_front_read": false, "note_03_back_read": false, "note_03_visible": false,
	"note_04_front_read": false, "note_04_back_read": false, "note_04_visible": false,
	"evidence": {"arjun": false, "priya": false, "karthik": false, "kavin": false},
	"signed": {"arjun": false, "priya": false, "karthik": false, "kavin": false},
	"register_taken": false,
	"kavin_met": false,
	"stair_up_loops": 0,
	"cctv_double_seen": false,
	"cctv_photo_taken": false,
	"arjun_photo_taken": false,
	"photo_taken": false,           # legacy flag (pre-audit saves): no condition reads it any more
	# Chapter 4
	"guard_met": false,             # T22 guard dialogue in Records finished
	"generator_unlocked": false,    # T22 guard leaves to check the generator
	"torch_found": false,           # T22B generator room
	"pa_room_visited": false,       # T24 first entry
	"pa_double_seen": false,        # T24 monitor
	"pa_own_voice": false,          # T24 played the last announcement back
	"pa_call_done": false,          # T25 auto PA call: MAP_4, Chapter 5
	# Chapter 5 / endings
	"chase_started": false,
	"chase_finished": false,
	"chase_caught": false,
	"chase_speed": 1.0,             # 1.25 after all four signatures
	"stair_b_open": false,          # unchained at the start of the chase
	"rollcall": {},
	"rollcall_active": false,
	"proxy_given": 0,
	"ending": "",
	"last_saved_level": "",
	# trigger bookkeeping
	"name_written": false,          # T01
	"biometric_in": false,          # T02
	"register_read": false,         # T04
	"blackout_done": false,         # T05
	"session_open": false,          # T06
	"bag_checked": false,           # T08
	"loop_done": false,             # T11
	"room102_seen": false,          # T12
	"mirror_seen": false,           # T14
	"cooler_red_seen": false,
	"time": "11:38 PM",
	"objective": "",
	"seen": {},                     # misc one-shot beats (notices read, lines played...)
	# R4 rule entities (never fail states; all recoverable)
	"infractions": 0,               # Warden write-ups (3 = walked back to the entrance)
	"reseated": 0,                  # Invigilator re-seats
	"cctv_motion": false,           # Monitor logged movement (clears when you leave the cone)
	"mess_count_bad": false,        # Mess Count discrepancy (clears when the tray is restored)
	"proxy_denied": 0,              # Proxy refusals (already out / self)
}

var player_name: String = ""
var s: Dictionary = {}              # story flags (see DEFAULTS); read as GameState.s.chapter etc.
var inventory: Array[String] = []
var checkpoint := {}                # {level, spawn, chapter} of the last autosave
var boot_mode := "new"              # title screen -> Main: "new" game or "continue" from the checkpoint

# Settings (saved)
var look_sensitivity: float = 1.0       # multiplies mouse and touch look speed
var invert_y := false                   # touch + mouse: drag up = look down
var force_touch := false                # --touch / ?touch=1 shows the touch controls on any device
var reduce_flicker := false             # comfort option (DESIGN_V2 §10)
var captions := true                    # non-speech cue captions (R5)
var subtitle_scale := 1.0               # text size: 0.9 / 1.0 / 1.2
var difficulty := 1                     # 0 story, 1 normal, 2 hard
var brightness := 1.0                   # 0.7 .. 1.6
var high_contrast := false              # opaque subtitle backing
var hint_mode := "auto"                  # stuck-player hints: "auto" / "manual" / "off" (user://settings.cfg)
var quality := "auto"                    # graphics: "auto" (platform default) / "high" / "medium" / "low"
const SETTINGS_PATH := "user://settings.cfg"


func _ready() -> void:
	reset_run()
	_register_inputs()
	_apply_theme()
	load_save()
	load_hint_mode()
	for a in OS.get_cmdline_user_args():
		if a == "--touch":
			force_touch = true
		elif a.begins_with("--quality="):
			var q := a.split("=", true, 1)[1]
			if q in ["high", "medium", "low"]:
				quality = q
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('touch') || ''")
		if str(q) == "1":
			force_touch = true


func touch_enabled() -> bool:
	return force_touch or DisplayServer.is_touchscreen_available()


## Notch / rounded-corner margins in viewport pixels (left, top, right, bottom). Zero on desktop.
## Web: read the browser's CSS env(safe-area-inset-*) (DisplayServer's screen numbers are not reliable in a page).
## Every margin is capped at 15 % of the screen so a bad reading can never push controls off-screen.
func safe_margins(vp: Viewport) -> Vector4:
	if not (OS.has_feature("mobile") or touch_enabled()):
		return Vector4.ZERO
	var size := vp.get_visible_rect().size
	var m := Vector4.ZERO
	if OS.has_feature("web"):
		var js := "(function(){var d=document.createElement('div');d.style.cssText='position:fixed;left:0;top:0;" \
				+ "padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left);" \
				+ "visibility:hidden';document.body.appendChild(d);var c=getComputedStyle(d);" \
				+ "var r=[c.paddingLeft,c.paddingTop,c.paddingRight,c.paddingBottom].map(parseFloat);d.remove();" \
				+ "return r.join(',')+','+window.innerHeight;})()"
		var parts := str(JavaScriptBridge.eval(js)).split(",")
		if parts.size() == 5 and float(parts[4]) > 0.0:
			var k := size.y / float(parts[4])          # CSS px -> viewport px
			m = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3])) * k
	else:
		var win := Vector2(DisplayServer.window_get_size())
		var scr := Vector2(DisplayServer.screen_get_size())
		var sa := Rect2(DisplayServer.get_display_safe_area())
		if win.x <= 0 or win.y <= 0 or sa.size.x <= 0 or scr.x <= 0:
			return Vector4.ZERO
		var k := size.y / win.y
		m = Vector4(maxf(sa.position.x, 0.0), maxf(sa.position.y, 0.0),
				maxf(scr.x - sa.end.x, 0.0), maxf(scr.y - sa.end.y, 0.0)) * k
	return Vector4(clampf(m.x, 0.0, size.x * 0.15), clampf(m.y, 0.0, size.y * 0.15),
			clampf(m.z, 0.0, size.x * 0.15), clampf(m.w, 0.0, size.y * 0.15))


## Every piece of UI text is at least 28 px at the 1280x720 base size.
func _apply_theme() -> void:
	var th := Theme.new()
	th.default_font_size = 28
	get_tree().root.theme = th


## Letters and spaces only, trimmed, inner spaces collapsed, UPPERCASE, max 16 chars.
static func sanitize_name(raw: String) -> String:
	var kept := ""
	for ch in raw:
		if ch == " " or ch.to_upper() != ch.to_lower():
			kept += ch
	var parts := kept.strip_edges().split(" ", false)
	return " ".join(parts).to_upper().left(NAME_MAX).strip_edges()


func set_player_name(raw: String) -> bool:
	var clean := sanitize_name(raw)
	if clean.is_empty():
		return false
	player_name = clean
	save_to_disk()
	return true


func save_to_disk() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)                       # keep the checkpoint section
	cfg.set_value("player", "name", player_name)
	cfg.set_value("settings", "look_sensitivity", look_sensitivity)
	cfg.set_value("settings", "invert_y", invert_y)
	cfg.set_value("settings", "reduce_flicker", reduce_flicker)
	cfg.set_value("settings", "captions", captions)
	cfg.set_value("settings", "subtitle_scale", subtitle_scale)
	cfg.set_value("settings", "difficulty", difficulty)
	cfg.set_value("settings", "brightness", brightness)
	cfg.set_value("settings", "high_contrast", high_contrast)
	cfg.set_value("settings", "quality", quality)
	var err := cfg.save(SAVE_PATH)
	if err != OK:
		push_warning("Could not save %s (error %d)" % [SAVE_PATH, err])


func subtitle_px() -> int:
	return int(round(34.0 * subtitle_scale))


func set_captions(on: bool) -> void:
	captions = on
	save_accessibility()


func set_subtitle_scale(v: float) -> void:
	subtitle_scale = clampf(v, 0.9, 1.3)
	save_accessibility()


func set_high_contrast(on: bool) -> void:
	high_contrast = on
	save_accessibility()


func set_reduce_flicker(on: bool) -> void:
	reduce_flicker = on
	save_accessibility()


func save_accessibility() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("settings", "captions", captions)
	cfg.set_value("settings", "subtitle_scale", subtitle_scale)
	cfg.set_value("settings", "high_contrast", high_contrast)
	cfg.set_value("settings", "reduce_flicker", reduce_flicker)
	cfg.set_value("settings", "quality", quality)
	cfg.set_value("settings", "difficulty", difficulty)
	cfg.set_value("settings", "brightness", brightness)
	cfg.save(SAVE_PATH)
	accessibility_changed.emit()


func set_difficulty(v: int) -> void:
	difficulty = clampi(v, 0, 2)
	save_accessibility()


func set_brightness(v: float) -> void:
	brightness = clampf(v, 0.7, 1.6)
	save_accessibility()


func set_quality(q: String) -> void:
	quality = q if q in ["auto", "high", "medium", "low"] else "auto"
	save_accessibility()
	var cs := get_tree().current_scene
	if cs != null and cs.has_method("apply_quality"):
		cs.apply_quality()


func load_hint_mode() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var m := str(cfg.get_value("hints", "mode", "auto"))
		hint_mode = m if m in ["auto", "manual", "off"] else "auto"


func set_hint_mode(m: String) -> void:
	hint_mode = m if m in ["auto", "manual", "off"] else "auto"
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)                       # keep the audio section
	cfg.set_value("hints", "mode", hint_mode)
	cfg.save(SETTINGS_PATH)


func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		player_name = sanitize_name(str(cfg.get_value("player", "name", "")))
		look_sensitivity = clampf(float(cfg.get_value("settings", "look_sensitivity", 1.0)), 0.3, 3.0)
		invert_y = bool(cfg.get_value("settings", "invert_y", false))
		reduce_flicker = bool(cfg.get_value("settings", "reduce_flicker", false))
		difficulty = clampi(int(cfg.get_value("settings", "difficulty", 1)), 0, 2)
		brightness = clampf(float(cfg.get_value("settings", "brightness", 1.0)), 0.7, 1.6)
		captions = bool(cfg.get_value("settings", "captions", true))
		subtitle_scale = clampf(float(cfg.get_value("settings", "subtitle_scale", 1.0)), 0.9, 1.3)
		high_contrast = bool(cfg.get_value("settings", "high_contrast", false))
		var q := str(cfg.get_value("settings", "quality", "auto"))
		quality = q if q in ["auto", "high", "medium", "low"] else "auto"


## Autosave (DESIGN_V2 §4: at each chapter start and after each signature). The save data never lies (§1.6).
## "Hunted" (the campus on its own) keeps a slot of its own, so it never overwrites the story.
func slot_for(level: String) -> String:
	return "hunted" if level == "campus" and str(s.get("campus_phase", "hunted")) == "hunted" else "checkpoint"


func save_checkpoint(level: String, spawn_name: String) -> void:
	checkpoint = {"level": level, "spawn": spawn_name, "chapter": s.chapter}
	var sec := slot_for(level)
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("player", "name", player_name)
	cfg.set_value(sec, "level", level)
	cfg.set_value(sec, "spawn", spawn_name)
	cfg.set_value(sec, "story", JSON.stringify(s))
	cfg.set_value(sec, "inventory", JSON.stringify(inventory))
	cfg.set_value(sec, "saved_at", Time.get_datetime_string_from_system())
	cfg.save(SAVE_PATH)


func has_checkpoint(sec := "checkpoint") -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(SAVE_PATH) == OK and cfg.has_section_key(sec, "level")


func checkpoint_label() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK or not cfg.has_section_key("checkpoint", "level"):
		return ""
	if str(cfg.get_value("checkpoint", "level", "")) == "campus":
		return "Night campus"
	var st = JSON.parse_string(str(cfg.get_value("checkpoint", "story", "{}")))
	return "Chapter %d" % int(st.get("chapter", 1)) if st is Dictionary else ""


## Restores flags + bag from the last checkpoint. Returns false if there is none.
func load_checkpoint(sec := "checkpoint") -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK or not cfg.has_section_key(sec, "level"):
		return false
	reset_run()
	var st = JSON.parse_string(str(cfg.get_value(sec, "story", "{}")))
	if st is Dictionary:
		for k: String in st:
			if s.get(k) is Dictionary and st[k] is Dictionary:
				# keep every key a newer build knows about (old saves must never break a condition)
				var merged: Dictionary = (s[k] as Dictionary).duplicate()
				for kk in st[k]:
					merged[str(kk)] = st[k][kk]
				s[k] = merged
			else:
				s[k] = st[k]
		for k in ["chapter", "map_state", "loop_progress", "loop_fail_streak", "loop_passes", "loop_fails_total",
				"stair_up_loops", "proxy_given"]:
			s[k] = int(s[k])
		s["chase_speed"] = float(s.get("chase_speed", 1.0))
	var inv = JSON.parse_string(str(cfg.get_value(sec, "inventory", "[]")))
	inventory.clear()
	if inv is Array:
		for it in inv:
			inventory.append(str(it))
	checkpoint = {"level": str(cfg.get_value(sec, "level")), "spawn": str(cfg.get_value(sec, "spawn")),
			"chapter": s.chapter}
	player_name = sanitize_name(str(cfg.get_value("player", "name", player_name)))
	inventory_changed.emit()
	return true


func clear_checkpoint(sec := "checkpoint") -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK and cfg.has_section(sec):
		cfg.erase_section(sec)
		cfg.save(SAVE_PATH)
	checkpoint = {}


func reset_run() -> void:
	s = DEFAULTS.duplicate(true)
	inventory.clear()
	inventory_changed.emit()


func flag(k: String) -> Variant:
	return s.get(k, DEFAULTS.get(k))


func set_flag(k: String, v: Variant) -> void:
	s[k] = v
	flags_changed.emit()


func seen(key: String) -> bool:
	return s.seen.has(key)


## Returns true the FIRST time a beat is marked (use for one-shot story moments).
func mark(key: String) -> bool:
	if s.seen.has(key):
		return false
	s.seen[key] = true
	return true


func add_item(id: String) -> void:
	if not inventory.has(id):
		inventory.append(id)
		inventory_changed.emit()


func remove_item(id: String) -> void:
	if inventory.has(id):
		inventory.erase(id)
		inventory_changed.emit()


func has_item(id: String) -> bool:
	return inventory.has(id)


## --- Departure Register (DESIGN_V2 §6) ---------------------------------
## You can free other people, never yourself. Signing needs their evidence.
func evidence_held(person: String) -> bool:
	return bool(s.evidence.get(person, false))


func signed_count() -> int:
	var n := 0
	for p in ["arjun", "priya", "karthik", "kavin"]:
		if bool(s.signed.get(p, false)):
			n += 1
	return n


func all_signed() -> bool:
	return signed_count() == 4


func can_sign(person: String) -> bool:
	return bool(s.register_taken) and evidence_held(person) and not bool(s.signed.get(person, false))


func _register_inputs() -> void:
	var bindings := {
		"move_forward": [KEY_W],
		"move_back": [KEY_S],
		"move_left": [KEY_A],
		"move_right": [KEY_D],
		"sprint": [KEY_SHIFT],
		"interact": [KEY_E],
		"pause": [KEY_ESCAPE, KEY_P],
		"inventory": [KEY_TAB, KEY_I],
		"toggle_fps": [KEY_F3],
		"hint": [KEY_H],
		"crouch": [KEY_C, KEY_CTRL],
		"throw": [KEY_G, KEY_Q],
		"torch": [KEY_F],
	}
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode: int in bindings[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode as Key
			InputMap.action_add_event(action, ev)
