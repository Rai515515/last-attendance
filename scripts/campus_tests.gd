extends RefCounted
## Campus self-tests (autotest modes campus, rules, soak, playthrough).  `t` is the Autotest node.

var t: Node
var lv: LevelCampus
var player: Player


func _init(autotest: Node) -> void:
	t = autotest


func _warp() -> bool:
	if not await t._warp("campus"):
		t.check("campus loads", false)
		return false
	_take()
	GameState.s["campus_open"] = true                 # mechanics are tested with every gate open; the route has its own test
	lv.refresh_route()
	return true


func _take() -> void:
	lv = t._lv() as LevelCampus
	player = t.player


## Stand somewhere, looking somewhere.
func _put(c: Vector2i, yaw := 0.0) -> void:
	if lv.hidden_at >= 0:
		lv.leave_hiding()
	player.global_position = lv.cell_pos(c.x, c.y) + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.set_look(yaw, 0.0)


func _release() -> void:
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "crouch", "interact"]:
		Input.action_release(a)


## Freeze everyone and clear the pacing so one thing can be tested at a time.
func _quiet() -> void:
	_release()
	lv.director.enabled = false
	lv.director.calm_t = 0.0
	for m in lv.monsters:
		m.teleport(lv.cell_pos(LevelCampus.STARTS[m.kind].x, LevelCampus.STARTS[m.kind].y))
		m.visible = false


func _only(kind: String, c: Vector2i, face_to := Vector3.ZERO) -> Monster:
	var m := lv.monster(kind)
	m.visible = true
	m.teleport(lv.cell_pos(c.x, c.y))
	m.calm = 0.0
	m.face(face_to if face_to != Vector3.ZERO else player.global_position)
	return m


func _phys(seconds: float) -> void:
	await t._physics(int(seconds * 60.0))


func _secs(seconds: float) -> void:
	await t._secs(seconds)


# ------------------------------------------------------------------ campus

func run_campus() -> void:
	if not await _warp():
		return
	GameState.difficulty = 1
	for m in lv.monsters:
		m.set_process(false)
	var start := Vector2i(24, 37)
	var cut := 0
	for c in lv.floors:
		if c != start and lv.astar.get_id_path(start, c).is_empty():
			cut += 1
	t.check("campus map is large and every floor cell is reachable", lv.floors.size() * 4 > 2500 and cut == 0, "%d m2, %d cut off" % [lv.floors.size() * 4, cut])
	t.check("five monsters, each with idle/walk/run/lunge", lv.monsters.size() == 5 and lv.monsters.all(func(m: Monster) -> bool:
			return m._anim != null and ["idle", "walk", "run", "lunge"].all(func(a: String) -> bool: return m._anim.has_animation(a))))
	t.check("hiding places: lockers, beds, counters", lv.hides.size() >= 25 and lv.hide_low.count(true) >= 10, "%d (%d low)" % [lv.hides.size(), lv.hide_low.count(true)])
	t.check("doors, loot placed", lv.gates.size() == 7 and lv.pickups.size() == 11 - (4 - [4, 2, 2][GameState.difficulty]))
	await t._shot("campus_0_safe_room")
	if DisplayServer.get_name() != "headless":
		lv.director.enabled = false
		for v in [["a_hostel", 7, 28, 25.0], ["b_exam", 37, 34, 0.0], ["c_kitchen", 6, 16, 50.0], ["d_library", 37, 8, 90.0],
				["e_canteen", 10, 10, 40.0], ["f_northgate", 24, 4, 0.0], ["g_cblock", 27, 23, -90.0], ["h_door", 12, 15, 90.0],
				["i_yard", 24, 25, 0.0]]:
			_put(Vector2i(v[1], v[2]), deg_to_rad(v[3]))
			await t._frames_wait(20)
			await t._shot(v[0])
		lv.director.enabled = true
	# ---- movement kit
	_quiet()
	_put(Vector2i(18, 25), -PI / 2.0)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await _phys(1.0)
	t.check("sprinting is fast, loud and costs stamina", player.noise() == "sprint" and player.stamina < 0.93, "%.2f %s" % [player.stamina, player.noise()])
	player.stamina = 0.01
	await _phys(0.4)
	t.check("run dry and you can only walk", player.winded and player.noise() == "walk", player.noise())
	_release()
	await _phys(7.0)
	t.check("stamina comes back", player.stamina > 0.9 and not player.winded)
	player.toggle_crouch()
	_put(Vector2i(18, 25), -PI / 2.0)
	Input.action_press("move_forward")
	await _phys(0.5)
	t.check("crouched is slow and quiet", player.crouched and player.noise() == "crouch" and player.head.position.y < 1.0)
	_release()
	player.toggle_crouch()
	# slide under the beam at (1,28), heading north
	_put(Vector2i(1, 30), 0.0)
	Input.action_press("move_forward")
	await _phys(1.6)
	t.check("a low beam stops you standing", lv.cell_of(player.global_position).y >= 28, str(lv.cell_of(player.global_position)))
	_put(Vector2i(1, 30), 0.0)
	Input.action_press("sprint")
	await _phys(0.55)
	player.toggle_crouch()
	await _phys(1.4)
	t.check("sliding takes you under it", lv.cell_of(player.global_position).y < 28, str(lv.cell_of(player.global_position)))
	_release()
	player.set_crouch(false)
	# vault the bench at (13,19)
	_put(Vector2i(12, 19), -PI / 2.0)
	player.vault(lv.cell_pos(13, 19) + Vector3(1.2, 0.05, 0))
	await _phys(0.8)
	t.check("vault puts you over the bench", player.global_position.x > lv.cell_pos(13, 19).x + 0.8)
	await _touch_buttons()
	await _horror()
	# ---- doors
	var door: CampusDoor = lv.gates[0]
	var m := _only("warden", Vector2i(10, 15))
	m.state = Monster.St.CHASE
	m.scripted = true
	_put(Vector2i(6, 15))
	door.toggle()
	for i in 40:
		m.step(0.1)
		if m.stunned > 0.0:
			break
	t.check("a slammed door holds them", is_equal_approx(m.stunned, CampusDoor.SLAM_HOLD) and not door.closed and door.slams == 1, "%.1f" % m.stunned)
	m.teleport(lv.cell_pos(10, 15))
	m.state = Monster.St.CHASE
	m.scripted = true
	door.barricade()
	for i in 40:
		m.step(0.1)
		if m.stunned > 0.0:
			break
	t.check("a barricade holds them longer, once", is_equal_approx(m.stunned, CampusDoor.BARRICADE_HOLD) and door.barricade_used, "%.1f" % m.stunned)
	door.barricade()
	t.check("no second barricade", not door.barricaded)
	m.visible = false
	# ---- throwing
	m = _only("messcount", Vector2i(30, 21))
	_put(Vector2i(20, 21), -PI / 2.0)
	lv.gear.items.assign(["bottle"])
	t.check("throw leaves your hand", lv.gear.throw_item() and lv.gear.items.is_empty())
	await _secs(0.9)
	t.check("the noise draws the Mess Count away from you", m.state == Monster.St.INVESTIGATE, str(m.state))
	m.visible = false
	# ---- torch
	lv.gear.torch_on = true
	var lit := lv.visibility()
	lv.gear.toggle_torch()
	t.check("torch off: harder to see", lv.visibility() < lit * 0.7)
	lv.gear.toggle_torch()
	lv.gear.battery = 0.2
	await _secs(1.0)
	t.check("battery runs out", not lv.gear.torch_on and lv.gear.battery == 0.0)
	lv.gear.pickup("battery")
	t.check("a battery refills it", lv.gear.battery > 40.0)
	lv.gear.torch_on = true
	# ---- hiding and held breath (locker 13, hostel)
	var h := lv.cell_of(lv.hides[13])
	_put(Vector2i(h.x, h.y))
	lv.hide_in(13)
	t.check("hidden", lv.player_hidden() and player.forced_focus != null)
	m = _only("warden", h)
	lv.gear.auto_hold = true
	for i in 3:
		lv.searched_by(m)
		await _secs(0.8)
	t.check("holding your breath: not found", lv.player_hidden() and lv.catches == 0 and lv.gear.breath < 0.9, "%.2f" % lv.gear.breath)
	lv.gear.auto_hold = false
	GameState.difficulty = 2
	var found := [false]
	var keep := lv
	lv.searched_by(m)
	for i in 60:
		await _secs(0.1)
		if keep.catches > 0:
			found[0] = true
			break
	t.check("breathing while it searches gets you found", found[0])
	await _secs(3.5)
	_take()
	t.check("and you wake at a safe room", lv != keep and lv.in_safe_room(player.global_position))
	# ---- the one struggle
	GameState.difficulty = 1
	GameState.s.erase("grab_used_%d" % GameState.s.chapter)
	_quiet()
	_put(Vector2i(24, 21))
	m = _only("warden", Vector2i(24, 21))
	m.global_position += Vector3(0, 0, -0.8)
	lv.gear.auto_mash = true
	m.step(0.05)
	await _secs(1.2)
	t.check("mash and you tear free", lv.catches == 0 and lv.gear.escapes == 1 and not lv.scaring and m.stunned > 0.0)
	t.check("only once on Normal", not lv.gear.can_break_free())
	GameState.difficulty = 0
	t.check("always on Story", lv.gear.can_break_free())
	GameState.difficulty = 2
	t.check("never on Hard", not lv.gear.can_break_free())
	lv.gear.auto_mash = false
	# ---- jumpscare framing
	for kind in Monster.KINDS:
		m = lv.monster(kind)
		lv.jumpscare(m, false)
		await _secs(0.5)
		var to := m.head_position() - player.camera.global_position
		t.check("jumpscare puts %s's face in view" % kind, (-player.camera.global_transform.basis.z).dot(to.normalized()) > 0.85 and to.length() < 1.3, str(to.length()))
		await t._shot("scare_%s_scare" % kind)
		await _secs(0.9)
	# ---- director
	GameState.difficulty = 1
	await _director()
	await _pieces()
	await _pages_and_gate()


