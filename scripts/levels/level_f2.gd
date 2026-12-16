extends Level
class_name LevelF2
## The forbidden second floor (DESIGN_V2 §3 F2, Ch3): the 1990s version of the first floor - peeling green paint,
## dim warm tubes, slow fans, an old blackboard and a CRT TV in the corridor. Classrooms 201-204, a lift lobby.
##   201  Note 01 taped to the door, unfolded (T18: its reverse can be read at last)
##   202  chairs set for the old night session; the attendance sheet: 4 names + one blank row
##   203  the projector shows CCTV of the first-floor corridor - and you, walking it (T19, foreshadowing)
##   204  Kavin's ID card (T20, evidence)
##   lift      one-way shortcut down to the first floor
##   stair ↓   straight down to the basement (T21)
## Metres, north = -Z. Corridor x -1.6..1.6, z 0..-32. Rooms (west) x -9.6..-1.6. Lift lobby z -32..-37.

const H := 3.4
const OLD := Color(1.0, 0.86, 0.68)
const ROOMS := {"201": [-0.5, -7.5], "202": [-8.0, -15.5], "203": [-16.0, -23.5], "204": [-24.0, -31.5]}

var cctv_vp: SubViewport
var cctv_figure: Node3D
var _cctv_t := 0.0


func _init() -> void:
	level_id = "f2"


func build() -> void:
	spawns = {"from_stair": [Vector3(0, 0.05, -1.2), 0.0], "from_b1": [Vector3(1.0, 0.05, -34.6), PI]}
	_corridor()
	for r: String in ROOMS:
		_room(r)
	_room202()
	_room203()
	_room204()
	_lift_lobby()


func after_bake() -> void:
	apply_state()


func apply_state() -> void:
	set_interactable("kavin_id", not GameState.s.evidence.kavin, "Kavin's ID card")
	var taken: bool = GameState.s.note_01_back_read and GameState.has_item("note_01")
	set_interactable("note_01_door", not taken, "Note taped to door 201")
	var dn := find_child("Note01Door", true, false) as Node3D
	if dn != null:
		dn.visible = not taken
	var card := find_child("KavinCard", true, false) as Node3D
	if card != null:
		card.visible = not GameState.s.evidence.kavin


func _process(delta: float) -> void:
	if player != null:
		for r: String in ["202", "203", "204"]:
			_auto_door(r, Vector3(-1.6, 0, float(ROOMS[r][0]) - 1.0))
	if cctv_figure == null:
		return
	_cctv_t += delta
	var z := -2.0 - fposmod(_cctv_t * 1.1, 26.0)
	cctv_figure.position = Vector3(0.2, 0, z)
	var watch := player != null and player.global_position.z < -15.0 and player.global_position.z > -24.0 \
			and player.global_position.x < -1.6
	cctv_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if watch else SubViewport.UPDATE_DISABLED


func _auto_door(id: String, at: Vector3) -> void:
	if not doors.has(id):
		return
	var d := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
	if not door_is_open(id) and d < 2.2:
		set_door(id, true)
	elif door_is_open(id) and d > 3.6:
		set_door(id, false)


