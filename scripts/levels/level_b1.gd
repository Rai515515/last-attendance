extends Level
class_name LevelB1
## Basement B1 (DESIGN_V2 §3 B1, Chapter 4 "Departure Not Recorded"): the Records / Archive room where the
## Departure Register waits, the guard doing his rounds, and the generator room behind the north door.
## Reached from the second floor's stair (T21). The service stair on the east wall is the way back up to the
## ground-floor canteen corridor (Stair B is chained on the lobby side, not from below).
##
##   Records room   x -5..5, z 0..-10   table + register, cabinets, shelves
##   Generator room x 1.8..5, z -10..-15.5   dead generator, torch on the floor, clipboard
##   Stair up (south, z 0) -> F2. Service stair (east, z -3.5) -> G canteen corridor.

const H := 3.0
const DIM := Color(1.0, 0.86, 0.66)

var guard: Node3D
var torch: Node3D
var torch_light: OmniLight3D
var clipboard: Node3D
var register_box: Node3D
var service_door: Node3D


func _init() -> void:
	level_id = "b1"


func build() -> void:
	spawns = {"from_f2": [Vector3(0, 0.05, -1.2), 0.0], "records": [Vector3(0, 0.05, -2.4), 0.0]}
	_records()
	_generator()
	_lights()
	kit.flush_batches(self)


func after_bake() -> void:
	apply_state()


## Reflect the Chapter 4 story flags.
func apply_state() -> void:
	if guard != null:
		guard.visible = not GameState.s.guard_met
		set_interactable("guard_records", guard.visible, "The guard")
	var gen_open: bool = GameState.s.generator_unlocked or GameState.s.guard_met
	set_door("generator_door", gen_open)
	set_interactable("generator_door", not gen_open, "Generator room (locked)")
	if service_door != null:
		set_door("b1_service", bool(GameState.s.guard_met))
	set_interactable("b1_service", bool(GameState.s.guard_met), "Service stair — to the lobby")
	if torch != null:
		torch.visible = not GameState.s.torch_found
		if torch_light != null:
			torch_light.visible = not GameState.s.torch_found
	if clipboard != null:
		clipboard.visible = true
	set_interactable("departure_register", true,
			"Take the Departure Register" if not GameState.s.register_taken else "Departure Register")


# ------------------------------------------------------------------ Records room

