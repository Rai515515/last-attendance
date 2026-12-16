extends Node
## Art harness: loads the real game at roll call and films / times the Roll-Caller.
##   godot --path . res://tools/art/shot.tscn --write-movie out.avi --fixed-fps 30 -- [--shots=dir] [--bench]
## --bench: no vsync, prints mean frame ms per view with the figure shown and hidden.

const VIEWS := {   # name: [camera position, look target, figure position override or null]
	"door": [Vector3(-1.9, 1.55, -2.4), Vector3(-10.5, 1.15, -6.5), null],
	"far": [Vector3(-2.6, 1.55, -6.5), Vector3(-10.5, 1.2, -6.5), null],
	"mid": [Vector3(-7.4, 1.55, -5.9), Vector3(-10.5, 1.25, -6.5), null],
	"close": [Vector3(-9.45, 1.62, -5.95), Vector3(-10.55, 1.6, -6.5), null],
	"corridor": [Vector3(0.0, 1.55, -5.0), Vector3(0.0, 1.3, -17.0), Vector3(0.0, 0.16, -16.0)],   # 11 m silhouette
}

const MESS_VIEWS := {   # canteen: [camera, target]
	"corridor": [Vector3(19.0, 1.55, -9.2), Vector3(7.8, 1.2, -9.2)],
	"mid": [Vector3(11.6, 1.55, -9.3), Vector3(7.8, 1.3, -9.2)],
	"close": [Vector3(9.8, 1.6, -8.9), Vector3(7.8, 1.45, -9.2)],
	"side": [Vector3(10.3, 1.7, -9.7), Vector3(7.8, 1.2, -9.1)],
}

var main: Node
var cam := Camera3D.new()
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if OS.has_feature("web"):
		args["bench"] = "true"
		args["who"] = str(Autotest.args.get("who", ""))
	Autotest.args["warp"] = "lobby" if args.get("who") == "mess" else "f1real"
	AudioDirector.set_mute_all(true, false)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(20)
	while main.transitioning or main.level() == null if main.has_method("level") else main.transitioning:
		await _frames(5)
	if args.get("who") == "mess":
		await _mess()
		return
	GameState.s.pa_call_done = true
	main.story.start_rollcall()
	add_child(cam)
	cam.fov = 60.0
	await _frames(100)
	var fig: Node3D = main.find_child("RollCaller", true, false)
	var home := fig.global_position
	cam.make_current()
	if args.has("bench"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	for v in VIEWS:
		var d: Array = VIEWS[v]
		cam.global_position = d[0]
		cam.look_at(d[1])
		main.player.global_position = Vector3(d[0].x, 0.2, d[0].z)
		fig.global_position = d[2] if d[2] != null else home
		fig.rotation_degrees.y = 0.0 if d[2] != null else 90.0
		if args.has("act") and v == str(args["view"]):
			main.story.roll_caller.cursor += 1     # -> "call", then a violation -> "accuse"
			await _frames(70)
			main.story.roll_caller.violations += 1
			await _frames(70)
		main.ui.visible = false
		if args.has("bench"):
			var on := 0.0
			var off := 0.0
			for i in 3:   # alternate so thermal drift hits both equally
				fig.visible = true
				on += await _ms(120)
				fig.visible = false
				off += await _ms(120)
			fig.visible = true
			await _frames(3)
			var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("BENCH %s on_ms=%.2f off_ms=%.2f calls=%d" % [v, on / 3.0, off / 3.0, calls])
		else:
			await _frames(45)
			if args.has("shots"):
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args["shots"], v])
	get_tree().quit()


## The canteen with a tray out of line, so the figure is at the door.
func _mess() -> void:
	add_child(cam)
	cam.fov = 60.0
	await _frames(60)
	var fig: Node3D = main.find_child("MessFigure", true, false)
	var body: Node3D = fig.get_node("MessBody")
	var tray: Node = fig
	while tray != null and not "mess_entity" in tray:
		tray = tray.get_parent()
	var lv: Node = tray
	lv.r4_group.visible = true
	lv.mess_entity.report(5)
	cam.make_current()
	if args.has("bench"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	await _frames(400)
	print("MESS found lv=", lv, " disc=", lv.mess_entity.discrepancy, " bad_t=", lv.mess_entity.bad_t)
	while not lv.mess_entity.discrepancy:
		await _frames(30)
	for v in MESS_VIEWS:
		var d: Array = MESS_VIEWS[v]
		cam.global_position = d[0]
		cam.look_at(d[1])
		main.player.global_position = Vector3(d[0].x, 0.2, d[0].z)
		main.ui.visible = false
		if args.has("bench"):
			var on := 0.0
			var off := 0.0
			for i in 3:
				body.visible = true
				on += await _ms(120)
				body.visible = false
				off += await _ms(120)
			body.visible = true
			print("BENCH %s on_ms=%.2f off_ms=%.2f" % [v, on / 3.0, off / 3.0])
		else:
			await _frames(33)
			if args.has("shots"):
				get_viewport().get_texture().get_image().save_png("%s/mess_%s.png" % [args["shots"], v])
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ms(n: int) -> float:
	await _frames(10)
	var t := Time.get_ticks_usec()
	await _frames(n)
	return (Time.get_ticks_usec() - t) / 1000.0 / n