func _corridor() -> void:
	var n := node(self, "Corridor")
	kit.room_slabs(n, -1.6, 0, 1.6, -32, "floor_old", "ceiling_old", H)
	kit.wall_x(n, 0.0, -1.6, 1.6, [[0.0, 1.2]], "wall_old", H)
	kit.shell_box(n, Vector3(0, 1.15, 0.03), Vector3(1.2, 2.3, 0.06), "door_green", true)
	text(n, "STAIR A", Vector3(0, 2.5, -0.06), 0.0, 34, Color(0.85, 0.82, 0.7))
	interactable(n, "stair_a", "Stair A", Vector3(0, 1.2, -0.15), Vector3(1.2, 2.3, 0.3))
	var gaps := []
	for r: String in ROOMS:
		gaps.append([ROOMS[r][0] - 1.0, 1.1])
	kit.wall_z(n, -1.6, 0.0, -32.0, gaps, "wall_old", H)
	var wins := []
	for z in [-4.0, -11.0, -18.0, -25.0]:
		wins.append([z, 1.4, 2.1])
	kit.wall_z(n, 1.6, 0.0, -32.0, wins, "wall_old", H)
	for z in [-4.0, -11.0, -18.0, -25.0]:
		kit.shell_box(n, Vector3(1.6, 0.475, z), Vector3(0.2, 0.95, 1.4), "wall_old", true, "sides")
		night_window(n, Vector3(1.62, 1.525, z), -90.0, 1.4, 1.15)
	# old black chalkboard + notices on the corridor wall, a CRT TV on a bracket, slow fans
	kit.shell_box(n, Vector3(1.46, 1.7, -14.5), Vector3(0.04, 1.1, 2.4), "dark", false)
	text(n, "NIGHT SESSION\nROLL CALL  11:40 PM\nSIGN OUT AT THE GATE", Vector3(1.43, 1.75, -14.5), -90.0, 34,
			Color(0.82, 0.84, 0.8), hand, 0.004)
	var tv := node(n, "CRT", Vector3(1.2, 2.35, -21.5), -90.0)
	box(tv, Vector3(0, 0, 0), Vector3(0.6, 0.48, 0.5), Color(0.18, 0.16, 0.13))
	box(tv, Vector3(0, 0.0, 0.252), Vector3(0.46, 0.36, 0.01), Color(0.55, 0.62, 0.6), false, "Screen", true)
	box(tv, Vector3(0, -0.34, -0.1), Vector3(0.08, 0.22, 0.08), Color(0.1, 0.1, 0.1))
	notice_board(n, Vector3(1.48, 1.6, -7.5), -90.0, 1.4, ["1994\nNIGHT SESSION\nLIST", "ATTENDANCE\nIS\nCOMPULSORY"])
	for z in [-8.0, -20.0, -30.0]:
		kit.fan(n, 0.0, z, H, 1.6)
	for z in [-3.0, -12.0, -21.0, -29.0]:
		kit.add_lamp(n, Vector3(0.3, H - 0.28, z), 0.55, 7.0, OLD)
	wall_clock(n, Vector3(-1.48, 2.6, -16.0), 90.0, 11, 40, 1.2)
	# The east window has been leaking since the nineties; the run reaches the dado.
	damp_decal(self, Vector3(1.575, 2.05, -10.7), Vector3(0, -PI / 2, 0), Vector2(1.05, 1.9), 0.9)


