extends RefCounted
class_name CampusProps
## College clutter for the campus.  Repeated things are MultiMeshes: one draw call however many there are.

var level: Node


func _init(lv: Node) -> void:
	level = lv


## Copies of one mesh at the given transforms.
func many(mesh: Mesh, mat: Material, xforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat != null:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(mi)
	return mi


## Copies of a Poly Haven model (assets/models/ph/<name>).
func scatter(model: String, xforms: Array) -> void:
	var src: Node3D = ArtV2.ph_scene(model).instantiate()
	for node in src.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var rel := mi.transform
		var p := mi.get_parent()
		while p != src and p is Node3D:
			rel = (p as Node3D).transform * rel
			p = p.get_parent()
		var list: Array = []
		for x: Transform3D in xforms:
			list.append(x * rel)
		many(mi.mesh, mi.get_surface_override_material(0), list)
	src.free()


func _at(cx: int, cz: int, off := Vector3.ZERO, rot := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), level.cell_pos(cx, cz) + off)


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = at + Vector3(0, size.y / 2.0, 0)
	body.add_child(cs)
	level.add_child(body)


func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m


func build() -> void:
	var chairs: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for x in [5, 9, 13]:                              # canteen: plastic chairs, some knocked about
		for z in [5, 9]:
			for side in [-1.25, 1.25]:
				if rng.randf() < 0.75:
					chairs.append(_at(x, z, Vector3(rng.randf_range(-0.3, 0.3), 0, side), 0.0 if side < 0 else 180.0 + rng.randf_range(-30, 30)))
	scatter("plastic_monobloc_chair_01", chairs)
	var seats: Array = []
	for x in [32, 35, 38, 41]:                        # exam hall
		for z in [31, 34]:
			seats.append(_at(x, z, Vector3(0, 0, 1.15), 180.0 + rng.randf_range(-20, 20)))
	scatter("SchoolChair_01", seats)
	scatter("standing_chalkboard_01", [_at(43, 30, Vector3(0.3, 0, 0), -90.0), _at(16, 19, Vector3(0, 0, -0.6), 0.0)])
	scatter("metal_office_desk", [_at(37, 23, Vector3(0, 0, 0.2), 0.0)])
	_solid(level.cell_pos(37, 23) + Vector3(0, 0, 0.2), Vector3(1.9, 0.8, 0.9))
	var benches: Array = []
	for c in [[18, 13, 0.0, -0.7], [30, 13, 0.0, -0.7], [18, 26, 180.0, 0.7], [30, 26, 180.0, 0.7]]:
		benches.append(_at(c[0], c[1], Vector3(0, 0, c[3]), c[2]))
	scatter("painted_wooden_bench", benches)
	var bins: Array = []
	for c in [[15, 3], [31, 13], [22, 27], [44, 29], [9, 17]]:
		bins.append(_at(c[0], c[1], Vector3(0.6, 0, -0.6), rng.randf_range(0, 360)))
	scatter("metal_trash_can", bins)
	scatter("wall_clock", [_at(24, 36, Vector3(1.8, 2.4, -0.97), 0.0), _at(37, 29, Vector3(2.0, 2.4, -0.97), 0.0),
			_at(7, 3, Vector3(0, 2.4, -0.97), 0.0)])
	_fire_points()
	_tube_fans()
	_boards()
	_coolers()


## The row of red sand buckets and an extinguisher that every Indian college corridor has.
func _fire_points() -> void:
	var buckets: Array = []
	var ext: Array = []
	var rails: Array = []
	for p in [[26, 7, -0.85], [13, 24, -0.85], [36, 17, -0.85], [13, 19, -0.85]]:
		for i in 3:
			buckets.append(_at(p[0], p[1], Vector3(-0.45 + i * 0.45, 0.95, p[2])))
		rails.append(_at(p[0], p[1], Vector3(0, 1.45, -0.97)))
		ext.append(_at(p[0], p[1], Vector3(0.95, 0.0, p[2])))
	scatter("korean_fire_extinguisher_01", ext)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.17
	cone.bottom_radius = 0.12
	cone.height = 0.3
	cone.radial_segments = 10
	many(cone, _flat(Color(0.55, 0.04, 0.02)), buckets)
	var rail := BoxMesh.new()
	rail.size = Vector3(1.5, 0.05, 0.05)
	many(rail, _flat(Color(0.1, 0.1, 0.1)), rails)


## v2 tube lights: the pack tube (glowing tube surface). One in five flickers (its own material copy, driven by the level).
func tubes_v2(spots: Array) -> void:
	var src: Node3D = ArtV2.env_scene("prop_tube_light").instantiate()
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := mi.mesh
	var glow_surf := -1
	for i in mesh.get_surface_count():
		var bm := mesh.surface_get_material(i) as BaseMaterial3D
		if bm != null and bm.emission_enabled:
			glow_surf = i
	var steady: Array = []
	for i in spots.size():
		var at := Transform3D(Basis(), spots[i])
		if i % 5 != 0 or glow_surf < 0:
			steady.append(at)
			continue
		var f := MeshInstance3D.new()
		f.mesh = mesh
		f.transform = at
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := (mesh.surface_get_material(glow_surf) as BaseMaterial3D).duplicate() as BaseMaterial3D
		f.set_surface_override_material(glow_surf, m)
		level.add_child(f)
		level.v2_flicker.append({"mat": m, "base": m.emission_energy_multiplier, "t": randf_range(0.5, 4.0), "on": true})
	many(mesh, null, steady)
	src.free()


