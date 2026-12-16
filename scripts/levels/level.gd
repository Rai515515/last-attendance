extends Node3D
class_name Level
## Base class for one floor / space (DESIGN_V2 §3: one scene per floor; swaps only through stair doors or blackouts).
## A level builds itself in code with the Kit, bakes its light, and reports what the player does through `event`:
##   event("interact", id)          the player used an interactable
##   event("enter", volume_id)      the player walked into a trigger volume
##   event("exit", volume_id)       ...and out of it
##   event("go", target)            a transition door / stair exit was used: Main swaps the level
## Story logic lives in Story (scripts/story.gd), never in levels.

signal event(kind: String, id: String)

const TUBE := Color(0.9, 0.97, 1.0)          # cool-white fluorescent
const C_PAPER := Color(0.92, 0.90, 0.82)

var level_id := ""
var kit: Kit
var player: Player:
	set(v):
		player = v
		if kit != null:
			kit.player = v
var spawns := {}                    # name -> [position, yaw]
var interactables := {}             # id -> Interactable
var volumes := {}                   # id -> Area3D
var player_volumes := {}            # id -> true while the player is inside
var env: Environment
var ready_done := false
var doors := {}                     # id -> {pivot, open, tween, angle}
var entity_dir: EntityDirector

var _mats := {}
var _meshes := {}
var hand: Font = preload("res://assets/fonts/Kalam-Regular.ttf")
var player_hand: Font = preload("res://assets/fonts/Caveat.ttf")


func _init(id := "") -> void:
	level_id = id


func _ready() -> void:
	kit = Kit.new()
	kit.name = "Kit"
	kit.level_id = level_id
	kit.player = player
	add_child(kit)
	entity_dir = EntityDirector.new()
	entity_dir.name = "Entities"
	add_child(entity_dir)
	entity_dir.setup(self)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.62, 0.71)
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.tonemap_white = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.025, 0.03)
	env.fog_density = 0.026
	env.adjustment_enabled = true                  # one look everywhere: muted colour, firmer blacks
	env.adjustment_saturation = 0.78
	env.adjustment_contrast = 1.06
	env.adjustment_brightness = GameState.brightness * 0.86
	GameState.accessibility_changed.connect(func() -> void:
		if env != null:
			env.adjustment_brightness = GameState.brightness * 0.86)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_vignette()
	apply_quality()
	build()
	await get_tree().physics_frame
	kit.bake()
	after_bake()
	ready_done = true


## A soft, static vignette below the HUD: one full-screen quad, one draw call.
## It keeps the eye on the lit centre without touching the subtitle/UI layers (layer 10).
func _vignette() -> void:
	var vig := CanvasLayer.new()
	vig.name = "Vignette"
	vig.layer = 1
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p * vec2(1.06, 1.0)) * 1.4142;
	float v = smoothstep(0.52, 1.02, d);
	float n = fract(sin(dot(floor(FRAGCOORD.xy / 2.0) + floor(TIME * 12.0), vec2(12.99, 78.23))) * 43758.5);
	COLOR = vec4(vec3(n * 0.35), 0.05 + v * 0.42);      // vignette + film grain in one quad
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	vig.add_child(rect)
	add_child(vig)


## Override: build the geometry.
func build() -> void:
	pass


## Override: anything that must happen after the light bake (e.g. hide things that should not cast baked shadows).
func after_bake() -> void:
	pass


## Story hooks a level may implement.
func apply_state() -> void:
	pass


## Graphics tier: the player's choice, else a platform default (Web/mobile lean to Medium).
func quality_tier() -> String:
	var q: String = GameState.quality
	if q == "auto" or q.is_empty():
		if OS.has_feature("web") or OS.has_feature("mobile"):
			return "medium"
		return "high"
	return q


## Apply the selected rendering profile: 3D render scale, MSAA, glow and fog.
## Called on level load and live from the settings panel, so the choice is immediate.
func apply_quality() -> void:
	if env == null:
		return
	var vp := get_viewport()
	match quality_tier():
		"low":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.72
			vp.msaa_3d = Viewport.MSAA_DISABLED
			env.glow_enabled = false
			env.fog_enabled = false
			env.tonemap_exposure = 1.04
		"medium":
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_DISABLED
			env.glow_enabled = true
			env.glow_intensity = 0.38
			env.glow_strength = 0.75
			env.glow_bloom = 0.04
			env.glow_hdr_threshold = 1.0
			env.fog_enabled = true
			env.fog_density = 0.011
			env.tonemap_exposure = 1.08
		_:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			env.glow_enabled = true
			env.glow_intensity = 0.55
			env.glow_strength = 0.9
			env.glow_bloom = 0.06
			env.glow_hdr_threshold = 0.85
			env.fog_enabled = true
			env.fog_density = 0.016
			env.tonemap_exposure = 1.12
	if level_id != "campus":
		env.tonemap_exposure *= 0.8                     # the floors of C-Block are dim and getting dimmer: tubes, not daylight