func _room(r: String) -> void:
	var z0: float = ROOMS[r][0]
	var z1: float = ROOMS[r][1]
	var n := node(self, "Room" + r)
	kit.room_slabs(n, -9.6, z0, -1.6, z1, "floor_old", "ceiling_old", H)
	kit.wall_z(n, -9.6, z0, z1, [], "wall_old", H)
	kit.wall_x(n, z0, -9.6, -1.6, [], "wall_old", H)
	kit.wall_x(n, z1, -9.6, -1.6, [], "wall_old", H)
	var dz := z0 - 1.0
	var pl := node(n, "Plate", Vector3(-1.48, 2.5, dz), 90.0)
	kit.shell_box(pl, Vector3(0, 0, -0.01), Vector3(0.55, 0.26, 0.03), "dark", false)
	text(pl, r, Vector3(0, 0, 0.01), 0.0, 30, Color(0.85, 0.82, 0.7), null, 0.0035)
	kit.shell_box(n, Vector3(-9.46, 1.65, (z0 + z1) / 2.0), Vector3(0.04, 1.2, 3.0), "dark", false)
	if r == "201":
		# locked, with Note 01 taped to the door - unfolded
		kit.shell_box(n, Vector3(-1.62, 1.15, dz), Vector3(0.06, 2.3, 1.1), "door", true)
		var note := node(n, "Note01Door", Vector3(-1.56, 1.5, dz), 90.0)
		note.rotation_degrees.z = -3.0
		kit.shell_box(note, Vector3.ZERO, Vector3(0.22, 0.3, 0.004), "paper", false)
		text(note, "DO NOT GO TO\nTHE SECOND FLOOR.", Vector3(0, 0.02, 0.004), 0.0, 18, Color(0.45, 0.06, 0.06), hand, 0.0022, 90.0)
		box(note, Vector3(0, 0.15, 0.005), Vector3(0.08, 0.02, 0.002), Color(0.85, 0.8, 0.6))
		interactable(n, "note_01_door", "Note taped to door 201", Vector3(-1.5, 1.5, dz), Vector3(0.2, 0.4, 0.4))
		interactable(n, "door_201", "Room 201 (locked)", Vector3(-1.5, 1.0, dz - 0.35), Vector3(0.2, 1.4, 0.35))
	else:
		swing_door(n, r, Vector3(-1.6, 0, dz + 0.55), 1.1, true, "door")
	kit.add_lamp(n, Vector3(-5.6, H - 0.28, (z0 + z1) / 2.0), 0.5, 7.0, OLD, "", 90.0)
	volume(n, "room" + r, Vector3(-5.6, 1.5, (z0 + z1) / 2.0), Vector3(7.8, 3, absf(z1 - z0) - 0.2))


func _room202() -> void:
	var n := get_node("Room202")
	# chairs in a half circle for the old night session, a table with the attendance sheet
	kit.shell_box(n, Vector3(-7.5, 0.38, -11.75), Vector3(1.6, 0.76, 0.8), "wood", true, "all", "Table202")
	for i in 5:
		var a := deg_to_rad(-60.0 + i * 30.0)
		kit.prop(n, "plastic_monobloc_chair_01", Vector3(-7.5 + cos(a) * 2.4, 0, -11.75 + sin(a) * 2.4), rad_to_deg(-a) - 90.0)
	kit.shell_box(n, Vector3(-7.5, 0.77, -11.75), Vector3(0.3, 0.005, 0.4), "paper", false, "all", "Sheet202")
	interactable(n, "sheet_202", "Attendance sheet", Vector3(-7.5, 0.8, -11.75), Vector3(0.5, 0.2, 0.5))


func _room203() -> void:
	var n := get_node("Room203")
	for i in 3:
		kit.prop(n, "bench_desk", Vector3(-5.0 + i * 1.2, 0, -18.4), -90.0, 1.0, true)
	# projector screen (west wall) showing CCTV of the first-floor corridor
	cctv_vp = SubViewport.new()
	cctv_vp.size = Vector2i(320, 200)
	cctv_vp.own_world_3d = true
	cctv_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	n.add_child(cctv_vp)
	var w := Node3D.new()
	cctv_vp.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.05, 0.05)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	w.add_child(env)
	for spec: Array in [[Vector3(0, -0.1, -15), Vector3(3.2, 0.2, 30), Color(0.5, 0.5, 0.5)],
			[Vector3(-1.7, 1.5, -15), Vector3(0.2, 3, 30), Color(0.62, 0.62, 0.6)],
			[Vector3(1.7, 1.5, -15), Vector3(0.2, 3, 30), Color(0.7, 0.7, 0.68)],
			[Vector3(0, 3.1, -15), Vector3(3.2, 0.2, 30), Color(0.8, 0.8, 0.8)]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[1]
		mi.mesh = bm
		mi.position = spec[0]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = spec[2]
		mi.material_override = m
		w.add_child(mi)
	cctv_figure = (load("res://assets/models/figure_stand.glb") as PackedScene).instantiate()
	cctv_figure.rotation_degrees.y = 180.0
	w.add_child(cctv_figure)
	var cam := Camera3D.new()
	cam.position = Vector3(1.2, 2.8, 0.5)
	cam.fov = 70.0
	w.add_child(cam)
	cam.current = true                      # the projector's own world needs its own active camera
	cam.look_at(Vector3(0, 0.8, -10), Vector3.UP)
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 1.6)
	screen.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/cctv.gdshader")
	sm.set_shader_parameter("feed", cctv_vp.get_texture())
	screen.material_override = sm
	screen.position = Vector3(-9.38, 1.75, -19.75)     # in front of the room's chalkboard (x -9.44)
	screen.rotation_degrees.y = 90.0
	screen.name = "ProjectorScreen"
	n.add_child(screen)
	text(n, "CAM 03 · F1 CORRIDOR · 23:41", Vector3(-9.36, 2.45, -19.75), 90.0, 22, Color(0.9, 0.9, 0.85), null, 0.0035)
	box(n, Vector3(-4.0, 2.9, -19.75), Vector3(0.4, 0.15, 0.3), Color(0.2, 0.2, 0.22), false, "Projector")
	interactable(n, "screen_203", "Projector screen", Vector3(-9.3, 1.75, -19.75), Vector3(0.3, 1.6, 2.6))


