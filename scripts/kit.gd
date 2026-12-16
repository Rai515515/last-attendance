extends Node3D
class_name Kit
## Building kit shared by every floor (DESIGN_V2 §3 "modular kits", §10 performance, §11 look).
##
##  shell_box()  walls / floors / ceilings / doors as subdivided boxes with photo textures (world-space projection,
##               so any size works) and BAKED lighting stored in vertex colours (shaders/baked.gdshader).
##  add_lamp()   a ceiling tube light (model + glowing tube) that feeds the bake. At most MAX_DYNAMIC real lights
##               exist at once: the nearest lamps to the player light the props; everything else is baked.
##  prop()       a .glb model from assets/models (Poly Haven CC0 or our own Blender models), optional box collider.
##  bake()       computes the light per vertex once (distance falloff + occlusion rays = soft baked shadows) or loads
##               it from res://data/bake/<level_id>.res (made by `--autotest=bake`), so phones load instantly.
##  set_light_level()  flickers / blackouts: one global shader value + the dynamic lights + tube glow + text.

const RES := 0.5                    # shell subdivision (m) - the bake resolution
const MAX_DYNAMIC := 6              # DESIGN_V2 §10: <= 6 dynamic lights per scene, no shadows
const LIGHT_GAIN := 1.38
const TEX := "res://assets/textures/%s.jpg"
const MODEL := "res://assets/models/%s.glb"
const BAKE_DIR := "res://data/bake/"

## kind -> texture, metres per repeat (uv), tint, wall paint split, dirt
const KINDS := {
	"floor": {"tex": "terrazzo", "uv": 1.1, "tint": Color(0.9, 0.88, 0.84), "contrast": 0.82, "spec": 0.16,
			"joints": 0.8, "grime": 0.5},
	"floor_old": {"tex": "terrazzo", "uv": 1.1, "tint": Color(0.72, 0.68, 0.6), "contrast": 0.76, "dirt": 0.7,
			"spec": 0.08, "joints": 0.7, "grime": 0.8},
	"wall": {"tex": "plaster", "uv": 0.5, "split": true, "relief": 0.26, "seams": 0.55, "chip": 0.45},
	"wall_cream": {"tex": "plaster", "uv": 0.5, "tint": Color(0.95, 0.91, 0.78), "relief": 0.26,
			"seams": 0.45, "chip": 0.4},
	"wall_old": {"tex": "plaster_old_green", "uv": 0.35, "relief": 0.24, "chip": 0.55, "grime": 0.75},
	"wall_damp": {"tex": "plaster_damp", "uv": 0.35, "tint": Color(0.85, 0.85, 0.8), "relief": 0.3,
			"chip": 0.35, "grime": 0.9},
	"ceiling": {"tex": "plaster", "uv": 0.35, "tint": Color(0.97, 0.97, 0.95), "relief": 0.18,
			"ceiling": 0.75},
	"ceiling_old": {"tex": "plaster_damp", "uv": 0.3, "tint": Color(0.8, 0.8, 0.75), "relief": 0.22,
			"ceiling": 1.0},
	"wood": {"tex": "wood_dark", "uv": 0.9, "spec": 0.1},
	"wood_light": {"tex": "wood_light", "uv": 0.9, "spec": 0.08},
	"door": {"tex": "wood_dark", "uv": 1.2, "tint": Color(0.85, 0.75, 0.65), "spec": 0.12},
	"door_green": {"tex": "plaster", "uv": 0.8, "tint": Color(0.3, 0.45, 0.36)},
	"concrete": {"tex": "concrete", "uv": 0.3, "tint": Color(0.75, 0.75, 0.73), "relief": 0.34},
	"concrete_wet": {"tex": "concrete", "uv": 0.3, "tint": Color(0.45, 0.47, 0.48), "dirt": 0.5,
			"relief": 0.34, "spec": 0.3, "wet": 0.85, "joints": 0.35},
	"tiles": {"tex": "tiles_white", "uv": 1.6, "spec": 0.22, "relief": 0.2},
	"cork": {"tex": "cork", "uv": 1.5, "relief": 0.36},
	"steel": {"tex": "steel", "uv": 1.0, "tint": Color(0.8, 0.82, 0.85), "spec": 0.4, "relief": 0.3},
	"paper": {"tex": "plaster", "uv": 2.0, "tint": Color(0.98, 0.97, 0.92), "relief": 0.1},
	"dark": {"tex": "plaster", "uv": 1.0, "tint": Color(0.08, 0.08, 0.09)},
	"red": {"tex": "plaster", "uv": 1.0, "tint": Color(0.6, 0.06, 0.05)},
	"chalkboard": {"tex": "@chalkboard", "uv": 0.25},
	"night": {"tex": "plaster", "uv": 1.0, "tint": Color(0.02, 0.025, 0.04)},
	# exterior grounds (R6): generated CC0 textures, wet/dry variation
	"asphalt": {"tex": "asphalt", "uv": 0.22, "tint": Color(0.85, 0.87, 0.9), "contrast": 0.9, "spec": 0.18,
			"wet": 0.9, "joints": 0.0, "grime": 0.3},
	"asphalt_dry": {"tex": "asphalt", "uv": 0.22, "tint": Color(0.8, 0.82, 0.85), "contrast": 0.9,
			"spec": 0.05, "wet": 0.0, "grime": 0.3},
	"grass": {"tex": "grass", "uv": 0.35, "tint": Color(0.85, 0.95, 0.8), "contrast": 0.95, "spec": 0.03,
			"wet": 0.18, "relief": 0.5, "grime": 0.0},
	"soil": {"tex": "soil", "uv": 0.4, "tint": Color(0.85, 0.8, 0.72), "contrast": 0.95, "spec": 0.04,
			"wet": 0.45, "relief": 0.5, "grime": 0.0},
	"kerb": {"tex": "concrete", "uv": 0.55, "tint": Color(0.7, 0.71, 0.68), "relief": 0.3, "wet": 0.35},
	# architectural joinery (merged trim meshes; no collision)
	"skirting": {"tex": "plaster", "uv": 1.2, "tint": Color(0.13, 0.13, 0.12), "spec": 0.18,
			"grime": 0.75},
	"dado": {"tex": "plaster", "uv": 0.6, "tint": Color(0.34, 0.47, 0.36), "spec": 0.14,
			"grime": 0.5},
	"cornice": {"tex": "plaster", "uv": 0.8, "tint": Color(0.92, 0.90, 0.83), "spec": 0.08,
			"grime": 0.35},
	"architrave": {"tex": "wood_dark", "uv": 1.4, "tint": Color(0.62, 0.54, 0.44), "spec": 0.12},
}

