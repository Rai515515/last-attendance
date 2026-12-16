extends Node
## Idle / patrol animation for the authored figures (guard, warden, Kavin, invigilator, doubles).
## The models are segmented Blender builds rather than skinned rigs: every limb is its own node whose
## origin sits at the joint (shoulder, elbow, hip, knee, neck), so this animates the parts directly -
## breathing, arm sway, a scanning head, a writing hand and a simple walk cycle - instead of rocking
## the whole figure. It never moves or turns the figure's root, so a host that patrols (the warden)
## keeps full control of position and facing. With no parts it falls back to whole-figure motion.

@export var kind := "stand"         # stand | guard | watch | sit | walk | still
@export var amount := 1.0
@export var phase := 0.0
@export var stride := 1.0           # walk only: 0 = standing, 1 = full stride (the host sets this)
@export var tracked: Node3D = null  # watch only: the head follows this node (the player)

var _t := 0.0
var _node: Node3D
var _base_pos := Vector3.ZERO
var _base_rot := Vector3.ZERO
var _base_scale := Vector3.ONE
var _rng := RandomNumberGenerator.new()
var _parts := {}                    # "head" / "torso" / "upperarm_l" ... -> {node, rot}
var _stride := 1.0
var _head_yaw := 0.0
var _head_pitch := 0.0


func _ready() -> void:
	_node = get_parent() as Node3D
	if _node == null:
		set_process(false)
		return
	_base_pos = _node.position
	_base_rot = _node.rotation
	_base_scale = _node.scale
	_collect_parts()
	_rng.seed = int(absf(_node.global_position.x * 97.0 + _node.global_position.z * 31.0 + phase * 17.0))
	_t = _rng.randf() * 6.283


func _collect_parts() -> void:
	for c in _node.get_children():
		if not (c is Node3D):
			continue
		var key := _part_key(str(c.name))
		if key == "":
			continue
		_parts[key] = {"node": c, "rot": (c as Node3D).rotation}


## Blender's exporter turns "upperarm.001" into "upperarm_001"; map both to a stable key.
func _part_key(raw: String) -> String:
	var n := raw.to_lower().replace(".", "_")
	if n.ends_with("_001"):
		n = n.substr(0, n.length() - 4) + "_r"
	elif n in ["foot", "leg", "upperarm", "forearm", "thigh", "shin"]:
		n = n + "_l"
	return n if n in ["head", "neck", "torso", "pelvis", "hairtop", "cap", "peak",
			"leg_l", "leg_r", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r",
			"upperarm_l", "upperarm_r", "forearm_l", "forearm_r"] else ""


func _part(key: String) -> Node3D:
	var p: Dictionary = _parts.get(key, {})
	return p.get("node", null)


func _rest(key: String) -> Vector3:
	var p: Dictionary = _parts.get(key, {})
	return p.get("rot", Vector3.ZERO)


func _rot(key: String, x := 0.0, y := 0.0, z := 0.0) -> void:
	var n := _part(key)
	if n == null:
		return
	var b := _rest(key)
	n.rotation = Vector3(b.x + x, b.y + y, b.z + z)


func _process(delta: float) -> void:
	if _node == null or not is_instance_valid(_node):
		return
	_t += delta
	_stride = lerpf(_stride, stride, minf(1.0, delta * 4.0))
	if _parts.is_empty():
		_whole_body()
	else:
		_parts_body(delta)


## Fallback used only if a model has no recognisable limb nodes.
func _whole_body() -> void:
	match kind:
		"guard":
			_node.position.y = _base_pos.y + sin(_t * 1.15) * 0.006 * amount
			_node.rotation.y = _base_rot.y + sin(_t * 0.37) * 0.025 * amount
			_node.rotation.x = _base_rot.x + sin(_t * 1.15) * 0.012 * amount
		"watch":
			_node.position.y = _base_pos.y + sin(_t * 1.4) * 0.004 * amount
			_node.rotation.y = _base_rot.y + sin(_t * 0.53) * 0.12 * amount
		"sit":
			_node.position.y = _base_pos.y + sin(_t * 1.05) * 0.004 * amount
		"still":
			pass
		_:
			_node.position.y = _base_pos.y + sin(_t * 1.25) * 0.005 * amount
			_node.rotation.y = _base_rot.y + sin(_t * 0.45) * 0.02 * amount


