extends Level
class_name LevelCampus
## The campus behind C-Block: 96 x 80 m, built from a 2 m grid. Courtyard in the middle, canteen (NW),
## library (NE), hostel (SW), exam hall (SE), a tunnel ring round everything, loops on every side.
## Two monsters roam it; lockers hide you; two safe rooms are checkpoints.

const CELL := 2.0
const COLS := 48
const ROWS := 40
const WALL_H := 3.2
const CHUNK := 12                   # cells per mesh chunk (GL Compatibility caps lights per mesh)
const POOL := 4                     # moving lamp lights + torch + moon = 6 dynamic lights

enum C { WALL, FLOOR, BLOCK }       # BLOCK = furniture cell: you cannot walk or path through it

const SAFE := [Rect2i(22, 36, 5, 3), Rect2i(22, 2, 4, 3)]
const OPEN_SKY := Rect2i(17, 13, 15, 14)

var grid := PackedByteArray()
var astar := AStarGrid2D.new()
var floors: Array[Vector2i] = []
var monsters: Array[Monster] = []
var hides: Array[Vector3] = []
var hide_low: Array[bool] = []      # under a bed / behind a counter: you crouch there
var scaring := false
var hidden_at := -1
var animated: Array[Monster] = []
var _anim_budget_t := 0.0
var _hide_vig: ColorRect
var _breath: AudioStreamPlayer
var catches := 0
var director: CampusDirector
var gear: CampusKit
var pieces: CampusSetPieces
var gates: Array[CampusDoor] = []
var route: CampusRoute
var all_floors: Array[Vector2i] = []
var pickups: Array[Interactable] = []
var mastar := AStarGrid2D.new()     # monster paths: safe rooms are solid
var phase := "hunted"               # hunted | story | visit | final
var _noise_t := 0.0
var _aim_t := 0.0
var _lod_t := 0.0
var _say_t := 0.0

var _lamp_spots: Array[Vector3] = []
var v2_flicker: Array = []          # art_v2: tube materials that flicker

var _pool: Array[OmniLight3D] = []
var _torch: SpotLight3D
var _exit_focus: Interactable
var _pool_t := 0.0
var _hide_return := Vector3.ZERO
var pages: Array[Interactable] = []
var escaped := false
var _beat_t := 0.0
var _exit_gate: Interactable

const C_BLOCK := Vector2i(31, 23)   # the C-Block entrance, on the courtyard's east wall
const PAGES_FOR_STORY := 4
const PAGE_PIECE := {0: 0, 2: 1, 5: 2, 3: 3}     # taking this page sets off that escape
const STARTS := {"rollcaller": Vector2i(37, 8), "messcount": Vector2i(10, 8), "warden": Vector2i(11, 34),
		"invigilator": Vector2i(37, 33), "monitor": Vector2i(1, 12)}
const DOORS := [[Vector2i(9, 15), true], [Vector2i(10, 16), false], [Vector2i(20, 7), true], [Vector2i(12, 24), true],
		[Vector2i(27, 33), true], [Vector2i(37, 19), false], [Vector2i(40, 15), false]]
const VAULTS := [[Vector2i(13, 19), true], [Vector2i(34, 17), true], [Vector2i(19, 32), true]]
const GAPS := [[Vector2i(1, 28), false], [Vector2i(46, 12), false], [Vector2i(20, 4), false]]
const LOOT := [["chalk", Vector2i(31, 30)], ["tumbler", Vector2i(7, 4)], ["bottle", Vector2i(3, 29)], ["chalk", Vector2i(25, 9)],
		["tumbler", Vector2i(35, 22)], ["bottle", Vector2i(42, 12)], ["battery", Vector2i(17, 26)], ["battery", Vector2i(44, 3)],
		["battery", Vector2i(8, 17)], ["battery", Vector2i(24, 1)], ["chalk", Vector2i(23, 34)]]

## Six torn pages of the attendance register, one per wing. All six open the north gate.
const PAGES := [Vector2i(4, 4), Vector2i(42, 7), Vector2i(7, 36), Vector2i(43, 30), Vector2i(40, 22), Vector2i(1, 37)]


func _init() -> void:
	super("campus")


func build() -> void:
	spawns = {
		"start": [cell_pos(24, 37) + Vector3(0, 0.05, 0), 0.0],
		"safe_north": [cell_pos(23, 3) + Vector3(0, 0.05, 0), PI],
		"c_block": [cell_pos(30, 23) + Vector3(0, 0.05, 0), PI / 2.0],
		"prologue": [cell_pos(24, 37) + Vector3(0, 0.05, 0), 0.0],
		"final": [cell_pos(24, 37) + Vector3(0, 0.05, 0), 0.0],
	}
	for i in CampusSetPieces.PIECES.size():
		var c: Vector2i = CampusSetPieces.PIECES[i].start
		spawns["sp_%d" % i] = [cell_pos(c.x, c.y) + Vector3(0, 0.05, 0), 0.0]
		var g: Vector2i = CampusSetPieces.PIECES[i].goal
		spawns["go_%d" % i] = [cell_pos(g.x, g.y) + Vector3(0, 0.05, 0), 0.0]      # after an escape you wake where it ended
	phase = str(GameState.s.get("campus_phase", "hunted"))
	Dialogue.reset()                                    # ground-floor chatter does not follow you out
	env.ambient_light_energy = 0.3
	env.ambient_light_color = Color(0.3, 0.38, 0.52)
	env.background_color = Color(0.022, 0.033, 0.055)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-58, 34, 0)
	moon.light_color = Color(0.55, 0.66, 0.92)
	moon.light_energy = 0.14
	add_child(moon)
	_carve()
	_furnish()
	_geometry()
	_nav()
	_lights()
	director = CampusDirector.new()
	add_child(director)
	director.setup(self)
	gear = CampusKit.new()
	add_child(gear)
	gear.setup(self)
	pieces = CampusSetPieces.new()
	add_child(pieces)
	pieces.setup(self)
	_places()
	_obstacles()
	_loot()
	_spawn_monsters()
	_pages()
	_dressing()
	CampusProps.new(self).build()
	_cull()
	route = CampusRoute.new()
	add_child(route)
	route.setup(self)
	refresh_route()
	var music := CampusMusic.new()
	add_child(music)
	music.setup(self)
	if player != null:
		player.set_kit(true)
	var pending := int(GameState.s.get("campus_piece", -1))
	if pending >= 0:
		pieces.queue(pending, 1.2)
	elif phase == "final":
		pieces.queue(4, 1.5)


func _exit_tree() -> void:
	AudioDirector.set_muffled(false)
	if player != null and player.camera != null:
		player.camera.far = 80.0
	if player != null:
		player.set_kit(false)
		player.hidden = false
		player.forced_focus = null
		player.camera.h_offset = 0.0
		player.camera.v_offset = 0.0
	var touch := touch_controls()
	if touch != null:
		touch.kit_labels = {}

## The dark hides anything past ~35 m, so do not draw it.
func _cull() -> void:
	for n in find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g is MultiMeshInstance3D or n.get_parent() is Monster or _in_monster(n):
			continue
		g.visibility_range_end = 30.0
	if player != null and player.camera != null:
		player.camera.far = 42.0


func _in_monster(n: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != self:
		if p is Monster:
			return true
		p = p.get_parent()
	return false


func cell_pos(x: int, z: int) -> Vector3:
	return Vector3((x + 0.5) * CELL - COLS * CELL / 2.0, 0.0, (z + 0.5) * CELL - ROWS * CELL / 2.0)


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + COLS * CELL / 2.0) / CELL), floori((p.z + ROWS * CELL / 2.0) / CELL))


