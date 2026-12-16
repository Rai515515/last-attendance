extends CharacterBody3D
class_name Player
## First-person controller: WASD, mouse look, E to interact.

signal focus_changed(prompt: String)

const WALK_SPEED := 3.0
const SPRINT_SPEED := 4.8
const GRAVITY := 14.0
const EYE_HEIGHT := 1.55
const REACH := 3.0
const STRIDE_WALK := 1.45
const STRIDE_SPRINT := 1.85

var mouse_sensitivity := 0.0022
var touch_move := Vector2.ZERO      # set by the touch joystick (x right, y down, length 0..1)
var touch_sprint := false
var input_enabled := true
var hidden := false                 # inside a locker: no movement, only "Get out"
var forced_focus: Interactable = null
## The action kit (stamina, crouch, slide, vault). On only where something hunts you: the campus.
const CROUCH_SPEED := 1.6
const STAMINA_SPRINT := 9.0         # seconds of running on a full bar
const STAMINA_RECOVER := 6.0        # seconds to refill while walking (standing still is quicker)
const SLIDE_TIME := 0.75
const SLIDE_SPEED := 6.0
var action_kit := false
var stamina := 1.0
var winded := false                 # ran dry: no sprint until a third is back
var crouched := false
var slide_t := 0.0
var vault_t := 0.0
var _vault_from := Vector3.ZERO
var _vault_to := Vector3.ZERO
var _capsule: CapsuleShape3D
var _shape: CollisionShape3D

var yaw := 0.0
var pitch := 0.0
var mouse_look_events := 0         # self-test: how many mouse-motion events actually turned the camera
var target_yaw := 0.0              # touch look turns these; the camera eases toward them (light smoothing)
var target_pitch := 0.0
const PITCH_LIMIT := 80.0          # degrees up/down
const LOOK_SMOOTH := 0.045         # seconds; small enough to feel direct, big enough to hide jittery fingers

var head: Node3D
var camera: Camera3D
var ray: RayCast3D

var _focus: Interactable = null
var _last_prompt := "\u0001"
var _step_accum := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	_capsule = cap
	_shape = cs

	head = Node3D.new()
	head.position.y = EYE_HEIGHT
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 75.0
	camera.near = 0.05
	camera.far = 80.0
	camera.current = true
	camera.cull_mask = 0xFFFFF & ~(1 << 19)     # layer 20 = the player's own body, seen only in mirrors
	head.add_child(camera)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -REACH)
	ray.collision_mask = 3          # world (1) + interactables (2)
	ray.collide_with_areas = false
	camera.add_child(ray)


## Instantly set the view (also resets the smoothing target).
func set_look(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, deg_to_rad(-PITCH_LIMIT), deg_to_rad(PITCH_LIMIT))
	target_yaw = yaw
	target_pitch = pitch
	rotation.y = yaw
	head.rotation.x = pitch


## Mouse look: applied immediately.
func look_by(relative: Vector2, sens: float) -> void:
	set_look(yaw - relative.x * sens, pitch - relative.y * sens)


## Touch look: moves the target; _process eases the camera toward it.
func look_by_touch(relative: Vector2, rad_per_px: float) -> void:
	target_yaw -= relative.x * rad_per_px
	target_pitch = clampf(target_pitch - relative.y * rad_per_px, deg_to_rad(-PITCH_LIMIT), deg_to_rad(PITCH_LIMIT))


func _process(delta: float) -> void:
	if not is_equal_approx(yaw, target_yaw) or not is_equal_approx(pitch, target_pitch):
		var k := 1.0 - exp(-delta / LOOK_SMOOTH)
		yaw = lerpf(yaw, target_yaw, k)
		pitch = lerpf(pitch, target_pitch, k)
		if absf(yaw - target_yaw) < 0.0005:
			yaw = target_yaw
		if absf(pitch - target_pitch) < 0.0005:
			pitch = target_pitch
		rotation.y = yaw
		head.rotation.x = pitch


## Tap-to-interact: a quick tap on the screen picks whatever interactable is under the finger (within reach).
func tap_interact(screen_pos: Vector2) -> bool:
	if not input_enabled or camera == null:
		return false
	# A finger is fat and a phone is small: if the tap itself hits nothing, look in widening rings round it.
	var space := get_world_3d().direct_space_state
	for radius: float in [0.0, 28.0, 56.0, 90.0]:
		var n := 1 if radius == 0.0 else 8
		for k in n:
			var at: Vector2 = screen_pos + Vector2.from_angle(TAU * k / 8.0) * float(radius)
			var from := camera.project_ray_origin(at)
			var to := from + camera.project_ray_normal(at) * (REACH + 0.5)
			var q := PhysicsRayQueryParameters3D.create(from, to, 3, [get_rid()])
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				continue
			var it = hit["collider"]
			if it is Interactable and (it as Interactable).enabled:
				(it as Interactable).interact()
				return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	# Never let a finger act as a mouse (synthetic events from TouchBridge carry the emulation device id).
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	# On a touch device the browser also reports every finger drag as mouse motion: never use it for looking.
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not GameState.touch_enabled():
		mouse_look_events += 1
		var m := event as InputEventMouseMotion
		var rel := m.relative * Vector2(1.0, -1.0 if GameState.invert_y else 1.0)
		look_by(rel, mouse_sensitivity * GameState.look_sensitivity)
	elif event.is_action_pressed("interact") and _focus != null and _focus.enabled:
		get_viewport().set_input_as_handled()
		_focus.interact()


