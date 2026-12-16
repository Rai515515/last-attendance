extends Node
class_name CampusSetPieces
## Five scripted escapes, 30-90 s each. Each saves a checkpoint first; failing it replays it from there.

## [start cell, goal cell, seconds, objective, actors [kind, cell], opening line]
const PIECES := [
	{"name": "canteen", "start": Vector2i(5, 7), "goal": Vector2i(5, 15), "time": 30.0,
		"goal_text": "To the kitchen.  Slam the door.", "actors": [["messcount", Vector2i(15, 7)]],
		"line": "The canteen doors burst open.  THE MESS COUNT."},
	{"name": "lights_out", "start": Vector2i(6, 36), "goal": Vector2i(16, 24), "time": 45.0,
		"goal_text": "Reach the stairwell.", "actors": [["warden", Vector2i(11, 36)]], "head": 7.0,
		"line": "A whistle.  LIGHTS OUT."},
	{"name": "collapse", "start": Vector2i(1, 37), "goal": Vector2i(1, 20), "time": 20.0,
		"goal_text": "RUN.  DUCK to slide the beam.", "actors": [],
		"line": "The corridor begins to fold shut."},
	{"name": "roll_call", "start": Vector2i(43, 30), "goal": Vector2i(37, 24), "time": 30.0,
		"goal_text": "Leave before your name.", "actors": [["rollcaller", Vector2i(31, 36)]],
		"line": "ROLL CALL."},
	{"name": "north_gate", "start": Vector2i(24, 37), "goal": Vector2i(24, 2), "time": 90.0,
		"goal_text": "The north gate.  GO.", "actors": [["warden", Vector2i(16, 38)], ["messcount", Vector2i(34, 38)]],
		"line": "Every one of them has your name now."},
]
const NAMES := ["ARJUN", "PRIYA", "KAVIN", "MEERA", "SANA"]
const COLLAPSE_SPEED := 3.0

var level: Node = null
var active := -1
var left := 0.0
var completed: Array[int] = []
var failures := 0
var _front: Node3D
var _front_z := 0.0
var _name_t := 0.0
var _delay := -1.0
var _pending := -1


func setup(lv: Node) -> void:
	level = lv


## Start piece i after `wait` seconds (lets a level finish loading, or a message be read).
func queue(i: int, wait := 1.0) -> void:
	_pending = i
	_delay = wait
	AudioDirector.hush(wait + 1.3)                       # then the stinger lands on silence


func start(i: int) -> void:
	_pending = -1
	active = i
	var d: Dictionary = PIECES[i]
	left = d.time * [1.25, 1.0, 0.9][GameState.difficulty]
	_name_t = 0.0
	GameState.s["campus_piece"] = i
	level.save_at("sp_%d" % i)
	level.director.enabled = false
	for m in level.monsters:
		m.visible = false
		m.teleport(m.global_position)
	for a in d.actors:
		level.monster(a[0]).introduced = true
		var m: Monster = level.monster(a[0])
		m.visible = true
		m.teleport(level.cell_pos(a[1].x, a[1].y))
		m.face(level.player.global_position)
		m.scripted = true
		m.stunned = float(d.get("head", 2.0)) * [1.3, 1.0, 0.85][GameState.difficulty]    # a beat to see it, and run
		m.state = Monster.St.CHASE
	if d.name == "north_gate":
		var mon: Monster = level.monster("monitor")
		mon.visible = true
		mon.teleport(level.cell_pos(24, 13))
	if d.name == "collapse":
		_front = level.box(level, Vector3.ZERO, Vector3(2.0, 3.2, 1.0), Color(0.02, 0.015, 0.015))
		_front_z = level.cell_pos(d.start.x, d.start.y).z + 8.0
		_front.position = Vector3(level.cell_pos(d.start.x, d.start.y).x, 1.6, _front_z)
	level.say("%s  %s" % [d.line, d.goal_text], 4.0)
	level.set_goal(d.goal_text)
	AudioDirector.stinger(1)


func goal_pos() -> Vector3:
	return level.cell_pos(PIECES[active].goal.x, PIECES[active].goal.y)


func _process(delta: float) -> void:
	if level == null or level.halted():
		return
	if _pending >= 0:
		_delay -= delta
		if _delay <= 0.0:
			start(_pending)
		return
	if active < 0:
		return
	step(delta)


func step(delta: float) -> void:
	var d: Dictionary = PIECES[active]
	var p: Player = level.player
	left -= delta
	level.director.tension = 1.0
	level.gear.set_timer("%02d" % ceili(maxf(0.0, left)))
	if not GameState.reduce_flicker:
		var amp := 0.012 if left > 10.0 else 0.022
		p.camera.h_offset = randf_range(-amp, amp)
		p.camera.v_offset = randf_range(-amp, amp)
	if d.name == "collapse":
		_front_z -= COLLAPSE_SPEED * [0.85, 1.0, 1.1][GameState.difficulty] * delta
		_front.position.z = _front_z
		if _front_z - 0.5 < p.global_position.z:
			fail()
			return
	if d.name == "roll_call":
		_name_t -= delta
		if _name_t <= 0.0:
			_name_t = 5.0
			var n: int = int((d.time * 1.25 - left) / 5.0)
			level.say("\"%s?\"" % (NAMES[mini(n, NAMES.size() - 1)] if left > 8.0 else level._name()), 2.0)
	var g := goal_pos()
	if Vector2(p.global_position.x - g.x, p.global_position.z - g.z).length() < 2.6:
		succeed()
	elif left <= 0.0:
		fail()


func succeed() -> void:
	var i := active
	_clear()
	completed.append(i)
	GameState.s["campus_piece"] = -1
	var done: Array = GameState.s.get("campus_done", [])
	done.append(i)
	GameState.s["campus_done"] = done
	if PIECES[i].name != "north_gate":
		level.say("Lost it.  For now.", 2.4)
		level.save_at("go_%d" % i)
		level.director.calm_t = 45.0
		level.objective_now()
	level.piece_done(i)


func fail() -> void:
	failures += 1
	var actor: Monster = level.monster(PIECES[active].actors[0][0] if not PIECES[active].actors.is_empty() else "monitor")
	var i := active
	_clear()
	GameState.s["campus_piece"] = i
	actor.visible = true
	level.lose(actor)


func _clear() -> void:
	active = -1
	left = 0.0
	level.gear.set_timer("")
	level.player.camera.h_offset = 0.0
	level.player.camera.v_offset = 0.0
	if _front != null:
		_front.queue_free()
		_front = null
	level.director.enabled = true
	for m in level.monsters:
		var far_away: bool = m.scripted
		m.scripted = false
		if far_away:
			m.teleport(level.cell_pos(24, 17) if m.kind != "warden" else level.cell_pos(11, 36))
			m.calm = 30.0
			m.introduced = true
	level.refresh_monsters()
