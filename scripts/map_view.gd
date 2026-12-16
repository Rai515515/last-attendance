extends Control
class_name MapView
## The fold-out campus map from the lobby directory (DESIGN_V2: MAP_0..MAP_4 - "the screen may lie").
##  MAP_0  ground + first floor as the college prints them
##  MAP_1  after the Look Again corridor: the real first floor (102, library annex, washroom marked)
##  MAP_2  the second floor appears, pencilled in red (201-204, lift) - it is not on the printed map
##  MAP_3  the basement too (Records); MAP_4 (Phase 4) mostly blank with an EXIT arrow
## Drawn in code with the handwriting font. "YOU ARE HERE" follows the current level.

const INK := Color(0.12, 0.12, 0.2)
const RED := Color(0.65, 0.1, 0.1)
const FILL := Color(0.83, 0.8, 0.68)

var _hand: Font = preload("res://assets/fonts/Kalam-Regular.ttf")
var state := 0


func _init() -> void:
	custom_minimum_size = Vector2(1000, 520)
	state = maxi(0, int(GameState.s.map_state))


func describe() -> String:
	var parts := ["CAMPUS MAP", "MAP_%d" % state, "GROUND FLOOR", "LOBBY", "CANTEEN", "FIRST FLOOR", "101"]
	if state >= 1:
		parts.append_array(["102", "LIBRARY ANNEX", "WASHROOM"])
	if state >= 2:
		parts.append_array(["SECOND FLOOR", "201", "202", "203", "204", "LIFT"])
	if state >= 3:
		parts.append_array(["BASEMENT", "RECORDS"])
	if state >= 4:
		parts.append_array(["YOU ARE HERE", "EXIT", "STAIR B"])
	return " ".join(parts)


func _r(o: Vector2, x0: float, z0: float, x1: float, z1: float, k: float, fill := FILL) -> Rect2:
	var a := o + Vector2(x0, z0) * k                # world -Z (north) is up on the map
	var b := o + Vector2(x1, z1) * k
	var r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())
	draw_rect(r, fill)
	draw_rect(r, INK, false, 2.0)
	return r