## v2 ceiling fans: the pack fan. A few turn slowly (60 deg/s, the blades are their own node); the rest hang still.
func fans_v2(spots: Array) -> void:
	var still: Array = []
	for i in spots.size():
		var p: Vector3 = spots[i]
		if i % 3 == 0:
			var f: Node3D = ArtV2.env_scene("prop_ceiling_fan").instantiate()
			f.position = p
			f.rotation.y = randf() * TAU
			level.add_child(f)
			for m in f.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var blades := f.find_child("fan_blades", true, false) as Node3D
			if blades != null:
				level.kit.fans.append({"blades": blades, "speed": deg_to_rad(60.0), "ignores_power": true})
		else:
			still.append(Transform3D(Basis(Vector3.UP, randf() * TAU), p))
	scatter_env("prop_ceiling_fan", still)


## Copies of a pack prop (every mesh of it, with its own materials).
func scatter_env(name: String, xforms: Array) -> void:
	var src: Node3D = ArtV2.env_scene(name).instantiate()
	for node in src.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var rel := mi.transform
		var p := mi.get_parent()
		while p != src and p is Node3D:
			rel = (p as Node3D).transform * rel
			p = p.get_parent()
		var list: Array = []
		for x: Transform3D in xforms:
			list.append(x * rel)
		many(mi.mesh, null, list)
	src.free()


## Ceiling fans, still (the power is bad tonight).
func _tube_fans() -> void:
	if ArtV2.on():
		var spots: Array = []
		for c in [[6, 6], [11, 6], [6, 10], [11, 10], [34, 32], [39, 32], [34, 35], [39, 35], [35, 23], [39, 23],
				[6, 23], [6, 27], [6, 32], [14, 23], [14, 27], [14, 32], [35, 8], [41, 8]]:
			spots.append(level.cell_pos(c[0], c[1]) + Vector3(0, level.WALL_H, 0))
		fans_v2(spots)
		return
	var hubs: Array = []
	var blades: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for c in [[6, 6], [11, 6], [6, 10], [11, 10], [34, 32], [39, 32], [34, 35], [39, 35], [35, 23], [39, 23],
			[6, 23], [6, 27], [6, 32], [14, 23], [14, 27], [14, 32], [35, 8], [41, 8]]:
		var at := _at(c[0], c[1], Vector3(0, 2.92, 0), 0.0)
		hubs.append(at)
		var turn := rng.randf_range(0.0, 120.0)
		for i in 3:
			var b := Basis(Vector3.UP, deg_to_rad(turn + i * 120.0))
			blades.append(Transform3D(b, at.origin + b * Vector3(0.45, 0, 0)))
	var hub := CylinderMesh.new()
	hub.top_radius = 0.04
	hub.bottom_radius = 0.13
	hub.height = 0.5
	hub.radial_segments = 8
	var blade := BoxMesh.new()
	blade.size = Vector3(0.75, 0.015, 0.15)
	var m := _flat(Color(0.3, 0.28, 0.22))
	many(hub, m, hubs.map(func(x: Transform3D) -> Transform3D: return x.translated(Vector3(0, 0.1, 0))))
	many(blade, m, blades)


func _boards() -> void:
	var frames: Array = []
	var papers: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var words := ["ATTENDANCE BELOW 75%\nWILL NOT SIT", "HOSTEL GATE CLOSES 9 PM", "SILENCE\nEXAMINATION IN PROGRESS", "MESS DUES LIST"]
	var spots := [[18, 7], [12, 26], [27, 33], [37, 20]]
	var along := [false, true, false, true]
	for i in spots.size():
		var c: Array = spots[i]
		var off := Vector3(-0.96, 1.65, 0) if along[i] else Vector3(0, 1.65, -0.96)
		var rot := 90.0 if along[i] else 0.0
		var at := _at(c[0], c[1], off, rot)
		frames.append(at)
		for k in 6:
			papers.append(at * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.1, 0.1)),
					Vector3(-0.55 + (k % 3) * 0.55, -0.22 + (k / 3) * 0.3 - 0.05, 0.03)))
		level.text(level, words[i], at * Vector3(0, 0.34, 0.05), rot, 28, Color(0.8, 0.78, 0.68), null, 0.004)
	if ArtV2.on():
		scatter_env("prop_notice_board", frames)
		return
	var frame := BoxMesh.new()
	frame.size = Vector3(1.7, 1.0, 0.04)
	many(frame, _flat(Color(0.05, 0.14, 0.09)), frames)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.3, 0.24)
	many(sheet, _flat(Color(0.62, 0.6, 0.5)), papers)


func _coolers() -> void:
	if ArtV2.on():
		for p in [[15, 9, 0.6, -90.0], [30, 36, -0.6, 90.0]]:
			var f: Node3D = ArtV2.env_scene("prop_water_cooler_steel").instantiate()
			f.position = level.cell_pos(p[0], p[1]) + Vector3(p[2], 0, 0)
			f.rotation_degrees.y = p[3]
			level.add_child(f)
			_solid(f.position, Vector3(0.55, 1.3, 0.7))
		return
	var bodies: Array = []
	var taps: Array = []
	for p in [[15, 9, 0.6, -90.0], [30, 36, -0.6, 90.0]]:
		var at := _at(p[0], p[1], Vector3(p[2], 0.7, 0), p[3])
		bodies.append(at)
		for x in [-0.18, 0.18]:
			taps.append(at * Transform3D(Basis(), Vector3(x, -0.05, 0.29)))
		_solid(at.origin - Vector3(0, 0.7, 0), Vector3(0.55, 1.4, 0.7))
	var body := BoxMesh.new()
	body.size = Vector3(0.7, 1.4, 0.55)
	many(body, _flat(Color(0.42, 0.46, 0.48)), bodies)
	var tap := BoxMesh.new()
	tap.size = Vector3(0.05, 0.05, 0.1)
	many(tap, _flat(Color(0.6, 0.45, 0.2)), taps)
