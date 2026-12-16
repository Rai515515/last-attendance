extends Node
class_name SkinnedFigure
## Runtime driver for the production skinned characters (Blender armature + actions, exported GLB).
##
## It mirrors the contract of idle_figure.gd so the entity AI does not change:
##   * the host owns position / facing - this script never writes the figure transform;
##   * `stride` (0..1) selects idle ⇄ walk with a crossfade;
##   * `kind` picks the resting clip (sit for the guard/students, hunch for the Mess Count);
##   * `tracked` makes the head bone follow a target, clamped and smoothed.
## If the imported scene has no AnimationPlayer it disables itself and leaves the fallback alone.

@export var kind := "stand"          # stand | guard | watch | sit | walk | still | hunch
@export var amount := 1.0
@export var stride := 0.0
@export var tracked: Node3D = null

var _anim: AnimationPlayer
var _skel: Skeleton3D
var _head := -1
var _neck := -1
var _current := ""
var _yaw := 0.0
var _pitch := 0.0
var _figure: Node3D


func _ready() -> void:
	process_priority = 100
	_figure = get_parent() as Node3D
	if _figure == null:
		set_process(false)
		return
	_anim = _figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_skel = _figure.find_child("Skeleton3D", true, false) as Skeleton3D
	if _anim == null:
		set_process(false)
		return
	_head = ArtV2.find_bone(_skel, "head") if _skel != null else -1
	_neck = ArtV2.find_bone(_skel, "neck") if _skel != null else -1
	for a in _anim.get_animation_list():
		var anim := _anim.get_animation(a)
		if anim != null:
			anim.loop_mode = Animation.LOOP_LINEAR
	_play(_rest_clip(), 0.0)


func _rest_clip() -> String:
	match kind:
		"guard", "sit":
			return "sit"
		"hunch":
			return "hunch"
		"still":
			return "still"
		_:
			return "idle"


func _has(clip: String) -> bool:
	return _anim.has_animation(clip)


func _play(clip: String, blend := 0.3) -> void:
	if clip == _current or not _has(clip):
		return
	_current = clip
	_anim.play(clip, blend)
	_anim.speed_scale = 1.0


func _process(delta: float) -> void:
	if _anim == null or _figure == null:
		return
	var want := _rest_clip()
	if kind in ["stand", "walk", "watch"] and stride > 0.15 and _has("walk"):
		want = "walk"
	_play(want)
	if _current == "walk":
		_anim.speed_scale = clampf(0.65 + stride * 0.55, 0.65, 1.25)
	_track_head(delta)


## Rotate the head bone toward `tracked` in the figure's local frame, clamped and smoothed.
## The action may also animate the head; this offsets the current pose after the animation step.
func _track_head(delta: float) -> void:
	if tracked == null or _skel == null or _head < 0 or not is_instance_valid(tracked):
		return
	var local: Vector3 = _figure.global_transform.affine_inverse() * tracked.global_position
	local.y -= 1.65
	var target_yaw := clampf(atan2(local.x, -local.z), -0.85, 0.85)
	var target_pitch := clampf(atan2(local.y, maxf(0.2, Vector2(local.x, local.z).length())), -0.45, 0.35)
	_yaw = lerpf(_yaw, target_yaw, minf(1.0, delta * 2.2))
	_pitch = lerpf(_pitch, target_pitch, minf(1.0, delta * 2.2))
	# Compose with the clip's own head pose (the AnimationPlayer has already written it this
	# frame) so a tracking head still nods/bobs with the breathing and walk cycles instead of
	# snapping to a fixed rotation and freezing the upper body.
	var base := _skel.get_bone_pose_rotation(_head)
	var q := base * Quaternion(Vector3.UP, _yaw) * Quaternion(Vector3.RIGHT, -_pitch)
	_skel.set_bone_pose_rotation(_head, q)
	if _neck >= 0:
		var nb := _skel.get_bone_pose_rotation(_neck)
		_skel.set_bone_pose_rotation(_neck, nb * Quaternion(Vector3.UP, _yaw * 0.35))
