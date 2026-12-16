extends RuleEntity
class_name InvigilatorEntity
## R4 · The Invigilator. Enforces silence and attendance in 101 during the roll call. It hears movement
## and talking (noise), never sight. First it looks up (the tell); if the noise continues it re-seats
## you and resumes the same name - it never fails the scene and never skips a roll-call line.

var noise := 0.0
var quiet_t := 0.0
var warned := false
var reseats := 0


func _init() -> void:
	entity_id = "invigilator"
	rule_text = "In 101 you sit still and stay silent while the roll is called; noise gets you re-seated, not removed."


func on_noise(amount: float) -> void:
	noise = minf(3.0, noise + amount)


func tick(delta: float) -> void:
	if not active:
		return
	noise = maxf(0.0, noise - delta * 0.45)
	if noise > 0.65 and not warned:
		warned = true
		tell("The invigilator looks up from the register.", 2.0)
	if noise > 1.9:
		reseats += 1
		noise = 0.0
		warned = false
		enforce("You are re-seated.  The roll call resumes at the same name.", "chair_creak")
		GameState.s.reseated = int(GameState.s.get("reseated", 0)) + 1
		start_cooldown(5.0)
		return
	if warned and noise < 0.15:
		quiet_t += delta
		if quiet_t > 3.5:
			warned = false
			quiet_t = 0.0
			tell("The invigilator returns to the register.", 1.6)
	else:
		quiet_t = 0.0


func reset() -> void:
	super.reset()
	noise = 0.0
	quiet_t = 0.0
	warned = false
	reseats = 0
