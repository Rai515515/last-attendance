extends Node3D
class_name Monster
## One shared brain for the five campus monsters (D-027, D-029): patrol -> investigate a sound -> chase ->
## search -> back to patrol. What differs is ONE rule each:
##   rollcaller   calls your name; stand still in its light and it charges. Poor hearing.
##   messcount    hunts by noise only; blind to anything that is still.
##   warden       slow, relentless; keys and whistle; opens hiding places.
##   invigilator  exam silence: running or throwing draws it; sees far down corridors.
##   monitor      moves only while nobody is looking; gets in your way.

signal caught(m: Monster)
signal spotted(m: Monster)

enum St { ROAM, INVESTIGATE, CHASE, SEARCH }

const CATCH := 1.3
const KINDS := {
	"rollcaller":  {"model": "char_rollcaller",  "label": "the Roll-Caller", "sight": 16.0, "cone": 0.25, "roam": 1.3, "chase": 4.4, "lose": 3.0, "sound": "page_flip",    "caption": "a voice reading names"},
	"messcount":   {"model": "char_mess_count",  "label": "the Mess Count",  "sight": 0.0,  "cone": 0.0,  "roam": 1.2, "chase": 4.1, "lose": 2.5, "sound": "cleaver",         "caption": "chopping"},
	"warden":      {"model": "char_warden",      "label": "the Warden",      "sight": 12.0, "cone": 0.35, "roam": 1.2, "chase": 3.4, "lose": 9.0, "sound": "keys",         "caption": "keys and a whistle"},
	"invigilator": {"model": "char_invigilator", "label": "the Invigilator", "sight": 30.0, "cone": 0.9,  "roam": 0.9, "chase": 4.3, "lose": 3.5, "sound": "chair_creak",  "caption": "a chair scraping"},
	"monitor":     {"model": "mon_monitor",      "label": "the Monitor",     "sight": 18.0, "cone": 0.0,  "roam": 1.0, "chase": 2.3, "lose": 3.0, "sound": "breath", "caption": "wet breathing"},
}
const SEARCH_TIME := 8.0

var level: Node = null            # LevelCampus
var kind := "warden"
var spec: Dictionary = {}
var state: St = St.ROAM
var calm := 0.0                   # seconds it ignores the player
var frozen := false               # monitor: true while watched
var chases := 0
var stunned := 0.0                # slammed door, grab escape
var introduced := false            # has made its first appearance this night
var far := false                  # off screen and far: low tick rate, no animation
var call_t := 0.0                 # roll-caller: seconds left on the name it is calling
var patrol: Array[Vector3] = []     # a beat it walks up and down while it roams (set by the route)
var _patrol_i := 0
var scripted := false             # set-piece: always knows where you are

var _anim: AnimationPlayer
var _skel: Skeleton3D
var _path: Array[Vector3] = []
var _goal := Vector3.ZERO
var _lost := 0.0
var _anim_t := 0.0
const ANIM_STEP := 0.1
var _chase_t := 0.0                # seconds into this chase (the first three are a burst)
var _search := 0.0
var _repath := 0.0
var _stale := 0.0
var _next_call := 6.0
var _sound_t := 2.0
var _acc := 0.0
var _last_pos := Vector3.ZERO
var _speed := 0.0
var _step_t := 0.0
var steps := 0                     # footfalls heard so far
var _stepper: AudioStreamPlayer3D
var _said_step := 0
var _lamp: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func setup(lv: Node, which: String, seed_value: int) -> void:
	level = lv
	kind = which
	spec = KINDS[which]
	name = "Monster_" + which
	_rng.seed = seed_value
	var v2 := ArtV2.has_v2(String(spec.model))
	var body: Node3D = ArtV2.character(String(spec.model)) if v2 else (load("res://assets/models/%s.glb" % spec.model) as PackedScene).instantiate()
	add_child(body)
	_anim = body.find_child("AnimationPlayer", true, false)
	_skel = body.find_child("Skeleton3D", true, false)
	if not v2:
		Mutate.apply(body, kind)
	_stepper = AudioStreamPlayer3D.new()
	_stepper.stream = load("res://audio/sfx/steps/%s.ogg" % kind)
	_stepper.bus = "SFX"
	_stepper.unit_size = 9.0
	_stepper.max_distance = 36.0
	_stepper.position.y = 0.1
	add_child(_stepper)
	if _anim != null:
		for n in ["idle", "walk", "run"]:
			if _anim.has_animation(n):
				_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		if kind != "monitor":        # only the Monitor keeps the skipped-frame look
			for n in _anim.get_animation_list():
				var a := _anim.get_animation(n)
				for t in a.get_track_count():
					a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		if v2:
			for n in ["Idle", "Walk", "Walk_Formal", "Jog_Fwd", "Sprint", "Idle_Torch", "Idle_Talking"]:
				_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		_anim.playback_default_blend_time = 0.25
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL     # stepped below: 10 frames a second
	if kind == "rollcaller":         # the light you must not answer in (a mesh, so no extra dynamic light)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.15
		cone.bottom_radius = 2.2
		cone.height = 7.0
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.95, 0.9, 0.6, 0.14)
		_lamp = MeshInstance3D.new()
		_lamp.mesh = cone
		_lamp.material_override = m
		_lamp.rotation_degrees.x = -90.0
		_lamp.position = Vector3(0, 1.2, 3.5)
		_lamp.visible = false
		add_child(_lamp)
	play("idle")


