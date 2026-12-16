extends RuleEntity
class_name RollCallerEntity
## R4 · The Roll-Caller. The P.A. calls names in a fixed order. Answering for a name that has not been
## called, or answering as somebody who is already out, is a violation. Silence is always allowed in
## this building - the player may refuse every name - so the entity never punishes silence itself.
## It only reports mismatches, and every mismatch is recoverable by letting the roll continue.

var order: Array[String] = []
var cursor := 0
var answered: Dictionary = {}
var violations := 0
var last_reason := ""


func _init() -> void:
	entity_id = "roll_caller"
	rule_text = "The roll is called in order; you may answer only for the name being called, and only if that student is not already out."


func begin(names: Array) -> void:
	order.clear()
	for n in names:
		order.append(str(n))
	cursor = 0
	answered.clear()
	violations = 0
	last_reason = ""
	tell("The P.A. clicks on.  The roll begins.", 2.0)


func expected() -> String:
	return order[cursor] if cursor >= 0 and cursor < order.size() else ""


func is_finished() -> bool:
	return cursor >= order.size()


func call_next() -> String:
	if cursor < order.size() - 1:
		cursor += 1
	return expected()


## The player's answer. Returns {ok, reason, expected}. A refusal (silent) is always valid.
func answer(who: String, choice: String) -> Dictionary:
	last_reason = ""
	if is_finished():
		last_reason = "finished"
		return {"ok": false, "reason": last_reason, "expected": ""}
	var exp := expected()
	if who != exp:
		violations += 1
		last_reason = "out_of_turn"
		tell("The P.A. pauses.  It did not call that name.  The roll waits.", 2.6)
		return {"ok": false, "reason": last_reason, "expected": exp}
	if choice == "silent":
		answered[who] = "silent"
		return {"ok": true, "reason": "silent", "expected": exp}
	if answered.get(who, null) != null:
		last_reason = "already_answered"
		tell("The name has already been answered.  The P.A. repeats it once.", 2.2)
		return {"ok": false, "reason": last_reason, "expected": exp}
	answered[who] = "present"
	return {"ok": true, "reason": "present", "expected": exp}


func reset() -> void:
	super.reset()
	order.clear()
	cursor = 0
	answered.clear()
	violations = 0
	last_reason = ""