func _room204() -> void:
	var n := get_node("Room204")
	kit.shell_box(n, Vector3(-6.5, 0.38, -27.75), Vector3(1.4, 0.76, 0.7), "wood", true, "all", "Desk204")
	var card := node(n, "KavinCard", Vector3(-6.4, 0.77, -27.7))
	card.rotation_degrees.y = 20.0
	box(card, Vector3.ZERO, Vector3(0.09, 0.005, 0.055), Color(0.75, 0.85, 0.95))
	box(card, Vector3(-0.025, 0.003, 0.0), Vector3(0.025, 0.002, 0.03), Color(0.3, 0.25, 0.2))
	interactable(n, "kavin_id", "Kavin's ID card", Vector3(-6.4, 0.82, -27.7), Vector3(0.35, 0.2, 0.35))
	kit.prop(n, "bag_red", Vector3(-7.4, 0, -28.4), 30.0)


func _lift_lobby() -> void:
	var n := node(self, "LiftLobby")
	kit.room_slabs(n, -3.0, -32.0, 3.0, -37.0, "floor_old", "ceiling_old", H)
	kit.wall_x(n, -37.0, -3.0, 3.0, [[0.0, 1.7, 2.4]], "wall_old", H)
	kit.wall_z(n, -3.0, -32.0, -37.0, [], "wall_old", H)
	kit.wall_z(n, 3.0, -32.0, -37.0, [[-34.6, 1.1]], "wall_old", H)
	kit.wall_x(n, -32.0, -3.0, -1.6, [], "wall_old", H)
	kit.wall_x(n, -32.0, 1.6, 3.0, [], "wall_old", H)
	for x in [-0.42, 0.42]:
		kit.shell_box(n, Vector3(x, 1.2, -36.93), Vector3(0.82, 2.4, 0.06), "steel", true)
	text(n, "LIFT  ↓", Vector3(0, 2.6, -36.86), 0.0, 40, Color(0.85, 0.82, 0.7))
	interactable(n, "lift_f2", "Lift (down)", Vector3(0, 1.2, -36.75), Vector3(1.7, 2.4, 0.3))
	kit.shell_box(n, Vector3(2.97, 1.15, -34.6), Vector3(0.06, 2.3, 1.1), "door_green", true)
	text(n, "STAIR  ↓", Vector3(2.92, 2.5, -34.6), -90.0, 34, Color(0.85, 0.82, 0.7))
	interactable(n, "stair_down_f2", "Stair down", Vector3(2.85, 1.2, -34.6), Vector3(0.3, 2.3, 1.1))
	kit.add_lamp(n, Vector3(0, H - 0.28, -34.5), 0.5, 6.0, OLD)
