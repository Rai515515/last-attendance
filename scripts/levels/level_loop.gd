extends Level
class_name LevelLoop
## The Look Again corridor (DESIGN_V2 §5): an 18 m segment of the first floor that repeats (was 30 m).
## Every pass the Story picks either nothing or exactly one of 16 anomalies; the player decides ONLY at a door:
## the far door (EXIT ->) = "nothing is wrong", the back door = "something is wrong". Both lead to a fresh pass.
## This level only knows how to show the normal corridor and each anomaly; the rules live in Story.
##
## Metres, north = -Z. Corridor x -1.6..1.6, z 0..-18. Doors 101..104 (west) at z -3.0 / -7.2 / -11.4 / -15.6.
## Courtyard windows (east) at z -3.4 / -7.6 / -11.8 / -16.0. Behind door 103: a classroom (anomaly 4).

const H := 3.2
const LEN := 18.0
## id -> [tier, short description]  (tier: obvious / medium / audio)
const ANOMALIES := {
	1: ["obvious", "water cooler pours red"],
	2: ["obvious", "student on the bench facing the wall"],
	3: ["obvious", "windows show a daytime courtyard full of students"],
	4: ["obvious", "door 103 open: a full class silently facing the board"],
	5: ["obvious", "all lights off except one above a door"],
	6: ["medium", "wall clock runs backward"],
	7: ["medium", "fans spinning while the power is off"],
	8: ["medium", "every door plate reads 101"],
	9: ["medium", "notice: DEBARRED - <name> - attendance shortage"],
	10: ["medium", "Arjun's photo with the eyes scratched out"],
	11: ["medium", "extinguisher replaced by a red school bag"],
	12: ["medium", "CCTV dome turns to follow you"],
	13: ["medium", "your own bag lies at the far door"],
	14: ["medium", "feet visible under the far door"],
	15: ["audio", "footsteps continue after you stop"],
	16: ["audio", "PA whispers your roll number"],
}
const ROLL_NO := "24BSC28"           # the player's row in the Class 101 register
const WINDOWS_Z := [-3.4, -7.6, -11.8, -16.0]   # courtyard windows (east); the rules poster is at z -1.2

var anomaly := 0                     # the current pass's anomaly (0 = none)
var plate: Label3D
var door_plates: Array[Label3D] = []
var clock: Node3D
var cooler_stream: MeshInstance3D
var bench_student: Node3D
var class_door_pivot: Node3D
var class_room: Node3D
var court_day: Node3D
var court_ground: MeshInstance3D
var court_sky: MeshInstance3D
var debarred: Node3D
var photo: Node3D
var extinguisher: Node3D
var red_bag: Node3D
var cctv: Node3D
var own_bag: Node3D
var feet: Node3D
var pa_speaker: Node3D
var special_lamp: Dictionary
var fan_entries: Array = []
var note02: Interactable

var _clock_t := 0.0
var _clock_dir := 1.0
var _walked := 0.0
var _last_pos := Vector3.ZERO
var _still_t := 0.0
var _steps_fired := false
var _pa_fired := false
var _day_mat: StandardMaterial3D
var _night_mat: StandardMaterial3D


func _init() -> void:
	level_id = "loop"


func build() -> void:
	spawns = {"start": [Vector3(0, 0.05, -1.4), 0.0], "from_stair": [Vector3(0, 0.05, -1.4), 0.0]}
	_day_mat = StandardMaterial3D.new()
	_day_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_night_mat = StandardMaterial3D.new()
	_night_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_night_mat.albedo_color = Color(0.01, 0.012, 0.02)
	_shell()
	_props()
	_class_behind_103()
	_courtyard()


func after_bake() -> void:
	set_anomaly(anomaly)


# ------------------------------------------------------------------ geometry

