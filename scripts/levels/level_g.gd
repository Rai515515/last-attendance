extends Level
class_name LevelG
## Ground floor (DESIGN_V2 §3 G): portico + guard cabin (outside the glass), lobby (directory map, notice boards,
## biometric machine, lift), admin office (locked, seen through glass), PA / CCTV room (locked), canteen corridor
## (shutters) + kitchen door, washroom + water cooler, Stair A, Stair B (chained).
##
## Metres, north = -Z.  Portico x -8..8, z 0..10 (outside).  Front glass wall z = 0.  Lobby x -7..7, z 0..-12.
## Admin office x -13..-7, z -3..-10.  Canteen corridor x 7..22, z -7.6..-10.8.  Washroom x 9.5..12.5, z -4.4..-7.6.

const H := 3.4

var guard: Node3D
var turnstile_arms: Node3D
var turnstile_block: StaticBody3D
var glass_block: StaticBody3D
var glass_leaves: Array[Node3D] = []
var biometric_screen: Label3D
var lobby_clock: Node3D
var rain: CPUParticles3D
var chain_nodes: Array[Node3D] = []
var pa_door_leaf: Node3D
# R4 rule entities
var warden: WardenEntity
var monitor_entity: MonitorEntity
var mess_entity: MessCountEntity
var mess_tray: Node3D
var mess_tray_out := false
var mess_figure: Node3D
var monitor_led: Node3D
var r4_group: Node3D
var _led_t := 0.0


func _init() -> void:
	level_id = "g"


func build() -> void:
	spawns = {
		"start": [Vector3(0, 0.05, 8.6), 0.0],
		"campus_door": [Vector3(5.3, 0.05, 7.0), PI / 2.0],
		"from_stair": [Vector3(-5.0, 0.05, -10.0), PI],
		"lobby": [Vector3(1.6, 0.05, -2.2), 0.0],
		"biometric": [Vector3(2.6, 0.05, -1.4), PI],
		"register_spot": [Vector3(3.35, 0.05, 4.2), -PI / 2.0],
		"pa_room": [Vector3(8.0, 0.05, -3.5), 0.0],
		"from_b1_service": [Vector3(20.9, 0.05, -9.2), PI / 2.0],
		"hub": [Vector3(0.0, 0.05, -1.6), PI],
	}
	_portico()
	_lobby()
	_admin()
	_pa_room()
	_canteen()
	_washroom()
	kit.flush_batches(self)


func after_bake() -> void:
	apply_state()


## Reflect the story flags (called after build and whenever the story changes something here).
func apply_state() -> void:
	var named: bool = GameState.s.name_written
	if turnstile_block != null:
		turnstile_block.process_mode = Node.PROCESS_MODE_DISABLED if named else Node.PROCESS_MODE_INHERIT
		turnstile_arms.rotation_degrees.x = 0.0 if not named else 60.0
	set_interactable("late_register", not named, "Write your name in the register")
	set_interactable("turnstile", not named, "Turnstile (locked)")
	var locked: bool = GameState.s.blackout_done
	glass_block.process_mode = Node.PROCESS_MODE_INHERIT if locked else Node.PROCESS_MODE_DISABLED
	for i in glass_leaves.size():
		glass_leaves[i].position.x = (-0.62 if i == 0 else 0.62) if locked else (-1.55 if i == 0 else 1.55)
	set_interactable("glass_door", locked, "Glass door (locked)")
	if guard != null:
		guard.visible = not GameState.s.blackout_done or bool(GameState.s.chase_finished)
	set_interactable("guard", guard != null and guard.visible, "Guard")
	if lobby_clock != null:
		var t: String = GameState.s.time
		set_clock(lobby_clock, 11, 40 if t.begins_with("11:40") else 38, 0.0)
	# Chapter 4: the PA / CCTV room is open from inside once the guard has gone to the generator
	var pa_open: bool = bool(GameState.s.guard_met) or bool(GameState.s.pa_call_done)
	if pa_door_leaf != null:
		set_door("pa_door", pa_open)
	set_interactable("pa_door", not pa_open, "PA / CCTV room (locked)")
	# Chapter 5: Stair B's chain is off during the chase
	for c in chain_nodes:
		c.visible = not bool(GameState.s.stair_b_open)
	_update_biometric_text()


func _update_biometric_text() -> void:
	if biometric_screen == null:
		return
	if GameState.s.session_open:
		biometric_screen.text = "OUT NOT\nPERMITTED"
		biometric_screen.modulate = Color(1.0, 0.35, 0.3)
	elif GameState.s.biometric_in:
		biometric_screen.text = "DUPLICATE\nENTRY"
		biometric_screen.modulate = Color(1.0, 0.8, 0.3)
	else:
		biometric_screen.text = "PLACE\nFINGER"
		biometric_screen.modulate = Color(0.5, 0.9, 1.0)


# ------------------------------------------------------------------ portico (outside)