var level_id := ""
var lamps: Array = []               # {pos, color, energy, range, zone, glow:Array[MeshInstance3D], on}
var baked: Array[MeshInstance3D] = []
var fans: Array = []                # {blades: Node3D, speed}
var labels: Array = []              # {label: Label3D, base: Color, light: float}
var player: Node3D
var light_level := 1.0
var layer_levels := [1.0, 1.0, 1.0]
var bake_stats := {}

var _mats := {}
var _tex := {}
var _scenes := {}
var _dyn: Array[OmniLight3D] = []
var _dyn_timer := 0.0
var _glow_mat: StandardMaterial3D
var _glow_off_mat: StandardMaterial3D


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("g_light_g", 1.0)
	RenderingServer.global_shader_parameter_set("g_light_b", 1.0)
	for i in MAX_DYNAMIC:
		var o := OmniLight3D.new()
		o.shadow_enabled = false
		o.light_energy = 0.0
		o.omni_range = 7.0
		o.omni_attenuation = 1.2
		o.visible = false
		add_child(o)
		_dyn.append(o)
	_glow_mat = StandardMaterial3D.new()
	_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_mat.albedo_color = Color(1.0, 0.99, 0.93)
	_glow_off_mat = StandardMaterial3D.new()
	_glow_off_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow_off_mat.albedo_color = Color(0.12, 0.12, 0.12)
	RenderingServer.global_shader_parameter_set("g_light_level", 1.0)
	RenderingServer.global_shader_parameter_set("g_ambient", Color(0.09, 0.095, 0.11))


func _process(delta: float) -> void:
	for f: Dictionary in fans:
		var b: Node3D = f["blades"]
		if is_instance_valid(b):
			b.rotate_y(f["speed"] * delta * (1.0 if light_level > 0.3 or f.get("ignores_power", false) else 0.15))
	_dyn_timer -= delta
	if _dyn_timer <= 0.0:
		_dyn_timer = 0.25
		update_dynamic_lights()


# ------------------------------------------------------------------ materials

func material(kind: String) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var spec: Dictionary = KINDS.get(kind, KINDS["wall_cream"])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/baked.gdshader")
	var tex_name: String = spec["tex"]
	m.set_shader_parameter("albedo_tex", _texture(tex_name))
	m.set_shader_parameter("uv_scale", spec.get("uv", 0.5))
	m.set_shader_parameter("tint", spec.get("tint", Color.WHITE))
	m.set_shader_parameter("wall_split", spec.get("split", false))
	m.set_shader_parameter("dirt", minf(1.0, spec.get("dirt", 0.0) + 0.45))
	m.set_shader_parameter("contrast", spec.get("contrast", 1.0))
	m.set_shader_parameter("relief", spec.get("relief", 0.32))
	m.set_shader_parameter("specular", spec.get("spec", 0.10))
	m.set_shader_parameter("detail", spec.get("detail", 1.0))
	m.set_shader_parameter("grime", minf(1.0, spec.get("grime", 0.55) + 0.4))
	m.set_shader_parameter("seams", spec.get("seams", 0.0))
	m.set_shader_parameter("chips", minf(1.0, spec.get("chip", 0.35) + 0.35))
	m.set_shader_parameter("floor_joints", spec.get("joints", 0.0))
	m.set_shader_parameter("wet", spec.get("wet", 0.0))
	m.set_shader_parameter("ceiling_detail", spec.get("ceiling", 0.0))
	m.set_shader_parameter("trim_marks", kind.begins_with("wall"))
	if tex_name != "@chalkboard":
		var npath := TEX % (tex_name + "_n")
		var rpath := TEX % (tex_name + "_r")
		if ResourceLoader.exists(npath):
			m.set_shader_parameter("normal_tex", _texture(tex_name + "_n"))
			m.set_shader_parameter("has_normal", true)
		if ResourceLoader.exists(rpath):
			m.set_shader_parameter("rough_tex", _texture(tex_name + "_r"))
			m.set_shader_parameter("has_rough", true)
	_mats[kind] = m
	return m