func _shell() -> void:
	var n := node(self, "Corridor")
	kit.room_slabs(n, -1.6, 0, 1.6, -LEN, "floor", "ceiling", H)
	kit.wall_x(n, 0.0, -1.6, 1.6, [[0.0, 1.2]], "wall", H)
	kit.wall_x(n, -LEN, -1.6, 1.6, [[0.0, 1.2]], "wall", H)
	kit.wall_z(n, -1.6, 0.0, -LEN, [[-3.0, 1.1], [-7.2, 1.1], [-11.4, 1.1], [-15.6, 1.1]], "wall", H)
	var wins := []
	for z in WINDOWS_Z:
		wins.append([z, 1.4, 2.1])
	kit.wall_z(n, 1.6, 0.0, -LEN, wins, "wall", H)
	for z in WINDOWS_Z:
		kit.shell_box(n, Vector3(1.6, 0.475, z), Vector3(0.2, 0.95, 1.4), "wall", true, "sides")
		var win := node(n, "Win", Vector3(1.62, 1.525, z), -90.0)
		for sgn in [-1, 1]:
			kit.shell_box(win, Vector3(sgn * 0.7, 0, 0.02), Vector3(0.06, 1.2, 0.06), "wood", false)
			kit.shell_box(win, Vector3(0, sgn * 0.57, 0.02), Vector3(1.46, 0.06, 0.06), "wood", false)
		for i in 5:
			box(win, Vector3(-0.7 + 1.4 * (i + 1) / 6.0, 0, 0.05), Vector3(0.015, 1.14, 0.015), Color(0.1, 0.12, 0.1))
		blocker(win, Vector3(0, 0, 0), Vector3(1.4, 1.2, 0.1))
	# doors 101..104 (closed; 103 can swing open for anomaly 4)
	var names := ["101", "102", "103", "104"]
	var zs := [-3.0, -7.2, -11.4, -15.6]
	for i in 4:
		if i == 2:
			class_door_pivot = node(n, "Door103", Vector3(-1.6, 0, zs[i] + 0.55))
			kit.shell_box(class_door_pivot, Vector3(0, 1.19, -0.55), Vector3(0.05, 2.36, 1.08), "door", false)
			box(class_door_pivot, Vector3(0.05, 1.0, -1.0), Vector3(0.04, 0.12, 0.06), Color(0.7, 0.65, 0.4))
			blocker(class_door_pivot, Vector3(0, 1.19, -0.55), Vector3(0.05, 2.36, 1.08), "DoorBody")
		else:
			kit.shell_box(n, Vector3(-1.62, 1.15, zs[i]), Vector3(0.06, 2.3, 1.1), "door", true)
		var pl := node(n, "Plate" + names[i], Vector3(-1.48, 2.48, zs[i]), 90.0)
		kit.shell_box(pl, Vector3(0, 0, -0.01), Vector3(0.55, 0.26, 0.03), "dark", false)
		door_plates.append(text(pl, names[i], Vector3(0, 0, 0.01), 0.0, 30, Color(0.95, 0.93, 0.85), null, 0.0035))
	# far door (EXIT ->) with the progress plate above, and the back door; small vestibules behind both
	for end: Array in [[-LEN, "far"], [0.0, "back"]]:
		var z0: float = end[0]
		var dirz := -1.0 if end[1] == "far" else 1.0
		var v := node(n, "Vestibule_" + end[1])
		kit.shell_box(v, Vector3(0, -0.1, z0 + dirz * 0.9), Vector3(1.4, 0.2, 1.8), "floor", true, "top")
		kit.shell_box(v, Vector3(0, 2.45, z0 + dirz * 0.9), Vector3(1.4, 0.1, 1.8), "dark", false, "bottom")
		kit.shell_box(v, Vector3(-0.7, 1.2, z0 + dirz * 0.9), Vector3(0.1, 2.4, 1.8), "dark", true, "all")
		kit.shell_box(v, Vector3(0.7, 1.2, z0 + dirz * 0.9), Vector3(0.1, 2.4, 1.8), "dark", true, "all")
		kit.shell_box(v, Vector3(0, 1.2, z0 + dirz * 1.85), Vector3(1.4, 2.4, 0.1), "dark", true, "all")
		swing_door(n, end[1], Vector3(-0.6, 0, z0), 1.2, false, "door_green")
		if end[1] == "far":
			(doors["far"]["pivot"] as Node3D).position.y = 0.05     # a gap under the far door (light, feet)
			doors["far"]["angle"] = 95.0
		else:
			doors["back"]["angle"] = -95.0
		volume(n, end[1] + "_exit", Vector3(0, 1.2, z0 + dirz * 1.1), Vector3(1.2, 2.4, 0.9))
	text(n, "EXIT  →", Vector3(0, 2.55, -LEN + 0.08), 0.0, 44, Color(0.2, 0.9, 0.35))
	var pl2 := node(n, "ProgressPlate", Vector3(0, 2.9, -LEN + 0.1))
	kit.shell_box(pl2, Vector3(0, 0, -0.01), Vector3(0.36, 0.26, 0.03), "dark", false)
	plate = text(pl2, "0", Vector3(0, 0, 0.012), 0.0, 60, Color(1.0, 0.75, 0.3), null, 0.0035)
	# light strip under the far door (seen from the corridor) + the feet (anomaly 14)
	box(n, Vector3(0, 0.012, -LEN - 0.12), Vector3(1.1, 0.02, 0.2), Color(1.0, 0.95, 0.8), false, "DoorGapLight", true)
	feet = node(n, "Feet", Vector3(0, 0, -LEN - 0.12))
	for x in [-0.14, 0.14]:
		box(feet, Vector3(x, 0.04, 0), Vector3(0.1, 0.08, 0.24), Color(0.02, 0.02, 0.02), false, "", true)
	# lamps: 4 along the ceiling (layer 0) + the one above door 102 (layer 1, anomaly 5)
	for z in [-2.5, -7.0, -11.5, -16.0]:
		kit.add_lamp(n, Vector3(0.3, H - 0.28, z), 0.9, 7.5, TUBE)
	special_lamp = kit.add_lamp(n, Vector3(-1.1, H - 0.28, -7.2), 0.9, 6.0, TUBE, "", 90.0)
	kit.set_lamp_layer(special_lamp, 1)