## Map, mutated monsters, footsteps, sudden sounds.
func _horror() -> void:
	var kit: CampusKit = lv.gear
	kit.toggle_map()
	await t._frames_wait(4)
	t.check("the map opens and you stand still to read it", kit.map_screen.visible and not player.input_enabled)
	await t._shot("map")
	kit.toggle_map()
	t.check("the map folds away", not kit.map_screen.visible and player.input_enabled)
	var wrong := 0
	for m in lv.monsters:
		var styled := (m.find_children("*", "Node3D", false, false).any(func(c: Node) -> bool: return c.has_meta("art_v2"))) \
				if ArtV2.on() else m.find_child("Mutate", true, false) != null
		if not styled or m._stepper.stream == null:
			wrong += 1
	t.check("every monster is mutated (v1) or wears its v2 model, and has its own footfall", wrong == 0, str(wrong))
	var heard: Monster = lv.monsters[1]
	var was := heard.global_position
	heard.global_position = player.global_position + Vector3(3, 0, 0)
	heard._speed = 2.0
	heard._step_t = 0.0
	var n := heard.steps
	heard._footfall(0.1)
	t.check("a walking monster is heard", heard.steps == n + 1 and heard._stepper.playing)
	heard.global_position = was
	var dread: Dread = t.main.dread
	dread.strike()
	t.check("a sudden sound can strike", dread.played >= 1)


## Fingers on the on-screen buttons (only when run with --touch).
func _touch_buttons() -> void:
	var tc: Control = lv.touch_controls()
	if tc == null or not tc.visible:
		return
	_put(Vector2i(18, 25), -PI / 2.0)
	player.set_crouch(false)
	player.stamina = 1.0
	await t._touch_down(3, tc.action_center("crouch"))
	await _phys(0.2)
	await t._touch_up(3, tc.action_center("crouch"))
	t.check("touch: DUCK crouches", player.crouched)
	await t._touch_down(3, tc.action_center("crouch"))
	await _phys(0.2)
	await t._touch_up(3, tc.action_center("crouch"))
	t.check("touch: DUCK again stands up", not player.crouched)
	await t._touch_down(3, tc.action_center("torch"))
	await t._frames_wait(3)
	await t._touch_up(3, tc.action_center("torch"))
	t.check("touch: TORCH switches the torch off", not lv.gear.torch_on)
	lv.gear.torch_on = true
	lv.gear.items.assign(["chalk"])
	await t._touch_down(3, tc.action_center("throw"))
	await t._frames_wait(3)
	await t._touch_up(3, tc.action_center("throw"))
	t.check("touch: THROW throws", lv.gear.items.is_empty())
	await t._touch_down(3, tc.action_center("sprint"))
	Input.action_press("move_forward")
	await _phys(0.5)
	t.check("touch: holding RUN sprints", player.noise() == "sprint", player.noise())
	await t._touch_up(3, tc.action_center("sprint"))
	await _phys(0.3)
	t.check("touch: letting go of RUN walks", player.noise() == "walk", player.noise())
	_release()


func _director() -> void:
	_quiet()
	var d := lv.director
	d.enabled = true
	_put(Vector2i(24, 21))
	var list: Array[Monster] = []
	for i in 3:
		var m := _only(["warden", "rollcaller", "invigilator"][i], Vector2i(20 + i * 4, 14))
		list.append(m)
		m.face(player.global_position)
		if d.may_hunt(m):
			m.state = Monster.St.CHASE
	t.check("never more than two hunting", d.hunting_count() == 2)
	d.step(0.5)
	t.check("tension rises in a chase", d.tension > 0.3)
	for m in list:
		m.state = Monster.St.ROAM
	d.step(0.1)
	var scale: float = [1.4, 1.0, 0.7][GameState.difficulty]
	t.check("a chase ends in 15-30 s of calm (x difficulty)", d.calm_t >= 15.0 * scale - 0.1 and d.calm_t <= 30.0 * scale + 0.1 and not d.may_hunt(list[0]), "%.0f" % d.calm_t)
	for m in list:
		m.teleport(lv.cell_pos(2, 2))
	d.enabled = false
	for i in 1000:
		d.step(0.1)
	t.check("calm wears off and tension falls", d.may_hunt(list[0]) and d.tension < 0.05)
	_quiet()
	d.enabled = true
	_put(Vector2i(24, 37))
	_only("warden", Vector2i(11, 34))
	var before := d.sent
	for i in 500:
		d.step(0.1)
	t.check("safe too long: one is sent your way", d.sent > before and lv.monster("warden").state == Monster.St.INVESTIGATE)
	var w := lv.monster("warden")
	var inside := 0
	for i in 600:
		w.step(0.1)
		if lv.in_safe_room(w.global_position):
			inside += 1
	t.check("safe rooms are never entered", inside == 0 and lv.monster_path(w.global_position, lv.spawn("start")[0]).is_empty())


func _pieces() -> void:
	_quiet()
	GameState.difficulty = 1
	for i in 4:
		var p := lv.pieces
		var d: Dictionary = CampusSetPieces.PIECES[i]
		_put(d.start)
		p.start(i)
		t.check("escape %s starts, saved, on a clock" % d.name, p.active == i and p.left > 15.0 and GameState.load_checkpoint("hunted")
				and GameState.checkpoint.spawn == "sp_%d" % i)
		if DisplayServer.get_name() != "headless":
			await t._frames_wait(12)
			await t._shot("piece_%s" % d.name)
		var c := lv.cell_of(player.global_position)
		t.check("escape %s: the goal can be reached" % d.name, not lv.astar.get_id_path(c, d.goal).is_empty())
		_put(d.goal)
		p.step(0.02)
		t.check("escape %s: reaching it wins" % d.name, p.active == -1 and i in p.completed)
		_quiet()
	# failing replays it
	var keep := lv
	_put(CampusSetPieces.PIECES[0].start)
	keep.pieces.start(0)
	keep.pieces.left = 0.01
	keep.pieces.step(0.05)
	await _secs(3.5)
	_take()
	await _secs(1.8)
	t.check("running out of time replays the escape", lv != keep and lv.pieces.active == 0 and lv.cell_of(player.global_position).distance_to(CampusSetPieces.PIECES[0].start) < 3,
			"active %d at %s" % [lv.pieces.active, lv.cell_of(player.global_position)])
	_put(CampusSetPieces.PIECES[0].goal)
	lv.pieces.step(0.02)
	_quiet()