## A variant of a kind with different settings (e.g. a door painted another colour).
func material_variant(kind: String, key: String, params: Dictionary) -> ShaderMaterial:
	var full := kind + "#" + key
	if _mats.has(full):
		return _mats[full]
	var m := material(kind).duplicate() as ShaderMaterial
	for p: String in params:
		m.set_shader_parameter(p, params[p])
	_mats[full] = m
	return m


func _texture(name: String) -> Texture2D:
	if _tex.has(name):
		return _tex[name]
	var t: Texture2D
	if name == "@chalkboard":
		t = _make_chalkboard()
	else:
		t = load(TEX % name)
	_tex[name] = t
	return t


## Green chalkboard with faint smudges of old chalk (generated: no file needed).
func _make_chalkboard() -> Texture2D:
	var img := Image.create(256, 256, true, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.02
	var fine := FastNoiseLite.new()
	fine.seed = 9
	fine.frequency = 0.15
	for y in 256:
		for x in 256:
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var f := fine.get_noise_2d(x, y) * 0.5 + 0.5
			var smudge := clampf(n * n * 0.25 + f * 0.04, 0.0, 0.3)
			img.set_pixel(x, y, Color(0.11, 0.24, 0.17).lerp(Color(0.6, 0.66, 0.62), smudge))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ shell geometry

## A textured, bake-lit box. faces: "all", "sides" (walls: no top/bottom), "top" (floors), "bottom" (ceilings).
## solid = adds a collider. Returns the MeshInstance3D (collider is its child).
func shell_box(parent: Node, center: Vector3, size: Vector3, kind: String, solid := true, faces := "all",
		node_name := "", res := RES) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _subdiv_box(size, faces, res)
	mi.material_override = material(kind)
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node_name != "":
		mi.name = node_name
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	parent.add_child(mi)
	baked.append(mi)
	return mi


## Several static shell boxes of one kind as ONE draw call (e.g. the four walls of the guard cabin).
## boxes: [[center: Vector3, size: Vector3], ...] in the parent's space. Collision is one body with a box per piece.
func shell_boxes(parent: Node, boxes: Array, kind: String, solid := true, node_name := "", res := RES) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for b: Array in boxes:
		var c: Vector3 = b[0]
		var sz: Vector3 = b[1]
		var arr: Array = _subdiv_box(sz, "sides", res).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var base := verts.size()
		for i in v.size():
			verts.append(v[i] + c)
			norms.append(nn[i])
		for i in ii.size():
			idx.append(base + int(ii[i]))
	var cols := PackedColorArray()
	cols.resize(verts.size())
	cols.fill(Color(0.6, 0.6, 0.6))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = material(kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if node_name != "":
		mi.name = node_name
	if solid:
		var body := StaticBody3D.new()
		for b: Array in boxes:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = b[1]
			cs.shape = sh
			cs.position = b[0]
			body.add_child(cs)
		mi.add_child(body)
	parent.add_child(mi)
	baked.append(mi)
	return mi


func _subdiv_box(size: Vector3, faces: String, res: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	var h := size / 2.0
	# (normal, u axis, v axis) - u x v = normal so triangles face outward
	var dirs := [
		[Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK],
		[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP],
		[Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.LEFT, Vector3.UP],
	]
	for d: Array in dirs:
		var n: Vector3 = d[0]
		if faces == "top" and n != Vector3.UP:
			continue
		if faces == "bottom" and n != Vector3.DOWN:
			continue
		if faces == "sides" and absf(n.y) > 0.5:
			continue
		var u: Vector3 = d[1]
		var v: Vector3 = d[2]
		var lu := absf(u.dot(size))
		var lv := absf(v.dot(size))
		var nu := maxi(1, ceili(lu / res))
		var nv := maxi(1, ceili(lv / res))
		var base := verts.size()
		var c0 := n * absf(n.dot(h))
		for j in nv + 1:
			for i in nu + 1:
				var p := c0 + u * (lu * (float(i) / nu - 0.5)) + v * (lv * (float(j) / nv - 0.5))
				verts.append(p)
				norms.append(n)
		for j in nv:
			for i in nu:
				var a := base + j * (nu + 1) + i
				var b := a + 1
				var c := a + (nu + 1)
				var e := c + 1
				idx.append_array([a, c, b, b, c, e])
	var cols := PackedColorArray()
	cols.resize(verts.size())
	cols.fill(Color(0.6, 0.6, 0.6))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Wall along Z at fixed x from za to zb, with doorway gaps [[z_center, width], ...] (lintel above each gap).
func wall_z(parent: Node, x: float, za: float, zb: float, gaps: Array, kind := "wall", h := 3.0, t := 0.2,
		door_h := 2.4) -> void:
	_wall(parent, true, x, za, zb, gaps, kind, h, t, door_h)


## Wall along X at fixed z.
func wall_x(parent: Node, z: float, xa: float, xb: float, gaps: Array, kind := "wall", h := 3.0, t := 0.2,
		door_h := 2.4) -> void:
	_wall(parent, false, z, xa, xb, gaps, kind, h, t, door_h)


func _wall(parent: Node, along_z: bool, fixed: float, a: float, b: float, gaps: Array, kind: String, h: float,
		t: float, door_h: float) -> void:
	var lo := minf(a, b)
	var hi := maxf(a, b)
	var cursor := lo
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	var boxes: Array = []
	var solids: Array = []
	var seg := func(s0: float, s1: float, y0: float, y1: float) -> void:
		if s1 - s0 < 0.01:
			return
		var mid := (s0 + s1) / 2.0
		var c := Vector3(fixed, (y0 + y1) / 2.0, mid) if along_z else Vector3(mid, (y0 + y1) / 2.0, fixed)
		var sz := Vector3(t, y1 - y0, s1 - s0) if along_z else Vector3(s1 - s0, y1 - y0, t)
		boxes.append([c, sz, "sides", 0.0])
		solids.append([c, sz])
		# the trim is part of THIS wall mesh (tagged in UV2) so it costs no extra draw call
		if y0 < 0.01 and kind.begins_with("wall"):
			_trim_boxes(boxes, along_z, fixed, s0, s1, 0.0, 0.14, t, 0.024, 1.0)
			if (kind == "wall" or kind == "wall_old" or kind == "wall_damp") and h > 1.35:
				_trim_boxes(boxes, along_z, fixed, s0, s1, 1.18, 1.216, t, 0.020, 2.0)
			if h > 0.2:
				_trim_boxes(boxes, along_z, fixed, s0, s1, h - 0.07, h, t, 0.030, 3.0)
	for g: Array in sorted:
		var g0: float = g[0] - g[1] / 2.0
		var g1: float = g[0] + g[1] / 2.0
		var gh: float = g[2] if g.size() > 2 else door_h
		seg.call(cursor, g0, 0.0, h)
		seg.call(g0, g1, gh, h)
		if kind.begins_with("wall"):
			var jw := 0.075
			_trim_boxes(boxes, along_z, fixed, g0 - jw, g0, 0.0, gh + jw, t, 0.028, 4.0)
			_trim_boxes(boxes, along_z, fixed, g1, g1 + jw, 0.0, gh + jw, t, 0.028, 4.0)
			_trim_boxes(boxes, along_z, fixed, g0 - jw, g1 + jw, gh, gh + jw, t, 0.028, 4.0)
		cursor = g1
	seg.call(cursor, hi, 0.0, h)
	_wall_mesh(parent, boxes, solids, kind)


## Append pair of trim bands (both wall faces) to the wall mesh list; tag: 1 skirting 2 dado 3 cornice 4 architrave.
func _trim_boxes(boxes: Array, along_z: bool, fixed: float, a: float, b: float, y0: float, y1: float,
		t: float, depth: float, tag: float) -> void:
	var mid := (a + b) / 2.0
	var length := b - a
	for side: float in [-1.0, 1.0]:
		var off := fixed + side * (t / 2.0 + depth / 2.0)
		var c := Vector3(off, (y0 + y1) / 2.0, mid) if along_z else Vector3(mid, (y0 + y1) / 2.0, off)
		var sz := Vector3(depth, y1 - y0, length) if along_z else Vector3(length, y1 - y0, depth)
		boxes.append([c, sz, "all", tag])


## One mesh per wall (all segments + trim), one StaticBody with a box per solid segment. The UV2 tag
## lets baked.gdshader paint skirting/dado/cornice/architrave without extra materials or draw calls.
func _wall_mesh(parent: Node, boxes: Array, solids: Array, kind: String) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for b: Array in boxes:
		var arr: Array = _subdiv_box(b[1], b[2], RES).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var base := verts.size()
		var off: Vector3 = b[0]
		for p in v.size():
			verts.append(v[p] + off)
			uvs2.append(Vector2(b[3], 0.0))
		norms.append_array(n)
		for k in ix.size():
			idx.append(ix[k] + base)
	var cols := PackedColorArray()
	cols.resize(verts.size())
	cols.fill(Color(0.6, 0.6, 0.6))
	var arr2 := []
	arr2.resize(Mesh.ARRAY_MAX)
	arr2[Mesh.ARRAY_VERTEX] = verts
	arr2[Mesh.ARRAY_NORMAL] = norms
	arr2[Mesh.ARRAY_TEX_UV2] = uvs2
	arr2[Mesh.ARRAY_COLOR] = cols
	arr2[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr2)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = material(kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	baked.append(mi)
	if solids.is_empty():
		return
	var body := StaticBody3D.new()
	for sb: Array in solids:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sb[1]
		cs.shape = sh
		cs.position = sb[0]
		body.add_child(cs)
	mi.add_child(body)


## Floor + ceiling slab for a rectangular area (x0..x1, z0..z1).
func room_slabs(parent: Node, x0: float, z0: float, x1: float, z1: float, floor_kind := "floor",
		ceil_kind := "ceiling", h := 3.0, floor_y := 0.0) -> void:
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var sx := absf(x1 - x0)
	var sz := absf(z1 - z0)
	shell_box(parent, Vector3(cx, floor_y - 0.1, cz), Vector3(sx, 0.2, sz), floor_kind, true, "top")
	if ceil_kind != "":
		shell_box(parent, Vector3(cx, floor_y + h + 0.1, cz), Vector3(sx, 0.2, sz), ceil_kind, false, "bottom")


# ------------------------------------------------------------------ lamps

## A ceiling tube light. pos = where the light is (just under the ceiling), LOCAL to parent. rot_y in degrees.
func add_lamp(parent: Node, pos: Vector3, energy := 1.0, rng := 8.0, color := Color(1.0, 0.96, 0.88),
		zone := "", rot_y := 0.0, fixture := true, hum := false) -> Dictionary:
	# pos is local to `parent`; the bake and the dynamic lights need the world position
	var wpos := (parent as Node3D).global_transform * pos if parent is Node3D and (parent as Node3D).is_inside_tree() else pos
	var lamp := {"pos": wpos, "color": color, "energy": energy, "range": rng, "zone": zone, "glow": [], "on": true,
			"layer": 0}
	if fixture:
		var fx := prop(parent, "fluorescent_batten", pos + Vector3(0, 0.16, 0), rot_y)
		for mi: MeshInstance3D in _meshes_in(fx):
			for s in mi.get_surface_override_material_count():
				var mat := mi.mesh.surface_get_material(s)
				if mat != null and mat.resource_name.begins_with("tube_glow"):
					mi.set_surface_override_material(s, _glow_mat)
					lamp["glow"].append([mi, s])
		lamp["fixture"] = fx
	if hum:
		AudioDirector.make_hum(parent, pos)
	lamps.append(lamp)
	return lamp


## A batten fixture with a dark tube: part of a corridor's lighting rhythm (one dead
## fitting between working ones) without spending a light or breaking the bake.
func dead_fixture(parent: Node, pos: Vector3, rot_y := 0.0) -> Node3D:
	var fx := prop(parent, "fluorescent_batten", pos, rot_y)
	for mi: MeshInstance3D in _meshes_in(fx):
		var mesh := mi.mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var mat := mesh.surface_get_material(s)
			if mat != null and mat.resource_name.begins_with("tube_glow"):
				mi.set_surface_override_material(s, _glow_off_mat)
	return fx


func set_lamp_on(lamp: Dictionary, on: bool) -> void:
	lamp["on"] = on
	var lvl: float = light_level * layer_levels[int(lamp["layer"])]
	for g: Array in lamp["glow"]:
		(g[0] as MeshInstance3D).set_surface_override_material(g[1], _glow_mat if on and lvl > 0.5 else _glow_off_mat)


## Puts a lamp on light layer 1 (green channel) or 2 (blue channel), so it can be switched separately.
func set_lamp_layer(lamp: Dictionary, layer: int) -> void:
	lamp["layer"] = layer


## Level of a light layer: 0 = main (g_light_level), 1 = g_light_g, 2 = g_light_b.
func set_layer_level(layer: int, level: float) -> void:
	layer_levels[layer] = level
	for l: Dictionary in lamps:
		if int(l["layer"]) == layer:
			l["on"] = level > 0.3
	set_light_level(light_level)


## The nearest lamps to the player get the real (dynamic) lights, so props near you are properly lit.
func update_dynamic_lights() -> void:
	if not is_inside_tree():
		return
	var at := player.global_position if player != null and is_instance_valid(player) else Vector3.ZERO
	var cand := lamps.filter(func(l: Dictionary) -> bool: return l["on"])
	cand.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector3).distance_squared_to(at) < (b["pos"] as Vector3).distance_squared_to(at))
	for i in MAX_DYNAMIC:
		var o := _dyn[i]
		if i < cand.size() and (cand[i]["pos"] as Vector3).distance_to(at) < 16.0:
			o.visible = true
			o.global_position = cand[i]["pos"]
			o.light_color = cand[i]["color"]
			o.omni_range = cand[i]["range"]
			o.light_energy = cand[i]["energy"] * 1.1 * light_level * layer_levels[int(cand[i]["layer"])]
		else:
			o.visible = false


func dynamic_light_count() -> int:
	return _dyn.filter(func(o: OmniLight3D) -> bool: return o.visible and o.light_energy > 0.0).size()


## 1.0 = lights on, 0.0 = pitch black.
## Master light level (flickers, blackouts) x each layer's own level.
func set_light_level(level: float) -> void:
	light_level = level
	RenderingServer.global_shader_parameter_set("g_light_level", level * layer_levels[0])
	RenderingServer.global_shader_parameter_set("g_light_g", level * layer_levels[1])
	RenderingServer.global_shader_parameter_set("g_light_b", level * layer_levels[2])
	var amb := clampf(level, 0.0, 1.0) * 0.88 + 0.12
	RenderingServer.global_shader_parameter_set("g_ambient", Color(0.09, 0.095, 0.11) * amb)
	for l: Dictionary in lamps:
		set_lamp_on(l, l["on"])
	update_dynamic_lights()
	for lb: Dictionary in labels:
		var label: Label3D = lb["label"]
		if is_instance_valid(label):
			var base: Color = lb["base"]
			var k: float = clampf(lb["light"] * level + 0.06, 0.0, 1.0)
			label.modulate = Color(base.r * k, base.g * k, base.b * k, base.a)


# ------------------------------------------------------------------ props

func prop(parent: Node, model: String, pos: Vector3, rot_y := 0.0, scale_by := 1.0, solid := false,
		node_name := "") -> Node3D:
	var inst: Node3D
	if ArtV2.has_v2(model):
		inst = ArtV2.character(model)
	else:
		# v2 prop swaps only on the campus: the story rooms are laid out around the old props' sizes
		var swap: bool = ArtV2.on() and ArtV2.MODELS.has(model) and parent is LevelCampus
		var key := ("v2_" + model) if swap else model
		if not _scenes.has(key):
			_scenes[key] = ArtV2.env_scene(ArtV2.MODELS[model]) if swap else load(MODEL % model)
		inst = (_scenes[key] as PackedScene).instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y
	inst.scale = Vector3.ONE * scale_by
	if node_name != "":
		inst.name = node_name
	parent.add_child(inst)
	for mi in _meshes_in(inst):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if model.begins_with("char_"):
		_blob_shadow(inst)
	if solid:
		var aabb := inner_aabb(inst)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = aabb.size
		cs.shape = sh
		cs.position = aabb.get_center()
		body.add_child(cs)
		inst.add_child(body)
	return inst


# ------------------------------------------------------------------ instanced props

var _batch: Dictionary = {}
var _blob_tex: GradientTexture2D
var _blob_mat: StandardMaterial3D


## A soft contact shadow under an authored character: cheap (one quad, one call) and it
## grounds figures that cannot cast real shadows in the baked-lighting shell.
func _blob_shadow(inst: Node3D) -> void:
	if _blob_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0)])
		_blob_tex = GradientTexture2D.new()
		_blob_tex.gradient = g
		_blob_tex.fill = GradientTexture2D.FILL_RADIAL
		_blob_tex.fill_from = Vector2(0.5, 0.5)
		_blob_tex.fill_to = Vector2(1.0, 0.5)
		_blob_tex.width = 64
		_blob_tex.height = 64
		_blob_mat = StandardMaterial3D.new()
		_blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_mat.albedo_texture = _blob_tex
		_blob_mat.albedo_color = Color(0, 0, 0, 1)
		_blob_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.92, 0.92)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _blob_mat
	mi.rotation_degrees.x = -90.0
	mi.position = Vector3(0, 0.0185, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.add_child(mi)

## Queue a repeatable static prop. All queued copies of one GLB share one MultiMesh,
## so a chair costs one draw call no matter how many there are. Colliders are kept.
func batch_prop(parent: Node, model: String, pos: Vector3, rot_y := 0.0, scale_by := 1.0,
		solid := false) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y)).scaled(Vector3.ONE * scale_by), pos)
	if parent is Node3D:
		xf = (parent as Node3D).global_transform * xf
	_batch.get_or_add(model, []).append([xf, solid])