func _props() -> void:
	var n := node(self, "Props")
	# corridor rules (east wall, at the start) - teaches the loop
	var rules := node(n, "Rules", Vector3(1.48, 1.6, -1.2), -90.0)
	kit.shell_box(rules, Vector3.ZERO, Vector3(0.56, 0.72, 0.01), "paper", false)
	text(rules, "C-BLOCK CORRIDOR RULES\n\n1. Walk, don't run.\n2. If anything is out of place,\n    turn back.\n3. If nothing is out of place,\n    keep walking.",
			Vector3(0, 0, 0.008), 0.0, 22, Color(0.08, 0.08, 0.12), null, 0.0026, 200.0)
	interactable(n, "rules", "Read: corridor rules", Vector3(1.42, 1.6, -1.2), Vector3(0.2, 0.8, 0.7))
	# notice board between 101 and 102 (+ DEBARRED notice and Arjun's photo as anomalies)
	notice_board(n, Vector3(-1.48, 1.6, -5.1), 90.0, 2.0, ["FIRE DRILL\nTHURSDAY", "INTERNALS\nWEEK 2", "SILENCE"])
	debarred = node(n, "Debarred", Vector3(-1.43, 1.55, -5.46), 90.0)
	kit.shell_box(debarred, Vector3.ZERO, Vector3(0.3, 0.42, 0.004), "paper", false)
	debarred.set_meta("label", text(debarred, "", Vector3(0, 0, 0.004), 0.0, 16, Color(0.55, 0.04, 0.04), null, 0.0025, 112.0))
	photo = node(n, "ArjunPhoto", Vector3(-1.43, 1.75, -4.71), 90.0)
	var pm := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.18, 0.23)
	pm.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = scratched_photo()
	pm.material_override = mat
	pm.position.z = 0.006
	photo.add_child(pm)
	interactable(n, "arjun_photo", "Photo on the notice board", Vector3(-1.4, 1.75, -4.71), Vector3(0.12, 0.3, 0.3))
	# bench (east wall) + the student who sits facing the wall (anomaly 2)
	var bench := node(n, "Bench", Vector3(1.25, 0, -7.2), -90.0)
	kit.shell_box(bench, Vector3(0, 0.44, 0), Vector3(1.6, 0.05, 0.38), "wood", true, "all")
	for x in [-0.7, 0.7]:
		box(bench, Vector3(x, 0.21, 0), Vector3(0.05, 0.42, 0.32), Color(0.1, 0.1, 0.1))
	bench_student = kit.prop(n, "figure_sit", Vector3(0.95, 0, -7.02), 90.0, 1.0, false, "BenchStudent")
	bench_student.position.y = 0.0
	# water cooler (west wall) + its red stream (anomaly 1)
	kit.prop(n, "water_cooler", Vector3(-1.25, 0, -13.5), 90.0, 1.0, true)
	cooler_stream = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.012
	cm.bottom_radius = 0.018
	cm.height = 0.28
	cooler_stream.mesh = cm
	cooler_stream.position = Vector3(-0.91, 0.82, -13.5)
	cooler_stream.material_override = _mat(Color(0.55, 0.03, 0.02))
	n.add_child(cooler_stream)
	# fans (still at night; anomaly 7 = spinning)
	for z in [-6.0, -12.0]:
		kit.fan(n, 0.0, z, H, 0.0)
		fan_entries.append(kit.fans[-1])
	# fire buckets + extinguisher (anomaly 11: a red school bag stands where the extinguisher was)
	kit.prop(n, "fire_buckets", Vector3(1.48, 0, -14.4), -90.0)
	extinguisher = kit.prop(n, "korean_fire_extinguisher_01", Vector3(1.38, 0, -15.36), -90.0)
	red_bag = kit.prop(n, "bag_red", Vector3(1.35, 0, -15.36), -90.0)
	# CCTV dome near the start (anomaly 12: it follows you)
	cctv = kit.prop(n, "security_camera_02", Vector3(1.4, 2.95, -2.2), 135.0)
	# wall clock between 102 and 103 (runs forward; anomaly 6: backward)
	clock = wall_clock(n, Vector3(-1.48, 2.5, -9.3), 90.0, 11, 41, 1.2)
	# the player's own bag at the far door (anomaly 13)
	own_bag = kit.prop(n, "bag_navy", Vector3(0.35, 0, -LEN + 0.8), 200.0)
	# PA speaker on the ceiling (anomaly 16)
	pa_speaker = box(n, Vector3(0, H - 0.08, -8.4), Vector3(0.3, 0.08, 0.3), Color(0.85, 0.85, 0.82))
	# Note 02 at the start of the loop (T07)
	note02 = interactable(n, "note_02", "Pick up the note", Vector3(-0.4, 0.02, -2.6), Vector3(0.3, 0.04, 0.22), C_PAPER, true, "Note02")
	note02.rotation.y = -0.4


