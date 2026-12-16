extends Node
## AudioDirector (autoload). Owns the sound buses and every sound the game plays.
##   Ambience  - looping beds (night, rain) and the positional tube-light hum
##   SFX       - footsteps, doors, paper, chair, tube-light flicker, UI
##   Voice     - LEGACY bus, permanently muted; the game has no spoken voice acting
##   Music     - chapter drones, the loop tone, the chase (two players for crossfades)
## The buses themselves are declared in res://default_bus_layout.tres (creating them at runtime miswired the web
## build's Web Audio graph into a loop = silence); _make_buses() only fills in anything missing.
## Player settings (Audio panel, saved in user://settings.cfg): Music / SFX 0-100 % on top of the mix levels
## below (Ambience follows the SFX slider), plus "Mute all" (Master).
## OWNER POLICY: no spoken voice acting anywhere - dialogue is subtitle-only. The Voice bus is kept
## only so old projects/saves still load; it is muted at startup and nothing is ever routed to it.

const BUSES := ["Ambience", "SFX", "Music"]
const BUS_DB := {"Ambience": -9.0, "SFX": -2.0, "Voice": 0.0, "Music": -5.0}
const SETTINGS_PATH := "user://settings.cfg"
const VOLUME_DEFAULTS := {"Music": 70, "SFX": 80}
const SLIDER_OF := {"Ambience": "SFX", "SFX": "SFX", "Music": "Music"}

## R5 non-speech cues. Only salient one-shots are captioned (footsteps/UI clicks are not spam).
const SFX_CAPTIONS := {
	"paper_pickup": "[paper taken]",
	"paper_unfold": "[paper unfolds]",
	"page_flip": "[pages turn]",
	"door_open": "[a door opens]",
	"door_close": "[a door closes]",
	"chair_creak": "[a chair creaks]",
	"tube_flicker": "[the tube light flickers]",
	"tube_blackout": "[the lights go out]",
	"tube_pop": "[a tube pops]",
	"inventory_open": "[the bag opens]",
	"chime": "[a bell chimes]",
	"knock": "[knocking at the glass]",
	"scrape": "[something scrapes]",
	"wrong_tone": "[a low tone]",
	"chop": "[the P.A. cuts off]",
	"mag_lock": "[a lock engages]",
}

var _caption_last := {}                 # name -> msec of last caption (anti-spam)

const SFX_FILES := {
	"growl": "res://audio/sfx/cc0/growl.ogg",
	"chain": "res://audio/sfx/cc0/chain.ogg",
	"breath": "res://audio/sfx/cc0/breath.ogg",
	"roar": "res://audio/sfx/cc0/roar.ogg",
	"door_slam": "res://audio/sfx/cc0/door_slam.ogg",
	"cleaver": "res://audio/sfx/cc0/cleaver.ogg",
	"paper_pickup": "res://audio/sfx/paper_pickup.ogg",
	"paper_unfold": "res://audio/sfx/paper_unfold.ogg",
	"page_flip": "res://audio/sfx/page_flip.ogg",
	"door_open": "res://audio/sfx/door_open.ogg",
	"door_close": "res://audio/sfx/door_close.ogg",
	"scream": "res://audio/sfx/cc0/scream.ogg",
	"heartbeat": "res://audio/sfx/heartbeat.ogg",
	"ghost_breath": "res://audio/sfx/ghost_breath.ogg",
	"chair_creak": "res://audio/sfx/chair_creak.ogg",
	"tube_flicker": "res://audio/sfx/tube_flicker.ogg",
	"tube_blackout": "res://audio/sfx/tube_blackout.ogg",
	"tube_pop": "res://audio/sfx/tube_pop.ogg",
	"inventory_open": "res://audio/sfx/k_impact_soft_medium_001.ogg",
	"ui_click": "res://audio/sfx/k_impact_plate_light_001.ogg",
	"chime": "res://audio/sfx/chime.ogg",
	"footstep": "res://audio/sfx/k_footstep_concrete_002.ogg",
	"keys": "res://audio/sfx/cc0/keys.ogg",
	"glass": "res://audio/sfx/cc0/glass.ogg",
	"clang": "res://audio/sfx/cc0/clang.ogg",
	"tick": "res://audio/sfx/cc0/tick.ogg",
	"knock": "res://audio/sfx/cc0/knock.ogg",
	"scrape": "res://audio/sfx/k_impact_plank_medium_001.ogg",
	"wrong_tone": "res://audio/sfx/wrong_tone.ogg",
	"chop": "res://audio/sfx/chop.ogg",
	"mag_lock": "res://audio/sfx/mag_lock.ogg",
	"sting_1": "res://audio/music/sting_1.ogg",
	"sting_2": "res://audio/music/sting_2.ogg",
	"sting_3": "res://audio/music/sting_3.ogg",
}
const MUSIC_FILES := {
	"drone_ch1": "res://audio/music/drone_ch1.ogg",
	"drone_ch2": "res://audio/music/drone_ch2.ogg",
	"drone_ch3": "res://audio/music/drone_ch3.ogg",
	"loop_tone": "res://audio/music/loop_tone.ogg",
	"chase": "res://audio/music/chase_loop.ogg",
}

