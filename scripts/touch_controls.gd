extends Control
class_name TouchControls
## On-screen controls for phones (DESIGN_V2 §10). Only shown on touch devices.
##   bottom-left   FIXED joystick, always visible: ring ~30 % opacity, knob ~60 %, radius 140 px at 720p,
##                 10 % dead zone, pushing the knob to the edge = sprint
##   right ~55 %   look zone: ONLY the finger that started inside the zone turns the camera.
##                 Sensitivity is in "degrees per full screen height", so every phone feels the same.
##   anywhere      quick tap (not on a button) = tap that object to interact with it
##   bottom-right  INTERACT button (lit when something is in reach), top-right BAG and II (pause)
## Buttons send the same input actions as the keyboard, so there is one code path.

const JOY_RADIUS := 140.0
const KNOB_RADIUS := 58.0
const JOY_GRAB := 1.55             # a touch within 1.55 x radius of the joystick centre grabs it
const DEAD_ZONE := 0.10
const SPRINT_AT := 0.95
const LOOK_ZONE_X := 0.45          # look zone = everything right of 45 % of the width
const DEG_PER_SCREEN := 90.0       # sensitivity 1.0: a drag over the full screen height turns 90 degrees
const MAX_STEP_FRAC := 0.18        # one drag event bigger than 18 % of the screen height is a glitch -> clamped
const TAP_TIME_MS := 280
const TAP_MOVE := 22.0
const BTN := 96.0                   # minimum touch target
const INTERACT_R := 92.0

const ACT_R := 58.0
## The action buttons round INTERACT (campus only): action -> [label, offset from the INTERACT centre].
const ACTIONS := {
	"sprint": ["RUN", Vector2(-170, 20)], "crouch": ["DUCK", Vector2(-150, -116)], "throw": ["THROW", Vector2(-16, -192)],
	"torch": ["TORCH", Vector2(-280, -70)],
}

var player: Player
var kit_labels := {}               # action -> label override ("BREATH" while something searches your locker)
var margins := Vector4.ZERO         # safe-area margins: left, top, right, bottom (viewport px)
var interact_ready := false:
	set(v):
		interact_ready = v
		queue_redraw()
var bag_pulse := false:             # Note 02: "CHECK YOUR BAG" makes the BAG button pulse
	set(v):
		bag_pulse = v
		queue_redraw()

var look_log: Array = []            # self-test: every applied look step {dy_px, dpitch}

var _joy_idx := -1
var _joy_pos := Vector2.ZERO
var _look_idx := -1
var _look_last := Vector2.ZERO
var _held := {}                     # touch index -> action name
var _taps := {}                     # touch index -> {pos, ms, moved}
var _pulse_t := 0.0


var hint_rect := Rect2()             # screen rect of the hint prompt while it is shown (empty = none)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if bag_pulse and visible:
		_pulse_t += delta
		queue_redraw()


func joy_center() -> Vector2:
	return Vector2(margins.x + 60.0 + JOY_RADIUS, size.y - margins.w - 50.0 - JOY_RADIUS)


func interact_center() -> Vector2:
	return Vector2(size.x - margins.z - 70.0 - INTERACT_R, size.y - margins.w - 50.0 - INTERACT_R)


func action_center(a: String) -> Vector2:
	return interact_center() + (ACTIONS[a][1] as Vector2)


func inventory_rect() -> Rect2:
	return Rect2(size.x - margins.z - 24.0 - BTN, margins.y + 24.0, BTN, BTN)


func pause_rect() -> Rect2:
	var r := inventory_rect()
	return Rect2(r.position.x - 24.0 - BTN, r.position.y, BTN, BTN)


func in_look_zone(pos: Vector2) -> bool:
	return pos.x >= size.x * LOOK_ZONE_X and _button_at(pos) == ""


## Radians of camera turn for one viewport pixel of finger movement (normalised to screen height).
func look_rad_per_px() -> float:
	return deg_to_rad(DEG_PER_SCREEN) / maxf(size.y, 1.0) * GameState.look_sensitivity


func _button_at(pos: Vector2) -> String:
	if hint_rect.has_area() and hint_rect.has_point(pos):       # the "Stuck? Tap for a hint" prompt (GameUI sets it)
		return "hint"
	if player != null and player.action_kit:
		for a in ACTIONS:
			if pos.distance_to(action_center(a)) <= ACT_R * 1.08:
				return a
	if pos.distance_to(interact_center()) <= INTERACT_R * 1.15:
		return "interact"
	if inventory_rect().grow(8).has_point(pos):
		return "inventory"
	if pause_rect().grow(8).has_point(pos):
		return "pause"
	return ""


func _input(event: InputEvent) -> void:
	if not visible or player == null:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_down(t.index, t.position)
		else:
			_up(t.index, t.position)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _taps.has(d.index) and d.position.distance_to(_taps[d.index]["pos"]) > TAP_MOVE:
			_taps[d.index]["moved"] = true
		if d.index == _joy_idx:
			_joy_pos = d.position
			_apply_joystick()
		elif d.index == _look_idx:
			# Use our own last position, not event.relative, so a stale/foreign position can never cause a jump.
			var step := d.position - _look_last
			_look_last = d.position
			var cap := size.y * MAX_STEP_FRAC
			step = step.limit_length(cap)
			var k := look_rad_per_px()
			var dy := step.y * (-1.0 if GameState.invert_y else 1.0)
			var p0 := player.target_pitch
			player.look_by_touch(Vector2(step.x, dy), k)
			look_log.append({"dx": step.x, "dy": step.y, "dpitch": player.target_pitch - p0})
			if look_log.size() > 500:
				look_log.pop_front()