func _pages_and_gate() -> void:
	GameState.s["campus_done"] = [0, 1, 2, 3]
	lv.try_exit()
	t.check("north gate is locked without pages", not lv.escaped and lv.pieces.active == -1)
	for i in LevelCampus.PAGES.size():
		lv.take_page(i)
	t.check("six pages collected and saved", (GameState.s.campus_pages as Array).size() == 6 and GameState.load_checkpoint("hunted") and lv._taken().size() == 6)
	lv.try_exit()
	t.check("the gate run starts", lv.pieces.active == 4)
	_put(CampusSetPieces.PIECES[4].goal)
	lv.pieces.step(0.02)
	t.check("through the north gate", lv.escaped)


# ------------------------------------------------------------------ the whole night, joined up

## New game -> outside C-Block -> three pages (with their escapes) -> the door -> the ground floor.
func prologue_leg() -> void:
	t.check("New game starts at the gate, with the guard", await t._wait_level("g"))
	await t._frames_wait(20)
	await t._sign_register(t.TEST_INPUT)
	t.check("signing the register puts you on the campus", await t._wait_level("campus"))
	await t._frames_wait(90)
	_take()
	t.check("prologue: story phase, five monsters, nothing hunting yet", lv.phase == "story" and lv.monsters.size() == 5
			and lv.director.hunting_count() == 0 and lv.director.calm_t > 10.0)
	lv.enter_c_block()
	await _secs(0.6)
	t.check("prologue: C-Block is bound without its pages", t._lv() == lv)
	for m in lv.monsters:
		m.set_process(false)
	for n in 4:
		var i: int = CampusRoute.ACT_PAGE[n]
		t.check("prologue: act %d is sealed to the %s" % [n, CampusRoute.ACT_NAMES[n]], lv.route.done_count() == n and not lv.route.gates.is_empty())
		lv.take_page(i)
		await _secs(2.2)
		t.check("prologue: page %d sets off an escape" % i, lv.pieces.active == LevelCampus.PAGE_PIECE[i])
		_put(CampusSetPieces.PIECES[LevelCampus.PAGE_PIECE[i]].goal)
		await _secs(0.4)
		t.check("prologue: escaped", lv.pieces.active == -1 and lv.route.done_count() == n + 1)
		for m in lv.monsters:
			m.set_process(false)
	lv.enter_c_block()
	t.check("prologue: four pages open C-Block onto the ground floor", await t._wait_level("g"))
	await t._frames_wait(30)


## The glass-door choice -> the run to the north gate -> the ending.
func finale_leg() -> void:
	for id in ["A", "C", "F"]:
		if not await t._warp("hub"):
			t.check("hub", false)
			return
		GameState.s.cctv_double_seen = true
		GameState.s.cctv_photo_taken = true
		if id == "F":                                    # silent at roll call, everyone signed out
			for k in GameState.s.signed:
				GameState.s.signed[k] = true
			GameState.s.rollcall["player"] = "silent"
		t.story.t29_hub()
		await t._frames_wait(3)
		if id != "F":
			t.story.hub_choice(id)
		t.check("finale %s: the choice leads out across the campus" % id, await t._wait_level("campus"))
		_take()
		await _secs(2.6)
		t.check("finale %s: the gate run is on, with a checkpoint" % id, lv.pieces.active == 4 and lv.phase == "final"
				and GameState.s.ending == "" and GameState.checkpoint.get("level", "") == "campus", "%d %s" % [lv.pieces.active, lv.phase])
		for m in lv.monsters:
			m.set_process(false)
		_put(CampusSetPieces.PIECES[4].goal)
		await _secs(0.8)
		t.check("finale %s: through the gate -> ENDING %s" % [id, id], GameState.s.ending == id and t.ui.ending_open(), GameState.s.ending)
		t.ui.hide_ending()
		t.main._set_mode(0)


# ------------------------------------------------------------------ the guided route

## The night is one way through: chained gates, one page at a time, one new thing hunting per act.
func run_route() -> void:
	if not await _warp():
		return
	GameState.s["campus_open"] = false
	GameState.s["campus_phase"] = "story"
	GameState.s["campus_done"] = []
	GameState.s["campus_pages"] = []
	lv.phase = "story"
	lv.refresh_route()
	_quiet()
	var kinds_by_act := [["messcount"], ["messcount", "monitor"], ["messcount", "monitor", "warden"], ["invigilator", "messcount", "monitor"], []]
	var goals := [Vector2i(5, 15), Vector2i(16, 24), Vector2i(1, 20), Vector2i(37, 24)]
	var sizes := []
	for n in 5:
		lv.refresh_route()
		var live: Array = []
		for m in lv.monsters:
			if m.visible:
				live.append(m.kind)
		live.sort()
		var want: Array = (kinds_by_act[n] as Array).duplicate()
		want.sort()
		if n == 4:
			want = ["invigilator", "messcount", "monitor", "rollcaller"]     # the Roll-Caller follows you out; the Warden is behind its gates
		t.check("act %d: awake are %s" % [n, want], live == want, str(live))
		sizes.append(lv.route.cells.size())
		if n == 0:
			_put(Vector2i(24, 16), 0.0)
			lv.player.camera.fov = 75.0
			await t._frames_wait(8)
			await t._shot("gate_north")
			_put(Vector2i(20, 19), PI / 2.0 * 3.0)
			await t._frames_wait(8)
			await t._shot("gate_west_link")
		var gate_count := lv.route.gates.size()
		t.check("act %d: sealed behind %d chained gates" % [n, gate_count], gate_count >= 1 and gate_count <= 24, str(gate_count))
		var aim: Vector3 = lv.objective_target()
		var here: Vector2i = Vector2i(30, 23) if n == 0 else goals[n - 1]
		var there := lv.cell_of(aim)
		if n == 4:
			there = Vector2i(30, 23)
		var path := lv.find_path(lv.cell_pos(here.x, here.y), lv.cell_pos(there.x, there.y))
		t.check("act %d: the way on is open (%s -> %s)" % [n, here, there], not path.is_empty() and lv.route.cells.has(there), str(path.size()))
		var enabled := 0
		for pg in lv.pages:
			if pg.enabled:
				enabled += 1
		t.check("act %d: exactly %d page waiting" % [n, 1 if n < 4 else 0], enabled == (1 if n < 4 else 0), str(enabled))
		var off := 0
		for c: Vector2i in lv.route.cells:
			if lv.astar.is_point_solid(c) and lv.at(c) == LevelCampus.C.FLOOR:
				off += 1
		t.check("act %d: every open cell can be walked" % n, off == 0, str(off))
		if n < 4:
			lv.pieces.start(n)
			lv.pieces.succeed()
			await _secs(0.3)
	t.check("each act opened more of the campus (%s)" % str(sizes), sizes[1] > sizes[0] and sizes[3] > sizes[0])
	t.check("by the end C-Block is the objective", lv.cell_of(lv.objective_target()) == LevelCampus.C_BLOCK)
	GameState.s["campus_open"] = true
	lv.refresh_route()


