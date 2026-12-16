extends Node
class_name RollCallerVisual
## Presentation only. Reads the Roll-Caller logic (never writes it) and plays the matching clip:
## a new name -> "call", a violation -> "accuse", a chase -> "catch", otherwise idle / listening "scan".
## Also adds the rim-lit material, the chalk falling from the hands, and a slow register turn to the player.

var figure: Node3D
var player: Node3D
var story: Node

var _anim: AnimationPlayer
var _skel: Skeleton3D
var _head := -1
var _cursor := 0
var _violations := 0
var _chasing := false
var _next_scan := 7.0
var _yaw := 0.0


func _ready() -> void:
	process_priority = 100
	var n: Node = get_parent()
	while n != null and not "story" in n:   # the game root owns Story
		n = n.get_parent()
	if n == null:
		set_process(false)
		return
	story = n.story
	_anim = figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_skel = figure.find_child("Skeleton3D", true, false) as Skeleton3D
	if _anim == null or _skel == null:
		set_process(false)
		return
	_head = ArtV2.find_bone(_skel, "head")
	for clip in ["idle", "still", "walk"]:
		if _anim.has_animation(clip):
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(func(_n: StringName) -> void: _anim.play("idle", 0.2))
	_anim.play("idle")
	apply_material(figure)
	for hand in ["hand_l", "hand_r"]:
		_chalk(hand)


## Swaps a skinned entity's imported material for the rim-lit one. Shared by the entity visuals.
static func apply_material(root: Node3D) -> void:
	if root.has_meta("art_v2"):
		return      # v2 characters carry their own baked and emissive materials
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue   # the blob shadow
		var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/entity.gdshader")
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("normal_tex", src.normal_texture)
		m.set_shader_parameter("orm_tex", src.roughness_texture)
		if src.roughness_texture == null:
			m.set_shader_parameter("glow", 0.02)   # no glow mask: do not let the whole body self-light
		mi.material_override = m


func _chalk(bone: String) -> void:
	var at := BoneAttachment3D.new()
	_skel.add_child(at)
	at.bone_name = ArtV2.bone_name(_skel, bone)
	var p := CPUParticles3D.new()
	p.amount = 14
	p.lifetime = 1.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.05
	p.direction = Vector3.DOWN
	p.spread = 25.0
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.08
	p.gravity = Vector3(0, -0.55, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.007, 0.007)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.42, 0.42, 0.4)
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	at.add_child(p)


func _once(clip: String) -> void:
	_anim.play(clip, 0.1)
	_next_scan = randf_range(7.0, 12.0)


func _process(delta: float) -> void:
	if not figure.is_visible_in_tree():
		return
	var rc: RollCallerEntity = story.roll_caller
	if bool(GameState.s.get("chase_started", false)) != _chasing:
		_chasing = not _chasing
		if _chasing:
			_once("catch")
	elif rc.violations > _violations:
		_once("accuse")
	elif rc.cursor > _cursor:
		_once("call")
	elif _anim.current_animation == "idle":
		_next_scan -= delta
		if _next_scan <= 0.0:
			_once("scan")
	_cursor = rc.cursor
	_violations = rc.violations
	_turn_to_player(delta)


## The register follows the player: slow, clamped, and stepped to ~10 fps like the clips.
func _turn_to_player(delta: float) -> void:
	if player == null or _head < 0:
		return
	var local: Vector3 = figure.global_transform.affine_inverse() * player.global_position
	var want := clampf(atan2(local.x, local.z), -0.7, 0.7)
	_yaw = move_toward(_yaw, want, delta * 0.5)
	var up := _skel.get_bone_global_rest(_skel.get_bone_parent(_head)).basis.inverse() * Vector3.UP
	var base := _skel.get_bone_pose_rotation(_head)
	_skel.set_bone_pose_rotation(_head, Quaternion(up.normalized(), snappedf(_yaw, 0.05)) * base)
