extends Node
class_name RuleEntity
## Base for the six rule-based presences (MASTER_PLAN R4). An entity is NOT a monster: it enforces a
## documented building rule, always gives a visible/audible tell before any consequence, and every
## consequence is recoverable (a record change, a relocation or a checkpoint). The logic lives here so
## it can be exercised headlessly with `--autotest=entities`.

signal told(entity_id: String, text: String)
signal enforced(entity_id: String, text: String)

var entity_id := "entity"
var rule_text := ""
var director: EntityDirector = null
var level: Level = null
var main: Node = null

var active := true
var tells := 0
var enforcements := 0
var voice: Callable = Callable()      # optional UI sink when the entity lives outside a level director
var _grace := 0.0
var _cooldown := 0.0


func setup(dir: EntityDirector) -> void:
	director = dir
	level = dir.level
	main = dir.main


func reset() -> void:
	_grace = 0.0
	_cooldown = 0.0
	tells = 0
	enforcements = 0


func tick(_delta: float) -> void:
	pass


## Called by the director each frame: handles the common cooldown, then the entity's own update.
func step(delta: float) -> void:
	if not active:
		return
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	tick(delta)


func player() -> Player:
	return level.player if level != null else null


func player_pos() -> Vector3:
	var p := player()
	return p.global_position if p != null else Vector3.ZERO


func tell(text: String, seconds := 2.4) -> void:
	tells += 1
	told.emit(entity_id, text)
	if voice.is_valid():
		voice.call(text, seconds)
	elif director != null:
		director.message(text, seconds)
	else:
		print("[%s] %s" % [entity_id, text])


func enforce(text: String, sound := "wrong_tone") -> void:
	enforcements += 1
	enforced.emit(entity_id, text)
	if voice.is_valid():
		voice.call(text, 3.0)
	elif director != null:
		director.message(text, 3.0)
	else:
		print("[%s] %s" % [entity_id, text])
	if sound != "":
		AudioDirector.play_sfx(sound, -6.0)


func cooling() -> bool:
	return _cooldown > 0.0


func start_cooldown(seconds: float) -> void:
	_cooldown = maxf(_cooldown, seconds)


func clear_cooldown() -> void:
	_cooldown = 0.0


## True when `target` is inside a cone at `origin` facing `dir` (radians, XZ plane).
func in_cone(origin: Vector3, dir: Vector3, target: Vector3, half_angle_deg: float, max_dist: float) -> bool:
	var to := target - origin
	to.y = 0.0
	if to.length() > max_dist or to.length() < 0.05:
		return false
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	return flat_dir.dot(to.normalized()) >= cos(deg_to_rad(half_angle_deg))


func has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	if level == null or not level.is_inside_tree():
		return true
	var space := level.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	q.exclude = [player().get_rid()] if player() != null else []
	var hit := space.intersect_ray(q)
	return hit.is_empty()