func _t(p: Vector2, s: String, size := 28, col := INK) -> void:
	draw_string(_hand, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _ct(r: Rect2, s: String, size := 28) -> void:
	var w := _hand.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_t(Vector2(r.position.x + (r.size.x - w) / 2.0, r.position.y + r.size.y / 2.0 + size * 0.3), s, size)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.86, 0.74))
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(0.35, 0.27, 0.18), false, 4.0)
	_t(Vector2(24, 44), "C-BLOCK — CAMPUS MAP", 34)
	# ---- ground floor (left)
	var og := Vector2(250, 250)
	var kg := 12.0
	_t(Vector2(24, 86), "GROUND", 28, Color(0.3, 0.3, 0.4))
	var lobby := _r(og, -7, 0, 7, -12, kg)
	_ct(lobby, "LOBBY")
	_ct(_r(og, -13, -3, -7, -12, kg, Color(0.78, 0.75, 0.64)), "ADMIN", 28)
	_ct(_r(og, 7, -7.6, 22, -10.8, kg), "CANTEEN", 28)
	_ct(_r(og, -8, 0, 8, 10, kg, Color(0.86, 0.84, 0.78)), "PORTICO", 28)
	_t(og + Vector2(-7.0 * kg, -12.6 * kg), "STAIR A", 28, RED)
	_t(og + Vector2(7.6 * kg, -1.0 * kg), "PA ROOM", 28)
	# ---- first floor (right)
	var of := Vector2(680, 470)
	var kf := 11.0
	_t(Vector2(560, 86), "FIRST", 28, Color(0.3, 0.3, 0.4))
	_r(of, -1.6, 0, 1.6, -24, kf, Color(0.78, 0.76, 0.64))
	_ct(_r(of, -11.6, -1.5, -1.6, -11.5, kf), "101")
	if state >= 1:
		_ct(_r(of, -11.6, -12.5, -1.6, -22.5, kf), "102")
		_ct(_r(of, 1.6, -1.5, 11.6, -10.5, kf), "LIBRARY")
		_ct(_r(of, 1.6, -12.5, 6, -18.5, kf), "WC", 28)
		_ct(_r(of, 1.6, -19.4, 9, -23.6, kf, Color(0.78, 0.75, 0.64)), "LAB", 28)
	else:
		_ct(_r(of, -11.6, -12.5, -1.6, -22.5, kf), "102 · 103", 28)
		_ct(_r(of, 1.6, -1.5, 11.6, -10.5, kf, Color(0.78, 0.75, 0.64)), "LAB", 28)     # the printed map lies
	_t(of + Vector2(-30, 26), "STAIR A", 28, RED)
	# ---- second floor (pencilled in, far right) and basement (bottom left)
	var o2 := Vector2(905, 470)
	var k2 := 9.0
	if state >= 2:
		var pencil := Color(0.88, 0.8, 0.7)
		_t(Vector2(828, 86), "SECOND", 28, RED)
		_r(o2, -1.6, 0, 1.6, -32, k2, pencil)
		for i in 4:
			_ct(_r(o2, -9.6, -0.5 - i * 7.75, -1.6, -7.5 - i * 7.75, k2, pencil), "20%d" % (i + 1), 28)
		_ct(_r(o2, -3.0, -32, 3.0, -37, k2, pencil), "LIFT", 28)
	var ob := Vector2(110, 465)
	if state >= 3:
		_t(Vector2(24, 368), "BASEMENT", 28, RED)
		_ct(_r(ob, -5, 0, 5, -10, k2, Color(0.8, 0.76, 0.66)), "RECORDS", 28)
	# ---- you are here
	var lid := ""
	var cs := get_tree().current_scene if is_inside_tree() else null
	if cs != null and cs.get("level") != null:
		lid = cs.level.level_id
	var you := og + Vector2(0, -5 * kg)
	if lid == "g" and GameState.s.name_written == false:
		you = og + Vector2(0, 4 * kg)
	if lid == "f1" or lid == "loop":
		you = of + Vector2(0, -60)
	elif lid == "f2":
		you = o2 + Vector2(0, -150)
	elif lid == "b1":
		you = ob + Vector2(64, -40)
	elif lid == "stair":
		you = og + Vector2(-5 * kg, -13.2 * kg)
	draw_circle(you, 9.0, RED)
	var lw := _hand.get_string_size("YOU ARE HERE", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	var lp := you + Vector2(14, 8) if you.x + 14 + lw < size.x - 8 else you + Vector2(-14 - lw, 8)
	_t(lp, "YOU ARE HERE", 28, RED)
	# ---- MAP_4: the map has gone blank except for you and one way out (Ch4/5)
	if state >= 4:
		draw_rect(Rect2(Vector2(10, 60), size - Vector2(20, 70)), Color(0.9, 0.86, 0.74))
		draw_rect(Rect2(Vector2(10, 60), size - Vector2(20, 70)), Color(0.35, 0.27, 0.18), false, 3.0)
		_t(Vector2(30, 100), "C-BLOCK — GROUND FLOOR", 32)
		_t(Vector2(30, 140), "MAP_4", 28, RED)
		var here := Vector2(300, 330)
		draw_circle(here, 10.0, RED)
		_t(here + Vector2(16, 10), "YOU ARE HERE", 28, RED)
		var exitp := Vector2(700, 330)
		draw_line(here + Vector2(12, 0), exitp - Vector2(16, 0), RED, 4.0)
		draw_line(exitp - Vector2(16, 0), exitp - Vector2(34, 12), RED, 4.0)
		draw_line(exitp - Vector2(16, 0), exitp - Vector2(34, -12), RED, 4.0)
		_t(exitp + Vector2(8, 10), "EXIT", 40, RED)
		_t(exitp + Vector2(8, 48), "STAIR B", 28, RED)
		_t(Vector2(30, 210), "Everything else has been erased.", 26, Color(0.35, 0.32, 0.28))
