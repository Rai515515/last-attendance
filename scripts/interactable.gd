extends StaticBody3D
class_name Interactable
## Something the player can look at and press E on.

signal interacted(id: String)

var interact_id: String = ""
var prompt: String = ""
var enabled: bool = true


func interact() -> void:
	if enabled:
		interacted.emit(interact_id)
