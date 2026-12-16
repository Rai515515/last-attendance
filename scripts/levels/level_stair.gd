extends Level
class_name LevelStair
## Stair A (DESIGN_V2 §3 "1 landing mesh + dressing swaps", Ch3 "Thirteen Steps").
## Built as THREE identical storeys of a switchback stairwell (storey -1, 0, +1). The player always stands in
## storey 0. Reaching the landing of storey +1 / -1 shifts the player back by one storey height - the geometry is
## identical, so nothing visibly changes - and the LOGICAL landing (sign, door, dressing) moves on instead.
## That gives normal stairs (G <-> 1) and the impossible staircase of Ch3 with the same code:
##   before T11:  G <-> 1 only (gate above 1, shutter below G)
##   after  T11:  up from 1 = 1 again (T15 loops); down: 1 -> G -> B1 -> B2 -> B3 -> 2 (T16 Kavin, T17 F2)
## Landing per storey, metres: landing z 0..-1.6, flight 1 (west, up) z -1.6..-4.6, mid landing z -4.6..-6.2,
## flight 2 (east, up) back to the next landing. Storey height 3.2.

signal moved(direction: int, label: String)      # +1 up / -1 down, new logical landing

const SH := 3.2                    # storey height
const CHAIN := ["1", "G", "B1", "B2", "B3", "2"]
const DRESS := {                   # landing label -> wall kind, floor kind, extra
	"G": ["wall", "floor", ""], "1": ["wall", "floor", ""],
	"G*": ["wall_damp", "concrete_wet", "wet"], "B1": ["wall_damp", "floor_old", "dim"],
	"B2": ["wall_old", "floor_old", "posters"], "B3": ["wall_old", "concrete_wet", "flooded"],
	"2": ["wall_old", "floor_old", "1990s"],
}

var label := "G"                   # logical landing at storey 0
var storeys := {}                  # k -> {node, walls:[], floors:[], sign:Label3D, door_label:Label3D, gate_up, gate_down, water, posters}
var arrived_from := ""
var _shift_lock := false
## Kavin's echo (T16): stands on the landing in front of the DOWN flight, in plain view of anyone arriving - the way
## down passes him. He hands over Note 03 when the player comes within KAVIN_REACH. Runs away (back up the west
## flight)? He is back on the next landing down.
const KAVIN_AT := Vector3(1.0, 0.0, -1.05)
const KAVIN_REACH := 1.6
var kavin: Node3D
var _kavin_reported := false


func _init() -> void:
	level_id = "stair"


func build() -> void:
	spawns = {
		"from_g": [Vector3(0.0, 0.05, -0.75), 0.0],
		"from_f1": [Vector3(0.0, 0.05, -0.75), 0.0],
		"from_any": [Vector3(0.0, 0.05, -0.75), 0.0],
	}
	for k in [-1, 0, 1]:
		_storey(k)
	kavin = kit.prop(self, "char_kavin", KAVIN_AT, 0.0, 1.0, false, "KavinEcho")
	kit.live(kavin, "watch", 0.7, player)
	var echo := StandardMaterial3D.new()
	echo.albedo_color = Color(0.66, 0.72, 0.78, 0.78)
	echo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	echo.emission_enabled = true
	echo.emission = Color(0.10, 0.12, 0.15)
	echo.roughness = 1.0
	if ArtV2.has_v2("char_kavin"):
		ArtV2.ghost(kavin, "kavin")
	else:
		for mi in kit._meshes_in(kavin):
			mi.material_override = echo
	kavin.visible = false
	# bottom and top of the whole well
	kit.shell_box(self, Vector3(0, -SH - 0.25, -3.1), Vector3(4.4, 0.2, 6.6), "floor_old", true, "top")
	kit.shell_box(self, Vector3(0, 2 * SH + 0.3, -3.1), Vector3(4.4, 0.2, 6.6), "ceiling", false, "bottom")


func after_bake() -> void:
	relabel()


## Where does going up / down from `from` lead? "" = not possible.
func label_up(from: String) -> String:
	if not GameState.s.loop_done:
		return "1" if from == "G" else ""
	if from == "1":
		return "1"                          # T15: up from the first floor comes back to the first floor
	var i := CHAIN.find(from)
	return CHAIN[i - 1] if i > 0 else ""


func label_down(from: String) -> String:
	if not GameState.s.loop_done:
		return "G" if from == "1" else ""
	if from == "B3" and not GameState.s.kavin_met:
		return ""                           # T17 needs T16: the second floor waits until Kavin has found you
	var i := CHAIN.find(from)
	return CHAIN[i + 1] if i >= 0 and i < CHAIN.size() - 1 else ""


func _dress_key(lbl: String) -> String:
	if lbl == "G" and GameState.s.loop_done and GameState.s.kavin_met:
		return "G*"
	return lbl