func at(c: Vector2i) -> int:
	if c.x < 0 or c.y < 0 or c.x >= COLS or c.y >= ROWS:
		return C.WALL
	return grid[c.y * COLS + c.x]


func _fill(r: Rect2i, v := C.FLOOR) -> void:
	for z in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			grid[z * COLS + x] = v


# ------------------------------------------------------------------ the map

func _carve() -> void:
	grid.resize(COLS * ROWS)
	grid.fill(C.WALL)
	# tunnel ring (basement drains) round the whole campus + two cross runs
	for r in [Rect2i(1, 1, 46, 1), Rect2i(1, 38, 46, 1), Rect2i(1, 1, 1, 38), Rect2i(46, 1, 1, 38)]:
		_fill(r)
	_fill(OPEN_SKY)                                     # courtyard
	_fill(Rect2i(3, 3, 13, 9))                          # canteen hall
	_fill(Rect2i(3, 13, 6, 5))                          # kitchen
	_fill(Rect2i(31, 3, 14, 11))                        # library
	_fill(Rect2i(30, 29, 15, 8))                        # exam hall
	_fill(Rect2i(33, 21, 9, 6))                         # admin office
	_fill(Rect2i(3, 22, 1, 15))                         # hostel corridor west
	_fill(Rect2i(11, 22, 1, 15))                        # hostel corridor east
	_fill(Rect2i(3, 29, 9, 1))
	for z in [22, 26, 31, 35]:                          # hostel rooms, open onto a corridor
		_fill(Rect2i(5, z, 4, 3))
		_fill(Rect2i(4, z + 1, 1, 1))
		_fill(Rect2i(13, z, 3, 3))
		_fill(Rect2i(12, z + 1, 1, 1))
	for r in SAFE:
		_fill(r)
	# corridors (every wing has at least two ways in, so chases can loop)
	for r in [
		Rect2i(16, 7, 15, 1),                           # canteen <-> library (north)
		Rect2i(23, 5, 2, 8),                            # north safe room <-> courtyard
		Rect2i(10, 12, 1, 8), Rect2i(10, 19, 7, 1),     # canteen <-> courtyard west
		Rect2i(9, 15, 1, 1),                            # kitchen door
		Rect2i(32, 17, 9, 1), Rect2i(40, 14, 1, 4),     # library <-> courtyard east
		Rect2i(37, 18, 1, 3), Rect2i(37, 27, 1, 2),     # admin <-> courtyard loop, admin <-> exam hall
		Rect2i(23, 27, 2, 9),                           # courtyard <-> entrance safe room
		Rect2i(12, 24, 5, 1), Rect2i(27, 33, 3, 1),     # hostel / exam hall <-> middle
		Rect2i(17, 32, 6, 1),
		Rect2i(2, 7, 1, 1), Rect2i(45, 7, 1, 1), Rect2i(2, 29, 1, 1), Rect2i(45, 33, 1, 1),
		Rect2i(20, 2, 1, 5), Rect2i(28, 34, 1, 4), Rect2i(7, 2, 1, 1), Rect2i(38, 2, 1, 1), Rect2i(14, 37, 1, 1),
	]:
		_fill(r)
	for z in range(18, 34):                             # spine linking the west and east cross runs to the yard
		if at(Vector2i(28, z)) == C.WALL:
			_fill(Rect2i(28, z, 1, 1))


func _furnish() -> void:
	for x in [33, 36, 39, 42]:                          # library stacks: aisles you can lose it in
		for z in [4, 5, 6, 9, 10, 11]:
			_fill(Rect2i(x, z, 1, 1), C.BLOCK)
	for x in [5, 9, 13]:                                # canteen tables
		for z in [5, 9]:
			_fill(Rect2i(x, z, 1, 1), C.BLOCK)
	for x in [32, 35, 38, 41]:                          # exam hall desks
		for z in [31, 34]:
			_fill(Rect2i(x, z, 1, 1), C.BLOCK)
	for c in [Vector2i(20, 16), Vector2i(28, 16), Vector2i(20, 23), Vector2i(28, 23), Vector2i(24, 19), Vector2i(24, 20)]:
		_fill(Rect2i(c.x, c.y, 1, 1), C.BLOCK)          # courtyard planters and the dead tree


func _nav() -> void:
	astar.region = Rect2i(0, 0, COLS, ROWS)
	astar.cell_size = Vector2.ONE
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.update()
	mastar.region = astar.region
	mastar.cell_size = Vector2.ONE
	mastar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	mastar.update()
	floors.clear()
	for z in ROWS:
		for x in COLS:
			var free := at(Vector2i(x, z)) == C.FLOOR
			astar.set_point_solid(Vector2i(x, z), not free)
			mastar.set_point_solid(Vector2i(x, z), not free or in_safe_room(cell_pos(x, z)))
			if free:
				floors.append(Vector2i(x, z))
	all_floors = floors.duplicate()


func find_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := cell_of(from)
	var b := cell_of(to)
	if at(a) != C.FLOOR or at(b) != C.FLOOR:
		return out
	for c in astar.get_id_path(a, b):
		out.append(cell_pos(c.x, c.y))
	if out.size() > 1:
		out.pop_front()                                 # do not walk back to the centre of our own cell
	return out


## A monster's way there; empty if it cannot (safe rooms).
func monster_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var a := cell_of(from)
	var b := cell_of(to)
	if at(a) != C.FLOOR or at(b) != C.FLOOR or mastar.is_point_solid(b):
		return out
	for c in mastar.get_id_path(a, b):
		out.append(cell_pos(c.x, c.y))
	if out.size() > 1:
		out.pop_front()
	return out


## Line of sight on the grid: walls and furniture stacks block it.
func sees(a: Vector3, b: Vector3) -> bool:
	var n := int(Vector2(b.x - a.x, b.z - a.z).length() / 0.5) + 1
	for i in range(1, n):
		if at(cell_of(a.lerp(b, float(i) / n))) == C.WALL:
			return false
	return true


func random_floor(rng: RandomNumberGenerator) -> Vector3:
	while true:
		var c := floors[rng.randi_range(0, floors.size() - 1)]
		if not in_safe_room(cell_pos(c.x, c.y)):
			return cell_pos(c.x, c.y)
	return Vector3.ZERO


func random_floor_near(p: Vector3, radius: float, rng: RandomNumberGenerator) -> Vector3:
	for i in 20:
		var q := p + Vector3(rng.randf_range(-radius, radius), 0, rng.randf_range(-radius, radius))
		if at(cell_of(q)) == C.FLOOR:
			var c := cell_of(q)
			return cell_pos(c.x, c.y)
	return random_floor(rng)


func in_safe_room(p: Vector3) -> bool:
	var c := cell_of(p)
	for r in SAFE:
		if r.has_point(c):
			return true
	return false


# ------------------------------------------------------------------ geometry