## Register a R4 rule entity on this level (ticked by the EntityDirector, speaks through Main's UI).
func entity(e: RuleEntity) -> RuleEntity:
	return entity_dir.add_entity(e)


func set_light_level(level: float) -> void:
	kit.set_light_level(level)
	env.ambient_light_energy = lerpf(0.0, 0.24, level)


func spawn(name: String) -> Array:
	return spawns.get(name, [Vector3(0, 0.05, 0), 0.0])


# ------------------------------------------------------------------ building helpers

func node(parent: Node, n: String, pos := Vector3.ZERO, rot_y := 0.0) -> Node3D:
	var x := Node3D.new()
	x.name = n
	x.position = pos
	x.rotation_degrees.y = rot_y
	parent.add_child(x)
	return x


func _mat(c: Color, unshaded := false) -> StandardMaterial3D:
	var key := c.to_html() + str(unshaded)
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if c.a < 0.99:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mats[key] = m
	return _mats[key]


var _glass_mats: Dictionary = {}


## Night glass: translucent so the lit lobby reads through the portico front, with a cold sheen.
## One material per tint: a shared cached material silently ignored later tints (guard cabin,
## dark hub panes) and made every pane look identical.
func glass_material(tint := Color(0.10, 0.14, 0.18, 0.30)) -> StandardMaterial3D:
	var key := str(tint)
	if _glass_mats.has(key):
		return _glass_mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.06
	m.metallic = 0.6
	m.metallic_specular = 0.95
	m.rim_enabled = true
	m.rim = 0.55                 # grazing-angle sheen: reads as glazing, not a flat film
	m.rim_tint = 0.7
	_glass_mats[key] = m
	return m