func _class_behind_103() -> void:
	var n := node(self, "Class103")
	class_room = n
	kit.room_slabs(n, -8.6, -9.36, -1.6, -13.44, "floor", "ceiling", H)
	kit.wall_z(n, -8.6, -9.36, -13.44, [], "wall", H)
	kit.wall_x(n, -9.36, -8.6, -1.6, [], "wall", H)
	kit.wall_x(n, -13.44, -8.6, -1.6, [], "wall", H)
	kit.shell_box(n, Vector3(-8.45, 1.65, -11.4), Vector3(0.04, 1.3, 2.6), "chalkboard", false)
	for r in 3:
		for c in 2:
			var x := -6.4 + 1.3 * r
			var z := -10.44 if c == 0 else -12.36
			kit.prop(n, "bench_desk", Vector3(x, 0, z), -90.0, 1.0, false)
			for s in 3:
				var f := kit.prop(n, "figure_sit", Vector3(x + 0.52, 0.0, z - 0.55 + s * 0.55), -90.0, 1.0, false)
				_silhouette(f)
	kit.add_lamp(n, Vector3(-5.0, H - 0.28, -11.4), 0.7, 7.0, TUBE, "", 90.0)


func _courtyard() -> void:
	var n := node(self, "Courtyard")
	court_ground = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, LEN + 10)
	court_ground.mesh = pm
	court_ground.position = Vector3(9, -0.3, -LEN / 2.0)
	n.add_child(court_ground)
	court_sky = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(LEN + 14, 14)
	court_sky.mesh = qm
	court_sky.position = Vector3(16, 6, -LEN / 2.0)
	court_sky.rotation_degrees.y = -90.0
	n.add_child(court_sky)
	court_day = node(n, "Students")
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in 22:
		var f := kit.prop(court_day, "figure_stand", Vector3(rng.randf_range(4, 13), -0.3, rng.randf_range(-LEN + 1, -1)),
				rng.randf_range(0, 360), 1.0)
		for mi in kit._meshes_in(f):
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var nm := str(mi.mesh.surface_get_material(0).resource_name) if mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) != null else ""
			m.albedo_color = Color(0.95, 0.95, 0.92) if nm.begins_with("cloth_top") else (Color(0.15, 0.18, 0.3) if nm.begins_with("cloth_bottom") else Color(0.35, 0.24, 0.18))
			mi.material_override = m