func _records() -> void:
	var n := node(self, "Records")
	kit.room_slabs(n, -5, 0, 5, -10, "concrete_wet", "ceiling_old", H)
	# south wall: stair up (doorway x 0, w 1.2)
	kit.wall_x(n, 0.0, -5, 5, [[0.0, 1.2]], "wall_damp", H)
	# north wall: generator doorway at x 3.5
	kit.wall_x(n, -10.0, -5, 5, [[3.5, 1.1]], "wall_damp", H)
	# west wall
	kit.wall_z(n, -5.0, 0.0, -10.0, [], "wall_damp", H)
	# east wall: service-stair doorway at z -3.5 (Stair B, from below)
	kit.wall_z(n, 5.0, 0.0, -10.0, [[-3.5, 1.1]], "wall_damp", H)

	# stair up to the second floor
	kit.shell_box(n, Vector3(0, 1.15, 0.03), Vector3(1.2, 2.3, 0.06), "door_green", true)
	text(n, "STAIR  ↑  2", Vector3(0, 2.5, -0.06), 0.0, 32, Color(0.85, 0.82, 0.7))
	interactable(n, "stair_up_b1", "Stair up", Vector3(0, 1.2, -0.15), Vector3(1.2, 2.3, 0.3))

	# service stair (Stair B, the chained emergency exit seen from the lobby)
	service_door = swing_door(n, "b1_service", Vector3(4.97, 0, -2.95), 1.1, true, "door_green", 95.0)
	text(n, "SERVICE STAIR\nEMERGENCY EXIT", Vector3(4.9, 2.5, -3.5), -90.0, 22, Color(0.9, 0.86, 0.72), null, 0.0035)
	interactable(n, "b1_service", "Service stair", Vector3(4.85, 1.2, -3.5), Vector3(0.3, 2.3, 1.1))

	# title + archive furniture
	text(n, "RECORDS / ARCHIVE", Vector3(0, 2.6, -9.88), 0.0, 40, Color(0.85, 0.82, 0.7))
	for i in 5:
		kit.prop(n, "drawer_cabinet", Vector3(-4.55, 0, -1.9 - i * 1.7), 90.0, 1.0, true)
	for i in 3:
		kit.prop(n, "wooden_bookshelf_worn", Vector3(4.55, 0, -6.2 - i * 1.55), -90.0, 1.0, true)
	for i in 5:
		kit.prop(n, "cardboard_box_01", Vector3(-1.7 + i * 0.8, 0, -8.5 + (i % 2) * 0.45), i * 37.0)
	# External CC0 archive fittings: steel shelving, an overhead pipe run and a stopped
	# telephone clock — the same institutional hardware as upstairs, down here in the damp.
	kit.prop(n, "shelf_steel", Vector3(-3.6, 0, -9.5), 0.0, 1.0, true, "ArchiveShelf")
	# A riser of service pipes drops down the north wall beside the shelving, and the
	# municipal telephone clock stopped at 11:40 the night the register was last signed.
	kit.prop(n, "pipes_records", Vector3(-2.0, 0.0, -9.77), 0.0, 1.45, true, "ArchivePipes")
	kit.prop(n, "clock_telephone", Vector3(2.02, 2.05, -9.9), 0.0, 1.0, false, "ArchiveClock")

	# the records table and the Departure Register
	kit.shell_box(n, Vector3(0, 0.38, -5.5), Vector3(2.0, 0.76, 0.9), "wood", true, "all", "RecordsTable")
	register_box = box(n, Vector3(0, 0.8, -5.5), Vector3(0.46, 0.08, 0.6), Color(0.25, 0.12, 0.08), false, "DepartureRegister")
	register_box.rotation_degrees.y = -7.0
	interactable(n, "departure_register", "The Departure Register", Vector3(0, 0.86, -5.5), Vector3(0.7, 0.24, 0.8))
	kit.prop(n, "plastic_monobloc_chair_01", Vector3(0.0, 0, -6.5), 0.0)
	kit.prop(n, "plastic_monobloc_chair_01", Vector3(-1.7, 0, -4.9), 90.0)

	# the guard, real, doing his rounds with a torch
	guard = kit.prop(n, "guard", Vector3(-1.6, 0, -4.2), 150.0, 1.0, false, "RecordsGuard")
	kit.live(guard, "guard")
	interactable(n, "guard_records", "The guard", Vector3(-1.6, 1.2, -4.2), Vector3(0.7, 1.8, 0.7))
	volume(n, "records", Vector3(0, 1.5, -3.0), Vector3(8.0, 3.0, 6.0))

	# generator door leaf (opens into the records room once the guard goes to check it)
	swing_door(n, "generator_door", Vector3(2.95, 0, -9.93), 1.1, false, "door_green", 100.0)
	text(n, "GENERATOR", Vector3(3.5, 2.45, -9.88), 0.0, 28, Color(0.85, 0.82, 0.7))
	interactable(n, "generator_door", "Generator room (locked)", Vector3(3.5, 1.2, -9.8), Vector3(1.1, 2.3, 0.3))


# ------------------------------------------------------------------ generator room