func play(clip: String) -> void:
	if _anim != null and _anim.has_animation(clip) and _anim.current_animation != clip:
		_anim.play(clip)


## World position of the face (for the jumpscare framing).
func head_position() -> Vector3:
	if _skel != null:
		var i := ArtV2.find_bone(_skel, "head")
		if i >= 0:
			return _skel.global_transform * _skel.get_bone_global_pose(i).origin \
					+ Vector3(0, 0.02 if kind == "monitor" else 0.08, 0)
	return global_position + Vector3(0, 1.5, 0)


func pose_lunge() -> void:
	if _anim != null and _anim.has_animation("lunge"):
		_anim.speed_scale = 1.0
		_anim.play("lunge", 0.0)
		_anim.seek(0.15, true)


func face(target: Vector3) -> void:
	var d := target - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		rotation.y = atan2(d.x, d.z)


func hunting() -> bool:
	return state == St.CHASE and visible


func distance_to_player() -> float:
	var d: Vector3 = level.player.global_position - global_position
	return Vector2(d.x, d.z).length()


func _can_see_player(reach: float, cone: float) -> bool:
	if level.player_hidden() or calm > 0.0 or reach <= 0.0:
		return false
	var p: Player = level.player
	var d := p.global_position - global_position
	d.y = 0.0
	reach *= level.visibility()           # torch on: seen further; torch off or crouched: less
	if d.length() > reach:
		return false
	var fwd := global_transform.basis.z
	var in_front := fwd.dot(d.normalized()) > cone or d.length() < 3.0
	return in_front and level.sees(global_position, p.global_position)


## The player is looking at this monster (roughly on screen, nothing in the way).
func watched() -> bool:
	var cam: Camera3D = level.player.camera
	var to := global_position + Vector3(0, 1.3, 0) - cam.global_position
	if to.length() > float(spec.sight):
		return false
	return (-cam.global_transform.basis.z).dot(to.normalized()) > 0.6 and level.sees(cam.global_position, global_position)


## A noise in the world: "sprint", "walk", "crouch", "throw", "door".
func hear(pos: Vector3, what: String) -> void:
	if calm > 0.0 or scripted or not visible or level.halted():
		return
	if state == St.CHASE and not (what == "throw" and _lost > 0.8):      # a thrown thing only fools a hunter who lost you
		return
	var table: Dictionary = {
		"messcount": {"sprint": 20.0, "walk": 9.0, "crouch": 2.5, "throw": 24.0, "door": 16.0},
		"invigilator": {"sprint": 22.0, "throw": 22.0, "door": 14.0},
		"warden": {"sprint": 10.0, "throw": 14.0, "door": 12.0},
		"rollcaller": {"sprint": 5.0, "throw": 7.0},
	}.get(kind, {})
	if global_position.distance_to(pos) < float(table.get(what, 0.0)):
		state = St.INVESTIGATE
		_go_to(pos)


func _process(delta: float) -> void:
	if level == null or not visible or level.halted():
		return
	if _anim != null and (level.animated.is_empty() or self in level.animated):      # the world runs smooth, the monsters move in a jerky 10 frames a second
		_anim_t += delta
		if _anim_t >= ANIM_STEP:
			_anim.advance(_anim_t)
			_anim_t = 0.0
	if far and state != St.CHASE:            # off-screen: think five times a second, do not animate
		_acc += delta
		if _anim != null:
			_anim.speed_scale = 0.0
		if _acc < 0.2:
			return
		var d := _acc
		_acc = 0.0
		step(d)
		return
	step(delta)
	_animate(delta)


