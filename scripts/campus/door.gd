extends Node3D
class_name CampusDoor
## A door in a doorway: slam it (it holds them 2 s), or drag the table across it first (6 s, once).

const SLAM_HOLD := 2.0
const BARRICADE_HOLD := 6.0

var level: Node = null
var cell := Vector2i.ZERO
var closed := false
var barricaded := false
var barricade_used := false
var slams := 0

var _leaf: Node3D
var _shape: CollisionShape3D
var _handle: Interactable
var _bar_handle: Interactable
var _table: Node3D


## along_x: the passage runs along x, so the leaf spans z.
func setup(lv: Node, c: Vector2i, along_x: bool) -> void:
	level = lv
	cell = c
	position = lv.cell_pos(c.x, c.y)
	if along_x:
		rotation_degrees.y = 90.0
	var body := StaticBody3D.new()
	_shape = CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.0, 2.4, 0.12)
	_shape.shape = sh
	_shape.position.y = 1.2
	_shape.disabled = true
	body.add_child(_shape)
	add_child(body)
	_leaf = lv.box(self, Vector3(0, 1.2, 0), Vector3(1.96, 2.4, 0.1), Color(0.2, 0.13, 0.08))
	lv.box(self, Vector3(0, 2.82, 0), Vector3(2.0, 0.76, 0.3), Color(0.1, 0.1, 0.1))
	_handle = lv.interactable(self, "door_%d_%d" % [c.x, c.y], "Slam the door", Vector3(0.82, 1.2, 0), Vector3(0.34, 1.4, 0.5))
	_handle.interacted.connect(func(_id: String) -> void: toggle())
	_table = lv.box(self, Vector3(-0.78, 0.45, 0.55), Vector3(0.4, 0.9, 0.7), Color(0.24, 0.18, 0.11))
	_bar_handle = lv.interactable(self, "bar_%d_%d" % [c.x, c.y], "Barricade", Vector3(-0.78, 0.6, 0.55), Vector3(0.45, 0.9, 0.75))
	_bar_handle.interacted.connect(func(_id: String) -> void: barricade())
	_apply()


func toggle() -> void:
	closed = not closed
	if closed:
		slams += 1
		AudioDirector.play_sfx_at("door_slam", level, global_position, 8.0)
		level.noise_at(global_position, "door")
	else:
		barricaded = false
		AudioDirector.play_sfx_at("door_open", level, global_position, 2.0)
	_apply()


func barricade() -> void:
	if barricade_used:
		return
	barricade_used = true
	barricaded = true
	closed = true
	AudioDirector.play_sfx_at("scrape", level, global_position, 8.0)
	level.noise_at(global_position, "door")
	_apply()


## A monster reached it: it holds them a moment, then bursts open.
func bash() -> float:
	if not closed:
		return 0.0
	var hold := BARRICADE_HOLD if barricaded else SLAM_HOLD
	closed = false
	barricaded = false
	AudioDirector.play_sfx_at("knock", level, global_position, 10.0, 0.8)
	_apply()
	return hold


func _apply() -> void:
	_leaf.position = Vector3(0, 1.2, 0) if closed else Vector3(0.95, 1.2, 0.92)
	_leaf.rotation_degrees.y = 0.0 if closed else 88.0
	_shape.set_deferred("disabled", not closed)
	_handle.prompt = "Open the door" if closed else "Slam the door"
	_table.position = Vector3(-0.3, 0.45, 0.45) if barricaded else Vector3(-0.78, 0.45, 0.55)
	_table.visible = not barricade_used or barricaded
	_bar_handle.enabled = not barricade_used
	_bar_handle.position.y = -20.0 if barricade_used else 0.6