## Seated figures behind door 103 are dark, still silhouettes.
func _silhouette(f: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.03, 0.04)
	m.roughness = 1.0
	for mi in kit._meshes_in(f):
		mi.material_override = m


## A passport-size photo of a young man (drawn, not a real person) with the eyes scratched out.
static func scratched_photo() -> Texture2D:
	var w := 96
	var h := 120
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(0.62, 0.74, 0.86))
	for y in h:
		for x in w:
			var dx := (x - 48.0) / 22.0
			var dy := (y - 50.0) / 28.0
			if dx * dx + dy * dy < 1.0:
				img.set_pixel(x, y, Color(0.5, 0.36, 0.27))
			var sx := (x - 48.0) / 46.0
			var sy := (y - 128.0) / 44.0
			if sx * sx + sy * sy < 1.0:
				img.set_pixel(x, y, Color(0.92, 0.92, 0.9))
			if y < 34 and dx * dx + ((y - 44.0) / 26.0) ** 2 < 1.05:
				img.set_pixel(x, y, Color(0.06, 0.05, 0.05))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for eye: Vector2 in [Vector2(39, 50), Vector2(57, 50)]:
		for k in 14:
			var a := eye + Vector2(rng.randf_range(-7, 7), rng.randf_range(-4, 4))
			var b := a + Vector2(rng.randf_range(-6, 6), rng.randf_range(-5, 5))
			for t in 12:
				var p := a.lerp(b, t / 11.0)
				img.set_pixelv(Vector2i(clampi(int(p.x), 0, w - 1), clampi(int(p.y), 0, h - 1)), Color(0.97, 0.97, 0.95))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ anomalies