signal focus_lost
signal focus_regained
const FOOTSTEP_FILES := [
	"res://audio/sfx/k_footstep_concrete_000.ogg", "res://audio/sfx/k_footstep_concrete_001.ogg",
	"res://audio/sfx/k_footstep_concrete_002.ogg", "res://audio/sfx/k_footstep_concrete_003.ogg",
	"res://audio/sfx/k_footstep_concrete_004.ogg",
]
const AMBIENCE_FILES := {
	"night": ["res://audio/amb/night.ogg", -4.0],
	"rain": ["res://audio/amb/rain.ogg", -8.0],
}
const HUM_FILE := "res://audio/amb/hum.ogg"

var stats := {"footsteps": 0, "sfx": 0, "voice": 0, "last_sfx": ""}   # voice kept at 0 (no speech)
var counts: Dictionary = {}          # sfx name -> times played (self-test)
var step_times: Array[int] = []      # msec timestamps of footsteps (self-test)

var _sfx: Dictionary = {}
var _steps: Array[AudioStream] = []
var _pool: Array[AudioStreamPlayer] = []
var _amb: Array[AudioStreamPlayer] = []
var _last_step := -1
var _music: Array[AudioStreamPlayer] = []     # two players for crossfades
var _music_cur := -1
var music_name := ""
var _duck := 0.0
var _hush_t := 0.0                    # seconds of silence left (before a monster is revealed)
var _hush_mix := 0.0
var _muffle_fx := {}                  # bus name -> index of its low-pass effect
var has_focus := true
var volume_pct := VOLUME_DEFAULTS.duplicate()     # "Music" / "SFX" -> 0..100
var mute_all := false


func _ready() -> void:
	_make_buses()
	for k: String in SFX_FILES:
		_sfx[k] = load(SFX_FILES[k])
	for f: String in FOOTSTEP_FILES:
		_steps.append(load(f))
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	load_settings()
	_silence_voice_bus()
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		m.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(m)
		_music.append(m)
	# master limiter: nothing ever clips, even with a stinger over a voice
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		AudioServer.add_bus_effect(master, lim)


var _hidden_poll := 0.0


func _process(delta: float) -> void:
	# Web: the page being hidden (app switch, phone call, lock screen) is the reliable "focus lost" signal.
	if OS.has_feature("web"):
		_hidden_poll -= delta
		if _hidden_poll <= 0.0:
			_hidden_poll = 0.25
			var hidden := str(JavaScriptBridge.eval("document.hidden ? '1' : '0'")) == "1"
			if hidden and has_focus:
				_lose_focus()
			elif not hidden and not has_focus:
				_regain_focus()
	# no voice ducking any more: the mix is never held down for a speaker
	_duck = move_toward(_duck, 0.0, delta * 10.0)
	_hush_t = maxf(0.0, _hush_t - delta)
	_hush_mix = move_toward(_hush_mix, 1.0 if _hush_t > 0.0 else 0.0, delta * (8.0 if _hush_t > 0.0 else 1.5))
	for b: String in ["Music", "Ambience"]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), BUS_DB[b] + _duck - 48.0 * _hush_mix + _slider_db(b))


## Pause-on-focus-loss (phone call, app switch, tab hidden): mute everything and tell Main to pause.
## Sound comes back when the app is focused again; on the web the next tap also resumes the audio context.
func _notification(what: int) -> void:
	if OS.has_feature("web"):
		return                  # handled by polling document.hidden in _process
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if has_focus:
			_lose_focus()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		if not has_focus:
			_regain_focus()