## What can be heard: "" (still or hidden), "crouch", "walk" or "sprint".
func noise() -> String:
	var v := Vector2(velocity.x, velocity.z).length()
	if hidden or v < 0.3:
		return ""
	if v > WALK_SPEED + 0.5:
		return "sprint"
	return "crouch" if crouched else "walk"


func set_kit(on: bool) -> void:
	action_kit = on
	stamina = 1.0
	winded = false
	slide_t = 0.0
	vault_t = 0.0
	set_crouch(false)


func set_crouch(on: bool) -> void:
	if not on and crouched and not _room_to_stand():
		return
	crouched = on
	if _capsule != null:
		_capsule.height = 0.9 if on else 1.7
		_shape.position.y = 0.45 if on else 0.85


func _room_to_stand() -> bool:
	if not is_inside_tree():
		return true
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.28
	s.height = 1.6
	q.shape = s
	q.transform = Transform3D(Basis(), global_position + Vector3(0, 0.9, 0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Crouch toggles; pressed while running it is a slide (under low gaps).
func toggle_crouch() -> void:
	if not action_kit or hidden or not input_enabled:
		return
	if not crouched and noise() == "sprint" and slide_t <= 0.0 and stamina > 0.1:
		slide_t = SLIDE_TIME
		stamina = maxf(0.0, stamina - 0.1)
		set_crouch(true)
		return
	set_crouch(not crouched)


## Over a low barrier: a short hop to the far side.
func vault(to: Vector3) -> void:
	if vault_t > 0.0 or hidden or not input_enabled:
		return
	set_crouch(false)
	_vault_from = global_position
	_vault_to = to
	vault_t = 0.45
	velocity = Vector3.ZERO
	AudioDirector.play_sfx("scrape", -8.0)


func _physics_process(delta: float) -> void:
	if vault_t > 0.0:
		vault_t = maxf(0.0, vault_t - delta)
		var k := 1.0 - vault_t / 0.45
		global_position = _vault_from.lerp(_vault_to, k) + Vector3(0, sin(k * PI) * 0.55, 0)
		return
	if head != null:
		head.position.y = move_toward(head.position.y, 0.75 if crouched else EYE_HEIGHT, delta * 5.0)
	if action_kit and Input.is_action_just_pressed("crouch"):
		toggle_crouch()
	var dir := Vector2.ZERO
	var speed := WALK_SPEED
	if input_enabled and not hidden:
		dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if touch_move.length() > 0.01:
			dir = touch_move
		if (Input.is_action_pressed("sprint") or touch_sprint) and not winded:
			speed = SPRINT_SPEED
			if crouched and slide_t <= 0.0:
				set_crouch(false)
		if crouched:
			speed = CROUCH_SPEED
	if action_kit:
		var running := speed > WALK_SPEED and dir.length() > 0.2
		if running:
			stamina = maxf(0.0, stamina - delta / (STAMINA_SPRINT * [1.2, 0.8, 0.7][GameState.difficulty]))
			winded = winded or stamina <= 0.0
		elif slide_t <= 0.0:
			stamina = minf(1.0, stamina + delta / STAMINA_RECOVER * (1.6 if dir.length() < 0.1 else 1.0))
			winded = winded and stamina < 0.33
	if slide_t > 0.0:
		slide_t -= delta
		speed = SLIDE_SPEED
		if dir.length() < 0.1:
			dir = Vector2(0, -1)
	var wish := Basis(Vector3.UP, yaw) * Vector3(dir.x, 0.0, dir.y)
	velocity.x = wish.x * speed
	velocity.z = wish.z * speed
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	if not hidden:
		move_and_slide()
	_update_focus()
	_footsteps(delta, speed)


## One step per stride walked, so cadence follows speed (faster when sprinting).
func _footsteps(delta: float, speed: float) -> void:
	var v := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or v < 0.6:
		_step_accum = STRIDE_WALK * 0.5      # first step comes soon after starting to move
		return
	var sprinting := speed >= SPRINT_SPEED - 0.01
	_step_accum += v * delta
	var stride := STRIDE_SPRINT if sprinting else STRIDE_WALK
	if _step_accum >= stride:
		_step_accum -= stride
		AudioDirector.footstep(sprinting, minf(1.0, v / SPRINT_SPEED + 0.25))


func _update_focus() -> void:
	var found: Interactable = null
	if input_enabled and ray.is_colliding():
		var hit := ray.get_collider()
		if hit is Interactable and (hit as Interactable).enabled:
			found = hit
	if input_enabled and forced_focus != null:
		found = forced_focus
	_focus = found
	var text := found.prompt if found != null else ""
	if text != _last_prompt:
		_last_prompt = text
		focus_changed.emit(text)


## Re-announce the current prompt (used when returning from a menu).
func refresh_focus() -> void:
	_last_prompt = "\u0001"
	_update_focus()
