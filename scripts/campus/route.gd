class_name CampusRoute
extends Node
## One night, one way through. The campus is sealed behind chained gates and opens one wing at a time:
##   n = how many escapes are done.  0 canteen  ->  1 hostel  ->  2 the tunnel  ->  3 the exam hall  ->  4 C-Block / the gate.
## Only one register page is ever there to take, and each act brings one more thing hunting you.

const ACT_PAGE := [0, 2, 5, 3]                       # the page that matters while n pieces are done
const ACT_KINDS := [["messcount"], ["messcount", "monitor"], ["messcount", "monitor", "warden"], ["messcount", "monitor", "warden", "invigilator"],
		["messcount", "warden", "monitor", "invigilator", "rollcaller"], ["messcount", "warden", "monitor", "invigilator", "rollcaller"]]
## Each act sends one monster up and down the stretch of the route to the page, so the way there cannot be walked
## without meeting it: hide, wait in a side room, lure it with a throw, or go dark.
const ACT_START := [Vector2i(30, 23), Vector2i(5, 15), Vector2i(16, 24), Vector2i(1, 20)]       # where the player begins each act
const PATROL_KIND := ["messcount", "messcount", "warden", "invigilator"]   # who walks the courtyard each act
const PATROL_ON := [true, true, true, false]          # the exam hall is the Invigilator's alone: it does not leave its desk
const PATROL_AT := [0.7, 0.72, 0.6, 0.8]                      # how far along the way to the page the patrol sits
const INTRO := {"monitor": Vector2i(14, 9)}          # where a late arrival first shows itself (the rest use their own start)
const ACT_NAMES := ["The canteen", "The hostel", "The tunnel", "The exam hall", "C-Block"]

const BASE := [Rect2i(17, 13, 15, 14), Rect2i(23, 27, 2, 9), Rect2i(22, 36, 5, 3)]      # courtyard + the refuge to the south
const WEST_LINK := [Rect2i(10, 12, 1, 8), Rect2i(10, 19, 7, 1)]
const CANTEEN := [Rect2i(3, 3, 13, 9), Rect2i(3, 13, 6, 5), Rect2i(9, 15, 1, 1)]
const HOSTEL := [Rect2i(3, 22, 1, 15), Rect2i(11, 22, 1, 15), Rect2i(3, 29, 9, 1), Rect2i(5, 22, 4, 3), Rect2i(5, 26, 4, 3),
		Rect2i(5, 31, 4, 3), Rect2i(5, 35, 4, 3), Rect2i(13, 22, 3, 3), Rect2i(13, 26, 3, 3), Rect2i(13, 31, 3, 3), Rect2i(13, 35, 3, 3),
		Rect2i(4, 23, 1, 1), Rect2i(4, 27, 1, 1), Rect2i(4, 32, 1, 1), Rect2i(4, 36, 1, 1), Rect2i(12, 23, 1, 1), Rect2i(12, 27, 1, 1),
		Rect2i(12, 32, 1, 1), Rect2i(12, 36, 1, 1), Rect2i(12, 24, 5, 1)]
const EXAM := [Rect2i(28, 27, 1, 7), Rect2i(27, 33, 3, 1), Rect2i(30, 29, 15, 8), Rect2i(37, 27, 1, 2), Rect2i(33, 21, 9, 6), Rect2i(37, 18, 1, 3)]

var level: Node = null
var gates: Array[Node3D] = []
var cells := {}                                       # the cells you may stand in now
var open_all := false


func setup(lv: Node) -> void:
	level = lv


func done_count() -> int:
	var n := 0
	for i in GameState.s.get("campus_done", []):
		if int(i) < 4:
			n += 1
	return n


static func rects_for(n: int, phase: String) -> Array:
	var r: Array = BASE.duplicate()
	if phase == "visit":
		return r
	r += WEST_LINK + CANTEEN
	if n == 1 or n == 2:
		r += [Rect2i(1, 7, 1, 32), Rect2i(2, 7, 1, 1), Rect2i(2, 29, 1, 1)] + HOSTEL
	elif n >= 3:
		r += [Rect2i(1, 7, 1, 14), Rect2i(2, 7, 1, 1)] + EXAM
	if n >= 4:
		r += [Rect2i(32, 17, 6, 1)]
	return r


