extends Level
class_name LevelF1
## The real first floor (DESIGN_V2 §3 F1): the Long Corridor (24 m) · Classroom 101 · Classroom 102 · Library annex ·
## Computer lab (locked) · HOD cabin (locked) · Washroom with mirror · Water cooler · Lift.
## Used in Ch1 (corridor_mode "normal": only 101 open) and after the loop (corridor_mode "real": 102 / library /
## washroom open - T11..T14).
##
## Metres, north = -Z. Corridor x -1.6..1.6, z 0..-24 (Stair A door in the south wall, lift in the north wall).
## (Shortened from 40 m: the library annex moved across to the east side.)
## West rooms x -11.6..-1.6: 101 z -1.5..-11.5, 102 z -12.5..-22.5.
## East: library annex x 1.6..11.6 z -1.5..-10.5 (door z -2.5), water cooler z -11.5, washroom x 1.6..6 z -12.5..-18.5
## (door z -13.5), locked HOD (door z -20.0) and computer lab (door z -22.6).

const H := 3.2
const MIRROR_X := 5.88

var register_book: Interactable
var room101_clock: Node3D
var extra_bench: Node3D
var cooler_stream: MeshInstance3D
var mirror_vp: SubViewport
var mirror_cam: Camera3D
var avatar: Node3D
var mirror_delay := 0.0             # seconds the reflection lags (0.7 during the T14 moment)
var _history: Array = []            # [msec, Transform3D] of the player, for the late reflection
var note01: Interactable
var silhouettes: Node3D
var invigilator_figure: Node3D
var rollcaller_figure: Node3D


func _init() -> void:
	level_id = "f1"


func build() -> void:
	spawns = {
		"from_stair": [Vector3(0, 0.05, -1.2), 0.0],
		"loop_exit": [Vector3(0, 0.05, -1.2), 0.0],
		"room101": [Vector3(-3.2, 0.05, -6.5), PI / 2.0],
		"room101_ch5": [Vector3(-3.2, 0.05, -6.5), PI / 2.0],
		"from_lift": [Vector3(0, 0.05, -22.2), PI],
	}
	_corridor()
	_room101()
	_room102()
	_library()
	_east_side()
	_washroom()


func after_bake() -> void:
	apply_state()


