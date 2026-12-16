extends RuleEntity
class_name MonitorEntity
## R4 · The Monitor. A ceiling camera sweeps the P.A./CCTV room. Standing in its cone is fine; MOVING
## in it is what gets logged. The tell is the red LED blinking before the log entry. Break line of
## sight or stop moving and it returns to its sweep. Nothing is failed; the log is a record.

var cam_pos := Vector3.ZERO
var cam_dir := Vector3(0, 0, -1)
var fov_deg := 46.0
var cam_range := 8.0
var motion_min := 0.7
var seen_t := 0.0
var clear_t := 0.0
var warned := false
var logged := false


func _init() -> void:
	entity_id = "monitor"
	rule_text = "CAM 02 logs movement inside its cone. Standing still or breaking line of sight clears the room."


func configure(pos: Vector3, dir: Vector3, fov: float = 46.0, reach: float = 8.0) -> void:
	cam_pos = pos
	cam_dir = dir.normalized()
	fov_deg = fov
	cam_range = reach
	seen_t = 0.0
	clear_t = 0.0
	warned = false
	logged = false


func tick(delta: float) -> void:
	var p := player()
	if p == null:
		return
	var moving := p.velocity.length() >= motion_min
	var visible := in_cone(cam_pos, cam_dir, p.global_position + Vector3(0, 1.2, 0), fov_deg, cam_range) \
			and has_line_of_sight(cam_pos, p.global_position + Vector3(0, 1.2, 0))
	if visible and moving:
		clear_t = 0.0
		seen_t += delta
		if seen_t > 0.7 and not warned:
			warned = true
			tell("A red light blinks on the camera above the monitors.", 2.0)
		if seen_t > 1.8 and not cooling():
			logged = true
			GameState.s.cctv_motion = true
			enforce("CAM 02 logs movement in the P.A. room.", "camera_click")
			start_cooldown(15.0)
	else:
		seen_t = 0.0
		if logged:
			clear_t += delta
			if clear_t > 6.0:
				logged = false
				GameState.s.cctv_motion = false
				tell("The camera returns to its sweep.  The log closes.", 2.0)


func reset() -> void:
	super.reset()
	seen_t = 0.0
	clear_t = 0.0
	warned = false
	logged = false
	GameState.s.cctv_motion = false