## External CC0 ground cover: cut-out, double sided, and tinted per instance with the baked
## light at its own footprint so the tufts read against the wet drive at night.
const FOLIAGE := ["grass_tuft", "grass_clump", "nettle_clump"]
var _foliage_mats: Dictionary = {}


func _foliage_tint(mm: MultiMesh, items: Array) -> void:
	for i in items.size():
		var p := (items[i][0] as Transform3D).origin
		var lit := clampf(light_at(p, Vector3.UP) * 1.15 + 0.18, 0.16, 1.0)
		mm.set_instance_color(i, Color(lit * 1.04, lit, lit * 0.94))


func _foliage_material(src: Material) -> StandardMaterial3D:
	if src == null:
		src = StandardMaterial3D.new()
	var key := src.resource_path if src.resource_path != "" else str(src.get_instance_id())
	if _foliage_mats.has(key):
		return _foliage_mats[key]
	if not src is StandardMaterial3D:
		return StandardMaterial3D.new()
	var m := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.34
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.92
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_foliage_mats[key] = m
	return m


## Build every queued batch. Call once, after all rooms are constructed.
func flush_batches(parent: Node) -> void:
	for model in _batch.keys():
		var items: Array = _batch[model]
		if items.is_empty():
			continue
		if not _scenes.has(model):
			_scenes[model] = load(MODEL % model)
		var inst: Node3D = (_scenes[model] as PackedScene).instantiate()
		var parts: Array = []
		for mi in _meshes_in(inst):
			parts.append([mi, _local_to(mi, inst)])
		var body: StaticBody3D = null
		if items.any(func(it: Array) -> bool: return bool(it[1])):
			body = StaticBody3D.new()
			body.name = model + "BatchBody"
			parent.add_child(body)
		for p in parts:
			var mi: MeshInstance3D = p[0]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh
			if model in FOLIAGE:
				mm.use_colors = true          # must be set before the instance count
			mm.instance_count = items.size()
			for i in items.size():
				mm.set_instance_transform(i, (items[i][0] as Transform3D) * (p[1] as Transform3D))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.name = model + "Batch"
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if model in FOLIAGE:
				_foliage_tint(mm, items)
				if mi.mesh.get_surface_count() > 0:
					mmi.material_override = _foliage_material(mi.mesh.surface_get_material(0))
			parent.add_child(mmi)
			if body != null:
				for i in items.size():
					if not bool(items[i][1]):
						continue
					var aabb: AABB = mi.mesh.get_aabb()
					var cs := CollisionShape3D.new()
					var sh := BoxShape3D.new()
					sh.size = aabb.size
					cs.shape = sh
					cs.transform = (items[i][0] as Transform3D) * (p[1] as Transform3D) * Transform3D(Basis(), aabb.get_center())
					body.add_child(cs)
		inst.queue_free()
	_batch.clear()