func _lose_focus() -> void:
	has_focus = false
	_apply_master_mute()
	focus_lost.emit()


func _regain_focus() -> void:
	has_focus = true
	_apply_master_mute()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__tlaUnlock && window.__tlaUnlock()")
	focus_regained.emit()


# ------------------------------------------------------------------ player settings (Audio panel)

## 0..100 % of a slider -> dB added on top of the bus's mix level (0 % = that bus muted).
func _slider_db(bus_name: String) -> float:
	var pct := int(volume_pct[SLIDER_OF[bus_name]])
	return linear_to_db(pct / 100.0) if pct > 0 else -80.0


## Set a slider ("Music" / "SFX") and apply it immediately.
func set_volume(slider: String, pct: int, save := true) -> void:
	if not volume_pct.has(slider):
		return
	volume_pct[slider] = clampi(pct, 0, 100)
	_apply_volumes()
	if save:
		save_settings()


func set_mute_all(on: bool, save := true) -> void:
	mute_all = on
	_apply_master_mute()
	if save:
		save_settings()


func _apply_master_mute() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), mute_all or not has_focus)


func _apply_volumes() -> void:
	for b: String in BUSES:
		var idx := AudioServer.get_bus_index(b)
		AudioServer.set_bus_mute(idx, int(volume_pct[SLIDER_OF[b]]) == 0)
		if b == "SFX":                                  # Music / Ambience are also ducked every frame in _process
			AudioServer.set_bus_volume_db(idx, BUS_DB[b] + _slider_db(b))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)                           # keep any other sections
	cfg.set_value("audio", "music", int(volume_pct["Music"]))
	cfg.set_value("audio", "sfx", int(volume_pct["SFX"]))
	cfg.set_value("audio", "mute_all", mute_all)
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_warning("Could not save %s (error %d)" % [SETTINGS_PATH, err])


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		volume_pct["Music"] = clampi(int(cfg.get_value("audio", "music", VOLUME_DEFAULTS["Music"])), 0, 100)
		volume_pct["SFX"] = clampi(int(cfg.get_value("audio", "sfx", VOLUME_DEFAULTS["SFX"])), 0, 100)
		mute_all = bool(cfg.get_value("audio", "mute_all", false))
	_apply_volumes()
	_apply_master_mute()


# ------------------------------------------------------------------ music

## Crossfade to a looping music track ("" = fade to silence).
func play_music(track: String, fade := 2.5, volume_db := 0.0) -> void:
	if track == music_name:
		return
	music_name = track
	if track.begins_with("drone") or track == "loop_tone":
		volume_db -= 26.0                      # a horror night is quiet: the drones are barely there
	else:
		volume_db -= 8.0
	if _music_cur != -1:
		var old := _music[_music_cur]
		var tw := create_tween()
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.tween_callback(old.stop)
	if track == "":
		_music_cur = -1
		return
	_music_cur = 0 if _music_cur != 0 else 1
	var p := _music[_music_cur]
	var st: AudioStreamOggVorbis = load(MUSIC_FILES[track])
	st.loop = true
	p.stream = st
	p.volume_db = -60.0
	p.play()
	create_tween().tween_property(p, "volume_db", volume_db, fade)


## The mix drops out for a few seconds: the quiet before something shows itself.
func hush(seconds: float) -> void:
	_hush_t = maxf(_hush_t, seconds)


func hushed() -> bool:
	return _hush_t > 0.0


## Hiding: everything goes muffled, as through a door.
func set_muffled(on: bool) -> void:
	for b: String in _muffle_fx:
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(b), _muffle_fx[b], on)


func stop_music(fade := 2.0) -> void:
	play_music("", fade)


func stinger(n := 0) -> void:
	play_sfx("sting_%d" % (n if n > 0 else randi_range(1, 3)), -2.0)


func _make_buses() -> void:
	for b: String in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, "Master")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), BUS_DB[b])
		if not _muffle_fx.has(b):
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 650.0
			var bi := AudioServer.get_bus_index(b)
			AudioServer.add_bus_effect(bi, lp)
			var fx := AudioServer.get_bus_effect_count(bi) - 1
			AudioServer.set_bus_effect_enabled(bi, fx, false)
			_muffle_fx[b] = fx