## Show the normal corridor, then the chosen anomaly (0 = none). Called by Story at the start of every pass.
func set_anomaly(id: int) -> void:
	anomaly = id
	_walked = 0.0
	_still_t = 0.0
	_steps_fired = false
	_pa_fired = false
	_last_pos = player.global_position if player != null else Vector3.ZERO
	# --- normal state
	cooler_stream.visible = false
	bench_student.visible = false
	class_door_pivot.rotation_degrees.y = 0.0
	(class_door_pivot.get_node("DoorBody") as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT
	class_room.visible = false  # only drawn when door 103 is open (anomaly 4): saves ~150 draw calls
	_set_day(false)
	kit.set_layer_level(0, 1.0)
	kit.set_layer_level(1, 1.0)
	_clock_dir = 1.0
	for f: Dictionary in fan_entries:
		f["speed"] = 0.0
	for i in door_plates.size():
		door_plates[i].text = ["101", "102", "103", "104"][i]
	debarred.visible = false
	photo.visible = false
	set_interactable("arjun_photo", false)
	extinguisher.visible = true
	red_bag.visible = false
	cctv.rotation_degrees.y = 135.0
	own_bag.visible = false
	feet.visible = false
	# --- the anomaly
	match id:
		1:
			cooler_stream.visible = true
		2:
			bench_student.visible = true
		3:
			_set_day(true)
		4:
			class_door_pivot.rotation_degrees.y = 100.0
			class_room.visible = true
			(class_door_pivot.get_node("DoorBody") as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED
		5:
			kit.set_layer_level(0, 0.0)
		6:
			_clock_dir = -1.0
		7:
			for f: Dictionary in fan_entries:
				f["speed"] = 7.0
				f["ignores_power"] = true
		8:
			for p in door_plates:
				p.text = "101"
		9:
			debarred.visible = true
			(debarred.get_meta("label") as Label3D).text = "DEBARRED\n\n%s\n\nATTENDANCE\nSHORTAGE\n- PRINCIPAL" % GameState.player_name
		10:
			if not GameState.s.evidence.arjun:
				photo.visible = true
				set_interactable("arjun_photo", true, "Photo on the notice board")
		11:
			extinguisher.visible = false
			red_bag.visible = true
		12:
			pass
		13:
			own_bag.visible = true
		14:
			feet.visible = true
	plate.text = str(GameState.s.loop_progress)
	var show_note: bool = not GameState.s.note_02_front_read and not GameState.has_item("note_02")
	note02.visible = show_note
	note02.enabled = show_note


func _set_day(day: bool) -> void:
	if day:
		_day_mat.albedo_color = Color(0.86, 0.8, 0.62)
		court_ground.material_override = _day_mat.duplicate()
		var sky := _day_mat.duplicate() as StandardMaterial3D
		sky.albedo_color = Color(0.72, 0.85, 1.0)
		court_sky.material_override = sky
	else:
		court_ground.material_override = _night_mat
		court_sky.material_override = _night_mat
	court_day.visible = day


func _process(delta: float) -> void:
	if player == null or not ready_done:
		return
	# auto doors at both ends (open only when you are right at them)
	for id: String in ["far", "back"]:
		var dz := -LEN if id == "far" else 0.0
		var d := Vector2(player.global_position.x, player.global_position.z - dz).length()
		if not door_is_open(id) and d < 1.4:
			set_door(id, true)
		elif door_is_open(id) and d > 2.6:
			set_door(id, false, true)
	# the clock (second hand ticks; backward in anomaly 6)
	_clock_t += delta * _clock_dir
	set_clock(clock, 11, 41, fposmod(floorf(_clock_t), 60.0))
	# CCTV follows the player (anomaly 12)
	if anomaly == 12:
		var to := player.global_position - cctv.global_position
		cctv.rotation.y = atan2(to.x, to.z) + PI * 0.75
	# audio anomalies
	var moved := Vector2(player.global_position.x - _last_pos.x, player.global_position.z - _last_pos.z).length()
	_walked += moved
	_last_pos = player.global_position
	if anomaly == 15 and not _steps_fired and _walked > LEN * 0.2:
		_still_t = _still_t + delta if moved < 0.004 else 0.0
		if _still_t > 0.35:
			_steps_fired = true
			_footsteps_behind()
	if anomaly == 16 and not _pa_fired and player.global_position.z < -LEN / 3.0:
		_pa_fired = true
		Dialogue.play("pa_roll", true)


func _footsteps_behind() -> void:
	Dialogue.play("footsteps_caption", true)
	var back := player.global_transform.basis.z.normalized()
	for i in 4:
		var at := player.global_position + back * (4.5 - i * 0.6) + Vector3(0, 0.1, 0)
		AudioDirector.play_sfx_at("footstep", self, at, 2.0, randf_range(0.85, 0.95))
		await get_tree().create_timer(0.55).timeout
