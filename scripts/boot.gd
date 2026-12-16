extends Control
## First screen: "Tap to begin". The tap is the user gesture browsers (especially iPhone Safari) need before any
## sound may play: the page helper (web/head_include.html) resumes Web Audio and switches iOS to "playback".
## Also tells the player to turn off Silent mode and use headphones.

const NEXT := "res://scenes/start_menu.tscn"

var begun := false
var _t := 0.0
var _tap_label: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	center.add_child(vb)
	var title := _label("THE LAST ATTENDANCE", 60, Color(0.82, 0.8, 0.72))
	vb.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(0.45, 0.08, 0.08)
	rule.custom_minimum_size = Vector2(0, 3)
	vb.add_child(rule)
	_tap_label = _label("Tap to begin" if GameState.touch_enabled() or OS.has_feature("web") else "Click or press any key to begin",
			44, Color(0.95, 0.93, 0.85))
	vb.add_child(_tap_label)
	vb.add_child(_label("Turn off Silent mode — headphones recommended", 30, Color(0.7, 0.7, 0.72)))
	vb.add_child(_label("A short horror story about attendance. Sound is half of it.", 28, Color(0.5, 0.5, 0.52)))


func _label(text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l


func _process(delta: float) -> void:
	_t += delta
	_tap_label.modulate.a = 0.55 + 0.45 * sin(_t * 3.0)


func _input(event: InputEvent) -> void:
	if begun:
		return
	var go := false
	if event is InputEventScreenTouch and not event.pressed:
		go = true
	elif event is InputEventMouseButton and not event.pressed:
		go = true
	elif event is InputEventKey and event.pressed and not event.echo:
		go = true
	if go:
		begin()


func begin() -> void:
	if begun:
		return
	begun = true
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__tlaUnlock && window.__tlaUnlock()")
	AudioDirector.play_sfx("ui_click", -6.0)
	if Autotest.args.has("warp") and Autotest.mode == "":
		# web test links (?debug=1&warp=<stage>): skip the title and start a fresh run; Main applies the warp.
		GameState.clear_checkpoint()
		GameState.reset_run()
		GameState.boot_mode = "new"
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
		return
	get_tree().change_scene_to_file.call_deferred(NEXT)