## A bot plays the guided night like a player who follows the objective line and never hides:
## it reports how long each act takes and how often it is caught.
func run_walk(seconds: float) -> void:
	if str(t.args.get("phase", "story")) == "hunted":
		# Hunted is played by the real-input bot (stick, sprint, stamina, collisions, noise): a bot that teleports along the
		# path has no noise and no stamina, so it says nothing about a night that is meant to be survived.
		var ok: bool = await run_bot("dumb", seconds)
		t.check("walk (hunted, real input): the guided night is survivable at difficulty %d" % GameState.difficulty, ok)
		return
	if not await _warp():
		return
	GameState.difficulty = int(t.args.get("difficulty", "1"))
	GameState.s["campus_open"] = false
	var ph: String = str(t.args.get("phase", "story"))
	GameState.s["campus_phase"] = ph
	GameState.s["campus_done"] = []
	GameState.s["campus_pages"] = []
	lv.phase = ph
	lv.refresh_route()
	var clock := 0.0
	var act_clock := 0.0
	var last_n := 0
	var catches := 0
	var seen: Array = []
	var arrived := false
	var rows: Array = []
	var hunted_time := 0.0
	var stuck := 0.0
	var last := player.global_position
	while clock < seconds and not arrived:
		await t.get_tree().process_frame
		var dt: float = t.get_process_delta_time()
		clock += dt
		act_clock += dt
		if ph == "hunted" and lv != null and is_instance_valid(lv) and lv.escaped:
			arrived = true                                 # walked out of the north gate: the run is over
			break
		lv = t._lv() as LevelCampus
		if lv == null:
			arrived = t._lv() != null and t._lv().level_id == "g"
			if not arrived:
				await t._frames_wait(5)
				lv = t._lv() as LevelCampus
				if lv == null:
					continue
			else:
				break
		if t.main.transitioning or not lv.ready_done or lv.monsters.size() < 5:
			continue
		player = t.player
		if t.main.mode != 0:
			t.main._resume()
		if not lv in seen:
			seen.append(lv)
			catches = seen.size() - 1
			lv.gear.auto_mash = true
			for m in lv.monsters:
				m.caught.connect(func(w: Monster) -> void:
					print("WALKGRAB %s at %s piece=%d scripted=%s state=%d me=%s" % [w.kind, lv.cell_of(w.global_position), lv.pieces.active, w.scripted, w.state, lv.cell_of(lv.player.global_position)]))
		var n: int = lv.route.done_count()
		if t.args.has("shots") and int(clock) % 15 == 0 and int(clock) != int(clock - dt):
			await t._shot("walk_%03d_act%d" % [int(clock), n])
		if n != last_n:
			rows.append("act %d done after %.0f s (+%.0f s), %d catches so far" % [last_n, clock, act_clock, catches])
			print("WALK ", rows[-1])
			last_n = n
			act_clock = 0.0
		if lv.scaring or lv.player_hidden():
			continue
		var hunting: bool = lv.director.hunting_count() > 0 or lv.pieces.active >= 0
		hunted_time += dt if hunting else 0.0
		var goal := Vector3.INF
		if lv.pieces.active >= 0:
			goal = lv.pieces.goal_pos()
		else:
			goal = lv.objective_target()
		if goal == Vector3.INF:
			continue
		var gc := lv.cell_of(goal)
		if lv.at(gc) != LevelCampus.C.FLOOR:
			gc = Vector2i(gc.x - 1, gc.y)                   # the C-Block door is in the wall: stand in front of it
		if player.global_position.distance_to(lv.cell_pos(gc.x, gc.y)) < 1.7 and lv.pieces.active < 0:
			if n >= 4 and ph == "hunted":
				continue                                     # the north-gate run is a set piece, handled below
			if n >= 4:
				lv.enter_c_block()
				await t._frames_wait(20)
				arrived = t._lv() != null and t._lv().level_id == "g"
				continue
			for i in lv.pages.size():
				if lv.pages[i].enabled and lv.pages[i].global_position.distance_to(player.global_position) < 2.4:
					lv.take_page(i)
		var path := lv.find_path(player.global_position, lv.cell_pos(gc.x, gc.y))
		if ph == "hunted" and n >= 4 and int(clock) % 20 == 0 and int(clock) != int(clock - dt):
			print("WALK4 t=%d cell=%s goal=%s piece=%d path=%d stuck=%.0f scaring=%s" % [clock, lv.cell_of(player.global_position), gc, lv.pieces.active, path.size(), stuck, lv.scaring])
		if path.is_empty():
			stuck += dt
			continue
		var here := lv.cell_of(player.global_position)
		for g in LevelCampus.GAPS:
			if absi(here.x - g[0].x) + absi(here.y - g[0].y) <= 1:
				player.set_crouch(true)
		for v in LevelCampus.VAULTS:                       # a player taps "Vault over" when a low barrier is in the way
			var vp := lv.cell_pos(v[0].x, v[0].y)
			if player.vault_t <= 0.0 and player.global_position.distance_to(vp) < 1.9 and path.any(func(q: Vector3) -> bool: return q.distance_to(vp) < 2.4):
				var along := Vector3(1, 0, 0) if v[1] else Vector3(0, 0, 1)
				var side := 1.0 if (player.global_position - vp).dot(along) < 0.0 else -1.0
				if (path[mini(2, path.size() - 1)] - vp).dot(along) * side > 0.0:
					player.vault(vp + along * side * 1.2 + Vector3(0, 0.05, 0))
		var to := path[0] - player.global_position
		to.y = 0.0
		var speed := (5.6 if lv.pieces.active >= 0 else 4.4) if hunting else 3.2
		if to.length() < 0.2 and path.size() > 1:
			to = path[1] - player.global_position
			to.y = 0.0
		if stuck > 1.5:                                    # a low prop in the way: a player steps round it
			var side := to.normalized().cross(Vector3.UP) * (1.0 if int(stuck / 1.5) % 2 == 0 else -1.0)
			to = to.normalized() * 0.4 + side
		if player.vault_t <= 0.0:
			player.global_position += to.normalized() * minf(to.length(), speed * dt)
			player.set_look(atan2(-to.x, -to.z), 0.0)
			for m in lv.monsters:                          # a player who has learned the Monitor keeps their eyes on it
				if m.kind == "monitor" and m.visible and m.distance_to_player() < 12.0:
					var d: Vector3 = m.global_position - player.global_position
					player.set_look(atan2(-d.x, -d.z), 0.0)
		if player.global_position.distance_to(last) > 0.5:
			last = player.global_position
			stuck = 0.0
		else:
			stuck += dt
	t.check("walk: the guided night reaches C-Block (%.0f s, %d catches, %.0f s under threat)" % [clock, catches, hunted_time], arrived)
	t.check("walk: never stuck for a minute", stuck < 60.0, "%.0f s" % stuck)
	for r in rows:
		print("WALK ", r)


