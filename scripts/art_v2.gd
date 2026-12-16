class_name ArtV2
extends RefCounted
## One switch for the Dec 16 art pack. Project setting last_attendance/art_v2 (default true).
## Override at run time: user arg `--art=v1` / `--art=v2`, or ArtV2.force = 0/1/2 (0 = use setting, 1 = v1, 2 = v2).

static var force: int = 0

static func on() -> bool:
	if force != 0:
		return force == 2
	for a in OS.get_cmdline_user_args():
		if a == "--art=v1":
			return false
		if a == "--art=v2":
			return true
	return bool(ProjectSettings.get_setting("last_attendance/art_v2", true))


## old model name (res://assets/models/<name>.glb) -> new character file (res://assets/la_art/characters/<file>.glb)
const CHARS := {
	"char_rollcaller": "la_char_roll_caller",
	"char_mess_count": "la_char_mess_count",
	"mon_monitor": "la_char_monitor",
	"char_warden": "la_char_warden",
	"char_invigilator": "la_char_invigilator",
	"char_guard": "la_char_selvam_guard",
	"char_kavin": "la_char_echo_male",
}

## old animation name -> new animation name (one dictionary for every character; the scripts keep their old names)
const CLIPS := {
	"idle": "Idle", "walk": "Walk", "run": "Jog_Fwd", "lunge": "Punch_Cross", "catch": "Punch_Cross",
	"sit": "Idle", "still": "Idle", "hunch": "Crouch_Idle", "search": "Crouch_Fwd", "scan": "Idle_Torch",
	"call": "Idle_Talking", "accuse": "Interact", "write": "Interact", "chop": "Punch_Cross", "stun": "Hit_Chest",
}
## per character overrides (patrol walk, idle)
const CLIP_OVERRIDE := {
	"char_rollcaller": {"walk": "Walk_Formal", "idle": "Idle_Talking"},
	"char_invigilator": {"walk": "Walk_Formal"},
	"char_warden": {"idle": "Idle_Torch", "scan": "Idle_Torch"},
	"mon_monitor": {"run": "Sprint"},
}
## old bone name -> new bone name
const BONES := {
	"hips": "DEF-hips", "spine": "DEF-spine.001", "chest": "DEF-spine.003", "neck": "DEF-neck", "head": "DEF-head",
	"upperarm_l": "DEF-upper_arm.L", "forearm_l": "DEF-forearm.L", "hand_l": "DEF-hand.L",
	"upperarm_r": "DEF-upper_arm.R", "forearm_r": "DEF-forearm.R", "hand_r": "DEF-hand.R",
}
const ECHO_TINT := {"arjun": Color(0.55, 0.75, 1.0), "karthik": Color(0.6, 1.0, 0.8), "kavin": Color(0.9, 0.85, 0.6), "priya": Color(1.0, 0.6, 0.7)}


static func has_v2(model: String) -> bool:
	return CHARS.has(model) and on()


## Instantiates the v2 version of an old character model name, with the old clip names added as aliases.
static func character(model: String) -> Node3D:
	var scene := load("res://assets/la_art/characters/%s.glb" % CHARS[model]) as PackedScene
	var inst: Node3D = scene.instantiate()
	inst.set_meta("art_v2", true)
	var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap != null:
		var lib := ap.get_animation_library(&"")
		var ov: Dictionary = CLIP_OVERRIDE.get(model, {})
		for old: String in CLIPS:
			var target: String = ov.get(old, CLIPS[old])
			if lib.has_animation(target) and not lib.has_animation(old):
				lib.add_animation(old, lib.get_animation(target))
	return inst


## Bone index by old or new name.
static func find_bone(skel: Skeleton3D, old_name: String) -> int:
	var i := skel.find_bone(old_name)
	if i < 0 and BONES.has(old_name):
		i = skel.find_bone(BONES[old_name])
	return i


static func bone_name(skel: Skeleton3D, old_name: String) -> String:
	var i := find_bone(skel, old_name)
	return skel.get_bone_name(i) if i >= 0 else old_name


## Swaps a (v2) echo's materials for the ghost shader, albedo taken from its own texture.
static func ghost(figure: Node3D, who: String) -> void:
	for mi: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		var old := mi.get_active_material(0) as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/la_art/shaders/la_ghost_echo.gdshader")
		if old != null:
			m.set_shader_parameter("albedo_tex", old.albedo_texture)
		m.set_shader_parameter("tint", ECHO_TINT.get(who, Color(0.7, 0.8, 1.0)))
		mi.set_surface_override_material(0, m)


const ENV := "res://assets/la_art/environment/la_%s.gltf"
## Poly Haven prop (assets/models/ph/<name>) -> pack prop
const PH := {
	"plastic_monobloc_chair_01": "prop_plastic_chair", "SchoolChair_01": "prop_chair_wood",
	"metal_office_desk": "prop_teacher_table", "painted_wooden_bench": "prop_desk_bench_3seat",
	"metal_trash_can": "prop_drum_dustbin", "vintage_day_bed": "prop_bunk_bed_steel",
	"painted_wooden_cabinet": "prop_steel_almirah", "painted_wooden_cabinet_02": "prop_steel_almirah",
	"brass_pot_01": "prop_steel_dekchi", "large_iron_gate": "kit_gate_main",
}
## assets/models/<name>.glb props -> pack prop
const MODELS := {"bench_desk": "prop_exam_desk", "painted_wooden_table": "prop_mess_table_bench"}


static func ph_scene(model: String) -> PackedScene:
	if on() and PH.has(model):
		return load(ENV % PH[model]) as PackedScene
	return load("res://assets/models/ph/%s/%s.gltf" % [model, model]) as PackedScene


static func env_scene(name: String) -> PackedScene:
	return load(ENV % name) as PackedScene
