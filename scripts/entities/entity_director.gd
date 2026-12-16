extends Node
class_name EntityDirector
## Owns the per-level rule entities and gives them one place to speak to the player.
## Added by Level._ready(); entities register with add_entity(). A level with no entities costs nothing.

var level: Level = null
var main: Node = null
var entities: Array[RuleEntity] = []
var messages: Array[String] = []      # transcript for tests / debugging


func setup(lv: Level) -> void:
	level = lv
	main = lv.get_parent()


func add_entity(e: RuleEntity) -> RuleEntity:
	entities.append(e)
	add_child(e)
	e.setup(self)
	e.told.connect(_on_told)
	e.enforced.connect(_on_enforced)
	return e


func message(text: String, seconds := 2.4) -> void:
	messages.append(text)
	if messages.size() > 40:
		messages.pop_front()
	if main != null and main.get("ui") != null:
		main.ui.message(text, seconds)


func get_entity(id: String) -> RuleEntity:
	for e in entities:
		if e.entity_id == id:
			return e
	return null


func reset_all() -> void:
	for e in entities:
		e.reset()
	messages.clear()


func _on_told(_id: String, _text: String) -> void:
	pass


func _on_enforced(_id: String, _text: String) -> void:
	pass


func _process(delta: float) -> void:
	for e in entities:
		e.step(delta)
