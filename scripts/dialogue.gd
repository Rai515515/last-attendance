extends Node
## Dialogue (autoload). Reads every res://data/dialogue/*.json.
##
## File format:
##   { "unused": false,                       <- true = stored for later scenes, never triggered yet
##     "events": { "event_id": [ { "speaker": "thought", "text": "...",
##                                 "delay": 0.8 }, ... ] } }
## "delay" = seconds to wait before that line starts (after the previous line ended).
## A line is played once per run. Subtitles are ALWAYS shown (GameUI listens to line_started).
## OWNER POLICY: the game has NO spoken voice acting. Any legacy "audio" field in a JSON line is
## ignored on purpose; dialogue is subtitle-only (plus captions for non-speech sounds).
## The player's name may appear in text as {name}; it is displayed, never spoken.

signal line_started(speaker_label: String, color: Color, text: String)
signal line_finished
signal queue_idle

const SPEAKERS := {
	"thought": {"label": "", "color": Color("#e6eeff")},   # inner thoughts: italic, no speaker label
	"pa": {"label": "P.A.", "color": Color("#ffc857")},
	"kavin": {"label": "KAVIN", "color": Color("#ff6b6b")},
	"guard": {"label": "GUARD", "color": Color("#7bd88f")},
	"pa_whisper": {"label": "P.A. (whispering)", "color": Color("#ffc857")},
	"caption": {"label": "", "color": Color("#bbbbbb")},
}

var events: Dictionary = {}
var unused_events: Dictionary = {}
var fired: Dictionary = {}
var history: Array = []             # one entry per line that started: event, text, msec (subtitle-only)
var busy := false

var _queue: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for f in DirAccess.get_files_at("res://data/dialogue"):
		if f.ends_with(".json"):
			var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue/" + f))
			if data is Dictionary and data.has("events"):
				var target := unused_events if data.get("unused", false) else events
				target.merge(data["events"])


func reset() -> void:
	fired.clear()
	history.clear()
	_queue.clear()


## Plays an event's lines (queued). Each event plays once per run unless repeat = true.
func play(event_id: String, repeat := false) -> bool:
	if not events.has(event_id) or (fired.has(event_id) and not repeat):
		return false
	fired[event_id] = true
	for ln: Dictionary in events[event_id]:
		_queue.append({"event": event_id, "line": ln})
	if not busy:
		_run()
	return true


func _run() -> void:
	busy = true
	while not _queue.is_empty():
		var item: Dictionary = _queue.pop_front()
		var ln: Dictionary = item["line"]
		var delay := float(ln.get("delay", 0.0))
		if delay > 0.0:
			await get_tree().create_timer(delay).timeout
		var text: String = String(ln["text"]).replace("{name}", GameState.player_name)
		# Subtitle-only, always: no voice stream is loaded or played, even if a legacy
		# "audio" field survives in the JSON. Reading time is text-based.
		var seconds := maxf(2.0, text.length() * 0.07 + 1.0)
		var spk: Dictionary = SPEAKERS.get(ln.get("speaker", "thought"), SPEAKERS["thought"])
		history.append({"event": item["event"], "text": text, "msec": Time.get_ticks_msec()})
		line_started.emit(spk["label"], spk["color"], text)
		await get_tree().create_timer(seconds).timeout
		line_finished.emit()
	busy = false
	queue_idle.emit()
