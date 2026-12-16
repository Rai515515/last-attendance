class_name Dread
extends Node
## Silence, and then something: every so often one hard sound from somewhere close, usually behind you.

const SOUNDS := [["knock", 6.0, 0.8], ["door_slam", 8.0, 0.85], ["scream", 2.0, 0.8], ["chain", 8.0, 0.7],
	["breath", 10.0, 0.75], ["growl", 6.0, 0.6], ["cleaver", 6.0, 0.6], ["chair_creak", 10.0, 0.55]]

var main: Node = null
var wait := 14.0                       # the first one comes early: the walk to the first page is not silent for long
var played := 0
var _rng := RandomNumberGenerator.new()


func _process(delta: float) -> void:
	if Autotest.mode != "" or main == null or int(main.mode) != 0 or main.transitioning or main.level == null:
		return
	wait -= delta
	if wait <= 0.0 and AudioDirector.hushed():
		wait = 3.0                                        # not while the silence is on
	if wait <= 0.0:
		wait = _rng.randf_range(18.0, 45.0)
		strike()


func strike() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var s: Array = SOUNDS[_rng.randi() % SOUNDS.size()]
	var back := cam.global_transform.basis.z
	back.y = 0.0
	var at := cam.global_position + back.normalized().rotated(Vector3.UP, _rng.randf_range(-1.1, 1.1)) * _rng.randf_range(4.0, 9.0)
	AudioDirector.play_sfx_at(s[0], main.level, at, s[1], s[2] * _rng.randf_range(0.9, 1.1))
	played += 1