func _parts_body(delta: float) -> void:
	var breathe := sin(_t * 1.15) * amount
	var sway := sin(_t * 0.41) * amount
	match kind:
		"still":
			return
		"walk":
			_walk()
			return
		"sit":
			_rot("torso", breathe * 0.012)
			_rot("head", breathe * 0.010, sin(_t * 0.31) * 0.05 * amount)
			return
		"guard":
			# breathing torso, a slow scan and a hand that keeps writing
			_rot("torso", breathe * 0.018, sway * 0.02)
			_rot("pelvis", 0, 0, sway * 0.006)
			_rot("head", sin(_t * 0.83) * 0.012, sin(_t * 0.37) * 0.10 * amount)
			_rot("forearm_r", sin(_t * 2.4) * 0.05 * amount, 0, sin(_t * 1.7) * 0.03 * amount)
			_rot("upperarm_r", sin(_t * 2.4) * 0.03 * amount)
			_rot("upperarm_l", breathe * 0.03, 0, sway * 0.02)
			_rot("forearm_l", sin(_t * 1.2) * 0.02 * amount)
			_rot("leg_l", 0, 0, sway * 0.004)
			_rot("leg_r", 0, 0, -sway * 0.004)
		"watch":
			_rot("torso", breathe * 0.014, _head_yaw * 0.25)
			_rot("pelvis", 0, 0, sway * 0.005)
			_rot("upperarm_l", breathe * 0.025)
			_rot("upperarm_r", breathe * 0.025)
			_rot("forearm_l", sin(_t * 1.1) * 0.015 * amount)
			_rot("forearm_r", sin(_t * 1.3) * 0.015 * amount)
			_watch_head(delta)
		_:
			# stand: breathing, weight shift, loose arms, an occasional glance
			_rot("torso", breathe * 0.012, sway * 0.012)
			_rot("pelvis", 0, 0, sway * 0.008)
			_rot("head", sin(_t * 0.51) * 0.008, sin(_t * 0.23) * 0.06 * amount + sway * 0.02)
			_rot("upperarm_l", breathe * 0.035, 0, sway * 0.025)
			_rot("upperarm_r", breathe * 0.035, 0, -sway * 0.025)
			_rot("forearm_l", sin(_t * 1.05) * 0.025 * amount)
			_rot("forearm_r", sin(_t * 1.05 + 1.1) * 0.025 * amount)
			_rot("leg_l", 0, 0, sway * 0.005)
			_rot("leg_r", 0, 0, -sway * 0.005)


func _watch_head(delta: float) -> void:
	var yaw := sin(_t * 0.37) * 0.14 * amount
	var pitch := 0.0
	if tracked != null and is_instance_valid(tracked):
		var to := tracked.global_position - _node.global_position
		var local := _node.global_transform.basis.inverse() * to
		var want := atan2(-local.x, -local.z)
		yaw = clampf(want, -0.85 * amount, 0.85 * amount)
		pitch = clampf(atan2(local.y - 1.6, Vector2(local.x, local.z).length()), -0.18, 0.22)
	_head_yaw = lerp_angle(_head_yaw, yaw, minf(1.0, delta * 2.2))
	_head_pitch = lerpf(_head_pitch, pitch, minf(1.0, delta * 2.2))
	_rot("head", _head_pitch, _head_yaw)


func _walk() -> void:
	var s := clampf(_stride, 0.0, 1.0)
	var ph := _t * 4.4
	var swing := sin(ph) * 0.5 * s
	var arm := sin(ph) * 0.32 * s
	# figure_sit has thigh/shin; the standing figures only have a single leg node at the hip
	var has_thigh := _part("thigh_l") != null
	_rot("thigh_l", swing)
	_rot("thigh_r", -swing)
	_rot("leg_l", swing * (0.35 if has_thigh else 1.25))
	_rot("leg_r", -swing * (0.35 if has_thigh else 1.25))
	_rot("shin_l", maxf(0.0, -sin(ph)) * 0.45 * s)
	_rot("shin_r", maxf(0.0, sin(ph)) * 0.45 * s)
	_rot("foot_l", -swing * 0.25)
	_rot("foot_r", swing * 0.25)
	_rot("upperarm_l", -arm)
	_rot("upperarm_r", arm)
	_rot("forearm_l", maxf(0.0, -arm) * 0.5 + 0.04)
	_rot("forearm_r", maxf(0.0, arm) * 0.5 + 0.04)
	_rot("torso", 0.02 * s, sin(ph * 2.0) * 0.03 * s)
	_rot("head", 0, sin(ph * 2.0) * -0.02 * s)
