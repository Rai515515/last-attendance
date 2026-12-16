class_name CampusGrime
## Dirt for the campus, drawn in code: a multiply layer for walls and floors, blood splashes and litter.

static var _dirt: ImageTexture = null
static var _splat: Array[ImageTexture] = []


static func dirt_texture() -> ImageTexture:
	if _dirt != null:
		return _dirt
	var blot := FastNoiseLite.new()
	blot.seed = 4
	blot.frequency = 0.011
	blot.fractal_octaves = 4
	var streak := FastNoiseLite.new()
	streak.seed = 9
	streak.frequency = 0.03
	var fine := FastNoiseLite.new()
	fine.seed = 17
	fine.frequency = 0.16
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	for y in 256:
		for x in 256:
			var b := blot.get_noise_2d(x, y)
			var v := 1.0 - clampf(b * 0.9, 0.0, 0.3)                         # soft damp patches
			v -= clampf(streak.get_noise_2d(x * 3.0, y * 0.25) * 0.9 - 0.2, 0.0, 0.28)   # water running down
			v -= clampf(fine.get_noise_2d(x, y) - 0.3, 0.0, 0.22)            # specks and grit
			v = clampf(v, 0.5, 1.0)
			var rust := clampf(-b * 0.9, 0.0, 0.2)
			img.set_pixel(x, y, Color(v, v * (1.0 - rust * 0.4), v * (1.0 - rust * 0.7)))
	img.generate_mipmaps()
	_dirt = ImageTexture.create_from_image(img)
	return _dirt


static func apply(m: StandardMaterial3D) -> StandardMaterial3D:
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = dirt_texture()
	m.uv2_triplanar = true
	m.uv2_world_triplanar = true
	m.uv2_scale = Vector3.ONE / 6.5
	return m


static func _blood(seed_value: int) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var dots: Array = []
	for i in 26:
		var a := rng.randf() * TAU
		var d := pow(rng.randf(), 1.6) * 52.0
		dots.append([Vector2(64, 50) + Vector2(cos(a), sin(a)) * d, rng.randf_range(2.0, 15.0) * (1.0 - d / 70.0)])
	for i in 5:                                                       # runs
		var p := Vector2(rng.randf_range(40, 88), 55)
		for j in int(rng.randf_range(10, 40)):
			dots.append([p + Vector2(0, j * 1.8), 2.4 - j * 0.03])
	for dot in dots:
		var c: Vector2 = dot[0]
		var r: float = dot[1]
		for y in range(maxi(0, int(c.y - r)), mini(128, int(c.y + r) + 1)):
			for x in range(maxi(0, int(c.x - r)), mini(128, int(c.x + r) + 1)):
				if c.distance_to(Vector2(x, y)) <= r:
					img.set_pixel(x, y, Color(0.11, 0.006, 0.004, 0.93))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Blood on walls and floors, torn paper and rubble underfoot.
static func scatter(lv: Node, props: CampusProps) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	if _splat.is_empty():
		_splat = [_blood(1), _blood(2), _blood(3)]
	var walls: Array = [[], [], []]
	var floors: Array = [[], [], []]
	var paper: Array = []
	var rubble: Array = []
	for c: Vector2i in lv.floors:
		var at: Vector3 = lv.cell_pos(c.x, c.y)
		if rng.randf() < 0.3:
			paper.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at + Vector3(rng.randf_range(-0.8, 0.8), 0.012 + rng.randf() * 0.01, rng.randf_range(-0.8, 0.8))))
		if rng.randf() < 0.22:
			var s := rng.randf_range(0.5, 1.8)
			rubble.append(Transform3D(Basis(Vector3(rng.randf(), 1, rng.randf()).normalized(), rng.randf() * TAU).scaled(Vector3(s, s * 0.5, s)),
					at + Vector3(rng.randf_range(-0.9, 0.9), 0.02, rng.randf_range(-0.9, 0.9))))
		if rng.randf() < 0.05:
			var size := rng.randf_range(0.8, 2.0)
			floors[rng.randi() % 3].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3(size, size, size)), at + Vector3(0, 0.02, 0)))
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if lv.at(c + d) != 0 and lv.OPEN_SKY.has_point(c):
				continue
			if lv.at(c + d) == lv.C.WALL and rng.randf() < 0.07:
				var n := Vector3(-d.x, 0, -d.y)
				var size := rng.randf_range(0.7, 1.9)
				var basis := Basis(n.cross(Vector3.UP).normalized() * -size, Vector3.UP * size, n)
				walls[rng.randi() % 3].append(Transform3D(basis, at + Vector3(d.x, 0, d.y) * 0.985 + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.6, 1.9), 0) * Vector3(absi(d.y), 1, 0)
						+ Vector3(0, 0, rng.randf_range(-0.5, 0.5) * absi(d.x))))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for i in 3:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _splat[i]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.3
		props.many(quad, m, walls[i] + floors[i])
	var sheet := BoxMesh.new()
	sheet.size = Vector3(0.21, 0.004, 0.29)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.5, 0.47, 0.38)
	props.many(sheet, pm, paper)
	var stone := BoxMesh.new()
	stone.size = Vector3(0.16, 0.12, 0.13)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.17, 0.15, 0.13)
	props.many(stone, sm, rubble)
