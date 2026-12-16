extends Node
class_name CampusDirector
## Pacing: one tension value (0..1); calm after every chase; never more than two hunting at once; if you have
## been idle or safe too long, one of them is sent your way. Safe rooms are never entered (monster paths).

const MAX_HUNTING := 2
const IDLE_LIMIT := 16.0

var level: Node = null
var tension := 0.0
var calm_t := 25.0            # the night starts quietly
var quiet_t := 0.0
var sent := 0                 # times a monster was sent toward the player (tests)
var enabled := true
var _was_hunted := false
var _rng := RandomNumberGenerator.new()


func setup(lv: Node) -> void:
	level = lv
	_rng.seed = 41


func hunting_count(but: Monster = null) -> int:
	var n := 0
	for m in level.monsters:
		if m != but and m.hunting():
			n += 1
	return n


func may_hunt(m: Monster) -> bool:
	if m.hunting():
		return true
	return calm_t <= 0.0 and hunting_count(m) < MAX_HUNTING


func _process(delta: float) -> void:
	if level == null or level.halted():
		return
	step(delta)


func step(delta: float) -> void:
	calm_t = maxf(0.0, calm_t - delta)
	var hunted := hunting_count() > 0
	var nearest := 99.0
	for m in level.monsters:
		if m.visible:
			nearest = minf(nearest, m.distance_to_player())
	var want := 1.0 if hunted else clampf(remap(nearest, 4.0, 20.0, 0.75, 0.0), 0.0, 0.75)
	tension = move_toward(tension, want, delta * (0.8 if want > tension else 0.12))
	if _was_hunted and not hunted and enabled:
		calm_t = _rng.randf_range(15.0, 30.0) * [1.4, 1.0, 0.7][GameState.difficulty]
		for m in level.monsters:
			if m.kind != "monitor":
				m.calm = maxf(m.calm, 6.0)
	_was_hunted = hunted
	quiet_t = 0.0 if hunted or nearest < 16.0 else quiet_t + delta
	if enabled and calm_t <= 0.0 and quiet_t > IDLE_LIMIT:
		quiet_t = 0.0
		_send()


## One of the far ones starts walking toward where you are.
func _send() -> void:
	var best: Monster = null
	for m in level.monsters:
		if m.visible and not m.hunting() and m.kind != "monitor" \
				and (best == null or m.distance_to_player() < best.distance_to_player()):
			best = m
	if best != null:
		var ahead: Vector3 = level.player.global_position + Vector3(level.player.velocity.x, 0.0, level.player.velocity.z) * 3.0
		best.go_investigate(level.random_floor_near(ahead, 3.0, _rng))
		sent += 1