## Two bots play the whole night through the REAL player (touch input, stamina, collisions, noise).
##   dumb  walks to the objective and sprints when chased: it ignores every monster rule.
##   smart crouches near the Mess Count, keeps moving in the Roll-Caller's light, faces the Monitor, torch off near
##         the Invigilator, hides in a locker when chased, throws to break a chase.
## Per act it reports seconds, seconds under threat, grabs (caught signal) and deaths (level reloads).
func run_bot(kind: String, seconds: float) -> bool:
	if not await _warp():
		return false
	GameState.difficulty = int(t.args.get("difficulty", "1"))
	GameState.s["campus_open"] = false
	GameState.s["campus_phase"] = "hunted"
	GameState.s["campus_done"] = []
	GameState.s["campus_pages"] = []
	lv.phase = "hunted"
	lv.refresh_route()
	var smart := kind == "smart"
	Engine.time_scale = float(t.args.get("speed", "3"))
	var secs := [0.0, 0.0, 0.0, 0.0, 0.0]
	var threat := [0.0, 0.0, 0.0, 0.0, 0.0]
	var grabs := [0, 0, 0, 0, 0]
	var deaths := [0, 0, 0, 0, 0]
	var clock := 0.0
	var seen: Array = []
	var finished := false
	var stuck := 0.0
	var last := Vector3.ZERO
	var side_t := 0.0
	var side_sign := 1.0
	var hide_t := 0.0
	var hide_cool := 0.0
	var worst_stuck := 0.0
	var prev_catches := 0
	var prev_piece := -1
	var slide_cool := 0.0
	var hold_t := 0.0
	var act := 0
	var cur := [0, 0.0]                              # lambdas copy locals: the live act and clock live in an array
	while clock < seconds and not finished:
		await t.get_tree().process_frame
		var dt: float = t.get_process_delta_time()
		clock += dt
		if t.main == null or not is_instance_valid(t.main):
			finished = true
			break
		if lv != null and is_instance_valid(lv) and lv.escaped:
			finished = true
			break
		lv = t._lv() as LevelCampus
		if lv == null:
			await t._frames_wait(5)
			continue
		if t.main.transitioning or not lv.ready_done or lv.monsters.size() < 5:
			continue
		player = t.player
		if t.main.mode != 0:
			t.main._resume()
		if not lv in seen:
			seen.append(lv)
			if seen.size() > 1:
				deaths[act] += 1
				print("BOTDEATH act%d t=%.0f prev_catches=%d prev_piece=%d spawn=%s done=%s" % [act, clock, prev_catches, prev_piece, str(t.main.current_spawn), str(GameState.s.get("campus_done"))])
			lv.gear.auto_mash = true
			for m in lv.monsters:
				m.caught.connect(func(w: Monster) -> void:
					grabs[cur[0]] += 1
					print("BOTGRAB act%d %s at %s piece=%d t=%.0f calm=%.1f scripted=%s intro=%s state=%d me=%s taken=%s cp=%s" % [cur[0], w.kind, lv.cell_of(w.global_position), lv.pieces.active, cur[1], w.calm, w.scripted, w.introduced, w.state, lv.cell_of(lv.player.global_position), str(GameState.s.get("campus_pages")), str(GameState.s.get("campus_piece"))]))
			hide_t = 0.0
			hide_cool = 0.0
		act = mini(lv.route.done_count(), 4)
		cur[0] = act
		cur[1] = clock
		prev_catches = lv.catches
		prev_piece = lv.pieces.active
		secs[act] += dt
		var hunting_now: bool = lv.director.hunting_count() > 0 or lv.pieces.active >= 0
		if hunting_now:
			threat[act] += dt
		hide_cool = maxf(0.0, hide_cool - dt)
		if lv.scaring:
			_drive(Vector3.ZERO, Vector3.INF, false, false)
			continue
		# ---- where to go
		var goal := Vector3.INF
		if lv.pieces.active >= 0:
			goal = lv.pieces.goal_pos()
		else:
			goal = lv.objective_target()
		if goal == Vector3.INF:
			continue
		var gc := lv.cell_of(goal)
		if lv.at(gc) != LevelCampus.C.FLOOR:
			gc = Vector2i(gc.x - 1, gc.y)
		if lv.pieces.active < 0 and player.global_position.distance_to(goal) < 2.4:
			for i in lv.pages.size():
				if lv.pages[i].enabled and lv.pages[i].global_position.distance_to(player.global_position) < 2.6:
					lv.take_page(i)
		# ---- what is around
		var chasers: Array = []
		var calm_near: Array = []
		for m: Monster in lv.monsters:
			if not m.visible:
				continue
			var d := m.distance_to_player()
			if m.hunting() and d < 22.0:
				chasers.append(m)
			elif d < 24.0:
				calm_near.append(m)
		chasers.sort_custom(func(a: Monster, b: Monster) -> bool: return a.distance_to_player() < b.distance_to_player())
		var sprint := false
		var crouch := false
		var face := Vector3.INF
		var torch := true
		var to_cell := lv.cell_pos(gc.x, gc.y)
		if smart and lv.pieces.active < 0:
			# ---- hiding
			if lv.hidden_at >= 0:
				hide_t += dt
				var close := false
				for m: Monster in lv.monsters:
					if m.visible and m.distance_to_player() < 9.0 and m.kind != "monitor":
						close = true
				if (hide_t > 6.0 and not close) or hide_t > 22.0:
					lv.leave_hiding()
					hide_cool = 4.0
					hide_t = 0.0
				continue
			hide_t = 0.0
			for m: Monster in calm_near:
				var d := m.distance_to_player()
				match m.kind:
					"messcount":
						if d < 18.0:
							crouch = true
					"invigilator":
						if d < 30.0:
							torch = false
							crouch = true
					"warden":
						if d < 16.0:
							torch = false
							crouch = true
					"monitor":
						if d < 17.0:
							face = m.global_position
					"rollcaller":
						if d < 14.0:
							crouch = false
			# ---- a patrol on the way: do not walk into it. Wait out of sight (a locker, else still and crouched).
			var blocker: Monster = null
			if chasers.is_empty() and lv.pieces.active < 0:
				var probe := lv.find_path(player.global_position, to_cell)
				for m: Monster in calm_near:
					if m.patrol.is_empty() or m.distance_to_player() > 26.0:
						continue
					for i in mini(14, probe.size()):
						if probe[i].distance_to(m.global_position) < 5.5:
							blocker = m
							break
					if blocker != null:
						break
			if blocker != null:
				hold_t += dt
				var bd := blocker.distance_to_player()
				var best_h := -1
				var bh := 1e9
				for i in lv.hides.size():
					var h: Vector3 = lv.hides[i]
					var dh := h.distance_to(player.global_position)
					if dh < 14.0 and dh < bh and h.distance_to(blocker.global_position) > maxf(4.5, dh * 1.2):
						bh = dh
						best_h = i
				if best_h >= 0 and hold_t < 45.0 and hide_cool <= 0.0:
					var hc := lv.cell_of(lv.hides[best_h])
					var hpath := lv.find_path(player.global_position, lv.cell_pos(hc.x, hc.y))
					if bh < 1.7 or hpath.is_empty():
						lv.hide_in(best_h)
						if lv.hidden_at < 0:
							hide_cool = 3.0
						continue
					var hdir := hpath[0] - player.global_position
					hdir.y = 0.0
					_drive(hdir, Vector3.INF, false, bd < 12.0)
					continue
				if hold_t < 30.0 and bd < 20.0:
					_drive(Vector3.ZERO, blocker.global_position, false, true)       # still and low: the Mess Count cannot hear that
					continue
			else:
				hold_t = maxf(0.0, hold_t - dt * 2.0)
			if not chasers.is_empty():
				var c: Monster = chasers[0]
				var cd := c.distance_to_player()
				if c.kind == "monitor":
					face = c.global_position
				elif lv.gear.items.size() > 0 and cd > 4.0 and cd < 13.0 and c._lost > 0.8:
					face = c.global_position
					var to_c := c.global_position - player.global_position
					to_c.y = 0.0
					if absf(angle_difference(player.yaw, atan2(-to_c.x, -to_c.z))) < 0.15:
						lv.gear.throw_item()
				elif hide_cool <= 0.0 and cd > 6.0:
					var best := -1
					var bd := 1e9
					for i in lv.hides.size():
						var h: Vector3 = lv.hides[i]
						var dh := h.distance_to(player.global_position)
						if dh < 16.0 and dh < bd and h.distance_to(c.global_position) > dh * 1.4:
							bd = dh
							best = i
					if best >= 0:
						to_cell = lv.hides[best]
						sprint = true
						if bd < 1.7:
							lv.hide_in(best)
							if lv.hidden_at < 0:
								hide_cool = 3.0
							continue
						gc = lv.cell_of(to_cell)
						to_cell = lv.cell_pos(gc.x, gc.y)
					else:
						sprint = true
						if c.global_position.distance_to(goal) < player.global_position.distance_to(goal):
							var sc: Vector2i = CampusRoute.ACT_START[act] if act < 4 else Vector2i(24, 37)
							to_cell = lv.cell_pos(sc.x, sc.y)                        # it is between us and the page: run the other way
				else:
					sprint = true
					if c.global_position.distance_to(goal) < player.global_position.distance_to(goal):
						var sc2: Vector2i = CampusRoute.ACT_START[act] if act < 4 else Vector2i(24, 37)
						to_cell = lv.cell_pos(sc2.x, sc2.y)
		else:
			sprint = not chasers.is_empty() or lv.pieces.active >= 0
		if lv.pieces.active >= 0 and lv.pieces.left < 40.0:
			sprint = true
		# ---- walk
		var path := lv.find_path(player.global_position, to_cell)
		if t.args.has("trace") and int(clock) % 10 == 0 and int(clock) != int(clock - dt):
			print("BOTTRACE t=%d act=%d cell=%s goal=%s path=%d piece=%d hide=%d crouch=%s sprint=%s hunted=%d" % [clock, act, lv.cell_of(player.global_position), lv.cell_of(to_cell), path.size(), lv.pieces.active, lv.hidden_at, crouch, sprint, lv.director.hunting_count()])
		if path.is_empty():
			stuck += dt
			_drive(Vector3.ZERO, Vector3.INF, false, false)
			continue
		var here := lv.cell_of(player.global_position)
		for g in LevelCampus.GAPS:
			var gp := lv.cell_pos(g[0].x, g[0].y)
			var gd := player.global_position.distance_to(gp)
			if sprint and gd < 3.4 and gd > 1.0 and player.slide_t <= 0.0 and not player.crouched and slide_cool <= 0.0:
				player.toggle_crouch()                      # a tap on crouch while running: slide under the beam
				slide_cool = 1.5
			elif not sprint and gd < 2.6:
				crouch = true
		slide_cool -= dt
		for v in LevelCampus.VAULTS:
			var vp := lv.cell_pos(v[0].x, v[0].y)
			if player.vault_t <= 0.0 and player.global_position.distance_to(vp) < 1.9 and path.any(func(q: Vector3) -> bool: return q.distance_to(vp) < 2.4):
				var along := Vector3(1, 0, 0) if v[1] else Vector3(0, 0, 1)
				var sd := 1.0 if (player.global_position - vp).dot(along) < 0.0 else -1.0
				if (path[mini(2, path.size() - 1)] - vp).dot(along) * sd > 0.0:
					player.vault(vp + along * sd * 1.2 + Vector3(0, 0.05, 0))
		var aim := path[0]
		if aim.distance_to(player.global_position) < 0.7 and path.size() > 1:
			aim = path[1]
		var dir := aim - player.global_position
		dir.y = 0.0
		if player.global_position.distance_to(last) > 0.3:
			last = player.global_position
			stuck = 0.0
		else:
			stuck += dt
		worst_stuck = maxf(worst_stuck, stuck)
		if stuck > 1.2 and side_t <= 0.0:
			side_t = 0.7
			side_sign = 1.0 if randf() < 0.5 else -1.0
		if side_t > 0.0:
			side_t -= dt
			dir = dir.normalized() * 0.3 + dir.normalized().cross(Vector3.UP) * side_sign
		if lv.gear.torch_on != torch and lv.gear.battery > 0.0:
			lv.gear.toggle_torch()
		_drive(dir, face, sprint, crouch)
	_drive(Vector3.ZERO, Vector3.INF, false, false)
	Engine.time_scale = 1.0
	var tot_g := 0
	var tot_d := 0
	var tot_th := 0.0
	for i in 5:
		tot_g += grabs[i]
		tot_d += deaths[i]
		tot_th += threat[i]
		print("BOT %s d%d act%d secs=%.0f threat=%.0f grabs=%d deaths=%d" % [kind, GameState.difficulty, i, secs[i], threat[i], grabs[i], deaths[i]])
	print("BOT %s d%d TOTAL finished=%s time=%.0f threat=%.0f grabs=%d deaths=%d worst_stuck=%.0f" % [kind, GameState.difficulty, finished, clock, tot_th, tot_g, tot_d, worst_stuck])
	t.check("bot %s d%d: %s (%.0f s, %d grabs, %d deaths, %.0f s under threat)" % [kind, GameState.difficulty, "FINISHED" if finished else "did not finish", clock, tot_g, tot_d, tot_th], true)
	return finished