func _local_to(node: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D()
	var cur: Node = node
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf


## Gives an authored figure a subtle idle animation (see scripts/idle_figure.gd).
func live(figure: Node3D, kind := "stand", amount := 1.0, tracked: Node3D = null) -> Node:
	if figure == null:
		return null
	# Production skinned characters carry an AnimationPlayer; the old segmented builds do not and
	# keep the procedural part-rotation fallback.
	var skinned := figure.find_child("AnimationPlayer", true, false) != null
	var a: Node
	if skinned:
		a = preload("res://scripts/skinned_figure.gd").new()
	else:
		a = preload("res://scripts/idle_figure.gd").new()
	a.name = "Idle"
	a.set("kind", kind)
	a.set("amount", amount)
	a.set("tracked", tracked)
	figure.add_child(a)
	return a


## A ceiling fan hanging from the ceiling at y = ceiling_y. Its blades spin (speed in rad/s).
func fan(parent: Node, x: float, z: float, ceiling_y := 3.0, speed := 9.0, ignores_power := false) -> Node3D:
	var f := prop(parent, "ceiling_fan", Vector3(x, ceiling_y, z))
	f.position.y = ceiling_y - inner_aabb(f).end.y
	var blades := f.find_child("*blades*", true, false) as Node3D
	if blades != null:
		fans.append({"blades": blades, "speed": speed, "ignores_power": ignores_power})
	return f


func _meshes_in(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes_in(c))
	return out


## Bounding box of a node's meshes in the node's OWN local space (node must be inside the tree).
func inner_aabb(n: Node3D) -> AABB:
	var first := true
	var box := AABB()
	var inv := n.global_transform.affine_inverse()
	for mi in _meshes_in(n):
		var b := (inv * mi.global_transform) * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## World text (notices, door plates, signs). Its brightness follows the baked light where it hangs.
func text(parent: Node, s: String, pos: Vector3, facing_deg: float, size_px := 40, color := Color(0.1, 0.1, 0.12),
		font: Font = null, pixel := 0.004, width := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = size_px
	l.pixel_size = pixel
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = deg_to_rad(facing_deg)
	l.shaded = false
	l.double_sided = false
	if width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.width = width
	if font != null:
		l.font = font
	parent.add_child(l)
	labels.append({"label": l, "base": color, "light": 1.0})
	return l


# ------------------------------------------------------------------ bake

func bake() -> void:
	var t0 := Time.get_ticks_msec()
	var cache := {}
	var path := BAKE_DIR + level_id + ".res"
	if level_id != "" and ResourceLoader.exists(path) and not no_cache:
		var res = load(path)
		if res != null and res.get("colors") is Dictionary:
			cache = res.get("colors")
	var computed := 0
	var loaded := 0
	var space := get_world_3d().direct_space_state
	var out := {}
	for i in baked.size():
		var mi := baked[i]
		if not is_instance_valid(mi) or mi.has_meta("baked"):
			continue
		mi.set_meta("baked", true)
		var arrays := (mi.mesh as ArrayMesh).surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var key := "%s:%s:%d" % [str(mi.global_position.snapped(Vector3(0.01, 0.01, 0.01))),
				str(mi.get_aabb().size.snapped(Vector3(0.01, 0.01, 0.01))), verts.size()]
		var cols: PackedColorArray
		if cache.has(key):
			cols = cache[key]
			loaded += 1
		else:
			cols = _bake_mesh(mi, arrays, space)
			computed += 1
		out[key] = cols
		arrays[Mesh.ARRAY_COLOR] = cols
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mi.mesh = am
	for lb: Dictionary in labels:
		if is_instance_valid(lb["label"]):
			lb["light"] = clampf(light_at((lb["label"] as Label3D).global_position, Vector3.ZERO, space) * 1.4, 0.15, 1.0)
	set_light_level(light_level)
	var all_cols: Dictionary = bake_stats.get("colors", {})
	all_cols.merge(out, true)
	bake_stats = {"meshes": baked.size(), "computed": int(bake_stats.get("computed", 0)) + computed,
			"from_cache": int(bake_stats.get("from_cache", 0)) + loaded,
			"msec": int(bake_stats.get("msec", 0)) + Time.get_ticks_msec() - t0, "colors": all_cols}


## Bake only meshes added since the last bake (e.g. after a hidden swap).
func bake_new() -> void:
	bake()


func save_bake() -> String:
	var res := BakeData.new()
	res.colors = bake_stats.get("colors", {})
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKE_DIR))
	var path := BAKE_DIR + level_id + ".res"
	var err := ResourceSaver.save(res, path)
	return "%s (%s)" % [path, error_string(err)]