func _portico() -> void:
	var n := node(self, "Portico")
	kit.shell_box(n, Vector3(0, -0.1, 5.0), Vector3(16, 0.2, 10), "concrete_wet", true, "top")
	# canopy over the entrance + two pillars
	kit.shell_box(n, Vector3(0, H + 0.15, 2.6), Vector3(9, 0.3, 5.2), "concrete", false, "all")
	for x in [-4.0, 4.0]:
		kit.shell_box(n, Vector3(x, H / 2.0, 4.8), Vector3(0.45, H, 0.45), "wall_cream", true, "sides")
	_forecourt(n)
	for x in [-11.0, 11.0]:                              # ground beside the portico: there was none, you fell through
		kit.shell_box(n, Vector3(x, -0.11, 5.0), Vector3(6.1, 0.2, 10.0), "asphalt", true, "top")
	var gate := interactable(n, "campus_gate", "Side gate - the campus grounds", Vector3(6.4, 1.1, 7.0), Vector3(0.12, 2.2, 1.4), Color(0.16, 0.17, 0.18), true)
	gate.interacted.connect(func(_id: String) -> void:
		if entity_dir.main.story.chase_active:
			entity_dir.message("Not that way!", 1.6)
			return
		GameState.s["campus_phase"] = "visit"
		entity_dir.main.go("campus", "c_block"))
	_front_facade(n)
	text(n, "GOVT. ARTS & SCIENCE COLLEGE  ·  C-BLOCK", Vector3(0, H + 0.15, 5.22), 0.0, 44, Color(0.85, 0.82, 0.7), null, 0.005)
	# front: glass wall with double glass doors in the middle (x -1.2..1.2)
	# all six panes share one MultiMesh + one transparent material = one draw call
	var pane_defs := [Vector2(-6.0, 2.2), Vector2(-3.6, 2.2), Vector2(-1.85, 1.2), Vector2(1.85, 1.2), Vector2(3.6, 2.2), Vector2(6.0, 2.2)]
	var pane_mesh := BoxMesh.new()
	pane_mesh.size = Vector3.ONE
	var panes := MultiMesh.new()
	panes.transform_format = MultiMesh.TRANSFORM_3D
	panes.mesh = pane_mesh
	panes.instance_count = pane_defs.size()
	for i in pane_defs.size():
		var pd: Vector2 = pane_defs[i]
		panes.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(pd.y, H, 0.04)), Vector3(pd.x, H / 2.0, 0.0)))
	var pane_inst := MultiMeshInstance3D.new()
	pane_inst.multimesh = panes
	pane_inst.material_override = glass_material()
	pane_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(pane_inst)
	# the eight steel mullions: one MultiMesh = one draw call instead of eight (phone budget)
	var mull := MultiMesh.new()
	mull.transform_format = MultiMesh.TRANSFORM_3D
	var bar := BoxMesh.new()
	bar.size = Vector3(0.1, H, 0.14)
	mull.mesh = bar
	mull.instance_count = 8
	for i in 8:
		var mx: float = [-7.0, -4.8, -2.4, -1.25, 1.25, 2.4, 4.8, 7.0][i]
		mull.set_instance_transform(i, Transform3D(Basis(), Vector3(mx, H / 2.0, 0.0)))
	var mullions := MultiMeshInstance3D.new()
	mullions.multimesh = mull
	mullions.material_override = kit.material_variant("steel", "portico", {"tint": Color(0.34, 0.36, 0.4), "specular": 0.08})
	mullions.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mullions)
	kit.shell_box(n, Vector3(0, 2.85, 0.0), Vector3(2.5, H - 2.3, 0.14), "steel", true, "all")
	for i in 2:
		var leaf := node(n, "GlassLeaf%d" % i, Vector3(-1.55 if i == 0 else 1.55, 0, 0))
		glass_box(leaf, Vector3(0, 1.4, -0.02), Vector3(1.2, 2.8, 0.04), Color(0.12, 0.16, 0.2, 0.34))
		glass_leaves.append(leaf)
	# the two door pulls: one MultiMesh = one draw call
	var pull_mm := MultiMesh.new()
	pull_mm.transform_format = MultiMesh.TRANSFORM_3D
	var pull_mesh := BoxMesh.new()
	pull_mesh.size = Vector3(0.04, 0.5, 0.04)
	pull_mm.mesh = pull_mesh
	pull_mm.instance_count = 2
	pull_mm.set_instance_transform(0, Transform3D(Basis(), Vector3(-1.05, 1.1, -0.06)))
	pull_mm.set_instance_transform(1, Transform3D(Basis(), Vector3(1.05, 1.1, -0.06)))
	var pulls := MultiMeshInstance3D.new()
	pulls.multimesh = pull_mm
	pulls.material_override = kit.material_variant("steel", "pull", {"tint": Color(0.6, 0.6, 0.62), "specular": 0.3})
	pulls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(pulls)
	glass_block = blocker(n, Vector3(0, 1.4, 0.0), Vector3(2.5, 2.8, 0.2), "GlassBlock")
	# the fixed glazing either side of the doors is solid; the door gap itself is GlassBlock
	blocker(n, Vector3(-4.6, 1.6, 0.0), Vector3(6.8, 3.2, 0.2), "GlassWallBlockW")
	blocker(n, Vector3(4.6, 1.6, 0.0), Vector3(6.8, 3.2, 0.2), "GlassWallBlockE")
	interactable(n, "glass_door", "Glass door (locked)", Vector3(0, 1.3, 0.0), Vector3(2.4, 2.6, 0.26))  # wraps GlassBlock so the aim ray hits it first
	# turnstile in front of the doors + steel queue rails that funnel everyone through it
	kit.prop(n, "turnstile", Vector3(-0.55, 0, 1.6), 0.0, 1.0, true, "Turnstile")
	turnstile_arms = kit.prop(n, "turnstile_arms", Vector3(-0.38, 0.85, 1.6), 90.0, 1.0, false, "TurnstileArms")
	turnstile_block = blocker(n, Vector3(0.25, 0.6, 1.6), Vector3(1.0, 1.2, 0.2), "TurnstileBlock")
	interactable(n, "turnstile", "Turnstile (locked)", Vector3(0.2, 0.85, 1.6), Vector3(1.0, 0.5, 0.3))
	# post-and-rail queue barrier (one MultiMesh = one draw call)
	var rail_mat := kit.material_variant("steel", "rail", {"tint": Color(0.55, 0.58, 0.62), "specular": 0.2})
	var rail_segments := [[Vector2(-2.2, 1.6), Vector2(2.9, 1.6)], [Vector2(2.0, 1.6), Vector2(3.2, 1.6)],
			[Vector2(-3.6, 0.65), Vector2(-3.6, 1.6)], [Vector2(3.2, 0.65), Vector2(3.2, 1.6)]]
	var xforms: Array[Transform3D] = []
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	for seg: Array in rail_segments:
		var a: Vector3 = Vector3(seg[0].x, 0, seg[0].y)
		var b: Vector3 = Vector3(seg[1].x, 0, seg[1].y)
		var mid := (a + b) / 2.0
		var rail_len := a.distance_to(b)
		var along_x := absf(a.x - b.x) > absf(a.z - b.z)
		var rail_sz := Vector3(rail_len if along_x else 0.05, 0.05, 0.05 if along_x else rail_len)
		xforms.append(Transform3D(Basis().scaled(rail_sz), mid + Vector3(0, 0.92, 0)))
		for p in [a, b]:
			xforms.append(Transform3D(Basis().scaled(Vector3(0.05, 0.95, 0.05)), p + Vector3(0, 0.48, 0)))
	var rail_mm := MultiMesh.new()
	rail_mm.transform_format = MultiMesh.TRANSFORM_3D
	rail_mm.mesh = unit
	rail_mm.instance_count = xforms.size()
	for i in xforms.size():
		rail_mm.set_instance_transform(i, xforms[i])
	var rail_inst := MultiMeshInstance3D.new()
	rail_inst.multimesh = rail_mm
	rail_inst.material_override = rail_mat
	rail_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(rail_inst)
	# guard cabin (east, outside the glass): window faces the path (west)
	var cab := node(n, "GuardCabin", Vector3(5.6, 0, 4.0))
	# four real walls with a glazed window in the west wall, so the guard is visible from the portico
	kit.shell_boxes(cab, [
		[Vector3(1.15, 1.3, 0), Vector3(0.1, 2.6, 2.8)],
		[Vector3(0, 1.3, -1.35), Vector3(2.4, 2.6, 0.1)],
		[Vector3(0, 1.3, 1.35), Vector3(2.4, 2.6, 0.1)],
		[Vector3(-1.15, 0.55, 0), Vector3(0.1, 1.1, 2.8)],
		[Vector3(-1.15, 2.3, 0), Vector3(0.1, 0.6, 2.8)],
		[Vector3(-1.15, 1.55, -1.1), Vector3(0.1, 0.9, 0.6)],
		[Vector3(-1.15, 1.55, 1.1), Vector3(0.1, 0.9, 0.6)],
	], "wall_cream", true, "CabinWalls")
	glass_box(cab, Vector3(-1.19, 1.55, 0), Vector3(0.02, 0.9, 1.6), Color(0.10, 0.13, 0.16, 0.24))
	kit.shell_box(cab, Vector3(0, 2.7, 0), Vector3(2.6, 0.2, 3.0), "concrete", false, "all")
	kit.shell_box(cab, Vector3(-1.4, 1.0, 0), Vector3(0.4, 0.06, 1.8), "wood", true, "all")
	text(cab, "SECURITY", Vector3(-1.19, 2.25, 0), -90.0, 40, Color(0.12, 0.12, 0.14))
	guard = kit.prop(cab, "char_guard", Vector3(-0.3, 0, 0.2), -90.0, 1.0, false, "Guard")
	# the guard's seated pose is baked into the static character mesh
	interactable(cab, "guard", "Guard", Vector3(-0.3, 1.2, 0.2), Vector3(0.6, 1.8, 0.6))
	kit.batch_prop(cab, "plastic_monobloc_chair_01", Vector3(0.3, 0, 0.6), -90.0)
	# the late-entry register on the counter
	var reg := box(cab, Vector3(-1.45, 1.06, 0.2), Vector3(0.34, 0.05, 0.46), Color(0.15, 0.22, 0.45), false, "LateRegister")
	reg.rotation_degrees.y = 8.0
	interactable(cab, "late_register", "Write your name in the register", Vector3(-1.5, 1.1, 0.2), Vector3(0.6, 0.3, 0.7))
	kit.add_lamp(cab, Vector3(0.1, 2.4, 0), 1.0, 6.0, TUBE, "", 90.0)
	kit.add_lamp(n, Vector3(-2.6, H - 0.2, 2.8), 1.2, 10.0, Color(1.0, 0.9, 0.7), "", 0.0)
	kit.add_lamp(n, Vector3(2.6, H - 0.2, 2.8), 1.2, 10.0, Color(1.0, 0.9, 0.7), "", 0.0)
	kit.add_lamp(n, Vector3(0.0, H - 0.25, 7.6), 0.85, 9.0, Color(0.82, 0.9, 1.0), "", 0.0, false)
	# portico dressing is deliberately minimal to stay inside the phone draw-call budget
	volume(n, "portico", Vector3(0, 1.5, 5.0), Vector3(16, 3, 10))
	volume(n, "forecourt", Vector3(0, 1.5, 18.0), Vector3(28, 3, 16))
	volume(n, "near_cabin", Vector3(3.6, 1.5, 4.0), Vector3(3.0, 3, 4.0))
	# rain (cheap CPU particles beyond the canopy)
	rain = CPUParticles3D.new()
	rain.amount = 600
	rain.lifetime = 0.8
	rain.position = Vector3(0, 7.5, 17.5)
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(12.5, 0.2, 8.0)
	rain.direction = Vector3(0.05, -1, 0)
	rain.spread = 2.0
	rain.gravity = Vector3(0, -30, 0)
	rain.initial_velocity_min = 12.0
	rain.initial_velocity_max = 15.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.35, 0.012)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = Color(0.6, 0.65, 0.75, 0.35)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = dm
	rain.mesh = drop
	n.add_child(rain)


