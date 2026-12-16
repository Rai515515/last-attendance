extends Node
class_name MessCountVisual
## Presentation only. The Mess Count is blind and is never seen from the front: the body (not the
## host the level owns) keeps its back to the player. He chops while the count is wrong - the chop
## is the state signal - and stops to listen when the player comes close.

const LISTEN_WITHIN := 3.2

var figure: Node3D
var player: Node3D
var entity: RuleEntity

var _anim: AnimationPlayer
var _was_shown := false
var _last_pos := 0.0


func _ready() -> void:
	_anim = figure.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim == null:
		set_process(false)
		return
	for clip in ["idle", "chop", "search", "walk"]:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	RollCallerVisual.apply_material(figure)


func _process(_delta: float) -> void:
	var shown := figure.is_visible_in_tree()
	if not shown:
		_was_shown = false
		return
	var near := false
	if player != null:
		var host := figure.get_parent() as Node3D
		var local: Vector3 = host.global_transform.affine_inverse() * player.global_position
		near = Vector2(local.x, local.z).length() < LISTEN_WITHIN
		# back to the player, in small stepped turns
		var want := snappedf(atan2(local.x, local.z) + PI, 0.12)
		figure.rotation.y = want if not _was_shown else rotate_toward(figure.rotation.y, want, 0.12)
	_was_shown = true
	var clip := "idle"
	if entity != null and entity.get("discrepancy"):
		clip = "search" if near else "chop"
	if _anim.current_animation != clip:
		_anim.play(clip, 0.15)
		_last_pos = 0.0
	if clip == "chop":
		var t := _anim.current_animation_position / _anim.current_animation_length
		if _last_pos < 0.33 and t >= 0.33:
			AudioDirector.play_sfx_at("chop", figure, Vector3(0, 0.9, 0.4), -6.0, randf_range(0.92, 1.04))
		_last_pos = t