func _down(idx: int, pos: Vector2) -> void:
	var action := _button_at(pos)
	if action != "":
		_held[idx] = action
		_send(action, true)
		queue_redraw()
		return
	_taps[idx] = {"pos": pos, "ms": Time.get_ticks_msec(), "moved": false}
	if _joy_idx == -1 and pos.distance_to(joy_center()) <= JOY_RADIUS * JOY_GRAB:
		_joy_idx = idx
		_joy_pos = pos
		_apply_joystick()
	elif _look_idx == -1 and in_look_zone(pos):
		_look_idx = idx
		_look_last = pos


func _up(idx: int, pos: Vector2) -> void:
	if _held.has(idx):
		_send(_held[idx], false)
		_held.erase(idx)
	if _taps.has(idx):
		var tp: Dictionary = _taps[idx]
		_taps.erase(idx)
		if not tp["moved"] and Time.get_ticks_msec() - int(tp["ms"]) <= TAP_TIME_MS and idx != _joy_idx:
			player.tap_interact(pos)
	if idx == _joy_idx:
		_joy_idx = -1
		_apply_joystick()
	if idx == _look_idx:
		_look_idx = -1
	queue_redraw()


func _send(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _apply_joystick() -> void:
	if _joy_idx == -1:
		player.touch_move = Vector2.ZERO
		player.touch_sprint = false
		queue_redraw()
		return
	var v := _joy_pos - joy_center()
	var mag := clampf(v.length() / JOY_RADIUS, 0.0, 1.0)
	if mag < DEAD_ZONE:
		player.touch_move = Vector2.ZERO
		player.touch_sprint = false
	else:
		player.touch_move = v.normalized() * ((mag - DEAD_ZONE) / (1.0 - DEAD_ZONE))
		player.touch_sprint = mag >= SPRINT_AT
	queue_redraw()


## Drop every active touch (used when a menu opens).
func release_all() -> void:
	for idx: int in _held.keys():
		_send(_held[idx], false)
	_held.clear()
	_taps.clear()
	_joy_idx = -1
	_look_idx = -1
	if player != null:
		player.touch_move = Vector2.ZERO
		player.touch_sprint = false
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	# fixed joystick (always visible)
	var jc := joy_center()
	draw_circle(jc, JOY_RADIUS, Color(1, 1, 1, 0.12))
	draw_arc(jc, JOY_RADIUS, 0.0, TAU, 64, Color(1, 1, 1, 0.30), 4.0)
	draw_arc(jc, JOY_RADIUS * SPRINT_AT, 0.0, TAU, 64, Color(1, 1, 1, 0.10), 2.0)
	var knob := jc
	if _joy_idx != -1:
		knob = jc + (_joy_pos - jc).limit_length(JOY_RADIUS)
	var sprint := player != null and player.touch_sprint
	draw_circle(knob, KNOB_RADIUS, Color(1, 0.9, 0.6, 0.7) if sprint else Color(1, 1, 1, 0.6))
	# INTERACT
	var c := interact_center()
	var lit := interact_ready
	var pressed := _held.values().has("interact")
	var fill := Color(0.95, 0.85, 0.45, 0.95 if pressed else 0.82) if lit else Color(0.3, 0.3, 0.32, 0.35)
	draw_circle(c, INTERACT_R, fill)
	draw_arc(c, INTERACT_R, 0.0, TAU, 48, Color(1, 1, 1, 0.8 if lit else 0.25), 4.0)
	_label(font, "INTERACT", c, Color(0.1, 0.08, 0.02) if lit else Color(1, 1, 1, 0.45))
	if player != null and player.action_kit:
		for a in ACTIONS:
			var at := action_center(a)
			var down: bool = _held.values().has(a)
			draw_circle(at, ACT_R, Color(0.85, 0.65, 0.15, 0.8) if down else Color(0.1, 0.1, 0.12, 0.55))
			draw_arc(at, ACT_R, 0.0, TAU, 40, Color(1, 1, 1, 0.55), 3.0)
			_label(font, str(kit_labels.get(a, ACTIONS[a][0])), at, Color(1, 1, 1, 0.95))
	# BAG and pause
	var glow := 0.0
	if bag_pulse:
		glow = 0.5 + 0.5 * sin(_pulse_t * 6.0)
	_square(font, inventory_rect(), "BAG", _held.values().has("inventory"), glow)
	_square(font, pause_rect(), "II", _held.values().has("pause"))


func _square(font: Font, r: Rect2, text: String, down: bool, glow := 0.0) -> void:
	draw_rect(r, Color(0.1, 0.1, 0.12, 0.8 if down else 0.55).lerp(Color(0.85, 0.65, 0.15, 0.9), glow))
	draw_rect(r, Color(1, 1, 1, 0.6 + 0.4 * glow), false, 3.0 + 3.0 * glow)
	_label(font, text, r.get_center(), Color(1, 1, 1, 0.95))


func _label(font: Font, text: String, center: Vector2, col: Color) -> void:
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
	draw_string(font, center + Vector2(-sz.x / 2.0, 10.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, col)