## Rebuild what is open and what is chained.
func refresh() -> void:
	open_all = bool(GameState.s.get("campus_open", false)) or level.phase == "final" or (level.phase == "hunted" and done_count() >= 4)
	cells.clear()
	for g in gates:
		g.queue_free()
	gates.clear()
	var n := done_count()
	for c: Vector2i in level.all_floors:
		cells[c] = true
	if not open_all:
		cells.clear()
		for r: Rect2i in rects_for(n, level.phase):
			for z in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					if level.at(Vector2i(x, z)) == LevelCampus.C.FLOOR:
						cells[Vector2i(x, z)] = true
		_chain(n)
	level.floors.clear()
	for c: Vector2i in cells:
		level.floors.append(c)
	for c: Vector2i in level.all_floors:
		var shut: bool = not cells.has(c)
		level.astar.set_point_solid(c, shut or level.at(c) != LevelCampus.C.FLOOR)
		level.mastar.set_point_solid(c, shut or level.in_safe_room(level.cell_pos(c.x, c.y)))


func _chain(n: int) -> void:
	var tex := _grille()
	for c: Vector2i in cells:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var o: Vector2i = c + d
			if level.at(o) == LevelCampus.C.FLOOR and not cells.has(o) and not _has_gate(o):
				gates.append(_gate(o, d, tex, n))


func _has_gate(c: Vector2i) -> bool:
	for g in gates:
		if g.has_meta("cell") and g.get_meta("cell") == c:
			return true
	return false


func _gate(c: Vector2i, d: Vector2i, tex: Texture2D, n: int) -> Node3D:
	var holder := Node3D.new()
	holder.set_meta("cell", c)
	holder.position = level.cell_pos(c.x, c.y)
	holder.rotation.y = 0.0 if d.x != 0 else PI / 2.0         # the bars stand across the corridor
	level.add_child(holder)
	var q := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = Vector2(2.0, 3.0)
	q.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.6
	mat.metallic = 0.4
	q.material_override = mat
	q.rotation.y = PI / 2.0
	q.position.y = 1.5
	holder.add_child(q)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.3, 3.2, 2.0)
	cs.shape = sh
	cs.position.y = 1.6
	body.add_child(cs)
	holder.add_child(body)
	var it: Interactable = level.interactable(holder, "gate_%d_%d" % [c.x, c.y], "Chained shut", Vector3(0, 1.1, 0), Vector3(1.0, 2.2, 2.2))
	it.interacted.connect(func(_id: String) -> void:
		level.say("Chained.  The way on is somewhere else." if n < 4 else "Chained.  Not yet.", 2.2)
		AudioDirector.play_sfx("mag_lock", -4.0))
	return holder


static var _grille_tex: ImageTexture = null

static func _grille() -> ImageTexture:
	if _grille_tex != null:
		return _grille_tex
	var img := Image.create(128, 192, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var iron := Color(0.07, 0.065, 0.06, 1.0)
	var rust := Color(0.25, 0.1, 0.05, 1.0)
	for y in 192:
		for x in 128:
			var bar := x % 16 < 5
			var rail := y < 8 or y > 183 or (y > 90 and y < 98)
			if bar or rail:
				img.set_pixel(x, y, iron.lerp(rust, 0.5 * float((x * 7 + y * 13) % 11 > 7)))
	for i in 60:                                              # a heavy chain looped across
		var x := 6 + i * 2
		var y := 96 + int(sin(i * 0.5) * 6.0)
		for dy in 4:
			for dx in 3:
				img.set_pixel(clampi(x + dx, 0, 127), clampi(y + dy, 0, 191), Color(0.32, 0.3, 0.28, 1.0))
	_grille_tex = ImageTexture.create_from_image(img)
	return _grille_tex