func glass_box(parent: Node, center: Vector3, size: Vector3, tint := Color(0.10, 0.14, 0.18, 0.30)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	mi.material_override = glass_material(tint)
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


var _damp_tex: Texture2D


## A translucent damp/leak stain (CC0 ambientCG "Leaking 012 A" colour + displacement). Unshaded,
## so its tint is derived from the baked light sampled at the spot instead of from dynamic lights.
## Place it 2 cm off the surface and never on a moving object.
func damp_decal(parent: Node, pos: Vector3, rot: Vector3, size: Vector2, strength := 0.85) -> MeshInstance3D:
	if _damp_tex == null:
		_damp_tex = load("res://assets/textures/ext/damp_stain.png")
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _damp_tex
	var normal := (Basis.from_euler(rot) * Vector3(0, 0, 1)).normalized()
	var lit := clampf(kit.light_at(pos, normal) * 1.35, 0.10, 1.0)
	var v := (0.15 + 0.24 * lit) * strength
	m.albedo_color = Color(v, v * 0.97, v * 0.91)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _box_mesh(size: Vector3) -> BoxMesh:
	var key := str(size)
	if not _meshes.has(key):
		var bm := BoxMesh.new()
		bm.size = size
		_meshes[key] = bm
	return _meshes[key]


## Small shaded box (lit by the dynamic lights): little things that are not part of the baked shell.
func box(parent: Node, center: Vector3, size: Vector3, color: Color, solid := false, node_name := "",
		unshaded := false) -> Node3D:
	var holder: Node3D
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		body.add_child(cs)
		holder = body
	else:
		holder = Node3D.new()
	holder.position = center
	var mi := MeshInstance3D.new()
	mi.mesh = _box_mesh(size)
	mi.material_override = _mat(color, unshaded)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	if node_name != "":
		holder.name = node_name
	parent.add_child(holder)
	return holder


## Invisible wall (collider only).
func blocker(parent: Node, center: Vector3, size: Vector3, node_name := "") -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = center
	if node_name != "":
		body.name = node_name
	parent.add_child(body)
	return body


## Something the player can look at / tap and use. Visual is optional (show_mesh).
func interactable(parent: Node, id: String, prompt_text: String, center: Vector3, size: Vector3,
		color := Color(0.5, 0.5, 0.5), show_mesh := false, node_name := "") -> Interactable:
	var it := Interactable.new()
	it.interact_id = id
	it.prompt = prompt_text
	it.position = center
	it.collision_layer = 2
	it.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	it.add_child(cs)
	if show_mesh:
		var mi := MeshInstance3D.new()
		mi.mesh = _box_mesh(size)
		mi.material_override = _mat(color)
		it.add_child(mi)
	it.name = node_name if node_name != "" else id.to_pascal_case()
	it.interacted.connect(func(i: String) -> void: event.emit("interact", i))
	parent.add_child(it)
	interactables[id] = it
	return it


func set_interactable(id: String, enabled: bool, prompt_text := "") -> void:
	if interactables.has(id):
		var it: Interactable = interactables[id]
		it.enabled = enabled
		if prompt_text != "":
			it.prompt = prompt_text


## A trigger volume: emits event("enter"/"exit", id) when the player walks in / out.
func volume(parent: Node, id: String, center: Vector3, size: Vector3) -> Area3D:
	var area := Area3D.new()
	area.name = "Vol_" + id
	area.collision_layer = 0
	area.collision_mask = 1
	area.monitoring = true
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	area.add_child(cs)
	area.position = center
	area.body_entered.connect(func(b: Node3D) -> void:
		if b is Player:
			player_volumes[id] = true
			event.emit("enter", id))
	area.body_exited.connect(func(b: Node3D) -> void:
		if b is Player:
			player_volumes.erase(id)
			event.emit("exit", id))
	parent.add_child(area)
	volumes[id] = area
	return area


func text(parent: Node, s: String, pos: Vector3, facing_deg: float, size_px := 40,
		color := Color(0.1, 0.1, 0.12), font: Font = null, pixel := 0.004, width := 0.0) -> Label3D:
	return kit.text(parent, s, pos, facing_deg, size_px, color, font, pixel, width)


## A notice board (cork in a wooden frame) with A4 sheets. facing_deg: 0 = faces +Z.
func notice_board(parent: Node, center: Vector3, facing_deg: float, w: float, notices: Array) -> Node3D:
	var holder := node(parent, "NoticeBoard", center, facing_deg)
	kit.shell_box(holder, Vector3(0, 0, 0.0), Vector3(w + 0.1, 1.1, 0.04), "wood", false)
	kit.shell_box(holder, Vector3(0, 0, 0.022), Vector3(w, 1.0, 0.02), "cork", false)
	var x := -w / 2.0 + 0.22
	for i in notices.size():
		var n: String = notices[i]
		var px: float = x + i * ((w - 0.44) / maxf(1.0, notices.size() - 1)) if notices.size() > 1 else 0.0
		var tilt: float = [-2.5, 1.5, -1.0, 2.0][i % 4]
		var sheet := node(holder, "Sheet%d" % i, Vector3(px, 0.05, 0.036))
		sheet.rotation_degrees.z = tilt
		kit.shell_box(sheet, Vector3.ZERO, Vector3(0.3, 0.42, 0.004), "paper", false)
		# shrink the type so the longest word fits the 108 px line (capitals are ~0.72 em wide): never split a word
		var longest := 1
		for word in n.replace("\n", " ").split(" ", false):
			longest = maxi(longest, word.length())
		var fs := mini(17, int(108.0 / (0.72 * longest)))
		kit.text(sheet, n, Vector3(0, 0.0, 0.004), 0.0, fs, Color(0.08, 0.08, 0.1), null, 0.0026, 108.0)
	return holder


## Window facing +Z (rotate with facing_deg): night glass, wooden frame, iron grille. Returns the glass mesh.
func night_window(parent: Node, center: Vector3, facing_deg: float, w := 1.4, h := 1.3) -> MeshInstance3D:
	var holder := node(parent, "Window", center, facing_deg)
	var glass := kit.shell_box(holder, Vector3(0, 0, -0.02), Vector3(w, h, 0.02), "night", false)
	for s in [-1, 1]:
		kit.shell_box(holder, Vector3(s * (w / 2.0), 0, 0.02), Vector3(0.06, h + 0.06, 0.06), "wood", false)
		kit.shell_box(holder, Vector3(0, s * (h / 2.0), 0.02), Vector3(w + 0.06, 0.06, 0.06), "wood", false)
	for i in 5:
		box(holder, Vector3(-w / 2.0 + w * (i + 1) / 6.0, 0, 0.05), Vector3(0.015, h, 0.015), Color(0.1, 0.12, 0.1))
	return glass


## A wooden door leaf hinged at `hinge` (world pos, on the doorway's edge), closing along +/-Z or X.
## along_z: the closed leaf lies along -Z from the hinge (doorway in a wall running along Z); else along +X.
func swing_door(parent: Node, id: String, hinge: Vector3, width := 1.1, along_z := true, kind := "door",
		open_deg := 95.0, plate := "") -> Node3D:
	var pivot := node(parent, "Door_" + id, hinge)
	var leaf_c := Vector3(0, 1.18, -width / 2.0) if along_z else Vector3(width / 2.0, 1.18, 0)
	var leaf_s := Vector3(0.055, 2.36, width - 0.02) if along_z else Vector3(width - 0.02, 2.36, 0.055)
	# authored Blender leaf (panels, mouldings, lever, kick plate) instead of a flat box
	var model := "door_leaf_green" if kind.ends_with("green") else "door_leaf"
	var leaf := kit.prop(pivot, model, leaf_c, 90.0 if along_z else 0.0, 1.0, false, "Leaf")
	leaf.scale = Vector3(width / 1.08, 1.0, 1.0)
	var body := blocker(pivot, leaf_c, leaf_s)
	doors[id] = {"pivot": pivot, "open": false, "tween": null, "angle": open_deg, "body": body}
	if plate != "":
		pass
	return pivot


func set_door(id: String, open: bool, quiet := false) -> void:
	if not doors.has(id):
		return
	var d: Dictionary = doors[id]
	if d["open"] == open:
		return
	d["open"] = open
	if d["tween"] != null:
		(d["tween"] as Tween).kill()
	var tw := create_tween()
	tw.tween_property(d["pivot"], "rotation_degrees:y", float(d["angle"]) if open else 0.0, 0.55 if open else 0.45) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	d["tween"] = tw
	(d["body"] as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
	if not quiet:
		AudioDirector.play_sfx_at("door_open" if open else "door_close", self,
				(d["pivot"] as Node3D).global_position + Vector3(0, 1.0, 0), -2.0)


func door_is_open(id: String) -> bool:
	return doors.has(id) and doors[id]["open"]


## Wall clock showing h:m (Poly Haven wall_clock with separate hands). Returns the clock node.
func wall_clock(parent: Node, pos: Vector3, rot_y: float, h: int, m: int, scale_by := 1.4) -> Node3D:
	var clock := kit.prop(parent, "wall_clock", pos, rot_y, scale_by, false, "WallClock")
	set_clock(clock, h, m, 0.0)
	return clock


func set_clock(clock: Node3D, h: int, m: int, s: float) -> void:
	for part: Array in [["*hours*", (h % 12 + m / 60.0) * 30.0], ["*minute*", m * 6.0 + s * 0.1], ["*second*", s * 6.0]]:
		var hand_n := clock.find_child(part[0], true, false) as Node3D
		if hand_n != null:
			hand_n.rotation_degrees.z = -float(part[1])


## A straight flight of stairs: visual steps + one smooth ramp collider (walking on steps is jittery).
## Goes from `from` (bottom of first step, centre of the stair width) along `dir` (unit, horizontal), rising `rise`.
func stairs(parent: Node, from: Vector3, dir: Vector3, run: float, rise: float, width: float, steps := 10,
		kind := "floor") -> void:
	var holder := node(parent, "Stairs")
	var side := Vector3(-dir.z, 0, dir.x)
	for i in steps:
		var t0 := float(i) / steps
		var c := from + dir * (run * (t0 + 0.5 / steps)) + Vector3(0, rise * (i + 0.5) / steps, 0)
		var h := rise * (i + 1) / steps
		var center := Vector3(c.x, from.y + h / 2.0, c.z)
		var size := (dir.abs() * (run / steps)) + side.abs() * width + Vector3(0, h, 0)
		kit.shell_box(holder, center, size, kind, false, "all")
	# ramp collider
	var length := sqrt(run * run + rise * rise)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(width, 0.1, length)
	cs.shape = sh
	body.add_child(cs)
	var mid := from + dir * (run / 2.0) + Vector3(0, rise / 2.0 - 0.05, 0)
	body.position = mid
	body.basis = Basis.looking_at(dir * run + Vector3(0, rise, 0), Vector3.UP)
	holder.add_child(body)