func _bake_mesh(mi: MeshInstance3D, arrays: Array, space: PhysicsDirectSpaceState3D) -> PackedColorArray:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var xf := mi.global_transform
	var basis := xf.basis
	var cols := PackedColorArray()
	cols.resize(verts.size())
	var aabb := xf * mi.get_aabb()
	var near: Array = []
	for l: Dictionary in lamps:
		var lp: Vector3 = l["pos"]
		var cp := Vector3(clampf(lp.x, aabb.position.x, aabb.end.x), clampf(lp.y, aabb.position.y, aabb.end.y),
				clampf(lp.z, aabb.position.z, aabb.end.z))
		if cp.distance_to(lp) < l["range"]:
			near.append(l)
	for v in verts.size():
		var p := xf * verts[v]
		var n := (basis * norms[v]).normalized()
		var c := Vector3.ZERO           # x = layer 0 (main), y = layer 1, z = layer 2 - each a brightness
		for l: Dictionary in near:
			var lc := _lamp_contrib(l, p, n, space)
			var lum := (lc.x + lc.y + lc.z) / 3.0
			c[int(l["layer"])] += lum
		c = c * LIGHT_GAIN
		cols[v] = Color(minf(c.x, 1.0), minf(c.y, 1.0), minf(c.z, 1.0))
	return cols