## Animation speed follows real ground speed, so feet do not slide.
func _animate(delta: float) -> void:
	_speed = lerpf(_speed, Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length() / maxf(delta, 0.001), 0.3)
	_last_pos = global_position
	if _anim == null:
		return
	if kind == "monitor" and frozen:
		_anim.speed_scale = 0.0
		return
	_footfall(delta)
	if _speed < 0.15:
		play("idle")
		_anim.speed_scale = 1.0
	elif state == St.CHASE and _speed > 2.6:
		play("run")
		_anim.speed_scale = clampf(_speed / 4.0, 0.7, 1.5)
	else:
		play("walk")
		_anim.speed_scale = clampf(_speed / 1.3, 0.7, 1.9)


## Each one has its own walk, loud enough to track through walls: faster and louder when it runs.
func _footfall(delta: float) -> void:
	_step_t -= delta
	if _speed < 0.3 or _step_t > 0.0 or distance_to_player() > 36.0:
		return
	var run := _speed > 2.6
	_step_t = 0.32 if run else (1.05 if kind == "invigilator" else 0.68)
	steps += 1
	_stepper.volume_db = 12.0 if run else 6.0
	_stepper.pitch_scale = randf_range(0.9, 1.08)
	_stepper.play()
	if GameState.captions and distance_to_player() < 14.0 and Time.get_ticks_msec() - _said_step > 4000:
		_said_step = Time.get_ticks_msec()
		level.sound_caption("footsteps", global_position)


func step(delta: float) -> void:
	calm = maxf(0.0, calm - delta)
	_repath -= delta
	_sound(delta)
	if stunned > 0.0:
		stunned -= delta
		return
	var p: Player = level.player
	var d := distance_to_player()
	if d < CATCH and (calm <= 0.0 or scripted) and not level.player_hidden() and level.sees(global_position, p.global_position) \
			and not (kind == "messcount" and p.noise() == "" and not scripted) and not level.in_safe_room(p.global_position):
		caught.emit(self)
		return
	if kind == "monitor" and not scripted:
		_stalk(delta)
		return
	_sense(delta, p, d)
	match state:
		St.ROAM:
			_stale += delta
			if _stale > 10.0:
				_stale = 0.0
				_path.clear()
			_wander(delta, float(spec.roam) * (1.8 if calm <= 0.0 and d > 30.0 else 1.0))
		St.INVESTIGATE:
			if _move(delta, float(spec.roam) * 1.8):
				_start_search()
		St.CHASE:
			if _repath <= 0.0:
				_go_to(p.global_position)
				_repath = 0.3
			_chase_t += delta
			_move(delta, _chase_speed())
			if not scripted and (_lost > float(spec.lose) or level.player_hidden() or level.in_safe_room(p.global_position)):
				_start_search()
		St.SEARCH:
			_search -= delta
			_wander(delta, float(spec.roam) * 1.3, 6.0)
			if level.player_hidden():
				level.searched_by(self)
			if _search <= 0.0:
				state = St.ROAM
				calm = 6.0


## Decide whether the player has broken this monster's rule.
## The Roll-Caller and the Invigilator open a chase just faster than a sprint, then settle: you cannot simply run
## from the first second, you have to break the line of sight or get to a door.
func _chase_speed() -> float:
	var v: float = float(spec.chase) * level.chase_factor(self)
	if (kind == "rollcaller" or kind == "invigilator") and _chase_t < 3.0 and not scripted:
		v = maxf(v, 5.05 * level.chase_factor(self))
	if scripted:
		v *= [1.0, 1.18, 1.25][GameState.difficulty]                  # the ones that hunt you through an escape are not slower than you
	return v


func _sense(delta: float, p: Player, d: float) -> void:
	var found := scripted
	var n := p.noise()
	if not found:
		match kind:
			"rollcaller":
				found = (state == St.CHASE and _can_see_player(float(spec.sight), -1.0)) or _call(delta, p, d)
			"messcount":
				found = calm <= 0.0 and not level.player_hidden() \
						and (n == "sprint" and d < 14.0 or n == "walk" and d < 6.0 or n == "crouch" and d < 2.0)
			"invigilator":
				found = _can_see_player(float(spec.sight) if n != "crouch" else 9.0, float(spec.cone)) \
						or calm <= 0.0 and not level.player_hidden() and n == "sprint" and d < 16.0
			_:
				found = _can_see_player(float(spec.sight), float(spec.cone))
	if found and not level.in_safe_room(p.global_position) and (scripted or level.may_hunt(self)):
		if state != St.CHASE:
			state = St.CHASE
			_chase_t = 0.0
			chases += 1
			spotted.emit(self)
		_lost = 0.0
	elif state == St.CHASE:
		_lost += delta


