extends RuleEntity
class_name ProxyEntity
## R4 · The Proxy. Answering "Present" for another student writes them IN again. The building only
## accepts a proxy when the student is still missing (not already signed out) and when the player has
## a reason to answer for them (the story passes that in). The player can never proxy for themself.

var granted := 0
var denied := 0
var last_reason := ""


func _init() -> void:
	entity_id = "proxy"
	rule_text = "You may answer for a classmate only while they are still missing; never for yourself."


## grounds = the story's permission (evidence/relationship). Returns {ok, reason, line}.
func request(person: String, signed_out: bool, grounds: bool) -> Dictionary:
	last_reason = ""
	if person == "player":
		last_reason = "self"
		denied += 1
		return {"ok": false, "reason": last_reason, "line": "You cannot answer for yourself.  The room waits."}
	if signed_out:
		last_reason = "already_out"
		denied += 1
		return {"ok": false, "reason": last_reason, "line": "already out"}
	if not grounds:
		last_reason = "no_grounds"
		denied += 1
		return {"ok": false, "reason": last_reason, "line": "no grounds"}
	granted += 1
	return {"ok": true, "reason": "granted", "line": "You answer for %s.  The silhouette settles." % person.capitalize()}


func reset() -> void:
	super.reset()
	granted = 0
	denied = 0
	last_reason = ""