func apply_state() -> void:
	var real: bool = GameState.s.corridor_mode == "real"
	set_interactable("door_102", not real, "Classroom 102 (locked)")
	set_interactable("door_lib", not real, "Library annex (locked)")
	set_interactable("door_wc", not real, "Washroom (locked)")
	for id in ["102", "lib", "wc"]:
		if doors.has(id):
			(doors[id]["body"] as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED if real else Node.PROCESS_MODE_INHERIT
	if note01 != null:
		var show: bool = not GameState.has_item("note_01") and not GameState.s.note_01_front_read and GameState.s.corridor_mode == "normal"
		note01.visible = show
		note01.enabled = show
	set_interactable("register", true, "Open the class register")
	if room101_clock != null:
		set_clock(room101_clock, 11, 40 if String(GameState.s.time).begins_with("11:40") else 38, 0.0)
	if extra_bench != null:
		extra_bench.visible = real
	set_interactable("note_04", real and not GameState.has_item("note_04"), "Pick up the note on the bench")
	set_interactable("returned_book", real and not GameState.s.evidence.priya, "Returned book")
	kit.set_layer_level(2, 0.22 if real else 0.0)       # 102's own lights: very dim
	if silhouettes != null:
		silhouettes.visible = bool(GameState.s.rollcall_active)
	if invigilator_figure != null:
		invigilator_figure.visible = bool(GameState.s.rollcall_active)
	if rollcaller_figure != null:
		rollcaller_figure.visible = bool(GameState.s.rollcall_active)


func _process(delta: float) -> void:
	if player == null:
		return
	# auto doors (101 front door; 102 / library / washroom once open)
	_auto_door("101", Vector3(-1.6, 0, -2.5), true)
	if GameState.s.corridor_mode == "real":
		_auto_door("102", Vector3(-1.6, 0, -13.5), true)
		_auto_door("lib", Vector3(1.6, 0, -2.5), true)
		_auto_door("wc", Vector3(1.6, 0, -13.5), true)
	_update_mirror()


func _auto_door(id: String, at: Vector3, allowed: bool) -> void:
	if not doors.has(id) or not allowed:
		return
	var d := Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
	if not door_is_open(id) and d < 2.2:
		set_door(id, true)
	elif door_is_open(id) and d > 3.6:
		set_door(id, false)


# ------------------------------------------------------------------ corridor

func _corridor() -> void:
	var n := node(self, "Corridor")
	kit.room_slabs(n, -1.6, 0, 1.6, -24, "floor", "ceiling", H)
	# south wall with the Stair A door
	kit.wall_x(n, 0.0, -1.6, 1.6, [[0.0, 1.2]], "wall", H)
	kit.shell_box(n, Vector3(0, 1.15, 0.03), Vector3(1.2, 2.3, 0.06), "door_green", true)
	text(n, "STAIR A", Vector3(0, 2.5, -0.06), 0.0, 36, Color(0.95, 0.93, 0.85))
	kit.prop(n, "exit_sign", Vector3(0, 2.86, -0.10), 180.0, 1.0, false, "ExitSignA")
	# corridor services: ventilation and the fire hose cabinet
	kit.prop(n, "vent_grille", Vector3(-1.47, 2.3, -5.6), 90.0, 1.2, false, "CorridorVentW")
	kit.prop(n, "vent_grille", Vector3(1.47, 2.3, -17.4), -90.0, 1.2, false, "CorridorVentE")
	kit.prop(n, "fire_hose", Vector3(1.47, 1.32, -6.4), -90.0, 1.0, false, "CorridorHose")
	interactable(n, "stair_a", "Stair A", Vector3(0, 1.2, -0.15), Vector3(1.2, 2.3, 0.3))
	kit.wall_x(n, -24.0, -1.6, 1.6, [[0.0, 1.7, 2.4]], "wall", H)
	# west wall: doors of 101 (front + back), 102
	kit.wall_z(n, -1.6, 0.0, -24.0, [[-2.5, 1.1], [-10.5, 1.1], [-13.5, 1.1]], "wall", H)
	# east wall: library annex, washroom, HOD, computer lab
	kit.wall_z(n, 1.6, 0.0, -24.0, [[-2.5, 1.1], [-13.5, 1.1], [-20.0, 1.1], [-22.6, 1.1]], "wall", H)
	swing_door(n, "101", Vector3(-1.6, 0, -1.95), 1.1, true, "door")
	_plate(n, "101", Vector3(-1.48, 2.48, -2.5), 90.0)
	kit.shell_box(n, Vector3(-1.62, 1.15, -10.5), Vector3(0.06, 2.3, 1.1), "door", true)
	interactable(n, "door_101b", "Back door of 101 (locked)", Vector3(-1.5, 1.2, -10.5), Vector3(0.3, 2.3, 1.1))
	swing_door(n, "102", Vector3(-1.6, 0, -12.95), 1.1, true, "door")
	_plate(n, "102", Vector3(-1.48, 2.48, -13.5), 90.0)
	interactable(n, "door_102", "Classroom 102 (locked)", Vector3(-1.5, 1.2, -13.5), Vector3(0.3, 2.3, 1.1))
	swing_door(n, "lib", Vector3(1.6, 0, -1.95), 1.1, true, "door")
	doors["lib"]["angle"] = -95.0
	_plate(n, "LIBRARY\nANNEX", Vector3(1.48, 2.48, -2.5), -90.0)
	interactable(n, "door_lib", "Library annex (locked)", Vector3(1.5, 1.2, -2.5), Vector3(0.3, 2.3, 1.1))
	kit.shell_box(n, Vector3(1.62, 1.15, -22.6), Vector3(0.06, 2.3, 1.1), "door", true)
	_plate(n, "COMPUTER\nLAB", Vector3(1.48, 2.48, -22.6), -90.0)
	interactable(n, "door_lab", "Computer lab (locked)", Vector3(1.5, 1.2, -22.6), Vector3(0.3, 2.3, 1.1))
	kit.shell_box(n, Vector3(1.62, 1.15, -20.0), Vector3(0.06, 2.3, 1.1), "door", true)
	_plate(n, "HOD", Vector3(1.48, 2.48, -20.0), -90.0)
	interactable(n, "door_hod", "HOD cabin (locked)", Vector3(1.5, 1.2, -20.0), Vector3(0.3, 2.3, 1.1))
	swing_door(n, "wc", Vector3(1.6, 0, -12.95), 1.1, true, "door")
	doors["wc"]["angle"] = -95.0
	_plate(n, "WASHROOM", Vector3(1.48, 2.48, -13.5), -90.0)
	interactable(n, "door_wc", "Washroom (locked)", Vector3(1.5, 1.2, -13.5), Vector3(0.3, 2.3, 1.1))
	# lift at the north end
	for x in [-0.42, 0.42]:
		kit.shell_box(n, Vector3(x, 1.2, -23.92), Vector3(0.82, 2.4, 0.06), "steel", true)
	text(n, "LIFT", Vector3(0, 2.6, -23.86), 0.0, 40, Color(0.9, 0.88, 0.8))
	interactable(n, "lift_f1", "Lift", Vector3(0, 1.2, -23.75), Vector3(1.7, 2.4, 0.3))
	# dressing
	notice_board(n, Vector3(1.48, 1.6, -7.0), -90.0, 1.6, ["FIRE DRILL\nTHURSDAY", "SILENCE IN\nCORRIDORS", "ATTENDANCE IS\nCOMPULSORY"])
	kit.prop(n, "water_cooler", Vector3(1.25, 0, -11.5), -90.0, 1.0, true)
	cooler_stream = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012
	cm.bottom_radius = 0.016
	cm.height = 0.28
	cooler_stream.mesh = cm
	cooler_stream.position = Vector3(0.91, 0.82, -11.5)
	cooler_stream.material_override = _mat(Color(0.45, 0.12, 0.05, 0.9))
	cooler_stream.visible = false
	n.add_child(cooler_stream)
	volume(n, "near_cooler", Vector3(0, 1.5, -11.5), Vector3(3.0, 3, 2.4))
	kit.prop(n, "fire_buckets", Vector3(-1.48, 0, -23.2), 90.0)
	kit.prop(n, "korean_fire_extinguisher_01", Vector3(1.4, 0, -19.0), -90.0)
	kit.prop(n, "security_camera_02", Vector3(1.4, 2.95, -0.6), 135.0)
	wall_clock(n, Vector3(-1.48, 2.6, -18.0), 90.0, 11, 40, 1.2)
	# R2 dressing: waiting bench, bin, a second notice board, an EXIT sign over the stairs
	kit.prop(n, "bench_desk", Vector3(1.28, 0, -5.2), -90.0, 1.0, true, "CorridorBench")
	box(n, Vector3(-1.4, 0.3, -15.2), Vector3(0.34, 0.6, 0.34), Color(0.22, 0.3, 0.24), true, "CorridorBin")
	notice_board(n, Vector3(-1.48, 1.6, -8.4), 90.0, 1.5, ["LIBRARY\nTIMINGS", "LOST &\nFOUND", "NO MOBILE\nPHONES"])
	text(n, "EXIT", Vector3(0, 2.62, -0.08), 0.0, 30, Color(0.35, 0.9, 0.55), null, 0.004)
	# Three working tubes and one dead fitting: pools of light with a dark stretch by the
	# library door, so the corridor has rhythm instead of an even wash.
	for z in [-3.5, -16.5, -22.0]:
		kit.add_lamp(n, Vector3(0, H - 0.28, z), 1.0, 7.5, TUBE)
	kit.dead_fixture(n, Vector3(0, H - 0.12, -10.0))
	# Note 01 lies folded on the floor near the top of the stairs (Ch1)
	note01 = interactable(n, "note_01", "Pick up the folded note", Vector3(0.45, 0.02, -4.2), Vector3(0.3, 0.04, 0.22),
			C_PAPER, true, "Note01")
	note01.rotation.y = 0.5
	volume(n, "corridor", Vector3(0, 1.5, -12), Vector3(3.2, 3, 24))


func _plate(parent: Node, s: String, pos: Vector3, rot: float) -> void:
	var pl := node(parent, "Plate", pos, rot)
	kit.shell_box(pl, Vector3(0, 0, -0.01), Vector3(0.55, 0.26, 0.03), "dark", false)
	text(pl, s, Vector3(0, 0, 0.01), 0.0, 30 if s.length() < 5 else 18, Color(0.95, 0.93, 0.85), null, 0.0035)


# ------------------------------------------------------------------ classroom 101 (students face west)

func _room101() -> void:
	var n := node(self, "Classroom101")
	kit.room_slabs(n, -11.6, -1.5, -1.6, -11.5, "floor", "ceiling", H)
	kit.wall_z(n, -11.6, -1.5, -11.5, [], "wall", H)
	kit.wall_x(n, -1.5, -11.6, -1.6, [], "wall", H)
	kit.wall_x(n, -11.5, -11.6, -1.6, [], "wall", H)
	kit.shell_box(n, Vector3(-11.46, 1.65, -6.5), Vector3(0.05, 1.5, 4.2), "wood", false)
	kit.shell_box(n, Vector3(-11.42, 1.65, -6.5), Vector3(0.04, 1.32, 4.0), "chalkboard", false, "all", "Blackboard")
	text(n, "26/11/2026                II B.Sc. - B\n\nPRACTICAL RECORD - SUBMIT BY 9 AM\nATTENDANCE IS MANDATORY",
			Vector3(-11.39, 1.75, -6.5), 90.0, 40, Color(0.88, 0.9, 0.88), hand, 0.004)
	kit.shell_box(n, Vector3(-11.35, 0.92, -6.5), Vector3(0.12, 0.03, 4.0), "wood", false)
	kit.shell_box(n, Vector3(-10.4, 0.08, -6.5), Vector3(2.2, 0.16, 9.6), "wood_light", true, "top", "Platform")
	var table := kit.prop(n, "painted_wooden_table", Vector3(-10.1, 0.16, -6.5), 90.0, 0.8, true, "TeacherDesk")
	var top := kit.inner_aabb(table).end.y * 0.8 + 0.16
	kit.prop(n, "plastic_monobloc_chair_01", Vector3(-11.02, 0.16, -5.62), 0.0)
	box(n, Vector3(-10.05, top + 0.03, -6.5), Vector3(0.32, 0.06, 0.42), Color(0.45, 0.08, 0.08), false, "RegisterBook")
	register_book = interactable(n, "register", "Open the class register", Vector3(-10.05, top + 0.05, -6.5),
			Vector3(0.45, 0.2, 0.55))
	for r in 6:
		for c in 2:
			var x := -8.7 + 1.0 * r
			var z := -4.1 if c == 0 else -8.9
			kit.prop(n, "bench_desk", Vector3(x, 0.0, z), -90.0, 1.0, true, "Desk_%d_%d" % [r, c])
	for z in [-3.0, -10.0]:
		night_window(n, Vector3(-11.48, 1.7, z), 90.0, 1.2, 1.3)
	kit.fan(n, -7.0, -4.2, H)
	kit.fan(n, -7.0, -8.8, H)
	kit.fan(n, -3.5, -4.2, H)
	kit.fan(n, -3.5, -8.8, H)
	room101_clock = wall_clock(n, Vector3(-6.0, 2.55, -1.62), 180.0, 11, 38)
	# R2 dressing: a bookshelf, books on the teacher's desk, a bin and a wall chart
	kit.prop(n, "wooden_bookshelf_worn", Vector3(-11.05, 0, -10.4), 90.0, 1.0, true, "ClassShelf")
	kit.prop(n, "book_encyclopedia_set_01", Vector3(-10.05, top + 0.06, -7.0), 90.0, 0.7)
	box(n, Vector3(-1.95, 0.3, -10.9), Vector3(0.34, 0.6, 0.34), Color(0.24, 0.3, 0.26), true, "ClassBin")
	notice_board(n, Vector3(-3.2, 1.7, -1.62), 180.0, 1.7, ["PRACTICAL\nRECORD\n9 AM", "II B.Sc - B\nSEATING", "INTERNAL\nMARKS"])
	kit.add_lamp(n, Vector3(-3.5, H - 0.28, -6.5), 1.25, 8.0, TUBE, "", 90.0)
	kit.add_lamp(n, Vector3(-7.0, H - 0.28, -6.5), 1.2, 8.0, TUBE, "", 90.0, true, true)
	kit.add_lamp(n, Vector3(-10.2, H - 0.28, -6.5), 1.15, 7.0, TUBE, "", 90.0)
	# Chapter 5: the faint silhouettes that fill the benches at roll call (hidden until then)
	silhouettes = node(n, "Silhouettes")
	for r in 4:
		for c in 2:
			var sx := -8.5 + 1.15 * r
			var sz := -4.25 if c == 0 else -8.75
			if r < 3:
				# production seated students in the foreground rows
				kit.prop(silhouettes, "char_student_sit", Vector3(sx, 0.0, sz), 90.0, 0.97, false)
			else:
				box(silhouettes, Vector3(sx, 0.66, sz), Vector3(0.36, 0.62, 0.28),
						Color(0.012, 0.012, 0.016), false)
				box(silhouettes, Vector3(sx, 1.12, sz), Vector3(0.21, 0.22, 0.21),
						Color(0.018, 0.018, 0.022), false)
	silhouettes.visible = false
	invigilator_figure = node(n, "Invigilator", Vector3(-10.9, 0.16, -9.7), -90.0)
	var inv := kit.prop(invigilator_figure, "char_invigilator", Vector3.ZERO, 0.0, 1.0, false, "InvigilatorBody")
	kit.live(inv, "watch", 0.5, player)
	invigilator_figure.visible = false
	rollcaller_figure = node(n, "RollCaller", Vector3(-10.55, 0.16, -6.5), 90.0)
	var rc := kit.prop(rollcaller_figure, "char_rollcaller", Vector3.ZERO, 0.0, 1.0, false, "RollCallerBody")
	var rcv := RollCallerVisual.new()
	rcv.figure = rc
	rcv.player = player
	rc.add_child(rcv)
	rollcaller_figure.visible = false
	volume(n, "room101", Vector3(-6.6, 1.5, -6.5), Vector3(9.8, 3, 9.8))


# ------------------------------------------------------------------ classroom 102 (T12: one bench too many)

func _room102() -> void:
	var n := node(self, "Classroom102")
	kit.room_slabs(n, -11.6, -12.5, -1.6, -22.5, "floor", "ceiling", H)
	kit.wall_z(n, -11.6, -12.5, -22.5, [], "wall", H)
	kit.wall_x(n, -22.5, -11.6, -1.6, [], "wall", H)
	kit.wall_x(n, -12.5, -11.6, -1.6, [], "wall", H)
	kit.shell_box(n, Vector3(-11.42, 1.65, -17.5), Vector3(0.04, 1.32, 4.0), "chalkboard", false)
	text(n, "STRENGTH : 60\nII B.Sc. - A", Vector3(-11.39, 1.8, -17.5), 90.0, 44, Color(0.88, 0.9, 0.88), hand, 0.004)
	# 20 benches (3 seats each = 60), neatly in rows
	var placed := 0
	for r in 7:
		for c in 3:
			if placed >= 20:
				break
			var x := -9.4 + 1.0 * r  # back row edge at x -2.72: 1 m aisle by the door (player is 0.64 m wide)
			var z := -15.0 - 2.6 * c
			kit.prop(n, "bench_desk", Vector3(x, 0.0, z), -90.0, 1.0, true)
			placed += 1
	# ...and one more, in front of the board, facing the class (the 61st seat-set)
	extra_bench = kit.prop(n, "bench_desk", Vector3(-10.3, 0.0, -17.5), 90.0, 1.0, true, "ExtraBench")
	interactable(n, "note_04", "Pick up the note on the bench", Vector3(-10.25, 0.82, -17.3), Vector3(0.3, 0.1, 0.3),
			C_PAPER, true, "Note04")
	kit.add_lamp(n, Vector3(-6.6, H - 0.28, -17.5), 0.9, 8.0, TUBE, "", 90.0)
	kit.set_lamp_layer(kit.lamps[-1], 2)
	volume(n, "room102", Vector3(-6.6, 1.5, -17.5), Vector3(9.8, 3, 9.8))


# ------------------------------------------------------------------ library annex (T13: Priya's library card)

func _library() -> void:
	var n := node(self, "Library")
	# east side, opposite 101 (it used to be the third room on the west side of the 40 m corridor)
	kit.room_slabs(n, 1.6, -1.5, 11.6, -10.5, "floor", "ceiling", H)
	kit.wall_z(n, 11.6, -1.5, -10.5, [], "wall_cream", H)
	kit.wall_x(n, -10.5, 1.6, 11.6, [], "wall_cream", H)
	kit.wall_x(n, -1.5, 1.6, 11.6, [], "wall_cream", H)
	for i in 4:
		kit.prop(n, "wooden_bookshelf_worn", Vector3(11.2, 0, -3.2 - i * 2.2), -90.0, 1.0, true)
		kit.prop(n, "book_encyclopedia_set_01", Vector3(11.1, 1.05, -3.2 - i * 2.2), -90.0, 1.0)
	for i in 2:
		kit.shell_box(n, Vector3(6.5, 0.38, -4.5 - i * 3.0), Vector3(2.6, 0.76, 1.0), "wood_light", true, "all")
		for k in 3:
			kit.prop(n, "plastic_monobloc_chair_01", Vector3(7.3 - k * 0.8, 0, -5.3 - i * 3.0), 0.0)
	# returns counter by the door with the returned book
	kit.shell_box(n, Vector3(3.0, 0.5, -3.2), Vector3(1.8, 1.0, 0.7), "wood", true, "all", "ReturnsCounter")
	text(n, "RETURNS", Vector3(3.0, 0.8, -2.84), 0.0, 30, Color(0.92, 0.9, 0.82))
	kit.prop(n, "binder_notebook", Vector3(3.0, 1.0, -3.2), -30.0, 0.9)
	box(n, Vector3(2.88, 1.04, -3.12), Vector3(0.09, 0.005, 0.06), Color(0.85, 0.8, 0.55), false, "CardTip")
	interactable(n, "returned_book", "Returned book", Vector3(3.0, 1.05, -3.2), Vector3(0.5, 0.25, 0.5))
	kit.add_lamp(n, Vector3(6.6, H - 0.28, -6.0), 0.8, 8.0, Color(1.0, 0.95, 0.85), "", 90.0)
	volume(n, "library", Vector3(6.6, 1.5, -6.0), Vector3(9.8, 3, 8.8))


# ------------------------------------------------------------------ east side (locked rooms) + washroom (T14 mirror)

func _east_side() -> void:
	var n := node(self, "East")
	# closed rooms are just their walls (never entered)
	kit.wall_x(n, -18.5, 6.0, 9.0, [], "wall", H)
	kit.wall_x(n, -21.3, 1.6, 9.0, [], "wall", H)


func _washroom() -> void:
	var n := node(self, "Washroom")
	kit.room_slabs(n, 1.6, -12.5, 6.0, -18.5, "floor", "ceiling", H)
	kit.wall_z(n, 6.0, -12.5, -18.5, [], "tiles", H)
	kit.wall_x(n, -12.5, 1.6, 6.0, [], "tiles", H)
	kit.wall_x(n, -18.5, 1.6, 6.0, [], "tiles", H)
	for z in [-14.5, -16.1]:
		kit.shell_box(n, Vector3(5.65, 0.8, z), Vector3(0.45, 0.15, 0.55), "tiles", true, "all")
		box(n, Vector3(5.8, 1.0, z), Vector3(0.04, 0.2, 0.04), Color(0.8, 0.8, 0.82))
	# the mirror: a live reflection rendered by a mirrored camera (only while the player is in here)
	kit.shell_box(n, Vector3(5.93, 1.6, -15.3), Vector3(0.04, 1.0, 2.0), "steel", false)
	mirror_vp = SubViewport.new()
	mirror_vp.size = Vector2i(320, 160)
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	n.add_child(mirror_vp)
	mirror_cam = Camera3D.new()
	mirror_cam.cull_mask = 1 | 2 | (1 << 19)
	mirror_vp.add_child(mirror_cam)
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.9, 0.92)
	quad.mesh = qm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_texture = mirror_vp.get_texture()
	mm.uv1_scale = Vector3(-1, 1, 1)
	mm.uv1_offset = Vector3(1, 0, 0)
	quad.material_override = mm
	quad.position = Vector3(MIRROR_X, 1.6, -15.3)
	quad.rotation_degrees.y = -90.0
	quad.name = "Mirror"
	n.add_child(quad)
	# the player's body, seen only in the mirror (visual layer 20)
	avatar = kit.prop(n, "char_student_stand", Vector3(3, 0, -15.5), 0.0, 1.0, false, "Avatar")
	for mi in kit._meshes_in(avatar):
		mi.layers = 1 << 19
	avatar.visible = false
	volume(n, "washroom", Vector3(3.8, 1.5, -15.5), Vector3(4.2, 3, 5.8))
	volume(n, "mirror_spot", Vector3(4.6, 1.5, -15.3), Vector3(2.2, 3, 2.4))
	kit.add_lamp(n, Vector3(3.8, H - 0.28, -15.5), 0.7, 6.0, TUBE)