## Signs, doors, gates and dressing of all three storeys for the current logical landing.
func relabel() -> void:
	var up := label_up(label)
	var down := label_down(label)
	var per := {0: label, 1: up if up != "" else label, -1: down if down != "" else label}
	for k: int in storeys:
		var st: Dictionary = storeys[k]
		var lbl: String = per[k]
		(st["sign"] as Label3D).text = lbl
		(st["door_label"] as Label3D).text = _door_text(lbl)
		var d: Array = DRESS.get(_dress_key(lbl), DRESS["1"])
		for mi: MeshInstance3D in st["walls"]:
			mi.material_override = kit.material(d[0])
		for mi: MeshInstance3D in st["floors"]:
			mi.material_override = kit.material(d[1])
		(st["water"] as Node3D).visible = d[2] == "flooded"
		(st["posters"] as Node3D).visible = d[2] == "posters" or d[2] == "1990s"
		(st["arrow"] as Node3D).visible = lbl == "1" and int(GameState.s.stair_up_loops) >= 5
	# gates: going up from here / down from here impossible -> closed gate on that flight (all others open)
	for k: int in storeys:
		for g in ["gate_up", "gate_down"]:
			(storeys[k][g] as Node3D).visible = false
			(storeys[k][g + "_body"] as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(storeys[0]["gate_up"] as Node3D).visible = up == ""
	(storeys[0]["gate_up_body"] as Node).process_mode = Node.PROCESS_MODE_INHERIT if up == "" else Node.PROCESS_MODE_DISABLED
	(storeys[-1]["gate_down"] as Node3D).visible = down == ""
	(storeys[-1]["gate_down_body"] as Node).process_mode = Node.PROCESS_MODE_INHERIT if down == "" else Node.PROCESS_MODE_DISABLED
	var dim: bool = DRESS.get(_dress_key(label), DRESS["1"])[2] in ["dim", "flooded", "1990s"]
	kit.set_light_level(0.55 if dim else 1.0)
	set_interactable("stair_door", true, _door_prompt(label))


func _door_text(lbl: String) -> String:
	match lbl:
		"G":
			return "GROUND FLOOR"
		"1":
			return "FIRST FLOOR"
		"2":
			return "SECOND FLOOR"
	return "BASEMENT " + lbl


func _door_prompt(lbl: String) -> String:
	match lbl:
		"G":
			return "Door: ground floor"
		"1":
			return "Door: first floor"
		"2":
			return "Door: second floor"
	return "Door: basement " + lbl


## Show / hide Kavin's echo on the current landing.
func show_kavin(on: bool) -> void:
	kavin.visible = on
	_kavin_reported = false


func _physics_process(_delta: float) -> void:
	if player == null or not ready_done or _shift_lock:
		return
	var p := player.global_position
	if kavin.visible:
		var dx := p.x - KAVIN_AT.x
		var dz := p.z - KAVIN_AT.z
		kavin.rotation.y = lerp_angle(kavin.rotation.y, atan2(dx, dz), 0.08)     # he turns to watch you
		if not _kavin_reported and absf(p.y) < 1.2 and Vector2(dx, dz).length() < KAVIN_REACH:
			_kavin_reported = true
			event.emit("enter", "kavin")
	if p.z > -1.62 and p.y > SH - 0.4:
		_shift(1)
	elif p.z > -1.62 and p.y < -SH + 0.4:
		_shift(-1)


func _shift(dir: int) -> void:
	var nxt := label_up(label) if dir > 0 else label_down(label)
	if nxt == "":
		return
	_shift_lock = true
	player.global_position.y -= dir * SH
	label = nxt
	relabel()
	moved.emit(dir, label)
	await get_tree().physics_frame
	_shift_lock = false


# ------------------------------------------------------------------ geometry

func _storey(k: int) -> void:
	var y0 := k * SH
	var n := node(self, "Storey%d" % k, Vector3(0, y0, 0))
	var walls: Array = []
	var floors: Array = []
	# landing + mid landing slabs
	floors.append(kit.shell_box(n, Vector3(0, -0.1, -0.8), Vector3(4.2, 0.2, 1.6), "floor", true, "all"))
	floors.append(kit.shell_box(n, Vector3(0, 1.5, -5.45), Vector3(4.2, 0.2, 1.7), "floor", true, "all"))
	# flights (visual steps + ramp collider)
	stairs(n, Vector3(-1.05, 0.0, -1.6), Vector3(0, 0, -1), 3.0, 1.6, 1.9, 10, "floor")
	stairs(n, Vector3(1.05, 1.6, -4.6), Vector3(0, 0, 1), 3.0, 1.6, 1.9, 10, "floor")
	for c in n.get_children():
		if c.name.begins_with("Stairs"):
			for mi in c.get_children():
				if mi is MeshInstance3D:
					floors.append(mi)
	# soffit under flight 2 (so the stairs above look solid) + central wall between the flights
	walls.append(kit.shell_box(n, Vector3(0, SH / 2.0, -3.1), Vector3(0.15, SH, 3.0), "wall", true, "all"))
	# outer walls
	walls.append(kit.shell_box(n, Vector3(-2.15, SH / 2.0, -3.1), Vector3(0.2, SH, 6.6), "wall", true, "sides"))
	walls.append(kit.shell_box(n, Vector3(2.15, SH / 2.0, -3.1), Vector3(0.2, SH, 6.6), "wall", true, "sides"))
	walls.append(kit.shell_box(n, Vector3(0, SH / 2.0, -6.4), Vector3(4.5, SH, 0.2), "wall", true, "sides"))
	# south wall with the door (x -0.6..0.6)
	walls.append(kit.shell_box(n, Vector3(-1.35, SH / 2.0, 0.1), Vector3(1.5, SH, 0.2), "wall", true, "sides"))
	walls.append(kit.shell_box(n, Vector3(1.35, SH / 2.0, 0.1), Vector3(1.5, SH, 0.2), "wall", true, "sides"))
	walls.append(kit.shell_box(n, Vector3(0, 2.75, 0.1), Vector3(1.2, 0.9, 0.2), "wall", true, "sides"))
	kit.shell_box(n, Vector3(0, 1.15, 0.02), Vector3(1.2, 2.3, 0.06), "door_green", true)
	var door_label := text(n, "GROUND FLOOR", Vector3(0, 2.0, -0.02), 180.0, 30, Color(0.95, 0.93, 0.85))
	door_label.rotation_degrees.y = 180.0
	var sign := text(n, "G", Vector3(-1.4, 1.8, -0.01), 180.0, 220, Color(0.75, 0.12, 0.1), null, 0.005)
	if k == 0:
		interactable(n, "stair_door", "Door", Vector3(0, 1.2, -0.12), Vector3(1.2, 2.3, 0.3))
	# railing on the open edge of the landing (between the flights' bottoms)
	box(n, Vector3(0, 0.9, -1.62), Vector3(0.04, 0.04, 0.3), Color(0.15, 0.15, 0.15))
	# gates: up gate at the foot of flight 1, down gate at the top of flight 2 (both on this storey)
	var gate_up := node(n, "GateUp", Vector3(-1.05, 0, -1.7))
	var gate_down := node(n, "GateDown", Vector3(1.05, SH, -1.7))
	for g: Node3D in [gate_up, gate_down]:
		for i in 9:
			box(g, Vector3(-0.9 + i * 0.225, 1.05, 0), Vector3(0.03, 2.1, 0.03), Color(0.2, 0.22, 0.2))
		box(g, Vector3(0, 2.1, 0), Vector3(1.9, 0.05, 0.05), Color(0.2, 0.22, 0.2))
		box(g, Vector3(0, 1.0, 0), Vector3(1.9, 0.05, 0.05), Color(0.2, 0.22, 0.2))
		box(g, Vector3(0.2, 1.0, 0.04), Vector3(0.08, 0.12, 0.06), Color(0.6, 0.5, 0.2))
	var gate_up_body := blocker(gate_up, Vector3(0, 1.1, 0), Vector3(1.9, 2.2, 0.2))
	var gate_down_body := blocker(gate_down, Vector3(0, 1.1, 0), Vector3(1.9, 2.2, 0.2))
	# flood water (B3) and old posters (B2 / 2)
	var water := box(n, Vector3(0, 0.06, -0.8), Vector3(4.1, 0.04, 1.6), Color(0.12, 0.16, 0.14, 0.75), false, "Water")
	var posters := node(n, "Posters")
	for i in 3:
		var pp := node(posters, "P%d" % i, Vector3(2.03, 1.5 + (i % 2) * 0.3, -0.5 - i * 0.6), -90.0)
		kit.shell_box(pp, Vector3.ZERO, Vector3(0.42, 0.56, 0.005), "paper", false)
		text(pp, ["NIGHT SESSION\n1994", "ATTENDANCE IS\nCOMPULSORY", "SIGN OUT\nAT THE GATE"][i], Vector3(0, 0, 0.004), 0.0, 20,
				Color(0.15, 0.1, 0.08), null, 0.003, 130.0)
	# Ch3 hint: arrow pointing DOWN after 5 up-loops
	var arrow := node(n, "ArrowDown", Vector3(1.6, 1.6, -0.02))
	text(arrow, "↓  DOWN", Vector3.ZERO, 180.0, 90, Color(0.9, 0.9, 0.85), null, 0.004)
	kit.add_lamp(n, Vector3(0, 2.9, -0.8), 0.8, 6.0, TUBE, "", 90.0)
	kit.add_lamp(n, Vector3(0, 1.6 + 2.6, -5.4), 0.6, 6.0, TUBE, "", 90.0)
	storeys[k] = {"node": n, "walls": walls, "floors": floors, "sign": sign, "door_label": door_label,
			"gate_up": gate_up, "gate_down": gate_down, "gate_up_body": gate_up_body, "gate_down_body": gate_down_body,
			"water": water, "posters": posters, "arrow": arrow}