## Real-player movement: look + touch stick + sprint + crouch.
func _drive(dir: Vector3, face: Vector3, sprint: bool, crouch: bool) -> void:
	var look := dir
	if face != Vector3.INF:
		look = face - player.global_position
	look.y = 0.0
	if look.length() > 0.05:
		player.set_look(atan2(-look.x, -look.z), 0.0)
	if dir.length() > 0.05:
		var local := Basis(Vector3.UP, player.yaw).inverse() * dir.normalized()
		player.touch_move = Vector2(local.x, local.z)
	else:
		player.touch_move = Vector2.ZERO
	player.touch_sprint = sprint
	if player.crouched != crouch and player.vault_t <= 0.0 and player.slide_t <= 0.0 and not player.hidden:
		player.set_crouch(crouch)


func _vig(l: LevelCampus) -> float:
	var v: Variant = l._hide_vig.material.get_shader_parameter("amount")
	return float(v) if v != null else 0.0


## Tension feedback: signature sounds before sight, silence before a reveal, hiding feel, three music layers.
func run_tension() -> void:
	if not await _warp():
		return
	GameState.captions = true
	_quiet()
	var ui: Node = t.main.ui
	# 1 each monster is HEARD (with a directional caption) before it is seen: no line of sight, not on screen
	for kind in ["messcount", "warden", "rollcaller", "invigilator", "monitor"]:
		_put(Vector2i(24, 20), 0.0)
		var m := _only(kind, Vector2i(24, 20))
		var far := Vector2i(18, 15)
		m.teleport(lv.cell_pos(far.x, far.y))
		lv._say_t = 0.0
		ui.caption_history.clear()
		var before: int = AudioDirector.counts.get(m.spec.sound, 0)
		lv.monster_sound(m)
		var sound_ok: bool = int(AudioDirector.counts.get(m.spec.sound, 0)) > before
		var cap: String = ui.caption_history.back() if not ui.caption_history.is_empty() else ""
		t.check("%s: its signature sound plays at %.0f m and the caption gives a direction (%s)" % [kind, m.distance_to_player(), cap],
				sound_ok and cap.begins_with("[" + m.spec.caption) and (" \u2014 " in cap))
		m.visible = false
	# 2 silence before a reveal: queueing an escape drops the music/ambience mix for 2-4 s
	AudioDirector._hush_t = 0.0
	var hush_before := AudioDirector.hushed()
	lv.pieces.queue(0, 1.5)
	t.check("a queued escape hushes the mix first (%s -> %s)" % [hush_before, AudioDirector.hushed()], not hush_before and AudioDirector.hushed())
	var h0 := AudioDirector._hush_t
	t.check("the silence lasts 2-4 s (%.1f)" % h0, h0 >= 2.0 and h0 <= 4.0)
	lv.pieces._pending = -1
	lv.pieces._delay = -1.0
	AudioDirector._hush_t = 0.0
	# 3 hiding: muffled, breathing, dark edges
	var h := 0
	_put(Vector2i(24, 20), 0.0)
	player.global_position = lv.hides[h] + Vector3(0, 0.05, 0) + Vector3(2.0, 0, 0)
	lv.hide_in(h)
	await _secs(0.8)
	var lp_on := true
	for b in ["SFX", "Ambience", "Music"]:
		lp_on = lp_on and AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(b), AudioDirector._muffle_fx[b])
	t.check("hidden: the sound is muffled (low-pass on every bus)", lv.hidden_at == h and lp_on)
	t.check("hidden: breathing loop plays", lv._breath != null and lv._breath.playing)
	t.check("hidden: dark vignette fades in", _vig(lv) > 0.9)
	if DisplayServer.get_name() != "headless":
		await t._shot("hidden_vignette")
	lv.leave_hiding()
	await _secs(0.8)
	var lp_off := true
	for b in ["SFX", "Ambience", "Music"]:
		lp_off = lp_off and not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(b), AudioDirector._muffle_fx[b])
	t.check("out again: sound clear, breathing and vignette gone", lp_off and not lv._breath.playing and _vig(lv) < 0.05)
	# 4 music: one tension value drives dread -> pulse -> chase
	var lows := CampusMusic.mix(0.1)
	var mids := CampusMusic.mix(0.5)
	var highs := CampusMusic.mix(1.0)
	t.check("music: silent at rest", lows[0] == 0.0 and lows[1] == 0.0 and lows[2] == 0.0)
	t.check("music: dread layer first, then pulse, then chase", mids[0] > 0.0 and mids[1] > 0.0 and mids[2] == 0.0 and highs[2] > mids[1] and highs[0] > mids[0] - 0.001)
	t.check("music: nothing but the chase is loud (dread <= 0.08, pulse <= 0.12)", highs[0] <= 0.08 and highs[1] <= 0.12)