## Level ids whose bake cache should be ignored (e.g. while tuning); empty in normal use.
static var no_cache := false


func _lamp_contrib(l: Dictionary, p: Vector3, n: Vector3, space: PhysicsDirectSpaceState3D) -> Vector3:
	var lp: Vector3 = l["pos"]
	var to := lp - p
	var d := to.length()
	var rng: float = l["range"]
	if d >= rng or d < 0.001:
		return Vector3.ZERO
	var ldir := to / d
	var att := pow(1.0 - d / rng, 2.0) / (1.0 + 0.08 * d * d)
	var direct := 0.0
	if n != Vector3.ZERO:
		direct = maxf(n.dot(ldir), 0.0) * att
	else:
		direct = att
	if direct > 0.004:
		var q := PhysicsRayQueryParameters3D.create(p + n * 0.05 + ldir * 0.02, lp - ldir * 0.2, 1)
		if not space.intersect_ray(q).is_empty():
			direct *= 0.1
	var bounce := att * 0.5
	var col: Color = l["color"]
	return Vector3(col.r, col.g, col.b) * float(l["energy"]) * (direct * 0.95 + bounce)


## Baked-style light estimate at a point (for text and self-tests).
func light_at(p: Vector3, n: Vector3, space: PhysicsDirectSpaceState3D = null) -> float:
	if space == null:
		space = get_world_3d().direct_space_state
	var c := Vector3.ZERO
	for l: Dictionary in lamps:
		c += _lamp_contrib(l, p, n, space)
	return (c.x + c.y + c.z) / 3.0
