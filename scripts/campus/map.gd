class_name CampusMapScreen
extends Control
## The hand-drawn plan of the night campus: walls, rooms, you, the pages you still need and the ways out.
## Monsters are never on it.

const ROOMS := [["CANTEEN", Vector2i(9, 10)], ["LIBRARY", Vector2i(37, 8)], ["HOSTEL", Vector2i(9, 30)],
	["EXAM HALL", Vector2i(37, 33)], ["COURTYARD", Vector2i(24, 17)], ["SAFE", Vector2i(24, 37)], ["SAFE", Vector2i(23, 3)]]

var level: Node = null
var _font: Font = preload("res://assets/fonts/Kalam-Regular.ttf")


func _init(lv: Node) -> void:
	level = lv
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, 0.82))
	var w: int = level.COLS
	var h: int = level.ROWS
	var k := minf((view.x - 80.0) / w, (view.y - 90.0) / h)
	var o := Vector2((view.x - w * k) / 2.0, 20.0)
	draw_rect(Rect2(o - Vector2(8, 8), Vector2(w, h) * k + Vector2(16, 16)), Color(0.16, 0.13, 0.09))
	for c: Vector2i in level.route.cells:
		var safe := false
		for r: Rect2i in level.SAFE:
			safe = safe or r.has_point(c)
		draw_rect(Rect2(o + Vector2(c) * k, Vector2(k, k) + Vector2.ONE), Color(0.28, 0.45, 0.3) if safe else Color(0.72, 0.66, 0.52))
	for room in ROOMS:
		var p: Vector2 = o + (Vector2(room[1]) + Vector2(0.5, 0.5)) * k
		draw_string(_font, p + Vector2(-70, 6), room[0], HORIZONTAL_ALIGNMENT_CENTER, 140, 18, Color(0.08, 0.06, 0.04))
	var mark := func(cell: Vector2i, colour: Color, label: String) -> void:
		var p: Vector2 = o + (Vector2(cell) + Vector2(0.5, 0.5)) * k
		draw_circle(p, k * 0.65, colour)
		draw_string(_font, p + Vector2(-60, -k * 0.7), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, colour.darkened(0.35))
	var aim: Vector3 = level.objective_target()
	if aim != Vector3.INF:
		mark.call(level.cell_of(aim), Color(0.75, 0.1, 0.08), "NEXT")
	mark.call(level.C_BLOCK, Color(0.1, 0.2, 0.55), "C-BLOCK")
	mark.call(Vector2i(24, 2), Color(0.1, 0.1, 0.1), "NORTH GATE")
	var here: Vector3 = level.player.global_position
	var cell: Vector2i = level.cell_of(here)
	var me: Vector2 = o + (Vector2(cell) + Vector2(0.5, 0.5)) * k
	var f: Vector3 = -level.player.camera.global_transform.basis.z
	var dir := Vector2(f.x, f.z).normalized()
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([me + dir * k * 1.5, me - dir * k * 0.8 + side * k * 0.9, me - dir * k * 0.8 - side * k * 0.9]),
			Color(0.05, 0.45, 0.9))
	draw_string(_font, Vector2(0, view.y - 22), "Tap to fold the map.  They are not on it.", HORIZONTAL_ALIGNMENT_CENTER, view.x, 24, Color(0.85, 0.8, 0.7))