func _tri_mat(tex: String, tint: Color, scale_m := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s.jpg" % tex)
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / scale_m
	m.roughness = 0.95
	return CampusGrime.apply(m)


## v2: a pack material (albedo + normal + roughness from the ORM map), world-space triplanar, `period_m` metres per repeat.
func _pack_mat(tex: String, tint: Color, period_m: float) -> StandardMaterial3D:
	var base := "res://assets/la_art/environment/textures/%s_" % tex
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(base + "albedo.png")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(base + "normal.png")
	m.roughness_texture = load(base + "orm.png")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / period_m
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return CampusGrime.apply(m)


func _zone(c: Vector2i) -> String:
	if Rect2i(3, 3, 13, 15).has_point(c):
		return "canteen"
	if Rect2i(31, 3, 14, 11).has_point(c):
		return "library"
	if Rect2i(3, 22, 13, 17).has_point(c) and c.y < 38:
		return "hostel"
	if Rect2i(30, 29, 15, 8).has_point(c) or Rect2i(33, 21, 9, 6).has_point(c):
		return "exam"
	if OPEN_SKY.has_point(c):
		return "yard"
	for r in SAFE:
		if r.has_point(c):
			return "safe"
	return "tunnel"


func _geometry() -> void:
	var wall_mats := {
		"canteen": _tri_mat("tiles_white", Color(0.62, 0.64, 0.55)), "library": _tri_mat("wood_dark", Color(0.8, 0.72, 0.62)),
		"hostel": _tri_mat("concrete", Color(0.66, 0.60, 0.52)), "exam": _tri_mat("concrete", Color(0.72, 0.70, 0.62)),
		"yard": _tri_mat("concrete", Color(0.72, 0.75, 0.8)), "safe": _tri_mat("wood_light", Color(0.8, 0.7, 0.55)),
		"tunnel": _tri_mat("concrete", Color(0.36, 0.38, 0.36))}
	var floor_mats := {
		"canteen": _tri_mat("tiles_white", Color(0.4, 0.4, 0.36)), "library": _tri_mat("wood_dark", Color(0.6, 0.55, 0.5)),
		"hostel": _tri_mat("concrete", Color(0.42, 0.38, 0.34)), "exam": _tri_mat("wood_light", Color(0.5, 0.46, 0.4)),
		"yard": _tri_mat("soil", Color(1.25, 1.25, 1.15), 3.0), "safe": _tri_mat("wood_light", Color(0.7, 0.6, 0.45)),
		"tunnel": _tri_mat("concrete", Color(0.24, 0.26, 0.25))}
	var ceil_mat := _tri_mat("concrete", Color(0.28, 0.28, 0.28), 3.0)
	if ArtV2.on():
		# plaster walls: green dado 0-1.2 m (period 4 m = scale 0.25); floors period 2 m (scale 0.5)
		var pw := func(t: Color) -> StandardMaterial3D: return _pack_mat("plaster_wall", t, 4.0)
		wall_mats = {"canteen": pw.call(Color(0.78, 0.78, 0.7)), "library": pw.call(Color(0.72, 0.66, 0.58)),
			"hostel": pw.call(Color(0.7, 0.68, 0.62)), "exam": pw.call(Color(0.74, 0.74, 0.68)),
			"yard": _pack_mat("exterior_wall", Color(0.74, 0.76, 0.8), 4.0), "safe": pw.call(Color(0.82, 0.76, 0.62)),
			"tunnel": pw.call(Color(0.45, 0.47, 0.45))}
		floor_mats = {"canteen": _pack_mat("tiles_white", Color(0.5, 0.5, 0.46), 2.0), "library": _pack_mat("floor_terrazzo", Color(0.5, 0.46, 0.42), 2.0),
			"hostel": _pack_mat("floor_redoxide", Color(0.6, 0.55, 0.5), 2.0), "exam": _pack_mat("floor_terrazzo", Color(0.55, 0.52, 0.48), 2.0),
			"yard": _pack_mat("ground_dirt", Color(1.1, 1.1, 1.0), 2.0), "safe": _pack_mat("floor_redoxide", Color(0.7, 0.62, 0.55), 2.0),
			"tunnel": _pack_mat("floor_redoxide", Color(0.38, 0.38, 0.36), 2.0)}
		ceil_mat = _pack_mat("ceiling", Color(0.4, 0.4, 0.4), 4.0)
	var wall_box := BoxMesh.new()
	wall_box.size = Vector3(CELL, WALL_H, CELL)
	var floor_quad := PlaneMesh.new()
	floor_quad.size = Vector2(CELL, CELL)
	var ceil_quad := PlaneMesh.new()
	ceil_quad.size = Vector2(CELL, CELL)
	ceil_quad.flip_faces = true
	var groups := {}                  # [mesh, material, chunk] -> positions
	var walls := StaticBody3D.new()
	walls.name = "Walls"
	add_child(walls)
	var shape := BoxShape3D.new()
	shape.size = Vector3(CELL, WALL_H, CELL)
	var add := func(mesh: Mesh, mat: Material, pos: Vector3, chunk: Vector2i) -> void:
		var key := [mesh, mat, chunk]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(pos)
	for z in ROWS:
		for x in COLS:
			var c := Vector2i(x, z)
			var p := cell_pos(x, z)
			var ch := Vector2i(x / CHUNK, z / CHUNK)
			if at(c) == C.WALL:
				var zone := ""
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if at(c + d) != C.WALL:
						zone = _zone(c + d)
				if zone == "":
					continue
				add.call(wall_box, wall_mats[zone], p + Vector3(0, WALL_H / 2.0, 0), ch)
				var cs := CollisionShape3D.new()
				cs.shape = shape
				cs.position = p + Vector3(0, WALL_H / 2.0, 0)
				walls.add_child(cs)
			else:
				var zone := _zone(c)
				add.call(floor_quad, floor_mats[zone], p, ch)
				if zone != "yard":
					add.call(ceil_quad, ceil_mat, p + Vector3(0, WALL_H, 0), ch)
	for key in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = groups[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis(), groups[key][i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = key[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var ground := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(COLS * CELL, 0.4, ROWS * CELL)
	gs.shape = gb
	gs.position.y = -0.2
	ground.add_child(gs)
	add_child(ground)
	for z in ROWS:
		for x in COLS:
			var c := Vector2i(x, z)
			if at(c) == C.BLOCK:
				_furniture(c)


func _furniture(c: Vector2i) -> void:
	var p := cell_pos(c.x, c.y)
	var zone := _zone(c)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.6, 1.2, 1.6)
	cs.shape = sh
	cs.position = p + Vector3(0, 0.6, 0)
	body.add_child(cs)
	add_child(body)
	match zone:
		"library":
			kit.prop(self, "wooden_bookshelf_worn", p + Vector3(-0.3, 0, 0), 90.0, 1.2)
			kit.prop(self, "wooden_bookshelf_worn", p + Vector3(0.3, 0, 0), -90.0, 1.2)
		"canteen":
			kit.prop(self, "painted_wooden_table", p, 0.0)
		"exam":
			kit.prop(self, "bench_desk", p, 0.0)
		_:
			box(self, p + Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 1.4), Color(0.16, 0.17, 0.15))
			if c == Vector2i(24, 19):
				box(self, p + Vector3(0, 2.6, 1.0), Vector3(0.45, 3.6, 0.45), Color(0.09, 0.07, 0.05))
				for i in 5:
					var b := box(self, p + Vector3(0, 3.0 + i * 0.35, 1.0), Vector3(3.0 - i * 0.4, 0.1, 0.1), Color(0.09, 0.07, 0.05))
					b.rotation_degrees = Vector3(0, i * 73.0, 18.0)


# ------------------------------------------------------------------ light, safe rooms, hiding

func _lights() -> void:
	var glow := _mat(Color(0.75, 0.85, 0.8), true)
	var tubes: Array = []
	for c in floors:
		if c.x % 5 == 2 and c.y % 4 == 1 and not OPEN_SKY.has_point(c):
			var p := cell_pos(c.x, c.y) + Vector3(0, WALL_H - 0.08, 0)
			_lamp_spots.append(p)
			tubes.append(Transform3D(Basis(), p))
	if ArtV2.on():
		CampusProps.new(self).tubes_v2(tubes.map(func(x: Transform3D) -> Vector3: return x.origin))
	else:
		CampusProps.new(self).many(_box_mesh(Vector3(0.9, 0.06, 0.14)), glow, tubes)
	for c in [Vector2i(19, 14), Vector2i(29, 25), Vector2i(19, 25), Vector2i(29, 14)]:
		_lamp_spots.append(cell_pos(c.x, c.y) + Vector3(0, 3.6, 0))
	var posts: Array = []
	for c in [Vector2i(24, 16), Vector2i(24, 23), Vector2i(19, 20), Vector2i(29, 20)]:   # courtyard lamps
		var head := cell_pos(c.x, c.y) + Vector3(0.9, 3.3, 0)
		_lamp_spots.append(head)
		posts.append(Transform3D(Basis(), head))
	var clutter := CampusProps.new(self)
	for x: Transform3D in posts:
		clutter._solid(Vector3(x.origin.x, 0, x.origin.z), Vector3(0.12, 3.3, 0.12))
	clutter.many(_box_mesh(Vector3(0.3, 0.14, 0.3)), glow, posts)
	clutter.many(_box_mesh(Vector3(0.08, 3.3, 0.08)), _mat(Color(0.05, 0.05, 0.05)),
			posts.map(func(x: Transform3D) -> Transform3D: return x.translated(Vector3(0, -1.7, 0))))
	for c in [Vector2i(24, 37), Vector2i(23, 3)]:
		_lamp_spots.append(cell_pos(c.x, c.y) + Vector3(0, 2.6, 0))
	for i in POOL:
		var l := OmniLight3D.new()
		l.omni_range = 9.0
		l.light_energy = 0.5
		l.light_color = Color(0.78, 0.86, 0.92)
		add_child(l)
		_pool.append(l)
	_torch = SpotLight3D.new()
	_torch.spot_range = 22.0
	_torch.spot_angle = 36.0
	_torch.light_energy = 7.0
	_torch.spot_attenuation = 0.7
	_torch.spot_angle_attenuation = 2.2              # a soft edge, not a stage spotlight
	_torch.light_color = Color(1.0, 0.93, 0.78)
	add_child(_torch)


func _places() -> void:
	for r in SAFE:
		var mid := cell_pos(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)
		var v := volume(self, "safe_%d" % r.position.y, mid + Vector3(0, 1.5, 0), Vector3(r.size.x * CELL, 3, r.size.y * CELL))
		var sp: String = "start" if r.position.y > 20 else "safe_north"
		v.body_entered.connect(func(b: Node3D) -> void:
			if b is Player:
				_checkpoint(sp))
	var sign_pos := cell_pos(24, 36) + Vector3(0, 2.2, -0.9)
	text(self, "SAFE ROOM", sign_pos, 0.0, 48, Color(1.6, 2.4, 1.8), null, 0.006)
	text(self, "SAFE ROOM", cell_pos(23, 2) + Vector3(0, 2.2, -0.9), 0.0, 48, Color(1.6, 2.4, 1.8), null, 0.006)
	var face_x := cell_pos(C_BLOCK.x, C_BLOCK.y) + Vector3(0.93, 0, 0)
	var door := interactable(self, "c_block", "Go into C-Block", face_x + Vector3(0, 1.1, 0), Vector3(0.14, 2.2, 1.5), Color(0.3, 0.17, 0.1), true)
	door.interacted.connect(func(_id: String) -> void: enter_c_block())
	text(self, "C - BLOCK", face_x + Vector3(-0.12, 2.65, 0), -90.0, 96, Color(3.0, 2.3, 1.2), null, 0.008)
	_lamp_spots.append(face_x + Vector3(-0.6, 2.8, 0))
	# lockers: every 20-30 m, against a wall
	var vents: Array = []
	for c in [Vector2i(3, 3), Vector2i(15, 11), Vector2i(3, 17), Vector2i(31, 3), Vector2i(44, 13), Vector2i(31, 8),
			Vector2i(5, 22), Vector2i(15, 26), Vector2i(5, 35), Vector2i(15, 35), Vector2i(30, 29), Vector2i(44, 36),
			Vector2i(33, 21), Vector2i(17, 13), Vector2i(31, 26), Vector2i(1, 20), Vector2i(46, 20), Vector2i(24, 1),
			Vector2i(16, 38), Vector2i(34, 38), Vector2i(14, 7), Vector2i(28, 29)]:
		if at(c) != C.FLOOR:
			continue
		var side := Vector3.ZERO
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			if at(c + d) == C.WALL:
				side = Vector3(d.x, 0, d.y)
				break
		if side == Vector3.ZERO:
			continue
		var p := cell_pos(c.x, c.y) + side * 0.72
		var i := hides.size()
		hides.append(p)
		hide_low.append(false)
		var locker := node(self, "Locker%d" % i, p, rad_to_deg(atan2(-side.x, -side.z)))
		box(locker, Vector3(0, 1.0, 0), Vector3(0.8, 2.0, 0.45), Color(0.19, 0.25, 0.24))
		for y in [1.55, 1.65, 1.75]:
			vents.append(locker.transform * Transform3D(Basis(), Vector3(0, y, 0.232)))
		var it := interactable(self, "hide_%d" % i, "Hide in the locker", p + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.9))
		it.interacted.connect(func(_id: String) -> void: hide_in(i))
	CampusGrime.scatter(self, CampusProps.new(self))
	CampusProps.new(self).many(_box_mesh(Vector3(0.45, 0.025, 0.01)), _mat(Color(0.02, 0.02, 0.02)), vents)
	for z in [22, 26, 31, 35]:                          # under the hostel beds
		for x in [8, 14]:
			_low_hide(cell_pos(x, z) + Vector3(0, 0, -0.45), "Hide under the bed")
	for c in [Vector2i(7, 3), Vector2i(12, 3)]:         # behind the canteen counters
		var at_wall := cell_pos(c.x, c.y)
		box(self, at_wall + Vector3(0, 0.55, 0.1), Vector3(1.9, 1.1, 0.35), Color(0.3, 0.27, 0.2), true)
		_low_hide(at_wall + Vector3(0, 0, -0.55), "Hide behind the counter", at_wall + Vector3(0, 0.9, 0.4))
	_exit_focus = interactable(self, "leave_locker", "Get out", Vector3(0, -20, 0), Vector3.ONE)
	_exit_focus.interacted.connect(func(_id: String) -> void: leave_hiding())
func _low_hide(p: Vector3, prompt: String, handle := Vector3.ZERO) -> void:
	var i := hides.size()
	hides.append(p)
	hide_low.append(true)
	var it := interactable(self, "hide_%d" % i, prompt, handle if handle != Vector3.ZERO else p + Vector3(0, 0.6, 0), Vector3(1.0, 0.8, 0.7))
	it.interacted.connect(func(_id: String) -> void: hide_in(i))


func _obstacles() -> void:
	for d in DOORS:
		var door := CampusDoor.new()
		add_child(door)
		door.setup(self, d[0], d[1])
		gates.append(door)
	for v in VAULTS:                                     # a fallen bench across the way
		var p := cell_pos(v[0].x, v[0].y)
		var along := Vector3(1, 0, 0) if v[1] else Vector3(0, 0, 1)
		var size := Vector3(0.4, 0.85, 2.0) if v[1] else Vector3(2.0, 0.85, 0.4)
		box(self, p + Vector3(0, 0.42, 0), size, Color(0.26, 0.19, 0.1), true)
		var it := interactable(self, "vault_%d_%d" % [v[0].x, v[0].y], "Vault over", p + Vector3(0, 0.95, 0), size + Vector3(0.1, 0.4, 0.1))
		it.interacted.connect(func(_id: String) -> void:
			var side := 1.0 if (player.global_position - p).dot(along) < 0.0 else -1.0
			player.vault(p + along * side * 1.2 + Vector3(0, 0.05, 0)))
	for g in GAPS:                                       # a dropped beam: duck or slide under it
		var p := cell_pos(g[0].x, g[0].y)
		var size := Vector3(0.3, 2.0, 2.0) if g[1] else Vector3(2.0, 2.0, 0.3)
		box(self, p + Vector3(0, 2.15, 0), size, Color(0.13, 0.1, 0.08), true)
		box(self, p + Vector3(0, 1.16, 0), Vector3(size.x, 0.07, size.z + 0.02), Color(0.8, 0.6, 0.1))


func _loot() -> void:
	var batteries := 0
	for i in LOOT.size():
		var what: String = LOOT[i][0]
		if what == "battery":
			batteries += 1
			if batteries > [4, 2, 2][GameState.difficulty]:          # fewer spares the harder it is
				continue
		var p := cell_pos(LOOT[i][1].x, LOOT[i][1].y) + Vector3(0.5, 0, 0.5)
		var col := Color(0.3, 0.9, 0.4) if what == "battery" else Color(0.85, 0.85, 0.8)
		var it := interactable(self, "loot_%d" % i, "Take the %s" % CampusKit.THROW_NAMES.get(what, what),
				p + Vector3(0, 0.55, 0), Vector3(0.5, 0.9, 0.5))
		box(it, Vector3(0, -0.45, 0), Vector3(0.1, 0.18, 0.1) if what != "chalk" else Vector3(0.14, 0.03, 0.03), col, false, "Item", true)
		it.interacted.connect(func(_id: String) -> void:
			if gear.pickup(what):
				it.enabled = false
				it.visible = false
				it.position.y = -20.0)
		pickups.append(it)


# ------------------------------------------------------------------ what the other parts ask the campus

func _name() -> String:
	return GameState.player_name if GameState.player_name != "" else "NEW STUDENT"


func say(msg: String, seconds := 2.4) -> void:
	entity_dir.message(msg, seconds)


func touch_controls() -> Node:
	var main: Node = entity_dir.main if entity_dir != null else null
	if main == null or main.get("ui") == null or main.ui == null:
		return null
	return main.ui.touch


func monster(kind: String) -> Monster:
	for m in monsters:
		if m.kind == kind:
			return m
	return null


func visibility() -> float:
	return (1.2 if gear.torch_on else 0.65) * (0.65 if player.crouched else 1.0)


func chase_factor(_m: Monster) -> float:
	return [0.88, 1.0, 1.08][GameState.difficulty]


func may_hunt(m: Monster) -> bool:
	return director.may_hunt(m)


func noise_at(pos: Vector3, what: String) -> void:
	for m in monsters:
		if m.visible:
			m.hear(pos, what)


func monster_sound(m: Monster) -> void:
	var d := m.distance_to_player()
	if d > 24.0 or player == null:
		return
	AudioDirector.play_sfx_at(m.spec.sound, self, m.global_position + Vector3(0, 1.2, 0), 8.0 if m.hunting() else 3.0)
	if GameState.captions and d < 18.0 and _say_t <= 0.0:
		_say_t = 3.0
		var main: Node = entity_dir.main
		if main != null and main.get("ui") != null:
			main.ui.show_caption("[%s \u2014 %s]" % [m.spec.caption, _bearing(m.global_position)])


func roll_call(_m: Monster) -> void:
	say("THE ROLL-CALLER:  \"%s?\"   (keep moving, or get out of the light)" % _name(), 2.6)


func hide_near(p: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var best: Array = []
	for h in hides:
		if h.distance_to(p) < 30.0:
			best.append(h)
	if best.is_empty():
		return random_floor(rng)
	var h: Vector3 = best[rng.randi_range(0, best.size() - 1)]
	var c := cell_of(h)
	return cell_pos(c.x, c.y)


func door_hit(pos: Vector3) -> float:
	var c := cell_of(pos)
	for d in gates:
		if d.cell == c and d.closed:
			return d.bash()
	return 0.0


func searched_by(m: Monster) -> void:
	if hidden_at >= 0 and m.global_position.distance_to(hides[hidden_at]) < 2.8:
		gear.searching = maxf(gear.searching, 2.5)


func found_hiding() -> void:
	var best: Monster = null
	for m in monsters:
		if m.visible and (best == null or m.distance_to_player() < best.distance_to_player()):
			best = m
	leave_hiding()
	if best != null:
		_on_caught(best)


func save_at(spawn_name: String) -> void:
	var main: Node = entity_dir.main
	if main != null and main.get("current_spawn") != null:
		main.current_spawn = spawn_name
		GameState.save_checkpoint("campus", spawn_name)


func set_goal(text_: String) -> void:
	var main: Node = entity_dir.main
	if main != null and main.get("ui") != null:
		main.ui.set_objective(GameState.s.time, text_)


func objective_now() -> void:
	_objective()


func piece_done(i: int) -> void:
	if CampusSetPieces.PIECES[i].name == "north_gate":
		_escape()
		return
	refresh_route()
	var n := route.done_count()
	if n < 4:
		say("Something unlocks, far off.  %s." % CampusRoute.ACT_NAMES[n], 3.0)
	elif phase == "hunted":
		pieces.queue(4, 3.0)                              # the last act: the whole campus is open and awake
		say("Every gate on the campus rattles open.", 3.0)
	else:
		say("C-Block's chains fall.  Go.", 3.0)


func enter_c_block() -> void:
	var main: Node = entity_dir.main
	if main == null or not main.has_method("go") or pieces.active >= 0:
		return
	if phase == "hunted" or phase == "final":
		say("The door will not open.  The only way out is the north gate.", 2.6)
		return
	if phase == "story":
		if _taken().size() < PAGES_FOR_STORY:
			say("The door is bound shut.  The register wants its pages: %d of %d." % [_taken().size(), PAGES_FOR_STORY], 3.0)
			AudioDirector.play_sfx("mag_lock", -4.0)
			return
		GameState.s["campus_phase"] = "visit"
		main.go("g", "start")
		return
	main.go("g", "campus_door")


## Nothing hunts you while a scare plays or while you are reading the bag or a note.
func halted() -> bool:
	var main: Node = entity_dir.main
	return scaring or (main != null and main.get("mode") != null and int(main.get("mode")) != 0)


func player_hidden() -> bool:
	return hidden_at >= 0


func hide_in(i: int) -> void:
	if scaring or hidden_at >= 0:
		return
	# seen going in: the hunter drags you out
	for m in monsters:
		if m.hunting() and m.global_position.distance_to(player.global_position) < 5.0 \
				and sees(m.global_position, player.global_position):
			_on_caught(m)
			return
	hidden_at = i
	_hide_return = player.global_position
	player.hidden = true
	player.forced_focus = _exit_focus
	if hide_low[i]:
		player.set_crouch(true)
	player.global_position = hides[i] + Vector3(0, 0.05, 0)
	var out := _hide_return - hides[i]
	player.set_look(atan2(-out.x, -out.z), 0.0)
	_torch.visible = false
	AudioDirector.play_sfx("door_close", -6.0)
	_hide_fx(true)


## Inside a hiding place: the world goes dark at the edges and muffled, and you can hear yourself breathe.
func _hide_fx(on: bool) -> void:
	AudioDirector.set_muffled(on)
	if _hide_vig == null:
		var cl := CanvasLayer.new()
		cl.layer = 9
		_hide_vig = ColorRect.new()
		_hide_vig.set_anchors_preset(Control.PRESET_FULL_RECT)
		_hide_vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nuniform float amount = 0.0;\nvoid fragment(){ float r = length((UV - 0.5) * vec2(1.4, 1.0)); COLOR = vec4(0.0, 0.0, 0.0, clamp(smoothstep(0.12, 0.62, r) * 0.96 + 0.3, 0.0, 1.0) * amount); }"
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("amount", 0.0)
		_hide_vig.material = mat
		cl.add_child(_hide_vig)
		add_child(cl)
		_breath = AudioStreamPlayer.new()
		var st: AudioStreamOggVorbis = load("res://audio/sfx/hide_breath.ogg")
		st.loop = true
		_breath.stream = st
		_breath.bus = "SFX"
		add_child(_breath)
	var tw := create_tween()
	tw.tween_property(_hide_vig.material, "shader_parameter/amount", 1.0 if on else 0.0, 0.45)
	if on:
		_breath.volume_db = -5.0
		_breath.play()
	else:
		tw.tween_callback(_breath.stop)


func leave_hiding() -> void:
	if hidden_at < 0:
		return
	hidden_at = -1
	player.hidden = false
	player.forced_focus = null
	player.global_position = _hide_return
	player.set_crouch(false)
	_torch.visible = true
	AudioDirector.play_sfx("door_open", -6.0)
	_hide_fx(false)


func _checkpoint(spawn_name: String) -> void:
	var main: Node = entity_dir.main
	if main == null or main.get("current_spawn") == null:
		return
	main.current_spawn = spawn_name
	if pieces.active >= 0:
		return
	GameState.save_checkpoint("campus", spawn_name)
	entity_dir.message("Safe room.  It cannot follow you in here.", 2.6)


# ------------------------------------------------------------------ dressing

## A Poly Haven CC0 prop (assets/models/ph), with a box collider when solid.
func _ph(model: String, pos: Vector3, rot_y: float, solid := true) -> Node3D:
	var inst: Node3D = ArtV2.ph_scene(model).instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	add_child(inst)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if solid:
		var aabb: AABB = kit.inner_aabb(inst)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = aabb.size
		cs.shape = sh
		cs.position = aabb.get_center()
		body.add_child(cs)
		inst.add_child(body)
	return inst


## Against the wall on side `d` of cell (x, z), facing into the room.
func _against(model: String, x: int, z: int, d: Vector2i, inset := 0.55) -> void:
	if at(Vector2i(x, z)) != C.FLOOR or at(Vector2i(x, z) + d) != C.WALL:
		return
	_ph(model, cell_pos(x, z) + Vector3(d.x, 0, d.y) * inset, rad_to_deg(atan2(-d.x, -d.y)))


func _dressing() -> void:
	var w := Vector2i(-1, 0)
	var e := Vector2i(1, 0)
	var n := Vector2i(0, -1)
	var s := Vector2i(0, 1)
	for z in [22, 26, 31, 35]:                          # hostel rooms: a bed and an almirah each
		_against("vintage_day_bed", 8, z, n, 0.5)
		_against("painted_wooden_cabinet", 8, z + 2, e, 0.6)
		_against("vintage_day_bed", 14, z, n, 0.5)
		_against("painted_wooden_cabinet", 15, z + 2, e, 0.6)
	for x in [4, 6]:                                    # kitchen: racks and brass pots
		_against("worn_metal_rack", x, 13, n)
		_against("worn_metal_rack", x, 17, s)
	for c in [Vector3(-0.3, 0, 0), Vector3(0.1, 0, 0.35), Vector3(0.45, 0, -0.1)]:
		_ph("brass_pot_01", cell_pos(3, 15) + c + Vector3(-0.4, 0, 0), 0.0, false)
	for z in [23, 25]:                                  # admin office
		_against("painted_wooden_cabinet_02", 33, z, w, 0.6)
		_against("painted_wooden_cabinet", 41, z, e, 0.6)
	var gate := _ph("large_iron_gate", cell_pos(24, 2) + Vector3(0, 0, -0.8), 0.0, false)
	gate.scale = Vector3(1.0, 1.05, 1.0) if not ArtV2.on() else Vector3.ONE * 0.62

	# the exam hall blackboard, and writing left on walls
	box(self, cell_pos(34, 29) + Vector3(0, 1.7, -0.96), Vector3(5.0, 1.5, 0.05), Color(0.05, 0.11, 0.08))
	_scrawl("SESSION IS OPEN\nNOBODY LEAVES", cell_pos(34, 29) + Vector3(0, 1.7, -0.92), 0.0, Color(0.9, 0.93, 0.88), 0.008)
	for d in [["ARE YOU PRESENT?", 9, 3, 0], ["DON'T LOOK AWAY", 38, 3, 0], ["SHE CAME UP FROM THE TANK", 1, 20, 90],
			["IT SITS AT THE BACK", 46, 20, -90], ["HIDE BEFORE IT SEES", 10, 19, 0], ["|||| |||| |||| ||", 24, 27, 90]]:
		var off := {0: Vector3(0, 0, -0.96), 90: Vector3(-0.96, 0, 0), -90: Vector3(0.96, 0, 0)}
		_scrawl(d[0], cell_pos(d[1], d[2]) + off[d[3]] + Vector3(0, 1.8, 0), d[3], Color(0.45, 0.05, 0.04))
	for d in [["CANTEEN", 16, 7, -90], ["LIBRARY", 30, 7, 90], ["HOSTEL", 12, 24, 90], ["EXAM HALL", 29, 33, -90]]:
		text(self, d[0], cell_pos(d[1], d[2]) + Vector3(0, 2.75, 0), d[3], 40, Color(0.85, 0.82, 0.7), null, 0.006)
	_stains()
	_books()


## Books left on the library stacks, one MultiMesh of spines. Seeded, so it is the same every visit.
func _books() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	var list: Array = []
	var cols := [Color(0.28, 0.06, 0.05), Color(0.06, 0.14, 0.1), Color(0.08, 0.09, 0.2), Color(0.3, 0.24, 0.14), Color(0.11, 0.1, 0.09)]
	for x in [33, 36, 39, 42]:
		for z in [4, 5, 6, 9, 10, 11]:
			var p := cell_pos(x, z)
			for side in [-0.44, 0.44]:
				for y in [0.32, 0.86, 1.4]:
					var along := -0.5
					while along < 0.45:
						var w := rng.randf_range(0.04, 0.09)
						var h := rng.randf_range(0.2, 0.32)
						if rng.randf() < 0.75:
							list.append([Transform3D(Basis().scaled(Vector3(0.18, h, w)), p + Vector3(side, y + h / 2.0, along)),
									cols[rng.randi_range(0, cols.size() - 1)]])
						along += w + 0.005
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = box_mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_color(i, list[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Hand-written words on a wall; lit by the torch like the wall itself.
func _scrawl(s: String, pos: Vector3, facing_deg: float, color: Color, pixel := 0.0045) -> void:
	var l := Label3D.new()
	l.text = s
	l.font = player_hand
	l.font_size = 64
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.position = pos
	l.rotation_degrees.y = facing_deg
	add_child(l)


## Damp on walls: every seventh wall face, in per-chunk MultiMeshes so it stays cheap.
func _stains() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/ext/damp_stain.png")
	m.albedo_color = Color(0.5, 0.45, 0.36)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 2.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var chunks := {}
	for c in floors:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if at(c + d) != C.WALL or rng.randi_range(0, 6) != 0:
				continue
			var into := Vector3(-d.x, 0, -d.y)
			var pos := cell_pos(c.x, c.y) - into * 0.985 + Vector3(0, rng.randf_range(1.6, 2.1), 0)
			var key := Vector2i(c.x / CHUNK, c.y / CHUNK)
			if not chunks.has(key):
				chunks[key] = []
			chunks[key].append(Transform3D(Basis(Vector3.UP, atan2(into.x, into.z)), pos))
	for key in chunks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = chunks[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, chunks[key][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _objective() -> void:
	var main: Node = entity_dir.main
	if main == null or main.get("ui") == null or (pieces != null and pieces.active >= 0):
		return
	var n := route.done_count() if route != null else 0
	var t := ""
	if phase == "visit":
		t = "C-Block's door is on the courtyard"
	elif phase == "final":
		t = "Get to the north gate"
	elif n >= 4:
		t = "Get into C-Block" if phase == "story" else "Get ready"
	else:
		t = ["The canteen: the first page", "The hostel: the second page", "The tunnel's end: the third page",
				"The exam hall: the last page"][n]
	var aim := objective_target()
	if aim != Vector3.INF and player != null and player.is_inside_tree():
		t += "  ·  %d m %s" % [int(player.global_position.distance_to(aim)), _bearing(aim)]
	main.ui.set_objective(GameState.s.time, t)


## Where the objective line points: the nearest page you still need, or the door / gate that comes next.
func sound_caption(what: String, pos: Vector3) -> void:
	var main: Node = entity_dir.main
	if main != null and main.get("ui") != null:
		main.ui.show_caption("[%s \u2014 %s]" % [what, _bearing(pos)])


func objective_target() -> Vector3:
	var gate := cell_pos(24, 2)
	var c_block := cell_pos(C_BLOCK.x, C_BLOCK.y)
	if phase == "visit":
		return c_block
	if phase == "final":
		return gate
	var n := route.done_count() if route != null else 0
	if n >= 4:
		return c_block if phase == "story" else gate
	var i: int = CampusRoute.ACT_PAGE[n]
	if i in _taken():
		return Vector3.INF
	return cell_pos(PAGES[i].x, PAGES[i].y)


## The night moves on: re-chain the campus, wake who should be awake, show the one page that matters.
## Never wake up behind a gate: a spawn outside the open part of the night becomes the courtyard.
func spawn(spawn_name: String) -> Array:
	var sp: Array = super.spawn(spawn_name)
	if route != null and not route.open_all and not route.cells.is_empty() and not route.cells.has(cell_of(sp[0])):
		return [cell_pos(30, 23) + Vector3(0, 0.05, 0), PI / 2.0]
	return sp


func refresh_route() -> void:
	route.refresh()
	var n := route.done_count()
	for i in pages.size():
		var shown: bool = route.open_all or (n < 4 and i == CampusRoute.ACT_PAGE[n])
		if i in _taken():
			shown = false
		pages[i].visible = shown
		pages[i].enabled = shown
		pages[i].position.y = 1.0 if shown else -20.0
	refresh_monsters()
	if player != null and player.is_inside_tree() and not route.cells.has(cell_of(player.global_position)):
		player.global_position = cell_pos(30, 23) + Vector3(0, 0.05, 0)          # never left standing behind a gate
	_objective()


func refresh_monsters() -> void:
	var n := route.done_count()
	var kinds: Array = CampusRoute.ACT_KINDS[mini(n, 5)]
	if route.open_all:
		kinds = CampusRoute.ACT_KINDS[5]
	var beat: Array[Vector3] = _patrol_beat(n) if not route.open_all else ([] as Array[Vector3])
	for m in monsters:
		if m.scripted:
			continue
		var on_beat: bool = not beat.is_empty() and m.kind == CampusRoute.PATROL_KIND[n]
		m.patrol = beat.duplicate() if on_beat else ([] as Array[Vector3])
		var live: bool = m.kind in kinds and (route.cells.has(cell_of(m.global_position)) or on_beat)
		if live and not m.introduced:
			var at: Vector2i = CampusRoute.INTRO.get(m.kind, STARTS[m.kind])
			if on_beat:
				at = cell_of(beat[0])
			if route.cells.has(at):
				m.teleport(cell_pos(at.x, at.y))
			m.calm = 6.0 if on_beat else 8.0
			m.introduced = true
			if ready_done and not Autotest.mode == "x":
				AudioDirector.hush(2.6)                            # a new one is about to be out there: the sound drops first
		if not live and m.state == Monster.St.CHASE:
			m.teleport(m.global_position)
		m.visible = live


## Every way out of the courtyard crosses it, so one monster walks a lap round it each act: cross while it is on the
## far side, keep to the planters, crouch and go dark, or wait in the safe corridor to the south.
func _patrol_beat(n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if n >= 4 or not CampusRoute.PATROL_ON[n]:
		return out
	var corners := [Vector2i(19, 15), Vector2i(29, 15), Vector2i(29, 25), Vector2i(19, 25)]
	if n % 2 == 1:
		corners.reverse()
	for c: Vector2i in corners:
		out.append(cell_pos(c.x, c.y))
	return out


# ------------------------------------------------------------------ the way out

func _taken() -> Array:
	if not GameState.s.has("campus_pages"):
		GameState.s["campus_pages"] = []
	var list: Array = GameState.s["campus_pages"]
	for i in list.size():
		list[i] = int(list[i])                          # a loaded save gives floats
	return list


func _pages() -> void:
	for i in PAGES.size():
		var p := cell_pos(PAGES[i].x, PAGES[i].y)
		var it := interactable(self, "page_%d" % i, "Take the register page", p + Vector3(0, 1.0, 0),
				Vector3(0.5, 0.6, 0.5), Color(0.95, 0.9, 0.7), false)
		var sheet := box(it, Vector3.ZERO, Vector3(0.22, 0.3, 0.01), Color(0.9, 0.86, 0.7), false, "Sheet", true)
		sheet.rotation_degrees = Vector3(-8, 25.0 * i, 6)
		it.interacted.connect(func(_id: String) -> void: take_page(i))
		pages.append(it)
		if i in _taken():
			_drop_page(i)
	_exit_gate = interactable(self, "north_gate", "The north gate", cell_pos(24, 2) + Vector3(0, 1.1, -0.9),
			Vector3(1.6, 2.2, 0.15), Color(0.12, 0.13, 0.15), true)
	_exit_gate.interacted.connect(func(_id: String) -> void: try_exit())


func _drop_page(i: int) -> void:
	pages[i].enabled = false
	pages[i].visible = false
	pages[i].position.y = -20.0


func take_page(i: int) -> void:
	if i in _taken():
		return
	_taken().append(i)
	_drop_page(i)
	var main: Node = entity_dir.main
	if main != null and main.get("current_spawn") != null:
		GameState.save_checkpoint("campus", main.current_spawn)      # a page is never lost by quitting
	AudioDirector.play_sfx("paper_pickup")
	var n := _taken().size()
	say("Register page %d of %d." % [n, PAGES_FOR_STORY], 3.0)
	_objective()
	noise_at(player.global_position, "throw")            # they notice
	var done: Array = GameState.s.get("campus_done", [])
	if pieces.active < 0 and PAGE_PIECE.has(i) and not PAGE_PIECE[i] in done.map(func(x) -> int: return int(x)):
		pieces.queue(PAGE_PIECE[i], 1.5)


func try_exit() -> void:
	if escaped or phase == "final":
		return
	if phase != "hunted" or _taken().size() < PAGES_FOR_STORY:
		say("Chained.  Not this way, not yet.", 2.4)
		AudioDirector.play_sfx("mag_lock", -4.0)
		return
	if pieces.active < 0:
		pieces.start(4)


func _escape() -> void:
	if phase == "final":
		var m: Node = entity_dir.main
		escaped = true
		scaring = true
		if m != null and m.get("story") != null:
			m.story.finish_final_run()
		return
	escaped = true
	GameState.clear_checkpoint("hunted")
	scaring = true                                   # freeze the monsters
	player.input_enabled = false
	AudioDirector.stop_music(0.5)
	AudioDirector.play_sfx("chime")
	entity_dir.message("You mark yourself PRESENT and walk out.  C-Block keeps the others.", 6.0)
	var main: Node = entity_dir.main
	if main != null and main.has_method("_go_title"):
		await get_tree().create_timer(6.0).timeout
		if is_inside_tree():
			main._go_title()


# ------------------------------------------------------------------ dread: heartbeat, footsteps, music, grain

## "behind you", "to your left"... for captions, so deaf players get the same information.
func _bearing(p: Vector3) -> String:
	var local := player.camera.global_transform.affine_inverse() * p
	if absf(local.x) > absf(local.z):
		return "to your right" if local.x > 0.0 else "to your left"
	return "behind you" if local.z > 0.0 else "ahead"


func _dread(delta: float) -> void:
	_say_t -= delta
	_beat_t -= delta
	var nearest := 99.0
	for m in monsters:
		if m.visible:
			nearest = minf(nearest, m.distance_to_player())
	if (nearest < 14.0 or player.winded) and _beat_t <= 0.0 and not scaring:
		_beat_t = remap(clampf(nearest, 2.0, 14.0), 2.0, 14.0, 0.45, 1.3)
		AudioDirector.play_sfx("heartbeat", remap(clampf(nearest, 2.0, 14.0), 2.0, 14.0, 2.0, -12.0))


## Only the two nearest are animated; the rest think five times a second.
func _lod() -> void:
	var by := monsters.duplicate()
	by.sort_custom(func(a: Monster, b: Monster) -> bool: return a.distance_to_player() < b.distance_to_player())
	for i in by.size():
		by[i].far = i >= 2 or by[i].distance_to_player() > 30.0


# ------------------------------------------------------------------ monsters

func _spawn_monsters() -> void:
	for kind in STARTS:
		var m := Monster.new()
		add_child(m)
		m.setup(self, kind, 7 + monsters.size())
		m.position = cell_pos(STARTS[kind].x, STARTS[kind].y)
		m.calm = 15.0
		m.caught.connect(_on_caught)
		m.spotted.connect(func(who: Monster) -> void:
			AudioDirector.stinger()
			AudioDirector.play_sfx_at({"warden": "chain", "invigilator": "growl"}.get(who.kind, "roar"), self,
					who.global_position + Vector3(0, 1.4, 0), 8.0)
			say("%s HAS SEEN YOU.  RUN." % str(who.spec.label).to_upper(), 2.0))
		monsters.append(m)


## Jumpscare: it is suddenly in your face, screaming; then ink; then the last safe room.
func _on_caught(m: Monster) -> void:
	if scaring:
		return
	if gear.can_break_free():                             # one struggle
		scaring = true
		player.input_enabled = false                     # held: no walking off
		var out: bool = await gear.struggle()
		if not is_inside_tree():
			return
		scaring = false
		player.input_enabled = true
		if out:
			var away := m.global_position - player.global_position
			away.y = 0.0
			if not monster_path(m.global_position, m.global_position + away.normalized() * 3.0).is_empty():
				m.global_position += away.normalized() * 3.0
			m.stunned = 3.5
			m.calm = 0.0 if m.scripted else 6.0
			say("You tear loose.  RUN.", 2.0)
			return
	lose(m)


## Caught for good: the scare, then the last checkpoint.
func lose(m: Monster) -> void:
	if scaring:
		return
	if pieces.active >= 0:                               # caught during an escape: it replays
		var i := pieces.active
		pieces._clear()
		pieces.failures += 1
		GameState.s["campus_piece"] = i
	catches += 1
	await jumpscare(m)
	scaring = true                                      # stay frozen while the screen fades: one catch only
	var main: Node = entity_dir.main
	if main != null and main.has_method("go"):
		main.go("campus", main.current_spawn)


func jumpscare(m: Monster, ink := true) -> void:
	scaring = true
	if hidden_at >= 0:
		leave_hiding()
	player.input_enabled = false
	player.velocity = Vector3.ZERO
	_torch.visible = true
	var cam := player.camera
	var fwd := -cam.global_transform.basis.z
	fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	player.set_look(atan2(-fwd.x, -fwd.z), 0.0)
	var keep := m.global_transform
	var shown := m.visible
	m.visible = true
	m.pose_lunge()
	m.global_position = player.global_position
	m.face(player.global_position - fwd)
	m.global_position += cam.global_position + fwd * 0.85 - m.head_position()
	AudioDirector.play_sfx("scream", 2.0)
	entity_dir.message("", 0.1)
	var lit := OmniLight3D.new()                        # a flat hard light on the face for the scream
	lit.omni_range = 2.2
	lit.light_energy = 0.9
	lit.light_color = Color(0.86, 0.92, 1.0)
	add_child(lit)
	lit.global_position = cam.global_position + Vector3(0, 0.12, 0) + fwd * 0.2
	var base := m.global_position
	var layer: CanvasLayer = null
	var t := 0.0
	while t < 1.15 and is_inside_tree():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += get_process_delta_time()
		m.global_position = base - fwd * minf(0.3, t * 0.9) + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.05
		cam.h_offset = randf_range(-0.03, 0.03)
		cam.v_offset = randf_range(-0.03, 0.03)
		if ink and t > 0.7 and layer == null:
			layer = _ink()
	cam.h_offset = 0.0
	cam.v_offset = 0.0
	lit.queue_free()
	if not ink:
		m.global_transform = keep
		m.visible = shown
		player.input_enabled = true
	scaring = false


## Register ink flooding the screen.
func _ink() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 5
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float k = 0.0;
float n(vec2 p) { return fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.5); }
float s(vec2 p) { vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(n(p), n(p + vec2(1,0)), f.x), mix(n(p + vec2(0,1)), n(p + vec2(1,1)), f.x), f.y); }
void fragment() {
	float v = s(UV * 6.0) * 0.65 + s(UV * 23.0) * 0.35;
	COLOR = vec4(0.03, 0.0, 0.02, step(v, k * 1.1));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("k", 0.0)
	rect.material = mat
	layer.add_child(rect)
	add_child(layer)
	create_tween().tween_property(mat, "shader_parameter/k", 1.0, 0.4)
	return layer


func _process(delta: float) -> void:
	for f: Dictionary in v2_flicker:
		f["t"] -= delta
		if f["t"] <= 0.0:
			f["on"] = not f["on"] if randf() < 0.6 else true
			f["t"] = randf_range(0.04, 0.25) if not f["on"] else randf_range(0.6, 5.0)
			(f["mat"] as BaseMaterial3D).emission_energy_multiplier = f["base"] if f["on"] else f["base"] * 0.05
	if player == null or _torch == null:
		return
	var cam := player.camera
	_torch.global_transform = cam.global_transform.translated_local(Vector3(0.2, -0.2, 0.0))
	_torch.light_energy = (7.0 if gear.battery > 20.0 else 2.0 + randf() * 3.0) if gear.torch_on and hidden_at < 0 else 0.0
	_dread(delta)
	_anim_budget_t -= delta
	if _anim_budget_t <= 0.0:                          # at most two animated characters at a time: the two nearest
		_anim_budget_t = 0.25
		var vis: Array[Monster] = []
		for m in monsters:
			if m.visible:
				vis.append(m)
		vis.sort_custom(func(a: Monster, b: Monster) -> bool: return a.distance_to_player() < b.distance_to_player())
		animated = vis.slice(0, 2)
	_pool_t -= delta
	if _pool_t <= 0.0:
		_pool_t = 0.3
		var here := player.global_position
		_lamp_spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(here) < b.distance_squared_to(here))
		for i in mini(POOL, _lamp_spots.size()):
			_pool[i].global_position = _lamp_spots[i] - Vector3(0, 0.3, 0)
	if halted():
		return
	_aim_t -= delta
	if _aim_t <= 0.0:
		_aim_t = 0.5
		_objective()
	_noise_t -= delta
	if _noise_t <= 0.0:
		_noise_t = 0.3
		var n := player.noise()
		if n != "":
			noise_at(player.global_position, n)
	_lod_t -= delta
	if _lod_t <= 0.0:
		_lod_t = 0.4
		_lod()
	if hidden_at >= 0:
		searched_by(monster("warden"))