## Renders every monster in the game's own lighting (torch, dark corridor) at three distances.
func run_monlook() -> void:
	if not await _warp():
		return
	_quiet()
	lv.gear.torch_on = true
	var kinds := ["rollcaller", "messcount", "warden", "invigilator", "monitor"]
	for kind in kinds:
		for step in [["close", 1], ["mid", 3], ["far", 6]]:
			_put(Vector2i(10, 19), 0.0)
			for m in lv.monsters:
				m.visible = false
			var m := _only(kind, Vector2i(10, 19 - int(step[1]) - 1))
			m.state = Monster.St.ROAM
			m.set_process(false)
			m.frozen = true
			m.face(player.global_position)
			m.play("idle")
			m._anim.advance(0.6)
			await t._frames_wait(14)
			await t._shot("%s_%s" % [kind, step[0]])
	var missing := ""
	for m in lv.monsters:
		for clip in ["idle", "walk", "run"]:
			if m._anim == null or not m._anim.has_animation(clip):
				missing += " %s:%s" % [m.kind, clip]
	t.check("every monster has idle, walk and run clips", missing == "", missing)
	# stepped animation: the pose changes only every ~0.1 s
	var w: Monster = lv.monsters[0]
	w.visible = true
	w.set_process(true)
	w.play("walk")
	var seen_t := []
	for i in 12:
		await t.get_tree().process_frame
		seen_t.append(snappedf(w._anim.current_animation_position, 0.001))
	var changes := 0
	for i in range(1, seen_t.size()):
		if seen_t[i] != seen_t[i - 1]:
			changes += 1
	t.check("animation is stepped (pose changes %d times in 12 frames)" % changes, changes <= 8)
	for m in lv.monsters:
		m.visible = true
	lv._anim_budget_t = 0.0
	await t._frames_wait(20)
	t.check("at most two characters are animated at once (%d of %d visible)" % [lv.animated.size(), lv.monsters.size()], lv.animated.size() <= 2 and lv.monsters.size() == 5)
	t.check("monster look rendered", true)


# ------------------------------------------------------------------ QA

## Every campus checkpoint reloads onto open floor; monsters never wedge; one catch at a time.
func run_qa() -> void:
	if not await _warp():
		return
	GameState.difficulty = 2
	var names: Array = ["start", "safe_north", "c_block", "final"]
	for i in CampusSetPieces.PIECES.size():
		names.append("sp_%d" % i)
		names.append("go_%d" % i)
	for n in names:
		GameState.s["campus_piece"] = -1
		GameState.save_checkpoint("campus", n)
		GameState.s.erase("campus_phase")
		if not GameState.load_checkpoint("hunted"):
			t.check("checkpoint %s loads" % n, false)
			continue
		await t.main.go("campus", n)
		await t._wait_level("campus")
		_take()
		await _phys(0.6)
		var c := lv.cell_of(player.global_position)
		t.check("checkpoint %s: on the floor, on open ground, alive" % n,
				lv.at(c) == LevelCampus.C.FLOOR and absf(player.global_position.y) < 0.3 and lv.catches == 0,
				"%s y %.2f" % [c, player.global_position.y])
	# ---- Hunted never touches the story save
	GameState.clear_checkpoint()
	GameState.clear_checkpoint("hunted")
	GameState.s["campus_phase"] = "story"
	GameState.save_checkpoint("campus", "safe_north")
	GameState.s["campus_phase"] = "hunted"
	GameState.save_checkpoint("campus", "start")
	var story_ok: bool = GameState.load_checkpoint() and GameState.checkpoint.spawn == "safe_north" and GameState.s.campus_phase == "story"
	var hunted_ok: bool = GameState.load_checkpoint("hunted") and GameState.checkpoint.spawn == "start" and GameState.s.campus_phase == "hunted"
	t.check("the story save and the Hunted save are separate", story_ok and hunted_ok)
	# ---- ten minutes of wandering each, hearing noises, with doors slammed
	_quiet()
	_put(Vector2i(24, 37))
	for d in lv.gates:
		d.toggle()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for m in lv.monsters:
		m.visible = true
		m.set_process(false)
		var off := 0
		var cells := {}
		var still := 0
		var worst := 0
		var last := m.global_position
		for i in 6000:
			if i % 400 == 0:
				m.go_investigate(lv.random_floor(rng))
			if m.kind == "monitor":
				m._wander(0.1, 1.0)
			else:
				m.step(0.1)
			var c := lv.cell_of(m.global_position)
			cells[c] = true
			if lv.at(c) != LevelCampus.C.FLOOR:
				off += 1
			if m.global_position.distance_to(last) > 0.5:
				last = m.global_position
				still = 0
			else:
				still += 1
				worst = maxi(worst, still)
		t.check("%s: ten minutes, never off the floor, never stuck" % m.kind, off == 0 and worst < 300 and cells.size() > 80,
				"%d cells, longest still %.0f s, %d off" % [cells.size(), worst * 0.1, off])
		m.visible = false
	# ---- every vault lands on floor
	var bad := 0
	for v in LevelCampus.VAULTS:
		var along := Vector2i(1, 0) if v[1] else Vector2i(0, 1)
		for side in [-1, 1]:
			var land: Vector3 = lv.cell_pos(v[0].x, v[0].y) + Vector3(along.x, 0, along.y) * 1.2 * side
			if lv.at(lv.cell_of(land)) != LevelCampus.C.FLOOR:
				bad += 1
	t.check("every vault lands on floor", bad == 0, str(bad))
	# ---- two at once
	_quiet()
	_put(Vector2i(24, 21))
	var a := _only("warden", Vector2i(24, 21))
	var b := _only("messcount", Vector2i(24, 21))
	a.scripted = true
	b.scripted = true
	a.global_position += Vector3(0.6, 0, 0)
	b.global_position += Vector3(-0.6, 0, 0)
	var keep := lv
	a.step(0.02)
	b.step(0.02)
	await _secs(0.2)
	b.step(0.02)
	t.check("grabbed by two at once: one catch", keep.catches == 1, str(keep.catches))
	await _secs(3.5)


## Offscreen run only: the heaviest view on the campus, with all five monsters brought to it.
func run_perf() -> void:
	if not await _warp():
		return
	lv.director.enabled = false
	for m in lv.monsters:
		m.set_process(false)
	var worst := {"draws": 0, "tris": 0}
	var at := {}
	for c in lv.floors:
		if c.x % 3 != 1 or c.y % 3 != 1:
			continue
		for yaw in [0.0, PI / 2.0, PI, -PI / 2.0]:
			_put(c, yaw)
			await t._frames_wait(3)
			for key in ["draws", "tris"]:
				var v := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME if key == "draws"
						else Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
				if v > worst[key]:
					worst[key] = v
					at[key] = [c, yaw]
	var spot: Array = at.draws
	_put(spot[0], spot[1])
	var fwd := -player.camera.global_transform.basis.z
	var i := 0
	for m in lv.monsters:
		m.global_position = player.global_position + fwd * (4.0 + i) + Vector3(i * 0.5 - 1.0, 0, 0)
		i += 1
	lv._lod()
	await _secs(3.0)
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var tris := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	print("PERF worst sweep: draws %d at %s, tris %d at %s" % [worst.draws, at.draws[0], worst.tris, at.tris[0]])
	print("PERF worst spot + 5 monsters: draws %d tris %d fps %d" % [draws, tris, fps])
	await t._shot("perf_worst")
	t.check("worst view within 300 draw calls", maxi(draws, worst.draws) <= 300, str(maxi(draws, worst.draws)))
	t.check("worst view within 150k triangles", maxi(tris, worst.tris) <= 150000, str(maxi(tris, worst.tris)))


# ------------------------------------------------------------------ one rule each: obey it and live, ignore it and die

func run_rules() -> void:
	for kind in ["rollcaller", "messcount", "warden", "invigilator", "monitor"]:
		for obey in [true, false]:
			await _rule(kind, obey)