func _generator() -> void:
	var n := node(self, "GeneratorRoom")
	kit.room_slabs(n, 1.8, -10.0, 5.0, -15.5, "concrete_wet", "ceiling_old", H)
	kit.wall_z(n, 1.8, -10.0, -15.5, [], "wall_damp", H)
	kit.wall_z(n, 5.0, -10.0, -15.5, [], "wall_damp", H)
	kit.wall_x(n, -15.5, 1.8, 5.0, [], "wall_damp", H)
	text(n, "DANGER — 415 V", Vector3(3.4, 2.2, -15.36), 0.0, 28, Color(0.75, 0.25, 0.18), null, 0.003)

	# the dead generator
	kit.shell_box(n, Vector3(3.4, 0.72, -13.3), Vector3(1.5, 1.44, 2.2), "steel_dark", true, "all", "Generator")
	kit.shell_box(n, Vector3(3.4, 1.5, -13.3), Vector3(1.3, 0.14, 1.9), "steel", true, "all")
	for i in 3:
		box(n, Vector3(2.9, 0.35 + i * 0.32, -12.4), Vector3(0.08, 0.24, 0.7), Color(0.25, 0.24, 0.2))
	box(n, Vector3(4.3, 0.9, -12.2), Vector3(0.2, 0.3, 0.2), Color(0.55, 0.1, 0.08))
	text(n, "KIRLOSKAR  ·  15 kVA", Vector3(3.4, 1.28, -12.18), 0.0, 18, Color(0.75, 0.72, 0.62), null, 0.0025)

	# the guard's torch, still on, face down on the floor
	torch = node(n, "Torch", Vector3(2.35, 0.06, -11.2), 0.0)
	box(torch, Vector3.ZERO, Vector3(0.09, 0.09, 0.32), Color(0.15, 0.15, 0.16))
	box(torch, Vector3(0, 0, -0.19), Vector3(0.11, 0.11, 0.06), Color(0.9, 0.85, 0.6))
	torch.rotation_degrees.y = 38.0
	torch_light = OmniLight3D.new()
	torch_light.light_color = Color(1.0, 0.86, 0.62)
	torch_light.light_energy = 1.1
	torch_light.omni_range = 3.2
	torch_light.position = Vector3(2.35, 0.18, -11.35)
	torch_light.shadow_enabled = false
	n.add_child(torch_light)
	interactable(n, "torch", "The guard's torch (still on)", Vector3(2.35, 0.2, -11.2), Vector3(0.5, 0.4, 0.6))

	# clipboard with the PA room key tag
	clipboard = node(n, "Clipboard", Vector3(4.9, 1.35, -12.6), -90.0)
	kit.prop(clipboard, "clipboard", Vector3.ZERO, 0.0, 0.9, false, "ClipboardModel")
	text(n, "PA / CCTV ROOM\nkey tag  G-4\nreturned 11:40", Vector3(4.88, 1.35, -12.6), -90.0, 14, Color(0.12, 0.12, 0.16), null, 0.0016)
	interactable(n, "clipboard", "A clipboard", Vector3(4.82, 1.35, -12.6), Vector3(0.3, 0.5, 0.2))

	kit.prop(n, "cardboard_box_01", Vector3(2.2, 0, -14.9), 12.0)
	kit.prop(n, "fire_buckets", Vector3(4.6, 0, -15.2), 180.0)


func _lights() -> void:
	var n := node(self, "Lights")
	kit.add_lamp(n, Vector3(0, H - 0.28, -3.0), 0.5, 7.0, DIM)
	kit.add_lamp(n, Vector3(0, H - 0.28, -7.6), 0.32, 5.5, DIM)
	kit.add_lamp(n, Vector3(3.4, H - 0.28, -12.6), 0.3, 5.0, Color(0.85, 1.0, 0.8))
	kit.fan(n, 0, -5.5, H, 0.8)
	# Damp evidence: the roof has been leaking over the aisle and down the west wall by the clock.
	damp_decal(self, Vector3(-4.965, 2.25, -3.4), Vector3(0, PI / 2, 0), Vector2(1.15, 1.9), 0.9)
	damp_decal(self, Vector3(0.9, 2.96, -6.9), Vector3(PI / 2, 0, 0), Vector2(1.5, 1.5), 0.75)
