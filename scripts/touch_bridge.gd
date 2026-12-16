extends Node
## TouchBridge (autoload).
## `input_devices/pointing/emulate_mouse_from_touch` is OFF (DESIGN_V2 §10): a finger must never act as a mouse
## during play, because mouse-look would then fire alongside the touch look (the old look bug).
## Godot's buttons / text fields / sliders only react to mouse events, so while a MENU is on screen this bridge turns
## the first finger into left-mouse events for the GUI. During gameplay (`gameplay_active`) it does nothing: the
## joystick / look zone / tap-to-interact in TouchControls read the raw touches themselves.
## Synthetic events carry device = DEVICE_ID_EMULATION; Player ignores those, so they can never turn the camera.

var gameplay_active := false        # set by Main while in PLAY mode
var log_count := 0                  # events bridged (self-test)

var _finger := -1
var _last := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if gameplay_active and _finger == -1:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed and _finger == -1:
			_finger = t.index
			_last = t.position
			_send_motion(t.position, Vector2.ZERO, 0)
			_send_button(t.position, true)
		elif not t.pressed and t.index == _finger:
			_finger = -1
			_send_button(t.position, false)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _finger:
			_send_motion(d.position, d.position - _last, MOUSE_BUTTON_MASK_LEFT)
			_last = d.position


func _send_button(pos: Vector2, pressed: bool) -> void:
	var mb := InputEventMouseButton.new()
	mb.device = InputEvent.DEVICE_ID_EMULATION
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = pressed
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	mb.position = pos
	mb.global_position = pos
	_push(mb)


func _send_motion(pos: Vector2, rel: Vector2, mask: int) -> void:
	var mm := InputEventMouseMotion.new()
	mm.device = InputEvent.DEVICE_ID_EMULATION
	mm.position = pos
	mm.global_position = pos
	mm.relative = rel
	mm.button_mask = mask
	_push(mm)


func _push(ev: InputEvent) -> void:
	log_count += 1
	# Positions are already in viewport space (we are inside _input), so push them in local coordinates.
	get_viewport().push_input.call_deferred(ev, true)