# ------------------------------------------------------------------ playback

func play_sfx(sfx_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sfx.has(sfx_name):
		push_warning("unknown sfx " + sfx_name)
		return
	for p in _pool:
		if not p.playing:
			p.stream = _sfx[sfx_name]
			p.volume_db = volume_db
			p.pitch_scale = pitch
			p.play()
			_count(sfx_name)
			_caption(sfx_name)
			return


## Positional one-shot (the sound comes from a spot in the world).
func play_sfx_at(sfx_name: String, parent: Node, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sfx.has(sfx_name) or parent == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = _sfx[sfx_name]
	p.bus = "SFX"
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.unit_size = 5.0
	p.max_distance = 30.0
	p.position = pos
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	_count(sfx_name)
	_caption(sfx_name)


## Push a caption for a salient non-speech cue, at most one per cue per 0.9 s.
func _caption(sfx_name: String) -> void:
	if not GameState.captions or not SFX_CAPTIONS.has(sfx_name):
		return
	var now := Time.get_ticks_msec()
	if now - int(_caption_last.get(sfx_name, -99999)) < 900:
		return
	_caption_last[sfx_name] = now
	var cs := get_tree().current_scene
	if cs != null and cs.get("ui") != null:
		cs.ui.show_caption(SFX_CAPTIONS[sfx_name])


func _count(sfx_name: String) -> void:
	stats["sfx"] += 1
	stats["last_sfx"] = sfx_name
	counts[sfx_name] = int(counts.get(sfx_name, 0)) + 1


func footstep(sprinting: bool, loudness := 1.0) -> void:
	var i := randi() % _steps.size()
	if i == _last_step:
		i = (i + 1) % _steps.size()
	_last_step = i
	var pitch := randf_range(1.02, 1.2) if sprinting else randf_range(0.86, 1.02)
	var vol := (-5.0 if sprinting else -9.0) + linear_to_db(clampf(loudness, 0.2, 1.0))
	for p in _pool:
		if not p.playing:
			p.stream = _steps[i]
			p.volume_db = vol
			p.pitch_scale = pitch
			p.play()
			stats["footsteps"] += 1
			step_times.append(Time.get_ticks_msec())
			if step_times.size() > 400:
				step_times.pop_front()
			return


## Owner policy: no spoken voice. Kept as a no-op so any old call site cannot make noise.
func play_voice(_stream: AudioStream) -> void:
	pass


func stop_voice() -> void:
	pass


## The legacy Voice bus is declared in default_bus_layout.tres; make sure it can never be heard.
func _silence_voice_bus() -> void:
	var idx := AudioServer.get_bus_index("Voice")
	if idx != -1:
		AudioServer.set_bus_mute(idx, true)


func start_ambience() -> void:
	stop_ambience()
	for k: String in AMBIENCE_FILES:
		var stream: AudioStreamOggVorbis = load(AMBIENCE_FILES[k][0])
		stream.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.bus = "Ambience"
		p.volume_db = AMBIENCE_FILES[k][1] - 12.0
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		p.play()
		_amb.append(p)


## Rain loudness for where the player is (loud in the portico, faint deep inside).
func set_rain(db: float, seconds := 1.5) -> void:
	for p in _amb:
		if is_instance_valid(p) and p.stream != null and p.stream.resource_path.ends_with("rain.ogg"):
			create_tween().tween_property(p, "volume_db", db - 12.0, seconds)


func stop_ambience() -> void:
	for p in _amb:
		p.queue_free()
	_amb.clear()


## A looping tube-light hum that comes from a position in the world.
func make_hum(parent: Node, pos: Vector3) -> AudioStreamPlayer3D:
	var stream: AudioStreamOggVorbis = load(HUM_FILE)
	stream.loop = true
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = "Ambience"
	p.volume_db = -10.0
	p.unit_size = 3.5
	p.max_distance = 18.0
	p.autoplay = true
	p.position = pos
	parent.add_child(p)
	return p


func bus_peak_db(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return -200.0
	return maxf(AudioServer.get_bus_peak_volume_left_db(idx, 0), AudioServer.get_bus_peak_volume_right_db(idx, 0))
