extends RuleEntity
class_name MessCountEntity
## R4 · The Mess Count. The canteen is counted every night: six trays, six places. Move one and the
## count stops adding up. The tell is the count being read aloud twice; the consequence is a written
## discrepancy and a silhouette at the door until the tray is put back. Recovery is literal: restore
## the count and the room settles. Nothing is destroyed and no checkpoint is lost.

var expected := 0
var reported := 0
var bad_t := 0.0
var discrepancy := false
var _last := -1


func _init() -> void:
	entity_id = "mess_count"
	rule_text = "The canteen count must match: if a tray is moved, the count is written against the room until it is restored."


func configure(n: int) -> void:
	expected = n
	reported = n
	bad_t = 0.0
	discrepancy = false
	_last = n
	GameState.s.mess_count_bad = false


## The current observed count (called by the canteen when a tray moves).
func report(n: int) -> void:
	if n != _last:
		_last = n
		if n != expected and not discrepancy:
			tell("The mess count is read aloud.  It does not add up.", 2.2)
	reported = n


func tick(delta: float) -> void:
	if reported == expected:
		bad_t = 0.0
		if discrepancy:
			discrepancy = false
			GameState.s.mess_count_bad = false
			tell("The count settles.  The doorway is empty again.", 2.2)
		return
	bad_t += delta
	if bad_t > 3.5 and not discrepancy:
		discrepancy = true
		GameState.s.mess_count_bad = true
		enforce("A discrepancy is written against the canteen.", "pen_scratch")
		start_cooldown(20.0)


func reset() -> void:
	super.reset()
	reported = expected
	bad_t = 0.0
	discrepancy = false
	_last = expected
	GameState.s.mess_count_bad = false
