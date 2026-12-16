extends Node
class_name CampusKit
## What you have against them: a torch with a battery, things to throw, held breath, one struggle, and the HUD.

const DRAIN := 0.45                 # battery % per second with the torch on (about 3.5 minutes)
const BREATH_TIME := 5.0
const GRAB_TIME := 2.0
const GRAB_TAPS := 5
const THROW_NAMES := {"chalk": "chalk", "tumbler": "steel tumbler", "bottle": "bottle"}

var level: Node = null
var battery := 100.0
var torch_on := true
var items: Array[String] = []
var thrown := 0
var breath := 1.0
var searching := 0.0                # > 0 while something is searching your hiding place
var _not_holding := 0.0
var grabbing := 0.0
var taps := 0
var escapes := 0
var auto_mash := false              # tests: a player who mashes
var auto_hold := false              # tests: a player who holds their breath

var _layer: CanvasLayer
var _stamina: ColorRect
var _battery: ColorRect
var _info: Label
var map_screen: CampusMapScreen
var _map_button: Button
var _prompt: Label
var _timer: Label
var _vignette: ShaderMaterial


func setup(lv: Node) -> void:
	level = lv
	_layer = CanvasLayer.new()
	_layer.layer = 3
	add_child(_layer)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float k = 0.0;
void fragment() {
	float d = distance(UV, vec2(0.5));
	COLOR = vec4(0.28, 0.0, 0.01, smoothstep(0.3, 0.75, d) * k);
}"""
	_vignette = ShaderMaterial.new()
	_vignette.shader = sh
	vig.material = _vignette
	_layer.add_child(vig)
	_stamina = _bar(Vector2(-130, -40), Color(0.85, 0.82, 0.6, 0.85))
	_battery = _bar(Vector2(-130, -24), Color(0.55, 0.75, 0.95, 0.85))
	_info = _label(26, 1.0, -84)
	_prompt = _label(44, 0.62, 0)
	_timer = _label(46, 0.0, 96)
	map_screen = CampusMapScreen.new(level)
	var paper := CanvasLayer.new()
	paper.layer = 12                                     # above the objective line and the buttons
	add_child(paper)
	paper.add_child(map_screen)
	_map_button = Button.new()
	_map_button.text = "MAP"
	_map_button.focus_mode = Control.FOCUS_NONE
	_map_button.mouse_filter = Control.MOUSE_FILTER_IGNORE      # read in _input, so a thumb on the stick does not block it
	_map_button.add_theme_font_size_override("font_size", 30)
	_layer.add_child(_map_button)


## Beside the pause button, on touch and desktop alike.
func map_rect() -> Rect2:
	var tc: Control = level.touch_controls()
	if tc != null and tc.visible:
		var r: Rect2 = tc.pause_rect()
		return Rect2(r.position - Vector2(r.size.x + 24.0, 0), r.size)
	return Rect2(_map_button.get_viewport_rect().size.x - 130.0, 20.0, 106.0, 70.0)


func toggle_map() -> void:
	map_screen.visible = not map_screen.visible
	_map_button.visible = not map_screen.visible
	var tc: Control = level.touch_controls()
	if tc != null:
		tc.modulate.a = 0.0 if map_screen.visible else 1.0      # nothing drawn over the paper
	level.player.input_enabled = not map_screen.visible         # you stop to read; they do not


func _input(event: InputEvent) -> void:
	var main: Node = level.entity_dir.main if level != null and level.entity_dir != null else null
	if main == null or int(main.mode) != 0 or level.scaring:
		return
	var tap: bool = (event is InputEventScreenTouch and event.pressed) \
			or (event is InputEventMouseButton and event.pressed and event.device != InputEvent.DEVICE_ID_EMULATION)
	var key: bool = event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_M
	if map_screen.visible and (tap or key or event.is_action_pressed("pause")):
		toggle_map()
		get_viewport().set_input_as_handled()
	elif not map_screen.visible and (key or (tap and map_rect().has_point(event.position))):
		toggle_map()
		get_viewport().set_input_as_handled()


func _bar(at: Vector2, col: Color) -> ColorRect:
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.45)
	back.anchor_left = 0.5
	back.anchor_top = 1.0
	back.anchor_right = 0.5
	back.anchor_bottom = 1.0
	back.offset_left = at.x
	back.offset_top = at.y
	back.offset_right = at.x + 260
	back.offset_bottom = at.y + 10
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(back)
	var fill := ColorRect.new()
	fill.color = col
	fill.size = Vector2(260, 10)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(fill)
	return fill


func _label(size: int, y: float, dy: float) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_top = dy
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func set_timer(text: String) -> void:
	_timer.text = text


func pickup(what: String) -> bool:
	if what == "battery":
		battery = minf(100.0, battery + 45.0)
		level.say("Battery.  %d%%" % int(battery), 1.6)
		AudioDirector.play_sfx("ui_click")
		return true
	if items.size() >= 3:
		level.say("Your hands are full.", 1.4)
		return false
	items.append(what)
	level.say("Picked up a %s." % THROW_NAMES[what], 1.6)
	AudioDirector.play_sfx("ui_click")
	return true


## Lob what you hold where you are looking; the noise happens where it lands.
func throw_item() -> bool:
	var p: Player = level.player
	if items.is_empty() or p.hidden or not p.input_enabled:
		return false
	var what: String = items.pop_back()
	thrown += 1
	var fwd := -p.camera.global_transform.basis.z
	var flat := Vector3(fwd.x, 0, fwd.z).normalized()
	var reach := clampf(9.0 + fwd.y * 12.0, 3.0, 14.0)
	var land := p.global_position
	for i in int(reach * 2.0):
		var next := land + flat * 0.5
		if level.at(level.cell_of(next)) == LevelCampus.C.WALL:
			break
		land = next
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.16, 0.1) if what != "chalk" else Vector3(0.03, 0.03, 0.1)
	mesh.mesh = box
	level.add_child(mesh)
	var from := p.camera.global_position + flat * 0.4
	var tw := mesh.create_tween()
	tw.tween_method(func(k: float) -> void:
		mesh.global_position = from.lerp(land + Vector3(0, 0.08, 0), k) + Vector3(0, sin(k * PI) * 0.9, 0), 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void:
		AudioDirector.play_sfx_at("glass" if what == "bottle" else ("clang" if what == "tumbler" else "tick"), level, land, 6.0)
		level.noise_at(land, "throw")
		mesh.queue_free())
	return true


func toggle_torch() -> void:
	torch_on = not torch_on and battery > 0.0
	AudioDirector.play_sfx("ui_click", -6.0)


func can_break_free() -> bool:
	if GameState.difficulty == 0:
		return true
	if GameState.difficulty == 2:
		return false
	return not GameState.s.get("grab_used_%d" % GameState.s.chapter, false)


## Two seconds, five taps. Returns true if you got out.
func struggle() -> bool:
	GameState.s["grab_used_%d" % GameState.s.chapter] = true
	grabbing = GRAB_TIME
	taps = 0
	while grabbing > 0.0 and taps < GRAB_TAPS and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		var main: Node = level.entity_dir.main
		if get_tree().paused or (main != null and main.get("mode") != null and int(main.get("mode")) != 0):
			continue                              # paused: the struggle waits for you
		grabbing -= get_process_delta_time()
		if Input.is_action_just_pressed("interact") or auto_mash:
			taps += 1
		_prompt.text = "IT HAS YOU.  TAP INTERACT!  %s" % "●".repeat(taps)
	var out := taps >= GRAB_TAPS
	grabbing = 0.0
	_prompt.text = ""
	if out:
		escapes += 1
	return out


func _process(delta: float) -> void:
	if _map_button != null and level != null:
		var r := map_rect()
		_map_button.position = r.position
		_map_button.size = r.size
	if level == null or level.player == null:
		return
	var p: Player = level.player
	var running: bool = not level.halted()
	if running:
		if Input.is_action_just_pressed("throw"):
			throw_item()
		if Input.is_action_just_pressed("torch"):
			toggle_torch()
		if torch_on:
			battery = maxf(0.0, battery - DRAIN * delta * [0.6, 1.0, 1.4][GameState.difficulty])
			if battery <= 0.0:
				torch_on = false
				level.say("The torch dies.", 2.0)
		_breathe(delta, p)
	_stamina.size.x = 260.0 * p.stamina
	_stamina.color.a = 0.35 if p.winded else 0.85
	_battery.size.x = 2.6 * battery
	var held := ""
	for i in items:
		held += "  %s" % THROW_NAMES[i]
	_info.text = held.strip_edges()
	var near := 0.0
	for m in level.monsters:
		if m.visible:
			near = maxf(near, clampf(remap(m.distance_to_player(), 3.0, 14.0, 1.0, 0.0), 0.0, 1.0))
	var k := maxf(near * 0.75, (0.35 - p.stamina) * 1.6)
	if not GameState.reduce_flicker:
		k *= 0.85 + 0.15 * sin(Time.get_ticks_msec() * (0.004 + near * 0.008))
	_vignette.set_shader_parameter("k", clampf(k, 0.0, 0.9))


func _breathe(delta: float, p: Player) -> void:
	var labels: Dictionary = {}
	if searching > 0.0 and p.hidden:
		searching -= delta
		labels = {"sprint": "BREATH"}
		var holding := Input.is_action_pressed("sprint") or auto_hold
		if holding:
			breath = maxf(0.0, breath - delta / BREATH_TIME)
			_not_holding = 0.0
		else:
			_not_holding += delta
		_prompt.text = "HOLD YOUR BREATH  (hold RUN)  %d%%" % int(breath * 100)
		if _not_holding > 1.3 or breath <= 0.0:
			searching = 0.0
			_prompt.text = ""
			level.found_hiding()
		elif searching <= 0.0:
			_prompt.text = ""
	else:
		searching = 0.0
		_not_holding = 0.0
		breath = minf(1.0, breath + delta / 3.0)
		if grabbing <= 0.0:
			_prompt.text = ""
	var touch: Node = level.touch_controls()
	if touch != null:
		touch.kit_labels = labels