## Roll-Caller: it calls a name; answering = standing still in its light when the call ends.
func _call(delta: float, p: Player, d: float) -> bool:
	if call_t > 0.0:
		call_t -= delta
		face(p.global_position)
		_path.clear()
		if call_t <= 0.0:
			_lamp.visible = false
			return in_light() and p.noise() == ""
		return false
	_next_call -= delta
	if _next_call <= 0.0 and state != St.CHASE and calm <= 0.0 and d < 12.0 and _in_call_range():
		_next_call = _rng.randf_range(9.0, 14.0)
		call_t = 2.6
		face(p.global_position)
		_lamp.visible = true
		level.roll_call(self)
	return false


func _in_call_range() -> bool:
	return not level.player_hidden() and level.sees(global_position, level.player.global_position)


func in_light() -> bool:
	var to: Vector3 = level.player.global_position - global_position
	to.y = 0.0
	return to.length() < 13.0 and global_transform.basis.z.dot(to.normalized()) > 0.9 and _in_call_range()


func _stalk(delta: float) -> void:
	frozen = watched()
	if frozen:
		if _anim != null:
			_anim.speed_scale = 0.0
		return
	var p: Player = level.player
	if calm > 0.0 or level.player_hidden() or level.in_safe_room(p.global_position) or not level.may_hunt(self):
		state = St.ROAM
		_wander(delta, float(spec.roam))
		return
	var d := distance_to_player()
	state = St.CHASE if d < 14.0 else St.ROAM
	if _repath <= 0.0:                   # far off: cut across where you are heading; close: come for you
		var ahead := p.global_position
		var v := Vector3(p.velocity.x, 0, p.velocity.z)
		if d > 9.0 and v.length() > 0.5:
			ahead += v.normalized() * 8.0
			if level.monster_path(global_position, ahead).is_empty():
				ahead = p.global_position
		_go_to(ahead)
		_repath = 0.5
	_move(delta, float(spec.chase) * level.chase_factor(self))


func _sound(delta: float) -> void:
	_sound_t -= delta
	if _sound_t > 0.0 or frozen:
		return
	_sound_t = (1.3 if kind == "messcount" else 3.4) * (0.5 if state == St.CHASE else 1.0)
	level.monster_sound(self)


func _start_search() -> void:
	state = St.SEARCH
	_search = SEARCH_TIME
	_goal = global_position
	_path.clear()


func _wander(delta: float, speed: float, radius := 0.0) -> void:
	if radius <= 0.0 and not patrol.is_empty():
		if _path.is_empty():
			_patrol_i = (_patrol_i + 1) % patrol.size()
			_path = level.monster_path(global_position, patrol[_patrol_i])
		_move(delta, speed)
		return
	if _path.is_empty():
		var target: Vector3 = level.random_floor(_rng) if radius <= 0.0 else level.random_floor_near(_goal, radius, _rng)
		if kind == "warden" and _rng.randf() < 0.4:          # opens lockers and looks under beds
			target = level.hide_near(global_position, _rng)
		_path = level.monster_path(global_position, target)
	_move(delta, speed)


func _go_to(target: Vector3) -> void:
	_goal = target
	_path = level.monster_path(global_position, target)


func go_investigate(target: Vector3) -> void:
	state = St.INVESTIGATE
	_go_to(target)


## Follow the path; true once it is used up. A shut door holds it for a moment.
func _move(delta: float, speed: float) -> bool:
	var left := speed * delta
	while left > 0.0 and not _path.is_empty():
		var to := _path[0] - global_position
		to.y = 0.0
		var d := to.length()
		var hold: float = level.door_hit(global_position + to.limit_length(1.0))
		if hold > 0.0:
			stunned = hold
			return false
		if d <= left:
			global_position += to
			left -= d
			_path.pop_front()
		else:
			global_position += to / d * left
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 8.0))
			left = 0.0
	return _path.is_empty()


func teleport(pos: Vector3) -> void:
	global_position = pos
	_last_pos = pos
	_path.clear()
	state = St.ROAM
	stunned = 0.0
	scripted = false
	call_t = 0.0
	if _lamp != null:
		_lamp.visible = false