# ------------------------------------------------------------------ front facade (outside)

## The institutional front above the entrance canopy: a second storey with six window bays,
## parapet and cornice, plus lower wings so the block reads as a real building from the gate.
func _front_facade(n: Node3D) -> void:
	# upper storey band (behind the canopy, visible above it)
	kit.shell_box(n, Vector3(0, 4.72, -0.18), Vector3(24.0, 3.15, 0.34), "wall_cream", false, "sides", "FacadeUpper")
	# window surrounds, sills, lintels - merged into one concrete mesh
	var frames: Array = []
	for i in 6:
		var x := -10.2 + i * 4.08
		frames.append([Vector3(x, 3.79, 0.03), Vector3(2.72, 0.10, 0.24)])
		frames.append([Vector3(x, 5.34, 0.03), Vector3(2.72, 0.12, 0.24)])
		frames.append([Vector3(x - 1.32, 4.57, 0.03), Vector3(0.12, 1.62, 0.24)])
		frames.append([Vector3(x + 1.32, 4.57, 0.03), Vector3(0.12, 1.62, 0.24)])
	kit.shell_boxes(n, frames, "concrete", false, "FacadeFrames")
	# dark window panes (one MultiMesh / one call), two of them lit weakly from inside
	var pane := BoxMesh.new()
	pane.size = Vector3.ONE
	var dark := MultiMesh.new()
	dark.transform_format = MultiMesh.TRANSFORM_3D
	dark.mesh = pane
	dark.instance_count = 4
	var lit := MultiMesh.new()
	lit.transform_format = MultiMesh.TRANSFORM_3D
	lit.mesh = pane
	lit.instance_count = 2
	var di := 0
	var li := 0
	for i in 6:
		var x := -10.2 + i * 4.08
		var xf := Transform3D(Basis().scaled(Vector3(2.52, 1.5, 0.03)), Vector3(x, 4.57, 0.07))
		if absf(x) > 5.0 and absf(x) < 7.0:
			lit.set_instance_transform(li, xf)
			li += 1
		else:
			dark.set_instance_transform(di, xf)
			di += 1
	var dark_inst := MultiMeshInstance3D.new()
	dark_inst.multimesh = dark
	dark_inst.material_override = glass_material(Color(0.05, 0.07, 0.09, 0.55))
	dark_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(dark_inst)
	var lit_mat := StandardMaterial3D.new()
	lit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit_mat.albedo_color = Color(0.34, 0.27, 0.16)
	lit_mat.emission_enabled = true
	lit_mat.emission = Color(0.62, 0.44, 0.22)
	lit_mat.emission_energy_multiplier = 0.9
	var lit_inst := MultiMeshInstance3D.new()
	lit_inst.multimesh = lit
	lit_inst.material_override = lit_mat
	lit_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(lit_inst)
	# cornice, parapet and the two pilasters framing the entrance
	kit.shell_boxes(n, [
		[Vector3(0, 3.28, 0.05), Vector3(24.4, 0.14, 0.5)],
		[Vector3(0, 6.44, -0.08), Vector3(24.4, 0.26, 0.62)],
		[Vector3(0, 6.62, -0.08), Vector3(24.6, 0.10, 0.70)],
		[Vector3(-7.75, 3.3, 0.18), Vector3(0.6, 6.6, 0.9)],
		[Vector3(7.75, 3.3, 0.18), Vector3(0.6, 6.6, 0.9)],
	], "concrete", false, "FacadeBands")
	# lower wings either side of the entrance glazing
	kit.shell_boxes(n, [
		[Vector3(-10.2, 1.57, 0.0), Vector3(4.0, 3.15, 0.34)],
		[Vector3(10.2, 1.57, 0.0), Vector3(4.0, 3.15, 0.34)],
	], "wall_cream", false, "FacadeWings")
	kit.shell_boxes(n, [
		[Vector3(-10.2, 1.62, 0.19), Vector3(1.5, 1.25, 0.08)],
		[Vector3(10.2, 1.62, 0.19), Vector3(1.5, 1.25, 0.08)],
	], "dark", false, "FacadeWingWindows")


# ------------------------------------------------------------------ forecourt (outside, G-FORECOURT)

