extends Control
class_name ClassRegister
## Classroom 101's attendance register (DESIGN_V2 Ch1): a ruled page drawn in code, scrollable by finger / wheel.
##  - ~40 fictional students with roll numbers, marked P in the TEACHER's blue pen, with a few realistic A's
##  - Kavin: A for the last 3 weeks (15 working days)
##  - the player's row: TODAY marked P in the PLAYER's own handwriting, black pen (different hand, different ink)
## The player's name is read from GameState.player_name only.

const ROW_H := 46.0
const HEAD_H := 112.0
const ROLL_W := 150.0
const NAME_W := 312.0
const CELL_W := 40.0
const PAPER := Color(0.93, 0.9, 0.8)
const RULE := Color(0.55, 0.62, 0.78, 0.55)
const MARGIN_RED := Color(0.75, 0.25, 0.25, 0.6)
const INK := Color(0.12, 0.12, 0.16)
const BLUE := Color(0.08, 0.2, 0.62)
const BLACK_PEN := Color(0.02, 0.02, 0.03)

# Working days of November 2026 up to today (Thursday 26th).
const DATES := [3, 4, 5, 6, 9, 10, 11, 12, 13, 16, 17, 18, 19, 20, 23, 24, 25, 26]
const KAVIN_ABSENT_FROM := 3          # index into DATES: A from the 6th onward = last 15 working days
const NAMES := [
	"AADHYA IYER", "ABHISHEK YADAV", "AISHWARYA PILLAI", "AMAN GUPTA", "ANANYA REDDY", "ANIRUDH NAIR",
	"ASHWIN KUMAR", "BHAVYA SHARMA", "CHETAN PATIL", "DEEPIKA RAO", "DHRUV MEHTA", "DIVYA KRISHNAN",
	"FARHAN SHAIKH", "GAURAV SINGH", "HARINI SUBRAMANIAN", "ISHAAN CHOPRA", "JANANI MURUGAN", "KAVIN R",
	"KAVYA MENON", "LAKSHMI NARAYANAN", "MANOJ BANERJEE", "MEGHNA DAS", "MOHAMMED IRFAN", "NANDINI JOSHI",
	"NIKHIL VERMA", "PALLAVI DESHPANDE", "POOJA AGARWAL", "", "REUBEN THOMAS", "RITIKA SEN",
	"ROHAN KULKARNI", "SAHIL BHATIA", "SANJANA HEGDE", "SHREYA GHOSH", "SIDDHARTH RAJAN", "SNEHA PAUL",
	"TARUN MISHRA", "VARSHA GOWDA", "VIGNESH SELVAM", "ZOYA KHAN",
]
const PLAYER_INDEX := 27              # the blank entry above: the player's row (name from GameState)
const KAVIN_INDEX := 17

var scroll := 0.0
var text_dump := ""                   # plain text for the self-test
var _hand: Font = preload("res://assets/fonts/Kalam-Regular.ttf")
var _player_hand: Font = preload("res://assets/fonts/Caveat.ttf")
var _print: Font
var _marks: Array = []                # [row][col] -> "P" / "A"
var _jitter: Array = []               # per mark small rotation / offset, so the pen looks hand-written
var _dragging := false


func _init() -> void:
	custom_minimum_size = Vector2(ROLL_W + NAME_W + CELL_W * DATES.size() + 24.0, 560)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for r in NAMES.size():
		var row: Array = []
		var jit: Array = []
		for c in DATES.size():
			var m := "P"
			if r == KAVIN_INDEX and c >= KAVIN_ABSENT_FROM:
				m = "A"
			elif r != PLAYER_INDEX and rng.randf() < 0.06:
				m = "A"
			if r == PLAYER_INDEX and c != DATES.size() - 1:
				m = "A" if rng.randf() < 0.15 else "P"
			row.append(m)
			jit.append(Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-3, 3), rng.randf_range(-2, 2)))
		_marks.append(row)
		_jitter.append(jit)
	_build_dump()


func _ready() -> void:
	_print = get_theme_default_font()
	# open at the player's row so the player sees it straight away
	await get_tree().process_frame
	scroll_to_row(PLAYER_INDEX)


func student_name(i: int) -> String:
	return GameState.player_name if i == PLAYER_INDEX else NAMES[i]


func roll_no(i: int) -> String:
	return "24BSC%02d" % (i + 1)


func mark(i: int, day: int) -> String:
	return _marks[i][day]


