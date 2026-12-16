extends Node
class_name CampusMusic
## Silent until something is near. One tension value 0..1 (the director's) fades in three layers:
## dread (a barely-there drone) -> pulse -> chase (only while something is actually after you).

const LAYERS := ["res://audio/music/drone_ch3.ogg", "res://audio/music/drone_ch2.ogg", "res://audio/music/chase_loop.ogg"]

var level: Node = null
var _players: Array[AudioStreamPlayer] = []


func setup(lv: Node) -> void:
	level = lv
	AudioDirector.stop_music(1.0)
	for path in LAYERS:
		var s: AudioStreamOggVorbis = load(path)
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Music"
		p.volume_db = -60.0
		add_child(p)
		p.play()
		_players.append(p)


## Loudness 0..1 of each layer for a tension value.
static func mix(t: float) -> Array[float]:
	return [clampf((t - 0.15) * 2.5, 0.0, 1.0) * 0.07, clampf((t - 0.45) * 2.5, 0.0, 1.0) * 0.11,
			clampf((t - 0.75) * 5.0, 0.0, 1.0) * 0.4]


func _process(delta: float) -> void:
	if level == null:
		return
	var m := mix(level.director.tension)
	for i in 3:
		var want := linear_to_db(maxf(0.001, m[i]))
		_players[i].volume_db = move_toward(_players[i].volume_db, want, delta * 40.0)