func _update_mirror() -> void:
	if mirror_vp == null:
		return
	var inside := player_volumes.has("washroom")
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if inside else SubViewport.UPDATE_DISABLED
	avatar.visible = inside
	if not inside:
		return
	var now := Time.get_ticks_msec()
	_history.append([now, player.global_transform])
	while _history.size() > 2 and now - int(_history[0][0]) > 1500:
		_history.pop_front()
	var xf: Transform3D = player.global_transform
	if mirror_delay > 0.0:
		var want := now - int(mirror_delay * 1000.0)
		for h: Array in _history:
			if int(h[0]) <= want:
				xf = h[1]
	avatar.global_transform = Transform3D(Basis(Vector3.UP, xf.basis.get_euler().y + PI), xf.origin)
	# camera reflected in the mirror plane x = MIRROR_X
	var cam := player.camera.global_transform
	var o := cam.origin
	var ro := Vector3(2.0 * MIRROR_X - o.x, o.y, o.z)
	var fwd := -cam.basis.z
	var rf := Vector3(-fwd.x, fwd.y, fwd.z)
	mirror_cam.global_position = ro
	mirror_cam.look_at(ro + rf, Vector3.UP)
	mirror_cam.near = maxf(0.05, ro.x - MIRROR_X + 0.02)
	mirror_cam.fov = 60.0


## T14: the reflection follows 0.7 s late, once.
func mirror_late(seconds: float) -> void:
	mirror_delay = 0.7
	await get_tree().create_timer(seconds).timeout
	mirror_delay = 0.0


## The water cooler runs red-brown for 2 s, then clear, then stops.
func cooler_red() -> void:
	cooler_stream.visible = true
	cooler_stream.material_override = _mat(Color(0.45, 0.12, 0.05, 0.9))
	AudioDirector.play_sfx_at("paper_unfold", self, Vector3(0.9, 0.8, -11.5), -10.0, 0.5)
	await get_tree().create_timer(2.0).timeout
	cooler_stream.material_override = _mat(Color(0.7, 0.85, 0.95, 0.5))
	await get_tree().create_timer(2.0).timeout
	cooler_stream.visible = false