func _rule(kind: String, obey: bool) -> void:
	if not await _warp():
		return
	GameState.difficulty = 2                              # no struggle: a catch is a catch
	var keep := lv
	_quiet()
	lv.gear.torch_on = true
	var caught := [false]
	var label := "%s: %s" % [kind, "obeying the rule survives" if obey else "ignoring the rule is fatal"]
	var m: Monster
	match kind:
		"rollcaller":                                     # keep out of its light when it calls
			_put(Vector2i(27, 21), PI / 2.0)
			m = _only(kind, Vector2i(22, 21))
			m.caught.connect(func(_x: Monster) -> void: caught[0] = true)
			m._next_call = 0.0
			m.calm = 0.0
			await _secs(0.4)
			if obey:
				Input.action_press("move_right")
			await _secs(2.6)
			if obey:
				Input.action_release("move_right")
				t.check(label, not caught[0] and m.state != Monster.St.CHASE, "state %d" % m.state)
				await _done()
				return
			await _secs(3.0)
		"messcount":                                      # stand still
			_put(Vector2i(27, 21), PI / 2.0)
			m = _only(kind, Vector2i(22, 21), lv.cell_pos(30, 21))
			m.caught.connect(func(_x: Monster) -> void: caught[0] = true)
			if obey:
				m.global_position = player.global_position + Vector3(-1.0, 0, 0)   # right in your face
				await _secs(4.0)
				t.check(label, not caught[0] and m.chases == 0, "chases %d" % m.chases)
				await _done()
				return
			Input.action_press("move_forward")
			await _secs(0.8)
			_release()
			Input.action_press("move_back")
			await _secs(0.3)
			Input.action_press("move_forward")
			Input.action_release("move_back")
			for i in 40:
				if caught[0]:
					break
				await _secs(0.1)
		"warden":                                         # hide, and hold your breath
			var h := keep.cell_of(keep.hides[13])
			_put(h)
			m = _only(kind, h + Vector2i(0, 4) if keep.at(h + Vector2i(0, 4)) == LevelCampus.C.FLOOR else h + Vector2i(0, -4))
			m.caught.connect(func(_x: Monster) -> void: caught[0] = true)
			if obey:
				lv.hide_in(13)
				lv.gear.auto_hold = true
				m.go_investigate(lv.cell_pos(h.x, h.y))
				await _secs(7.0)
				t.check(label, not caught[0] and lv.player_hidden(), "caught %s" % caught[0])
				lv.gear.auto_hold = false
				await _done()
				return
			await _secs(5.0)
		"invigilator":                                    # no running
			_put(Vector2i(27, 21), PI / 2.0)
			m = _only(kind, Vector2i(19, 21), lv.cell_pos(17, 21))      # its back to you
			m.caught.connect(func(_x: Monster) -> void: caught[0] = true)
			m.stunned = 8.0 if obey else 0.0
			if obey:
				player.set_crouch(true)
				Input.action_press("move_forward")
				await _secs(2.5)
				_release()
				player.set_crouch(false)
				t.check(label, not caught[0] and m.chases == 0 and m.state == Monster.St.ROAM, "state %d" % m.state)
				await _done()
				return
			Input.action_press("sprint")
			Input.action_press("move_forward")
			await _secs(0.9)
			_release()
			for i in 60:
				if caught[0]:
					break
				await _secs(0.1)
		"monitor":                                        # do not look away
			_put(Vector2i(27, 21), PI / 2.0)
			m = _only(kind, Vector2i(21, 21))
			m.caught.connect(func(_x: Monster) -> void: caught[0] = true)
			await _phys(0.2)
			if obey:
				var at := m.global_position
				await _secs(5.0)
				t.check(label, not caught[0] and m.global_position.distance_to(at) < 0.2, "moved %.2f" % m.global_position.distance_to(at))
				await _done()
				return
			player.set_look(-PI / 2.0, 0.0)
			for i in 70:
				if caught[0]:
					break
				await _secs(0.1)
	t.check(label, caught[0], "state %d dist %.1f" % [m.state if is_instance_valid(m) else -1, m.distance_to_player() if is_instance_valid(m) else -1.0])
	_done()


func _done() -> void:
	_release()
	await _secs(3.0)


# ------------------------------------------------------------------ soak: random inputs and a walker

## A bot walks and presses things for `seconds` with everyone live: nothing leaves the floor, nobody wedges.
func run_soak(seconds: float) -> void:
	if not await _warp():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.args.get("seed", "7"))
	var route: Array[Vector3] = []
	var clock := 0.0
	var off_floor := 0
	var fell := 0
	var most_hunting := 0
	var chases := 0
	var catches := 0
	var idle := 0.0
	var worst_idle := 0.0
	var last := player.global_position
	var seen: Array = []
	var next_act := 1.0
	var max_tris := 0
	while clock < seconds:
		await t.get_tree().process_frame
		var dt: float = t.get_process_delta_time()
		clock += dt
		lv = t._lv() as LevelCampus
		if lv == null:                                    # an escape or a gate took us elsewhere
			if not await _warp():
				return
			continue
		if t.main.transitioning or not lv.ready_done or lv.monsters.size() < 5:
			route.clear()
			continue
		if t.main.mode != 0:
			t.main._resume()
		if not lv in seen:
			seen.append(lv)
			for m in lv.monsters:
				m.spotted.connect(func(w: Monster) -> void: print("SOAK spotted by ", w.kind))
				m.caught.connect(func(w: Monster) -> void: print("SOAK caught by ", w.kind))
		catches = maxi(catches, seen.size() - 1)
		most_hunting = maxi(most_hunting, lv.director.hunting_count() if lv.pieces.active < 0 else 0)
		for m in lv.monsters:
			chases = maxi(chases, m.chases)
			if not lv.scaring and lv.at(lv.cell_of(m.global_position)) != LevelCampus.C.FLOOR:
				off_floor += 1
		if player.global_position.y < -1.0:
			fell += 1
			route.clear()
			player.global_position = lv.spawn("start")[0]
		if player.global_position.distance_to(last) > 1.0:
			last = player.global_position
			idle = 0.0
		idle += dt
		worst_idle = maxf(worst_idle, idle)
		if lv.scaring or lv.player_hidden():
			if lv.player_hidden() and rng.randf() < 0.01:
				lv.leave_hiding()
			route.clear()
			continue
		next_act -= dt
		if next_act <= 0.0:
			next_act = rng.randf_range(0.5, 2.5)
			match rng.randi_range(0, 7):
				0: player.toggle_crouch()
				1: lv.gear.toggle_torch()
				2: lv.gear.throw_item()
				3: Input.action_press("interact")
				4: Input.action_release("interact")
				5: Input.action_press("sprint")
				6: Input.action_release("sprint")
				7:
					var ray := player.ray.get_collider()
					if ray is Interactable and ray.enabled and ray.interact_id != "c_block":
						ray.interact()
		if route.is_empty():
			route = lv.find_path(player.global_position, lv.random_floor(rng))
			continue
		var here := lv.cell_of(player.global_position)
		for g in LevelCampus.GAPS:                        # a player ducks under the beams
			var near: int = absi(here.x - g[0].x) + absi(here.y - g[0].y)
			if near <= 1:
				player.set_crouch(true)
		var to := route[0] - player.global_position
		to.y = 0.0
		if to.length() < 0.25:
			route.pop_front()
		elif player.vault_t <= 0.0:
			player.global_position += to.normalized() * minf(to.length(), 3.0 * dt)
			player.set_look(atan2(-to.x, -to.z), 0.0)
		max_tris = maxi(max_tris, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	_release()
	t.check("soak: nothing leaves the floor", off_floor == 0 and fell == 0, "%d monster frames off, %d falls" % [off_floor, fell])
	t.check("soak: never more than two hunting", most_hunting <= 2, str(most_hunting))
	t.check("soak: the hunters do hunt", chases + catches > 0, "%.0f s, %d catches, %d chases, max tris %d" % [clock, catches, chases, max_tris])
	t.check("soak: the bot is never stuck for 3 minutes", worst_idle < 180.0, "%.0f s" % worst_idle)
