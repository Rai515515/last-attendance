extends RuleEntity
class_name WardenEntity
## R4 · The Warden. Patrols the ground floor with a torch. Being caught in the torch beam while out of
## place is an infraction, not a death: first the beam hesitates (tell), then the warden writes you up.
## Three infractions and he walks you back to the entrance - same level, same progress, same checkpoint.
## Sprinting inside his hearing range also draws the beam, so walking is the safe pace.

var waypoints: Array[Vector3] = []
var wp_index := 0
var patrol_speed := 1.05
var fov_deg := 34.0
var beam_range := 8.5
var hearing := 4.5
var figure: Node3D = null
var anim: Node = null                       # the procedural walk/idle on the figure
var seen_t := 0.0
var warned := false
var allow_relocate := true
var relocations := 0
var _heard_t := 0.0


func _init() -> void:
	entity_id = "warden"
	rule_text = "Stay out of the warden's torch and do not sprint near him; three infractions and he walks you back to the entrance."


func configure(points: Array, fig: Node3D, speed: float = 1.05) -> void:
	waypoints.clear()
	for p in points:
		waypoints.append(p)
	wp_index = 0
	figure = fig
	patrol_speed = speed
	seen_t = 0.0
	warned = false


func facing() -> Vector3:
	if figure != null:
		return -figure.global_transform.basis.z
	if waypoints.size() >= 2:
		return (waypoints[(wp_index + 1) % waypoints.size()] - waypoints[wp_index]).normalized()
	return Vector3(0, 0, -1)


func _patrol(delta: float) -> void:
	if anim == null and figure != null:
		anim = figure.get_node_or_null("Idle")
	if figure == null or waypoints.size() < 2:
		if anim != null:
			anim.set("stride", 0.0)
		return
	var target := waypoints[(wp_index + 1) % waypoints.size()]
	var to := target - figure.position
	to.y = 0.0
	if to.length() < 0.35:
		wp_index = (wp_index + 1) % waypoints.size()
		if anim != null:
			anim.set("stride", 0.0)
		return
	var step := to.normalized() * patrol_speed * delta
	figure.position += step
	if anim != null:
		anim.set("stride", 1.0)
	var yaw := atan2(-step.x, -step.z)
	figure.rotation.y = lerp_angle(figure.rotation.y, yaw, minf(1.0, delta * 3.0))


func tick(delta: float) -> void:
	var p := player()
	if p == null:
		return
	_patrol(delta)
	var eye := player_pos() + Vector3(0, 1.3, 0)
	var origin := figure.global_position + Vector3(0, 1.6, 0) if figure != null else player_pos()
	var sees := in_cone(origin, facing(), eye, fov_deg, beam_range) and has_line_of_sight(origin, eye)
	var sprinting := p.velocity.length() > 4.2
	var near := origin.distance_to(eye) < hearing
	if sees:
		seen_t += delta
		if seen_t > 1.0 and not warned:
			warned = true
			tell("The warden's torch hesitates on you.", 2.2)
		if seen_t > 2.6 and not cooling():
			_infraction()
	elif sprinting and near and not cooling():
		_heard_t += delta
		if _heard_t > 0.8:
			_heard_t = 0.0
			_infraction("Stop running indoors.")
	else:
		seen_t = maxf(0.0, seen_t - delta * 0.8)
		_heard_t = 0.0


func _infraction(reason := "") -> void:
	var n := int(GameState.s.get("infractions", 0)) + 1
	GameState.s.infractions = n
	warned = false
	seen_t = 0.0
	var line := "The warden writes you up (%d/3)." % n
	if reason != "":
		line = "%s  The warden writes you up (%d/3)." % [reason, n]
	enforce(line, "pen_scratch")
	start_cooldown(22.0)
	if n >= 3 and allow_relocate:
		_relocate()


func _relocate() -> void:
	var p := player()
	if p == null or level == null:
		return
	relocations += 1
	var at: Array = level.spawn("start")
	var target: Vector3 = at[0]
	p.global_position = target + Vector3(0, 0.05, 0)
	GameState.s.infractions = 0
	if main != null and main.get("ui") != null:
		main.ui.message("The warden walks you back to the entrance.  Nothing you did is lost.", 3.4)
	start_cooldown(40.0)


func reset() -> void:
	super.reset()
	if anim != null:
		anim.set("stride", 0.0)
	seen_t = 0.0
	warned = false
	_heard_t = 0.0
	relocations = 0
	GameState.s.infractions = 0