func _build_dump() -> void:
	var lines := PackedStringArray()
	for i in NAMES.size():
		var who := "player-hand" if i == PLAYER_INDEX else "teacher-blue"
		lines.append("%s %s | %s | today=%s (%s)" % [roll_no(i), student_name(i), "".join(_marks[i]), _marks[i][-1], who])
	text_dump = "\n".join(lines)


func max_scroll() -> float:
	return maxf(0.0, HEAD_H + ROW_H * NAMES.size() + 20.0 - size.y)


func scroll_to_row(i: int) -> void:
	scroll = clampf(HEAD_H + ROW_H * i - size.y * 0.5, 0.0, max_scroll())
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_scroll_by(ROW_H * 1.5)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_scroll_by(-ROW_H * 1.5)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_scroll_by(-(event as InputEventMouseMotion).relative.y)
		accept_event()
	elif event is InputEventScreenDrag:
		_scroll_by(-(event as InputEventScreenDrag).relative.y)
		accept_event()


func _scroll_by(dy: float) -> void:
	scroll = clampf(scroll + dy, 0.0, max_scroll())
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var x_name := ROLL_W
	var x_cells := ROLL_W + NAME_W
	# ---- rows (scrolling part)
	for i in NAMES.size():
		var y := HEAD_H + ROW_H * i - scroll
		if y + ROW_H < HEAD_H or y > size.y:
			continue
		draw_line(Vector2(0, y + ROW_H), Vector2(size.x, y + ROW_H), RULE, 1.5)
		var base := y + ROW_H - 12.0
		draw_string(_print, Vector2(10, base), roll_no(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
		var nm := student_name(i)
		var fs := 28
		while fs > 28 and _print.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > NAME_W - 12:
			fs -= 1
		draw_string(_print, Vector2(x_name + 8, base), nm, HORIZONTAL_ALIGNMENT_LEFT, NAME_W - 12, fs, INK)
		for c in DATES.size():
			var m: String = _marks[i][c]
			var j: Vector3 = _jitter[i][c]
			var cx := x_cells + CELL_W * c + CELL_W * 0.5
			var player_today := i == PLAYER_INDEX and c == DATES.size() - 1
			var font := _player_hand if player_today else _hand
			var col := BLACK_PEN if player_today else BLUE
			var size_px := 40 if player_today else 30
			var w := font.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
			draw_set_transform(Vector2(cx + j.y, base + j.z), j.x * (1.6 if player_today else 1.0))
			draw_string(font, Vector2(-w * 0.5, 0), m, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, col)
			draw_set_transform(Vector2.ZERO)
	# ---- fixed header on top
	draw_rect(Rect2(0, 0, size.x, HEAD_H), PAPER)
	draw_string(_print, Vector2(10, 36), "C-BLOCK · CLASS 101 · II YEAR B.Sc. · SEC B — ATTENDANCE · NOVEMBER 2026",
			HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 28, INK)
	draw_string(_print, Vector2(10, HEAD_H - 14), "ROLL NO.", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
	draw_string(_print, Vector2(x_name + 8, HEAD_H - 14), "NAME", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
	for c in DATES.size():
		var label := "%d" % DATES[c]
		var w := _print.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		var cx := x_cells + CELL_W * c + CELL_W * 0.5
		draw_set_transform(Vector2(cx + 8, HEAD_H - 10), -PI / 2.0)
		draw_string(_print, Vector2(0, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, INK)
		draw_set_transform(Vector2.ZERO)
		if c == DATES.size() - 1:
			draw_rect(Rect2(cx - CELL_W * 0.5 + 2, HEAD_H - 62, CELL_W - 4, 58), Color(0.85, 0.2, 0.2, 0.18))
	draw_line(Vector2(0, HEAD_H), Vector2(size.x, HEAD_H), INK, 2.0)
	# column rules + red margin
	draw_line(Vector2(x_name, 44), Vector2(x_name, size.y), MARGIN_RED, 2.0)
	draw_line(Vector2(x_cells, 44), Vector2(x_cells, size.y), MARGIN_RED, 2.0)
	for c in DATES.size() + 1:
		var x := x_cells + CELL_W * c
		draw_line(Vector2(x, 50), Vector2(x, size.y), RULE, 1.0)
	# scroll indicator
	var ms := max_scroll()
	if ms > 0.0:
		var track := size.y - HEAD_H - 12.0
		var h := maxf(40.0, track * size.y / (size.y + ms))
		var yy := HEAD_H + 6.0 + (track - h) * (scroll / ms)
		draw_rect(Rect2(size.x - 10, yy, 6, h), Color(0.3, 0.25, 0.2, 0.5))