## The campus forecourt behind the chained gate: wet driveway, verges, boundary wall, gate lamps,
## bike rack, dumpster and tree silhouettes. It exists to make the entrance a believable place and to
## answer "why can't I leave?" - the gate is chained and the only route is the front doors.
## Call once from _portico(); it adds no triggers and no level transitions.
func _forecourt(n: Node3D) -> void:
	# asphalt driveway (slightly darker + wet) from the portico slab to the gate
	kit.shell_box(n, Vector3(0, -0.1, 17.9), Vector3(16.0, 0.2, 15.8), "asphalt", true, "top", "ForecourtDrive")
	# grass verges either side, one merged mesh
	kit.shell_boxes(n, [
		[Vector3(-11.1, -0.1, 17.9), Vector3(5.8, 0.2, 15.8)],
		[Vector3(11.1, -0.1, 17.9), Vector3(5.8, 0.2, 15.8)],
	], "grass", true, "ForecourtVerges")
	# kerbs between drive and verge
	kit.shell_boxes(n, [
		[Vector3(-8.12, -0.03, 17.9), Vector3(0.24, 0.16, 15.8)],
		[Vector3(8.12, -0.03, 17.9), Vector3(0.24, 0.16, 15.8)],
	], "kerb", true, "ForecourtKerbs")
	# boundary wall: sides + back with a gate opening; posts and coping in the same batch
	kit.shell_boxes(n, [
		[Vector3(-14.0, 1.15, 13.0), Vector3(0.3, 2.3, 26.0)],
		[Vector3(14.0, 1.15, 13.0), Vector3(0.3, 2.3, 26.0)],
		[Vector3(-11.0, 1.15, 0.15), Vector3(6.0, 2.3, 0.3)],
		[Vector3(11.0, 1.15, 0.15), Vector3(6.0, 2.3, 0.3)],
		[Vector3(-8.35, 1.15, 25.9), Vector3(11.0, 2.3, 0.3)],
		[Vector3(8.35, 1.15, 25.9), Vector3(11.0, 2.3, 0.3)],
		[Vector3(-2.72, 1.45, 25.9), Vector3(0.55, 2.9, 0.55)],
		[Vector3(2.72, 1.45, 25.9), Vector3(0.55, 2.9, 0.55)],
		[Vector3(-9.0, 1.45, 2.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(9.0, 1.45, 2.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(-9.0, 1.45, 7.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(9.0, 1.45, 7.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(-9.0, 1.45, 12.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(9.0, 1.45, 12.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(-9.0, 1.45, 17.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(9.0, 1.45, 17.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(-9.0, 1.45, 22.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(9.0, 1.45, 22.0), Vector3(0.5, 2.9, 0.5)],
		[Vector3(-14.0, 2.34, 13.0), Vector3(0.5, 0.08, 26.1)],
		[Vector3(14.0, 2.34, 13.0), Vector3(0.5, 0.08, 26.1)],
		[Vector3(-11.0, 2.34, 0.15), Vector3(6.0, 0.08, 0.5)],
		[Vector3(11.0, 2.34, 0.15), Vector3(6.0, 0.08, 0.5)],
		[Vector3(-8.35, 2.34, 25.9), Vector3(11.0, 0.08, 0.5)],
		[Vector3(8.35, 2.34, 25.9), Vector3(11.0, 0.08, 0.5)],
	], "concrete", true, "CompoundWall")
	# the chained gate itself (original Blender asset) + its collision
	kit.prop(n, "compound_gate", Vector3(0, 0, 25.9), 0.0, 1.15, false, "CompoundGate")
	blocker(n, Vector3(0, 1.2, 25.9), Vector3(5.2, 2.4, 0.35), "GateBlock")
	# two gate lamps on the verge, warm sodium + cold mercury, lighting the wall and driveway
	kit.batch_prop(n, "street_lamp", Vector3(-9.6, 0, 18.0), 0.0, 1.0, true)
	kit.batch_prop(n, "street_lamp", Vector3(9.6, 0, 12.5), 180.0, 1.0, true)
	kit.add_lamp(n, Vector3(-8.57, 4.07, 18.0), 1.65, 24.0, Color(1.0, 0.72, 0.44), "", 0.0, false)
	kit.add_lamp(n, Vector3(8.57, 4.07, 12.5), 1.55, 24.0, Color(0.76, 0.85, 1.0), "", 0.0, false)
	# campus sign over the gate
	kit.prop(n, "sign_plate", Vector3(0, 2.15, 25.66), 180.0, 2.8, false, "GateSignPlate")
	kit.text(n, "GOVT. ARTS & SCIENCE COLLEGE\nGATE CLOSED 22:00", Vector3(0, 2.15, 25.59), 180.0,
			28, Color(0.86, 0.83, 0.72), null, 0.0023)
	# dressing: bike rack, dumpster, tree silhouettes beyond the wall
	kit.prop(n, "bike_rack", Vector3(-11.4, 0, 12.4), 90.0, 1.0, true, "BikeRack")
	kit.prop(n, "dumpster", Vector3(11.6, 0.62, 22.2), 90.0, 1.0, true, "Dumpster")
	for t: Array in [[-16.5, 12.0, 1.0], [-16.8, 20.5, 0.86], [16.4, 11.2, 0.9], [16.9, 19.0, 1.05]]:
		kit.batch_prop(n, "night_tree", Vector3(t[0], 0, t[1]), 35.0, t[2], false)
	# External CC0 overgrowth: unmown verge grass along the kerbs, clumps against the boundary
	# walls, and a nettle bank at the gate posts and the waiting bench.
	var vrng := RandomNumberGenerator.new()
	vrng.seed = 20261213
	for i in 16:
		var side := -1.0 if i % 2 == 0 else 1.0
		var vz := 11.3 + float(i) * 0.86 + vrng.randf_range(-0.25, 0.25)
		var vx := side * vrng.randf_range(8.5, 9.4)
		kit.batch_prop(n, "grass_tuft", Vector3(vx, 0, vz), vrng.randf_range(0, 360), vrng.randf_range(2.4, 3.6), false)
	for i in 8:
		var side2 := 1.0 if i % 2 == 0 else -1.0
		var vz2 := 11.0 + float(i) * 1.8 + vrng.randf_range(-0.4, 0.4)
		var vx2 := side2 * vrng.randf_range(11.4, 12.9)
		kit.batch_prop(n, "grass_clump", Vector3(vx2, 0, vz2), vrng.randf_range(0, 360), vrng.randf_range(3.4, 4.8), false)
	for p in [Vector3(-13.35, 0, 25.2), Vector3(13.35, 0, 25.2), Vector3(-13.5, 0, 20.4),
			Vector3(13.5, 0, 16.0), Vector3(-3.35, 0, 25.15), Vector3(3.35, 0, 25.15),
			Vector3(-10.2, 0, 19.5), Vector3(-8.6, 0, 20.05), Vector3(9.35, 0, 12.15),
			Vector3(-9.3, 0, 11.7)]:
		kit.batch_prop(n, "nettle_clump", p, vrng.randf_range(0, 360), vrng.randf_range(5.6, 7.4), false)
	# a painted waiting bench by the gate, on a small concrete pad
	kit.shell_box(n, Vector3(-9.4, 0.02, 19.7), Vector3(1.5, 0.05, 0.8), "concrete", false, "top")
	kit.prop(n, "bench_painted", Vector3(-9.4, 0.045, 19.7), 90.0, 1.0, true, "GateBench")
	# puddle sheen is handled by the asphalt material; a drain grate at the slab edge
	kit.shell_box(n, Vector3(0.0, 0.01, 10.25), Vector3(2.4, 0.02, 0.3), "steel", false, "top", "ForecourtDrain")


# ------------------------------------------------------------------ lobby

func _lobby() -> void:
	var n := node(self, "Lobby")
	# R4 dressing lives in one group so it is culled while the player is out on the portico
	r4_group = node(self, "R4Entities")
	kit.room_slabs(n, -7, 0, 7, -12, "floor", "ceiling", H)
	# west wall: solid part with the directory, then the admin office glass, then the admin door
	kit.wall_z(n, -7.0, 0.0, -12.0, [[-6.5, 4.0, 2.6], [-10.6, 1.1]], "wall", H)
	# east wall: PA / CCTV room door, opening into the canteen corridor
	kit.wall_z(n, 7.0, 0.0, -12.0, [[-3.5, 1.1], [-9.2, 3.2, 2.8]], "wall", H)
	# north wall: lift in the middle, Stair A vestibule at the west end
	kit.wall_x(n, -12.0, -7.0, 7.0, [[-5.0, 1.4], [0.0, 1.6, 2.4]], "wall", H)
	# small stub wall carrying the biometric machine (inside, east of the doors)
	kit.shell_box(n, Vector3(2.6, H / 2.0, -0.2), Vector3(0.9, H, 0.25), "wall", true, "sides")
	kit.prop(n, "biometric", Vector3(2.6, 1.35, -0.33), 180.0, 1.4, false, "Biometric")
	biometric_screen = text(n, "PLACE\nFINGER", Vector3(2.6, 1.43, -0.42), 180.0, 18, Color(0.5, 0.9, 1.0), null, 0.0022)
	text(n, "BIOMETRIC ATTENDANCE · IN / OUT", Vector3(2.6, 1.78, -0.34), 180.0, 18, Color(0.15, 0.15, 0.18), null, 0.003)
	interactable(n, "biometric", "Biometric machine", Vector3(2.6, 1.35, -0.45), Vector3(0.45, 0.55, 0.3))
	# directory board (west wall) -> fold-out map
	kit.shell_box(n, Vector3(-6.86, 1.65, -2.4), Vector3(0.06, 1.5, 2.3), "wood", false)
	kit.shell_box(n, Vector3(-6.83, 1.65, -2.4), Vector3(0.03, 1.4, 2.2), "dark", false)
	text(n, "DIRECTORY", Vector3(-6.79, 2.18, -2.4), 90.0, 56, Color(0.9, 0.88, 0.8))
	text(n, "GROUND  LOBBY · ADMIN · PA ROOM · CANTEEN\nFIRST   101 · 102 · LIBRARY · COMPUTER LAB · HOD\nSECOND  —", Vector3(-6.79, 1.55, -2.4), 90.0, 26, Color(0.8, 0.8, 0.84), null, 0.004)
	kit.shell_box(n, Vector3(-6.78, 1.05, -1.6), Vector3(0.02, 0.36, 0.28), "paper", false, "all", "MapSheets")
	text(n, "MAPS\nTAKE ONE", Vector3(-6.76, 1.05, -1.6), 90.0, 16, Color(0.1, 0.1, 0.12), null, 0.0025)
	interactable(n, "directory", "Take a fold-out map", Vector3(-6.75, 1.5, -2.2), Vector3(0.2, 1.4, 2.4))
	# notice boards (west + north)
	notice_board(n, Vector3(3.6, 1.6, -11.86), 0.0, 3.0, ["PRACTICAL RECORD\nSUBMISSION\n9:00 AM TOMORROW\n- HOD", "BIOMETRIC OUT\nPUNCH\nMANDATORY", "NO RAGGING\nIT IS A CRIME", "FEE DUE DATE\n30 NOV"])
	interactable(n, "notice_lobby", "Read the notices", Vector3(3.6, 1.6, -11.7), Vector3(3.0, 1.1, 0.3))
	# lift (out of order)
	for x in [-0.42, 0.42]:
		kit.shell_box(n, Vector3(x, 1.2, -11.93), Vector3(0.82, 2.4, 0.06), "steel", true)
	text(n, "LIFT", Vector3(0, 2.6, -11.88), 0.0, 40, Color(0.9, 0.88, 0.8))
	kit.shell_box(n, Vector3(0.35, 1.5, -11.88), Vector3(0.22, 0.3, 0.01), "paper", false)
	text(n, "OUT OF\nORDER", Vector3(0.35, 1.5, -11.87), 0.0, 16, Color(0.6, 0.05, 0.05), null, 0.0025)
	interactable(n, "lift_g", "Lift", Vector3(0, 1.2, -11.8), Vector3(1.7, 2.4, 0.3))
	# Stair A vestibule (north-west): a short passage to the stairwell door
	kit.room_slabs(n, -6.2, -12, -3.8, -14.5, "floor", "ceiling", H)
	kit.wall_z(n, -6.2, -12.0, -14.5, [], "wall", H)
	kit.wall_z(n, -3.8, -12.0, -14.5, [], "wall", H)
	kit.wall_x(n, -14.5, -6.2, -3.8, [], "wall", H)
	kit.shell_box(n, Vector3(-5.0, 1.15, -14.36), Vector3(1.2, 2.3, 0.06), "door_green", true)
	text(n, "STAIR A  ↑ 1", Vector3(-5.0, 2.55, -14.3), 0.0, 40, Color(0.95, 0.93, 0.85))
	interactable(n, "stair_a", "Stair A", Vector3(-5.0, 1.2, -14.2), Vector3(1.2, 2.3, 0.3))
	# PA / CCTV room door (east wall, locked until the guard has gone to the generator)
	pa_door_leaf = swing_door(n, "pa_door", Vector3(6.95, 0, -2.95), 1.1, true, "door", 95.0)
	text(n, "PA / CCTV ROOM\nSTAFF ONLY", Vector3(6.9, 2.45, -3.5), -90.0, 24, Color(0.95, 0.93, 0.85), null, 0.0035)
	interactable(n, "pa_door", "PA / CCTV room", Vector3(6.85, 1.2, -3.5), Vector3(0.3, 2.3, 1.1))
	# furniture: authored reception desk (drawers, worktop, pigeonholes, monitor)
	kit.batch_prop(n, "reception_desk", Vector3(-3.0, 0, -6.0), 0.0, 1.0, true)
	text(n, "ENQUIRY", Vector3(-3.0, 0.82, -5.52), 0.0, 30, Color(0.92, 0.9, 0.82), null, 0.0035)
	for i in 4:
		kit.batch_prop(n, "plastic_monobloc_chair_01", Vector3(6.3, 0, -5.4 - i * 0.7), -90.0)
	kit.batch_prop(n, "water_cooler", Vector3(-6.5, 0.0, -0.6), 90.0, 1.0, true)
	kit.batch_prop(n, "fire_buckets", Vector3(6.85, 0.0, -1.4), -90.0)
	kit.prop(n, "security_camera_02", Vector3(-6.7, 3.25, -11.6), 45.0)
	lobby_clock = wall_clock(n, Vector3(-2.0, 2.7, -11.9), 0.0, 11, 38)
	# R2 dressing: a waiting bench, a bin, a second notice board and a wall sign
	kit.prop(n, "bench_desk", Vector3(-6.25, 0, -7.6), 90.0, 1.0, true, "LobbyBench")
	notice_board(n, Vector3(6.86, 1.55, -7.6), -90.0, 1.8, ["EXAMINATION\nNOV 2026\nTIMETABLE", "HOSTEL\nALLOCATION", "ANTI-RAGGING\nCOMMITTEE"])
	box(n, Vector3(1.5, 0.32, -11.2), Vector3(0.38, 0.64, 0.38), Color(0.18, 0.32, 0.24), true, "LobbyBin")
	text(n, "SILENCE PLEASE", Vector3(3.0, 2.72, -11.9), 0.0, 34, Color(0.85, 0.82, 0.72), null, 0.0045)
	kit.fan(n, -3.0, -3.5, H)
	kit.fan(n, 3.0, -3.5, H)
	# R4: the warden patrols the closed building. He starts in the canteen, so the entrance stays quiet.
	var wfig := kit.prop(r4_group, "char_warden", Vector3(13.0, 0, -9.2), -90.0, 1.0, false, "Warden")
	kit.live(wfig, "walk", 0.9)
	var torch := SpotLight3D.new()
	torch.position = Vector3(0, 1.72, -0.1)
	torch.rotation_degrees = Vector3(-7, 0, 0)
	torch.light_color = Color(1.0, 0.92, 0.74)
	torch.light_energy = 2.4
	torch.spot_range = 9.0
	torch.spot_angle = 30.0
	torch.shadow_enabled = false
	torch.light_bake_mode = Light3D.BAKE_DISABLED
	var wskel := wfig.find_child("Skeleton3D", true, false) as Skeleton3D
	if wfig.has_meta("art_v2") and wskel != null and wskel.find_bone("DEF-hand.R") >= 0:
		# v2: the beam is held in the right hand (the torch model already sits there): bone attachment,
		# aimed along the figure's forward (+Z) with a slight downward pitch.
		var hb := wskel.find_bone("DEF-hand.R")
		var att := BoneAttachment3D.new()
		att.name = "TorchHand"
		wskel.add_child(att)
		att.bone_name = "DEF-hand.R"
		var want := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(7.0))      # -Z -> +Z, nose down
		torch.transform = Transform3D(wskel.get_bone_global_rest(hb).basis.inverse() * want, Vector3(0, 0.1, 0))
		att.add_child(torch)
	else:
		wfig.add_child(torch)
	warden = WardenEntity.new()
	entity(warden)
	warden.configure([Vector3(13.0, 0, -9.2), Vector3(8.6, 0, -9.2), Vector3(5.0, 0, -9.2),
			Vector3(0.0, 0, -9.2), Vector3(-4.4, 0, -9.2), Vector3(-4.4, 0, -4.6),
			Vector3(0.4, 0, -4.6), Vector3(4.4, 0, -6.0), Vector3(4.4, 0, -9.2)], wfig, 0.85)
	kit.fan(n, -3.0, -8.5, H)
	kit.fan(n, 3.0, -8.5, H)
	kit.add_lamp(n, Vector3(-3.0, H - 0.28, -6.0), 1.0, 9.0, TUBE, "", 0.0, true, true)
	kit.add_lamp(n, Vector3(3.0, H - 0.28, -6.0), 1.0, 9.0, TUBE)
	kit.add_lamp(n, Vector3(0.0, H - 0.28, -1.5), 0.9, 8.0, TUBE)
	kit.add_lamp(n, Vector3(-5.0, H - 0.28, -13.2), 0.6, 5.0, TUBE, "", 90.0)
	volume(n, "lobby", Vector3(0, 1.5, -6), Vector3(14, 3, 12))


# ------------------------------------------------------------------ admin office (locked, behind glass)

func _admin() -> void:
	var n := node(self, "Admin")
	kit.room_slabs(n, -13, -3, -7, -12, "floor", "ceiling", H)
	kit.wall_z(n, -13.0, -3.0, -12.0, [], "wall", H)
	kit.wall_x(n, -3.0, -13.0, -7.0, [], "wall", H)
	kit.wall_x(n, -12.0, -13.0, -7.0, [], "wall", H)
	# glass partition in the lobby's west wall gap (z -4.5..-8.5)
	box(n, Vector3(-7.0, 1.3, -6.5), Vector3(0.04, 2.6, 4.0), Color(0.5, 0.6, 0.65, 0.25), true, "AdminGlass")
	for z in [-4.5, -6.5, -8.5]:
		kit.shell_box(n, Vector3(-7.0, 1.3, z), Vector3(0.08, 2.6, 0.08), "steel", false)
	text(n, "ADMINISTRATIVE OFFICE", Vector3(-6.92, 2.85, -6.5), 90.0, 30, Color(0.95, 0.93, 0.85))
	kit.shell_box(n, Vector3(-6.95, 1.15, -10.6), Vector3(0.06, 2.3, 1.1), "door", true)
	interactable(n, "admin_door", "Admin office", Vector3(-6.85, 1.2, -10.6), Vector3(0.3, 2.3, 1.1))
	kit.batch_prop(n, "reception_desk", Vector3(-10.0, 0, -5.0), 0.0, 0.92, true)
	for i in 2:
		kit.batch_prop(n, "painted_wooden_table", Vector3(-10.2, 0, -8.0 - i * 2.2), 0.0, 0.6, true)
		kit.batch_prop(n, "plastic_monobloc_chair_01", Vector3(-10.2, 0, -8.7 - i * 2.2), 0.0)
	kit.batch_prop(n, "plastic_monobloc_chair_01", Vector3(-10.0, 0, -5.75), 0.0)
	kit.prop(n, "drawer_cabinet", Vector3(-12.6, 0, -6.0), 90.0, 1.0, true)
	kit.batch_prop(n, "cardboard_box_01", Vector3(-12.3, 0, -9.0), 20.0)
	kit.add_lamp(n, Vector3(-10.0, H - 0.28, -7.5), 0.45, 6.0, TUBE, "", 90.0)


# ------------------------------------------------------------------ PA / CCTV room (Ch4)

func _pa_room() -> void:
	var n := node(self, "PARoom")
	kit.room_slabs(n, 7.0, -1.4, 11.6, -4.2, "floor", "ceiling", H)
	kit.wall_x(n, -1.4, 7.0, 11.6, [], "wall", H)
	kit.wall_x(n, -4.2, 7.0, 11.6, [], "wall", H)
	kit.wall_z(n, 11.6, -1.4, -4.2, [], "wall", H)
	text(n, "P.A. / C.C.T.V.", Vector3(11.55, 2.55, -2.8), -90.0, 30, Color(0.9, 0.88, 0.8))

	# console desk under the monitor bank (authored: CRT bank, cable tray, radio)
	kit.prop(n, "cctv_console", Vector3(10.55, 0, -2.8), -90.0, 1.0, true, "ConsoleCabinet")

	# the big monitor: the double, sitting in 101 (silhouette on a dark screen)
	box(n, Vector3(11.52, 1.42, -3.45), Vector3(0.06, 0.72, 1.05), Color(0.04, 0.07, 0.06), false)
	box(n, Vector3(11.46, 1.28, -3.45), Vector3(0.015, 0.22, 0.2), Color(0.03, 0.04, 0.035), false)
	box(n, Vector3(11.46, 1.52, -3.45), Vector3(0.015, 0.1, 0.1), Color(0.05, 0.06, 0.05), false)
	text(n, "CAM 04  101  ·  11:38 PM", Vector3(11.49, 1.0, -3.45), -90.0, 14, Color(0.45, 0.85, 0.62), null, 0.0018)

	# printer + access-log terminal + P.A. console
	kit.shell_box(n, Vector3(10.55, 0.9, -1.85), Vector3(0.62, 0.24, 0.5), "steel", true, "all", "PhotoPrinter")
	box(n, Vector3(10.55, 1.06, -1.86), Vector3(0.4, 0.02, 0.3), Color(0.92, 0.9, 0.8), false)
	kit.shell_box(n, Vector3(10.55, 0.9, -3.85), Vector3(0.56, 0.24, 0.46), "steel_dark", true, "all", "AccessTerminal")
	box(n, Vector3(10.55, 1.05, -3.85), Vector3(0.34, 0.03, 0.28), Color(0.92, 0.9, 0.8), false)
	kit.shell_box(n, Vector3(9.1, 0.75, -1.62), Vector3(2.0, 0.08, 0.46), "wood", true, "all", "PADesk")
	kit.shell_box(n, Vector3(9.1, 0.98, -1.62), Vector3(0.55, 0.34, 0.34), "steel_dark", true, "all", "PAConsole")
	box(n, Vector3(9.1, 1.2, -1.62), Vector3(0.08, 0.14, 0.08), Color(0.6, 0.35, 0.2))
	text(n, "PLAYBACK", Vector3(9.1, 1.03, -1.44), 0.0, 12, Color(0.9, 0.8, 0.4), null, 0.0016)
	kit.batch_prop(n, "plastic_monobloc_chair_01", Vector3(9.7, 0, -3.0), 90.0)
	kit.batch_prop(n, "cardboard_box_01", Vector3(11.0, 0, -4.0), 15.0)

	interactable(n, "cctv_monitor", "The monitor bank", Vector3(11.25, 1.42, -3.45), Vector3(0.5, 1.0, 1.3))
	interactable(n, "cctv_print", "The photo printer", Vector3(10.55, 1.0, -1.85), Vector3(0.7, 0.4, 0.6))
	interactable(n, "access_log", "The access-log terminal", Vector3(10.55, 1.0, -3.85), Vector3(0.66, 0.4, 0.6))
	interactable(n, "pa_playback", "P.A. playback", Vector3(9.1, 1.05, -1.62), Vector3(0.7, 0.5, 0.6))
	wall_clock(n, Vector3(8.0, 2.52, -1.53), 180.0, 11, 40)
	notice_board(n, Vector3(9.55, 1.75, -1.53), 180.0, 1.9,
			["DUTY ROSTER\nNIGHT SHIFT", "CAM 02 - CANTEEN\nCHECK 23:00", "REPORT ALL\nFAULTS TO OFFICE"])
	volume(n, "pa_room", Vector3(9.3, 1.5, -2.8), Vector3(4.4, 3.0, 2.6))
	kit.add_lamp(n, Vector3(9.3, H - 0.28, -2.8), 0.6, 6.0, TUBE, "", 90.0)
	# R4: CAM 02 watches the room. Moving inside its cone is logged; standing still or leaving clears it.
	box(r4_group, Vector3(11.32, 2.92, -4.02), Vector3(0.16, 0.12, 0.22), Color(0.11, 0.11, 0.12), false, "CameraBody")
	box(r4_group, Vector3(11.46, 2.92, -4.02), Vector3(0.14, 0.05, 0.05), Color(0.16, 0.16, 0.17), false, "CameraBracket")
	box(r4_group, Vector3(11.21, 2.92, -4.02), Vector3(0.02, 0.07, 0.07), Color(0.05, 0.12, 0.14), false, "CameraLens")
	monitor_led = box(r4_group, Vector3(11.24, 2.9, -3.93), Vector3(0.04, 0.04, 0.04), Color(0.8, 0.08, 0.06), false, "CameraLed")
	monitor_led.visible = false
	monitor_entity = MonitorEntity.new()
	entity(monitor_entity)
	monitor_entity.configure(Vector3(11.32, 2.92, -4.02), Vector3(-1.0, 0, 0.18), 54.0, 8.0)


# ------------------------------------------------------------------ canteen corridor, kitchen door, Stair B

func _canteen() -> void:
	var n := node(self, "Canteen")
	kit.room_slabs(n, 7, -7.6, 22, -10.8, "floor", "ceiling", H)
	kit.wall_x(n, -10.8, 7.0, 22.0, [[10.5, 2.4, 2.3], [14.5, 2.4, 2.3], [18.5, 1.1]], "wall", H)
	kit.wall_x(n, -7.6, 7.0, 22.0, [[11.0, 1.1]], "wall", H)
	kit.wall_z(n, 22.0, -7.6, -10.8, [[-9.2, 1.4]], "wall", H)
	for x in [10.5, 14.5]:
		kit.prop(n, "rollershutter_door", Vector3(x, 0, -10.82), 0.0, 1.0, false)
		blocker(n, Vector3(x, 1.2, -10.85), Vector3(2.4, 2.4, 0.2))
	text(n, "CANTEEN", Vector3(12.5, 2.75, -10.68), 0.0, 48, Color(0.95, 0.93, 0.85))
	kit.shell_box(n, Vector3(18.5, 1.15, -10.75), Vector3(1.1, 2.3, 0.06), "door", true)
	text(n, "KITCHEN", Vector3(18.5, 2.45, -10.7), 0.0, 32, Color(0.95, 0.93, 0.85))
	interactable(n, "kitchen_door", "Kitchen door", Vector3(18.5, 1.2, -10.6), Vector3(1.1, 2.3, 0.3))
	# Stair B (emergency) at the east end: chained shut until the finale
	kit.shell_box(n, Vector3(21.95, 1.15, -9.2), Vector3(0.06, 2.3, 1.4), "door_green", true)
	text(n, "STAIR B\nEMERGENCY EXIT", Vector3(21.9, 2.55, -9.2), -90.0, 26, Color(0.95, 0.93, 0.85), null, 0.0035)
	for k in 7:
		chain_nodes.append(box(n, Vector3(21.88, 0.7 + k * 0.12, -9.6 + k * 0.13), Vector3(0.05, 0.05, 0.12), Color(0.35, 0.35, 0.38)))
	chain_nodes.append(box(n, Vector3(21.85, 1.05, -9.2), Vector3(0.08, 0.12, 0.1), Color(0.6, 0.5, 0.2), false, "Padlock"))
	interactable(n, "stair_b", "Stair B", Vector3(21.85, 1.2, -9.2), Vector3(0.3, 2.3, 1.4))
	kit.batch_prop(n, "fire_buckets", Vector3(17.0, 0.0, -7.72), 180.0)
	kit.prop(n, "korean_fire_extinguisher_01", Vector3(20.8, 0, -7.75), 180.0)
	# serving counter against the north wall, tray stack + menu board included
	kit.prop(n, "canteen_counter", Vector3(11.5, 0, -8.30), 0.0, 1.0, true, "CanteenCounter")
	# staff lockers beside the kitchen door
	kit.prop(n, "locker_bank", Vector3(20.9, 0, -7.9), 0.0, 1.0, true, "CanteenLockers")
	text(n, "MENU  ·  TODAY", Vector3(11.5, 1.98, -7.735), 180.0, 26, Color(0.88, 0.86, 0.72), null, 0.003)
	kit.prop(n, "vent_grille", Vector3(15.2, 2.35, -7.67), 180.0, 1.25, false, "CanteenVent")
	kit.prop(n, "fire_hose", Vector3(9.0, 1.3, -10.72), 180.0, 1.0, false, "CanteenHose")
	kit.prop(n, "exit_sign", Vector3(21.9, 2.9, -8.7), -90.0, 1.0, false, "ExitSignB")
	# dining furniture east of the serving counter, clear of the kitchen and Stair B doors
	for spec in [[15.1, -9.15, 0.0], [17.1, -9.15, 0.0], [20.3, -9.35, 90.0]]:
		var tx: float = spec[0]
		var tz: float = spec[1]
		var tr: float = spec[2]
		kit.batch_prop(n, "painted_wooden_table", Vector3(tx, 0, tz), tr, 1.0, true)
		for dz in [-0.78, 0.78]:
			kit.batch_prop(n, "plastic_monobloc_chair_01", Vector3(tx + (dz if tr == 0.0 else 0.0), 0, tz + (0.0 if tr == 0.0 else dz)), 90.0 if tr == 0.0 else 0.0)
	# clock and the mess notice board
	wall_clock(n, Vector3(18.6, 2.62, -10.67), 0.0, 11, 40)
	notice_board(n, Vector3(16.6, 1.62, -7.73), 180.0, 1.5,
			["MESS BILL\nPAY AT OFFICE", "MESS TIMING\n7-9  12-2  7-9", "LOST & FOUND\nENQUIRE AT GATE"])
	kit.add_lamp(n, Vector3(10.0, H - 0.28, -9.2), 0.8, 7.0, TUBE, "", 90.0)
	kit.add_lamp(n, Vector3(16.0, H - 0.28, -9.2), 0.7, 7.0, TUBE, "", 90.0)
	kit.add_lamp(n, Vector3(21.0, H - 0.28, -9.2), 0.5, 6.0, TUBE, "", 90.0)
	# R4: the nightly mess count - six trays, six places. One tray can be moved and put back.
	kit.shell_box(r4_group, Vector3(12.5, 0.41, -10.15), Vector3(2.7, 0.82, 0.75), "wood_light", true, "all", "MessTable")
	# the six fixed trays batched into one draw call (only the loose tray moves)
	var tray_mesh := _box_mesh(Vector3(0.3, 0.04, 0.48))
	var trays := MultiMesh.new()
	trays.transform_format = MultiMesh.TRANSFORM_3D
	trays.mesh = tray_mesh
	trays.instance_count = 6
	for i in 6:
		trays.set_instance_transform(i, Transform3D(Basis(), Vector3(11.45 + i * 0.4, 0.85, -10.15)))
	var trays_inst := MultiMeshInstance3D.new()
	trays_inst.multimesh = trays
	trays_inst.material_override = _mat(Color(0.55, 0.6, 0.62))
	r4_group.add_child(trays_inst)
	mess_tray = box(r4_group, Vector3(12.65, 0.88, -10.15), Vector3(0.3, 0.04, 0.48), Color(0.6, 0.64, 0.66), false, "MessTrayLoose")
	interactable(n, "mess_tray", "Straighten the tray", Vector3(12.65, 0.98, -10.15), Vector3(0.5, 0.4, 0.6))
	mess_figure = node(r4_group, "MessFigure", Vector3(7.8, 0, -9.2), 90.0)
	var mbody := kit.prop(mess_figure, "char_mess_count", Vector3.ZERO, 0.0, 1.0, false, "MessBody")
	var mv := MessCountVisual.new()
	mv.figure = mbody
	mv.player = player
	mbody.add_child(mv)
	mess_figure.visible = false
	mess_entity = MessCountEntity.new()
	entity(mess_entity)
	mv.entity = mess_entity
	mess_entity.configure(6)
	volume(n, "canteen", Vector3(14.5, 1.5, -9.2), Vector3(15, 3, 3.2))


func _washroom() -> void:
	var n := node(self, "Washroom")
	kit.room_slabs(n, 9.5, -4.4, 12.5, -7.6, "floor", "ceiling", H)
	kit.wall_z(n, 9.5, -4.4, -7.6, [], "tiles", H)
	kit.wall_z(n, 12.5, -4.4, -7.6, [], "tiles", H)
	kit.wall_x(n, -4.4, 9.5, 12.5, [], "tiles", H)
	text(n, "WASHROOM", Vector3(11.0, 2.55, -7.75), 180.0, 30, Color(0.95, 0.93, 0.85))
	for x in [10.3, 11.7]:
		kit.shell_box(n, Vector3(x, 0.8, -4.7), Vector3(0.55, 0.15, 0.45), "tiles", true, "all")
		box(n, Vector3(x, 1.0, -4.5), Vector3(0.04, 0.2, 0.04), Color(0.8, 0.8, 0.82))
	kit.shell_box(n, Vector3(11.0, 1.6, -4.47), Vector3(1.8, 0.8, 0.02), "steel", false)
	kit.batch_prop(n, "water_cooler", Vector3(14.6, 0.0, -7.95), 180.0, 1.0, true)
	kit.add_lamp(n, Vector3(11.0, H - 0.28, -6.0), 0.6, 5.0, TUBE)


## R4 Mess Count: move the loose tray out of line, or put it back. Returns true when the tray is out.
func toggle_mess_tray() -> bool:
	mess_tray_out = not mess_tray_out
	if mess_tray != null:
		mess_tray.position = Vector3(13.95, 0.88, -10.42) if mess_tray_out else Vector3(12.65, 0.88, -10.15)
		mess_tray.rotation_degrees.y = 26.0 if mess_tray_out else 0.0
	if mess_entity != null:
		mess_entity.report(5 if mess_tray_out else 6)
	return mess_tray_out


func _process(delta: float) -> void:
	_led_t += delta
	if r4_group != null and player != null:
		var inside: bool = player.global_position.z < 0.5
		r4_group.visible = inside
		if warden != null:
			warden.active = inside
	if monitor_led != null and monitor_entity != null:
		monitor_led.visible = monitor_entity.logged or (monitor_entity.warned and fmod(_led_t, 0.5) < 0.26)
	if mess_figure != null and mess_entity != null:
		mess_figure.visible = mess_entity.discrepancy
