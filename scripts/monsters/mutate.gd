class_name Mutate
extends SkeletonModifier3D
## Makes a clean base mesh wrong: stretched neck and arms (unevenly), a hunched back, a head that lolls and
## jerks, rotting wet skin, and eye sockets with a pin of light in them.

const LOOK := {   # neck, left arm, right arm, hunch (rad), head tilt (rad), skin tint, eye colour
	"rollcaller":  [1.7, 1.25, 1.55, 0.18, 0.55, Color(0.70, 0.72, 0.62), Color(1.0, 0.85, 0.5)],
	"messcount":   [1.1, 1.65, 1.35, 0.2, -0.35, Color(0.74, 0.55, 0.50), Color(1.0, 0.15, 0.08)],
	"warden":      [1.3, 1.30, 1.90, 0.18, -0.50, Color(0.60, 0.66, 0.58), Color(0.95, 0.95, 0.85)],
	"invigilator": [2.0, 1.70, 1.70, 0.1, 0.70, Color(0.78, 0.78, 0.74), Color(0.9, 0.95, 1.0)],
	"monitor":     [1.5, 1.95, 1.50, 0.3, 0.85, Color(0.55, 0.60, 0.60), Color(1.0, 0.1, 0.05)],
}

var _spec: Array
var _t := 0.0
var _jerk := 0.0
var _jerk_t := 1.0
var _rng := RandomNumberGenerator.new()


static func apply(body: Node3D, kind: String) -> void:
	var skel: Skeleton3D = body.find_child("Skeleton3D", true, false)
	if skel == null or not LOOK.has(kind):
		return
	var spec: Array = LOOK[kind]
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var old := mi.get_active_material(i) as BaseMaterial3D
			if old == null:
				continue
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/rot.gdshader")
			m.set_shader_parameter("albedo_tex", old.albedo_texture)
			m.set_shader_parameter("tint", spec[5])
			m.set_shader_parameter("seed", float(kind.hash() % 97))
			mi.set_surface_override_material(i, m)
	var mod := Mutate.new()
	mod.name = "Mutate"
	mod._spec = spec
	mod._rng.seed = kind.hash()
	skel.add_child(mod)
	_face(skel, spec[6])


static func _face(skel: Skeleton3D, eye: Color) -> void:
	var head := skel.find_bone("head")
	if head < 0:
		return
	var at := BoneAttachment3D.new()
	at.bone_name = "head"
	skel.add_child(at)
	var rest := skel.get_bone_global_rest(head)
	var to_bone := rest.affine_inverse()
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.008, 0.0, 0.0)
	var lit := black.duplicate() as StandardMaterial3D
	lit.albedo_color = eye
	lit.disable_fog = true
	var ball := func(off: Vector3, size: Vector3, mat: Material) -> void:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 8
		s.rings = 4
		mi.mesh = s
		mi.material_override = mat
		mi.transform = to_bone * Transform3D(Basis().scaled(size), rest.origin + off)
		at.add_child(mi)
	for side in [-1.0, 1.0]:
		var drop := 0.015 if side > 0 else 0.0            # one eye hangs lower
		ball.call(Vector3(side * 0.038, 0.10 - drop, 0.095), Vector3(0.052, 0.038, 0.035), black)
		ball.call(Vector3(side * 0.038, 0.10 - drop, 0.113), Vector3(0.011, 0.011, 0.008), lit)
	ball.call(Vector3(0.006, 0.025, 0.092), Vector3(0.055, 0.085, 0.04), black)     # a mouth that hangs open


func _process_modification_with_delta(delta: float) -> void:
	var skel := get_skeleton()
	if skel == null or _spec.is_empty():
		return
	_t += delta
	_jerk_t -= delta
	if _jerk_t <= 0.0:                                     # now and then the head snaps
		_jerk_t = _rng.randf_range(0.5, 3.0)
		_jerk = _rng.randf_range(-0.6, 0.6)
	_jerk = move_toward(_jerk, 0.0, delta * 2.5)
	_stretch(skel, "neck", _spec[0])
	_stretch(skel, "head", 1.0 / _spec[0])                  # the neck is long, the head is not
	_stretch(skel, "forearm_l", _spec[1])
	_stretch(skel, "hand_l", 1.35 / _spec[1])               # long fingers
	_stretch(skel, "forearm_r", _spec[2])
	_stretch(skel, "hand_r", 1.35 / _spec[2])
	_bend(skel, "chest", Vector3.RIGHT, _spec[3])
	_bend(skel, "head", Vector3.BACK, _spec[4] + _jerk + sin(_t * 0.9) * 0.08)
	_bend(skel, "head", Vector3.RIGHT, -_spec[3] * 0.7)     # still looking at you


func _stretch(skel: Skeleton3D, bone: String, length: float) -> void:
	var i := skel.find_bone(bone)
	if i >= 0:
		skel.set_bone_pose_scale(i, Vector3(1.0, length, 1.0))


func _bend(skel: Skeleton3D, bone: String, axis: Vector3, angle: float) -> void:
	var i := skel.find_bone(bone)
	if i >= 0:
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i) * Quaternion(axis, angle))
