extends CanvasLayer
class_name GameUI
## HUD (crosshair, prompt, FPS, subtitles, touch controls) plus the modal panels:
## item viewer (map / note / register), inventory, pause menu, and the blackout overlay.
## Mobile rules: every text >= 28 px at 720p, every button >= 96 px high, safe-area margins respected.

signal viewer_closed
signal inventory_item_chosen(id: String)
signal inventory_close_requested
signal resume_requested
signal title_requested
signal quit_requested
signal name_submitted(raw: String)
signal note_turned(id: String)
signal hint_requested
signal sign_requested(person: String)
signal rollcall_chosen(person: String, choice: String)
signal hub_chosen(choice: String)
signal ending_finished

const NOTES := {
	"note_01": {"title": "Note 01", "front": "DO NOT GO TO\nTHE SECOND FLOOR.", "back": "YOU SHOULD HAVE\nLEFT IT UNREAD.",
			"back_flag": "note_01_back_read", "folded": "The note is folded. Only the front is visible."},
	"note_02": {"title": "Note 02", "front": "YOU HAVE ALREADY\nLEFT THIS ROOM.", "back": "CHECK YOUR BAG."},
	"note_03": {"title": "Note 03", "front": "DON'T ANSWER WHEN\nYOUR NAME IS CALLED.", "back": "YOU ALREADY DID."},
	"note_04": {"title": "Note 04", "front": "THIS IS NOT\nTHE FIRST COPY.", "back": "THE ORIGINAL IS NOT\nIN THIS ROOM."},
}

const PAPER := Color(0.92, 0.89, 0.8)
const INK := Color(0.1, 0.1, 0.14)
const HAND_INK := Color(0.1, 0.16, 0.5)
const TOUCH_MIN := 96

var prompt_label: Label
var fps_label: Label
var crosshair: ColorRect
var touch: TouchControls

var viewer: Control
var viewer_title: Label
var viewer_body: Control
var viewer_text_dump := ""
var viewer_id := ""
var note_side := "front"
var name_field: LineEdit
var audio_panel: AudioPanel
var native_name := false            # web + touch: a real HTML <input> sits over name_field (iPhone keyboard rule)
var name_error_label: Label
var objective_label: Label
var message_label: Label
var flash_label: Label
var bag_hint_label: Label
var hint_prompt: PanelContainer     # "Stuck? Tap for a hint" (Hints, auto mode)
var hint_prompt_label: Label
var hint_button: Button             # pause menu
var _hint_tween: Tween
var _message_t := 0.0
var _flash_t := 0.0
var _kb_poll := 0.0
var _viewer_center: CenterContainer
var register_view: ClassRegister      # plain text of what the viewer currently shows (used by self-test)

var inventory_panel: Control
var inventory_list: VBoxContainer
var pause_panel: Control
var sens_slider: HSlider
var invert_check: CheckButton

var subtitle_panel: PanelContainer
var subtitle_label: RichTextLabel
var subtitle_history: Array[String] = []     # every subtitle that was shown (self-test)
var caption_panel: PanelContainer
var caption_label: RichTextLabel
var caption_history: Array[String] = []      # non-speech captions (R5 self-test)
var caption_holder: CenterContainer
var _caption_seq := 0

var blackout_rect: ColorRect
var blackout_alpha := 0.0

var register_list: VBoxContainer
var register_footer: Label
var rollcall_panel: Control
var rollcall_name_label: Label
var rollcall_hint_label: Label
var rollcall_silent_button: Button
var rollcall_present_button: Button
var rollcall_bar: ProgressBar
var rollcall_person := ""
var rollcall_holding := false
var rollcall_hold_t := 0.0
var hub_panel: Control
var hub_title: Label
var hub_list: VBoxContainer
var ending_panel: Control
var ending_title_label: Label
var ending_body_label: Label
var ending_final_label: Label
var ending_id := ""
var ending_text_dump := ""
var ending_closed_button: Button

var safe := Vector4.ZERO                      # left, top, right, bottom margins in viewport px
var _safe_nodes: Array[Control] = []
var _hand: Font = preload("res://assets/fonts/Kalam-Regular.ttf")
var _player_hand: Font = preload("res://assets/fonts/Caveat.ttf")
var _fps_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10

	crosshair = ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.75)
	crosshair.size = Vector2(4, 4)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.position = Vector2(-2, -2)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)

	# interaction prompt: just below the crosshair
	prompt_label = Label.new()
	prompt_label.add_theme_font_size_override("font_size", 32)
	prompt_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.88))
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	prompt_label.add_theme_constant_override("outline_size", 8)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	prompt_label.anchor_left = 0.0
	prompt_label.anchor_right = 1.0
	prompt_label.offset_left = 0
	prompt_label.offset_right = 0
	prompt_label.offset_top = 60
	prompt_label.offset_bottom = 110
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_label.visible = false
	add_child(prompt_label)

	var hud := _safe_holder(self)
	fps_label = Label.new()
	fps_label.position = Vector2(12, 8)
	fps_label.add_theme_font_size_override("font_size", 28)
	fps_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
	fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	fps_label.add_theme_constant_override("outline_size", 6)
	fps_label.text = "FPS: --"
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fps_label)
	objective_label = Label.new()
	objective_label.position = Vector2(12, 46)
	objective_label.custom_minimum_size = Vector2(760, 0)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.add_theme_font_size_override("font_size", 28)
	objective_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	objective_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	objective_label.add_theme_constant_override("outline_size", 7)
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(objective_label)
	bag_hint_label = Label.new()
	bag_hint_label.text = "Check your bag  (BAG / Tab)"
	bag_hint_label.add_theme_font_size_override("font_size", 28)
	bag_hint_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	bag_hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	bag_hint_label.add_theme_constant_override("outline_size", 7)
	bag_hint_label.anchor_left = 1.0
	bag_hint_label.anchor_right = 1.0
	bag_hint_label.offset_left = -560
	bag_hint_label.offset_right = -270
	bag_hint_label.offset_top = 150
	bag_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bag_hint_label.visible = false
	bag_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bag_hint_label)
	# "Stuck?" prompt: bottom centre, above the subtitles; fades in and out (the whole box is the touch target)
	hint_prompt = PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0, 0, 0, 0.55)
	hsb.set_corner_radius_all(10)
	hsb.content_margin_left = 28
	hsb.content_margin_right = 28
	hint_prompt.add_theme_stylebox_override("panel", hsb)
	hint_prompt.custom_minimum_size = Vector2(0, TOUCH_MIN)
	hint_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_prompt_label = Label.new()
	hint_prompt_label.add_theme_font_size_override("font_size", 30)
	hint_prompt_label.add_theme_color_override("font_color", Color(0.86, 0.84, 0.76))
	hint_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_prompt.add_child(hint_prompt_label)
	var hint_holder := CenterContainer.new()
	hint_holder.anchor_left = 0.0
	hint_holder.anchor_right = 1.0
	hint_holder.anchor_top = 1.0
	hint_holder.anchor_bottom = 1.0
	hint_holder.offset_top = -250
	hint_holder.offset_bottom = -140
	hint_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_holder.add_child(hint_prompt)
	hud.add_child(hint_holder)
	hint_prompt.visible = false

	touch = TouchControls.new()
	touch.visible = GameState.touch_enabled()
	add_child(touch)

	_build_viewer()
	_build_inventory()
	_build_pause()
	_build_rollcall()
	_build_hub()
	_build_ending()
	_build_subtitles()
	message_label = _center_label(32, Color(0.97, 0.95, 0.88), 0.31)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART      # long lines wrap instead of leaving the screen
	message_label.offset_left = 140.0
	message_label.offset_right = -140.0
	flash_label = _center_label(96, Color(0.85, 0.08, 0.06), 0.42)

	var bl := CanvasLayer.new()          # above everything
	bl.layer = 50
	add_child(bl)
	blackout_rect = ColorRect.new()
	blackout_rect.color = Color(0, 0, 0, 1)
	blackout_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blackout_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blackout_rect.visible = false
	bl.add_child(blackout_rect)

	get_tree().root.size_changed.connect(_update_safe)
	_update_safe()
	Dialogue.line_started.connect(show_subtitle)
	Dialogue.line_finished.connect(hide_subtitle)
	GameState.accessibility_changed.connect(apply_accessibility)
	apply_accessibility()


func _center_label(size: int, col: Color, y_frac: float) -> Label:
	var l := Label.new()
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = y_frac
	l.anchor_bottom = y_frac
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	add_child(l)
	return l


func set_objective(time_text: String, text: String) -> void:
	objective_label.text = ("%s  ·  %s" % [time_text, text]) if text != "" else time_text


## Short line in the middle of the screen ("Locked.").
func message(text: String, seconds := 2.4) -> void:
	message_label.text = text
	message_label.visible = true
	_message_t = seconds


## Big red word for a moment ("LOOK AGAIN").
func flash_text(text: String, seconds := 1.0) -> void:
	flash_label.text = text
	flash_label.visible = true
	_flash_t = seconds


## Hints (auto mode): fade the "Stuck?" prompt in, keep it up for `seconds`, fade it out.
func show_hint_prompt(seconds: float) -> void:
	hint_prompt_label.text = "Stuck? Tap for a hint" if GameState.touch_enabled() else "Press H for a hint"
	if _hint_tween != null:
		_hint_tween.kill()
	hint_prompt.visible = true
	hint_prompt.modulate.a = 0.0
	_hint_tween = create_tween()
	_hint_tween.tween_property(hint_prompt, "modulate:a", 1.0, 0.6)
	_hint_tween.tween_interval(seconds)
	_hint_tween.tween_property(hint_prompt, "modulate:a", 0.0, 1.5)
	_hint_tween.tween_callback(hide_hint_prompt)


func hide_hint_prompt() -> void:
	if _hint_tween != null:
		_hint_tween.kill()
		_hint_tween = null
	if hint_prompt != null:
		hint_prompt.visible = false
	if touch != null:
		touch.hint_rect = Rect2()


func bag_hint(on: bool) -> void:
	bag_hint_label.visible = on


func _process(delta: float) -> void:
	if _message_t > 0.0:
		_message_t -= delta
		message_label.visible = _message_t > 0.0
	if _flash_t > 0.0:
		_flash_t -= delta
		flash_label.visible = _flash_t > 0.0
	if hint_prompt != null and hint_prompt.visible and touch != null:
		var r := hint_prompt.get_global_rect()
		touch.hint_rect = Rect2(r.position, Vector2(r.size.x, maxf(r.size.y, TOUCH_MIN)))
	if name_register_open():
		_lift_for_keyboard(delta)
		if native_name:
			_native_name_sync()
	elif native_name:
		native_name = false
		JavaScriptBridge.eval("window.__tlaField && window.__tlaField.hide()")
	_update_rollcall_hold(delta)
	_fps_timer -= delta
	if _fps_timer <= 0.0 and fps_label.visible:
		_fps_timer = 0.25
		fps_label.text = "FPS: %d" % Engine.get_frames_per_second()


# ------------------------------------------------------------------ safe area

func _safe_holder(parent: Node) -> Control:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	_safe_nodes.append(c)
	return c


func _update_safe() -> void:
	safe = GameState.safe_margins(get_viewport())
	for c in _safe_nodes:
		c.offset_left = safe.x
		c.offset_top = safe.y
		c.offset_right = -safe.z
		c.offset_bottom = -safe.w
	if touch != null:
		touch.margins = safe
		touch.queue_redraw()


# ------------------------------------------------------------------ HUD

func set_prompt(text: String) -> void:
	prompt_label.visible = not text.is_empty()
	prompt_label.text = "[E]  " + text if not GameState.touch_enabled() else text
	touch.interact_ready = not text.is_empty()


func toggle_fps() -> void:
	fps_label.visible = not fps_label.visible
	_fps_timer = 0.0


func set_hud_visible(v: bool) -> void:
	crosshair.visible = v
	if GameState.touch_enabled():
		touch.visible = v
		if not v:
			touch.release_all()
	if not v:
		prompt_label.visible = false


# ------------------------------------------------------------------ subtitles (always on)

func _build_subtitles() -> void:
	var holder := CenterContainer.new()
	holder.anchor_left = 0.0
	holder.anchor_right = 1.0
	holder.anchor_top = 1.0
	holder.anchor_bottom = 1.0
	holder.offset_top = -32
	holder.offset_bottom = -32
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	subtitle_panel = PanelContainer.new()
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.82)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	subtitle_panel.add_theme_stylebox_override("panel", sb)
	subtitle_panel.visible = false
	holder.add_child(subtitle_panel)
	subtitle_label = RichTextLabel.new()
	subtitle_label.bbcode_enabled = true
	subtitle_label.fit_content = true
	subtitle_label.scroll_active = false
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle_label.custom_minimum_size = Vector2(900, 0)
	subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for f in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		subtitle_label.add_theme_font_size_override(f, 34)
	subtitle_label.add_theme_color_override("default_color", Color(1, 1, 1))
	subtitle_panel.add_child(subtitle_label)
	# R5: non-speech cue captions, a separate line above the dialogue subtitles
	caption_holder = CenterContainer.new()
	caption_holder.anchor_left = 0.0
	caption_holder.anchor_right = 1.0
	caption_holder.anchor_top = 1.0
	caption_holder.anchor_bottom = 1.0
	caption_holder.offset_top = -124
	caption_holder.offset_bottom = -90
	caption_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caption_holder)
	var cap_holder := caption_holder
	caption_panel = PanelContainer.new()
	caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0, 0, 0, 0.55)
	csb.set_corner_radius_all(6)
	csb.content_margin_left = 14
	csb.content_margin_right = 14
	csb.content_margin_top = 4
	csb.content_margin_bottom = 4
	caption_panel.add_theme_stylebox_override("panel", csb)
	caption_panel.visible = false
	cap_holder.add_child(caption_panel)
	caption_label = RichTextLabel.new()
	caption_label.bbcode_enabled = true
	caption_label.fit_content = true
	caption_label.scroll_active = false
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption_label.custom_minimum_size = Vector2(860, 0)
	caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption_label.add_theme_font_size_override("normal_font_size", 28)
	caption_label.add_theme_color_override("default_color", Color(0.78, 0.82, 0.86))
	caption_panel.add_child(caption_label)


## Applies GameState accessibility settings live (text size, contrast, caption visibility).
func apply_accessibility() -> void:
	var px := GameState.subtitle_px()
	if subtitle_label != null:
		for f in ["normal_font_size", "bold_font_size", "italics_font_size"]:
			subtitle_label.add_theme_font_size_override(f, px)
	if caption_label != null:
		caption_label.add_theme_font_size_override("normal_font_size", maxi(26, px - 6))
	if subtitle_panel != null:
		var sb := subtitle_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.bg_color = Color(0, 0, 0, 0.97 if GameState.high_contrast else 0.82)
	if caption_panel != null:
		var cb := caption_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if cb != null:
			cb.bg_color = Color(0, 0, 0, 0.85 if GameState.high_contrast else 0.55)
		caption_panel.visible = caption_panel.visible and GameState.captions
	_place_captions.call_deferred()


## Shows a non-speech caption for a short time. It never overwrites or shortens a dialogue subtitle.
func show_caption(text: String, seconds := 1.6) -> void:
	if not GameState.captions or caption_panel == null:
		return
	caption_history.append(text)
	if caption_history.size() > 80:
		caption_history.pop_front()
	caption_label.text = text
	caption_panel.visible = true
	_place_captions.call_deferred()
	_caption_seq += 1
	var seq := _caption_seq
	await get_tree().create_timer(seconds).timeout
	if seq == _caption_seq and is_instance_valid(caption_panel):
		caption_panel.visible = false


func show_subtitle(speaker_label: String, color: Color, text: String) -> void:
	if speaker_label == "":
		subtitle_label.text = "[i][color=#%s]%s[/color][/i]" % [color.to_html(false), text]
	else:
		subtitle_label.text = "[b][color=#%s]%s[/color][/b]   %s" % [color.to_html(false), speaker_label, text]
	subtitle_history.append(text)
	subtitle_panel.visible = true
	_place_captions.call_deferred()


func hide_subtitle() -> void:
	subtitle_panel.visible = false
	_place_captions.call_deferred()


## Keeps the sound-caption line above the dialogue subtitle, whatever its height (accessibility size).
func _place_captions() -> void:
	if caption_holder == null or not is_instance_valid(caption_holder):
		return
	var h := 0.0
	if subtitle_panel != null and subtitle_panel.visible:
		h = subtitle_panel.size.y
	caption_holder.offset_bottom = -(32.0 + h + 12.0)
	caption_holder.offset_top = caption_holder.offset_bottom - 72.0


# ------------------------------------------------------------------ blackout overlay

func set_blackout(alpha: float) -> void:
	blackout_alpha = alpha
	blackout_rect.color = Color(0, 0, 0, alpha)
	blackout_rect.visible = alpha > 0.001


# ------------------------------------------------------------------ helpers

func _modal(alpha: float) -> Array:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, alpha)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var holder := _safe_holder(root)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(center)
	return [root, center]


func _paper_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = Color(0.35, 0.27, 0.18)
	sb.set_border_width_all(4)
	sb.set_content_margin_all(20)
	return sb


func _lbl(text: String, size: int, color: Color, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", maxi(size, 28))
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


func _button(text: String, size := 32, min_w := 0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", maxi(size, 28))
	b.custom_minimum_size = Vector2(min_w, TOUCH_MIN)
	return b


# ------------------------------------------------------------------ item viewer

func _build_viewer() -> void:
	var m := _modal(0.7)
	viewer = m[0]
	_viewer_center = m[1]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper_style())
	(m[1] as Control).add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	viewer_title = _lbl("", 34, INK)
	viewer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	viewer_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(viewer_title)
	var close := _button("Close", 30, 170)
	close.pressed.connect(hide_viewer)
	head.add_child(close)
	viewer_body = VBoxContainer.new()
	vb.add_child(viewer_body)


func show_viewer(item_id: String) -> void:
	_clear_viewer()
	viewer_id = item_id
	note_side = "front"
	match item_id:
		"campus_map":
			viewer_title.text = "Campus map"
			var mv := MapView.new()
			viewer_body.add_child(mv)
			viewer_text_dump = mv.describe()
		"note_01", "note_02", "note_03", "note_04":
			_show_note(item_id, "front")
		"register":
			viewer_title.text = "Class register — drag to scroll"
			_fill_register()
		"bio_duplicate":
			_lcd("BIOMETRIC ATTENDANCE", ["IN   11:38 PM", "DUPLICATE ENTRY", "Previous IN:  11:38 PM"], Color(1.0, 0.8, 0.3))
		"bio_already":
			_lcd("BIOMETRIC ATTENDANCE", ["ALREADY IN", "11:38 PM", "Punch OUT when leaving."], Color(0.5, 0.95, 1.0))
		"bio_session":
			_lcd("BIOMETRIC ATTENDANCE", ["OUT NOT PERMITTED", "SESSION OPEN", ""], Color(1.0, 0.35, 0.3))
		"notices":
			_paper("Lobby notice board", "PRACTICAL RECORD SUBMISSION\n9:00 AM TOMORROW — HOD\n\nBIOMETRIC OUT PUNCH MANDATORY\nStudents leaving C-Block after hours must punch OUT.", 34)
		"rules":
			_paper("Notice", "C-BLOCK CORRIDOR RULES\n\n1. Walk, don't run.\n2. If anything is out of place, turn back.\n3. If nothing is out of place, keep walking.", 36)
		"priya_card":
			_card("Library card (tucked in a returned book)", Color(0.85, 0.82, 0.62),
					"C-BLOCK COLLEGE LIBRARY\nBORROWER'S CARD  No. L-0417\n\nName:  PRIYA S.\nClass:  III B.Sc.\nLast return:  14 / 08 / 1994\n\nRETURNED — NOT SIGNED OUT")
		"arjun_photo":
			viewer_title.text = "Photo from the notice board"
			var tr := TextureRect.new()
			tr.texture = LevelLoop.scratched_photo()
			tr.custom_minimum_size = Vector2(240, 300)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			viewer_body.add_child(tr)
			var cap := _lbl("ARJUN M. — III B.Sc. — \"TRANSFERRED\"", 30, INK, _hand)
			cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			viewer_body.add_child(cap)
			viewer_text_dump = "ARJUN photo eyes scratched"
		"sheet_202":
			_paper("Attendance sheet (room 202)",
					"NIGHT SESSION — C-BLOCK — 14 / 08 / 1994\n\n1.  ARJUN M.        III B.Sc.    IN 11:38\n2.  PRIYA S.        III B.Sc.    IN 11:38\n3.  KARTHIK V.      II B.Sc.     IN 11:38\n4.  KAVIN R.        II B.Sc.     IN 11:38\n5.  ____________________________   IN 11:38\n\nOUT:  (none recorded)", 30)
		"kavin_id":
			_card("ID card", Color(0.75, 0.85, 0.95),
					"GOVT. ARTS & SCIENCE COLLEGE\nSTUDENT IDENTITY CARD\n\nName:  KAVIN R\nClass:  II B.Sc. — B\nRoll No.  24BSC18\nBlood group:  O+")
		"departure_register":
			_show_departure_register()
		"cctv_live":
			_lcd("CAM 04 — CLASSROOM 101", ["11:38 PM", "ONE STUDENT SEATED", "ATTENDANCE:  IN", "—"], Color(0.45, 0.9, 0.62))
			viewer_text_dump = "CAM 04 CLASSROOM 101 11:38 PM ONE STUDENT SEATED ATTENDANCE IN"
		"cctv_photo":
			_card("CCTV still — 26/11/2026  11:38 PM", Color(0.62, 0.72, 0.62),
					"CAM 04  ·  CLASSROOM 101\n\nA student sits at the second bench\nwith their back to the camera.\n\nThe timestamp is 11:38 PM.\nYou were in the corridor at 11:38 PM.\n\nPrinted still — one copy.")
		"access_log":
			_paper("Access log — P.A. / CCTV room",
					"C-BLOCK DOOR LOG — 26 / 11 / 2026\n\n11:38 PM   MAIN GATE   IN   STAFF (night guard)\n11:38 PM   MAIN GATE   IN   STUDENT\n                  (duplicate card)\n11:41 PM   PA ROOM     IN   KARTHIK V.\n\nKARTHIK V. — IN 14 / 08 / 1994  11:41 PM\nOUT:  (none recorded)", 30)
		"torch":
			_card("The guard's torch", Color(0.7, 0.68, 0.6),
					"It is still on, face down on the concrete.\nThe battery should be dead by now.\n\nIt is warm.")
		"clipboard":
			_paper("Clipboard — generator room", "PA / CCTV ROOM — KEY TAG  G-4\n\nIssued: 26 / 11\nReturned: 11:40 PM\n\n(Guard's hand.)", 32)
		"notebook":
			_card("Practical record notebook", Color(0.9, 0.86, 0.7),
					"II B.Sc. — B\nPHYSICS PRACTICAL RECORD\n\nName:  %s\n\nThe pages are dry. It has been inside all night."
					% GameState.player_name)
	viewer.visible = true


func _clear_viewer() -> void:
	for c in viewer_body.get_children():
		viewer_body.remove_child(c)
		c.queue_free()
	viewer_text_dump = ""
	name_field = null
	_viewer_center.offset_bottom = 0


func _show_note(id: String, side: String) -> void:
	_clear_viewer()
	viewer_id = id
	note_side = side
	var n: Dictionary = NOTES[id]
	viewer_title.text = "%s — %s" % [n["title"], "front" if side == "front" else "reverse"]
	var txt: String = n[side]
	var lab := _lbl(txt, 46, Color(0.45, 0.06, 0.06), _hand)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.custom_minimum_size = Vector2(680, 230)
	viewer_body.add_child(lab)
	viewer_text_dump = txt.replace("\n", " ")
	var can_turn: bool = not n.has("back_flag") or bool(GameState.s.get(n["back_flag"], false))
	if can_turn:
		var b := _button("Turn over" if side == "front" else "Turn back", 30, 300)
		b.pressed.connect(func() -> void:
			_show_note(id, "back" if side == "front" else "front")
			AudioDirector.play_sfx("paper_unfold", -4.0)
			if note_side == "back":
				note_turned.emit(id))
		var cc := CenterContainer.new()
		cc.add_child(b)
		viewer_body.add_child(cc)
	elif n.has("folded"):
		var cap := _lbl(n["folded"], 28, Color(0.35, 0.33, 0.28))
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		viewer_body.add_child(cap)


## Turn the open note over (keyboard / tests).
func turn_note() -> void:
	if NOTES.has(viewer_id):
		var n: Dictionary = NOTES[viewer_id]
		if not n.has("back_flag") or bool(GameState.s.get(n["back_flag"], false)):
			_show_note(viewer_id, "back" if note_side == "front" else "front")
			if note_side == "back":
				note_turned.emit(viewer_id)


func _lcd(title: String, lines: Array, col: Color) -> void:
	viewer_title.text = title
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.08, 0.07)
	sb.set_border_width_all(6)
	sb.border_color = Color(0.12, 0.12, 0.13)
	sb.set_content_margin_all(26)
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(640, 0)
	var vb := VBoxContainer.new()
	pc.add_child(vb)
	for ln: String in lines:
		var l := _lbl(ln, 40, col)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(l)
	viewer_body.add_child(pc)
	viewer_text_dump = " | ".join(lines)


func _paper(title: String, body: String, size: int) -> void:
	viewer_title.text = title
	var l := _lbl(body, size, INK, _hand)
	l.custom_minimum_size = Vector2(760, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	viewer_body.add_child(l)
	viewer_text_dump = body.replace("\n", " ")


func _card(title: String, col: Color, body: String) -> void:
	viewer_title.text = title
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(14)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.3, 0.28, 0.2)
	sb.set_content_margin_all(24)
	pc.add_theme_stylebox_override("panel", sb)
	pc.custom_minimum_size = Vector2(600, 0)
	var l := _lbl(body, 30, INK)
	pc.add_child(l)
	viewer_body.add_child(pc)
	viewer_text_dump = body.replace("\n", " ")


# ------------------------------------------------------------------ late-entry register (T01: name entry as handwriting)

func show_name_register() -> void:
	_clear_viewer()
	viewer_id = "name_register"
	viewer_title.text = "LATE ENTRY REGISTER — C-BLOCK"
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	viewer_body.add_child(rows)
	var head := _lbl("DATE      TIME         NAME                              IN / OUT", 28, Color(0.25, 0.22, 0.18))
	rows.add_child(head)
	for e: String in ["24/11   9:12 PM    R. Mehta  (lab)               IN   9:40 PM", "25/11   10:05 PM   S. Iyer  (library)          IN   10:31 PM"]:
		rows.add_child(_lbl(e, 28, HAND_INK, _hand))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	rows.add_child(row)
	row.add_child(_lbl("26/11   11:38 PM", 28, HAND_INK, _hand))
	name_field = LineEdit.new()
	name_field.placeholder_text = "write your name"
	name_field.max_length = GameState.NAME_MAX
	name_field.custom_minimum_size = Vector2(380, 96)
	name_field.add_theme_font_override("font", _player_hand)
	name_field.add_theme_font_size_override("font_size", 44)
	name_field.add_theme_color_override("font_color", Color(0.02, 0.02, 0.03))
	var clear := StyleBoxFlat.new()
	clear.bg_color = Color(0.97, 0.95, 0.86)
	clear.border_color = Color(0.5, 0.45, 0.35)
	clear.border_width_bottom = 3
	name_field.add_theme_stylebox_override("normal", clear)
	name_field.add_theme_stylebox_override("focus", clear)
	name_field.virtual_keyboard_enabled = true
	name_field.text_changed.connect(_on_name_changed)
	name_field.text_submitted.connect(func(t: String) -> void: name_submitted.emit(t))
	row.add_child(name_field)
	row.add_child(_lbl("IN", 28, HAND_INK, _hand))
	name_error_label = _lbl("Letters and spaces only, up to 16.", 28, Color(0.35, 0.33, 0.28))
	viewer_body.add_child(name_error_label)
	var sign := _button("Sign", 34, 260)
	sign.pressed.connect(func() -> void: name_submitted.emit(name_field.text))
	var cc := CenterContainer.new()
	cc.add_child(sign)
	viewer_body.add_child(cc)
	viewer.visible = true
	viewer_text_dump = "LATE ENTRY REGISTER"
	native_name = OS.has_feature("web") and GameState.touch_enabled()
	if native_name:
		# the game's own field only shows the ink; the page's real text box takes the taps and the typing
		name_field.placeholder_text = ""
		name_field.editable = false
		name_field.virtual_keyboard_enabled = false
		name_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
		JavaScriptBridge.eval("window.__tlaField && window.__tlaField.set('')")
	elif not GameState.touch_enabled():
		name_field.grab_focus()


func name_register_open() -> bool:
	return viewer.visible and viewer_id == "name_register"


func name_error(text: String) -> void:
	if name_error_label != null:
		name_error_label.text = text
		name_error_label.add_theme_color_override("font_color", Color(0.6, 0.1, 0.1))


func _on_name_changed(t: String) -> void:
	var filtered := ""
	for ch in t:
		if ch == " " or ch.to_upper() != ch.to_lower():
			filtered += ch
	filtered = filtered.to_upper().left(GameState.NAME_MAX)
	if filtered != t:
		var caret := name_field.caret_column
		name_field.text = filtered
		name_field.caret_column = mini(caret, filtered.length())


## Web on phones: keep the page's real text box over the name line, and bring its text into the game.
func _native_name_sync() -> void:
	var k := float(DisplayServer.window_get_size().y) / get_viewport().get_visible_rect().size.y
	var r := name_field.get_global_rect()
	JavaScriptBridge.eval("window.__tlaField && window.__tlaField.show(%f, %f, %f, %f, %d, 'write your name')"
			% [r.position.x * k, r.position.y * k, r.size.x * k, r.size.y * k, GameState.NAME_MAX])
	var v := str(JavaScriptBridge.eval("window.__tlaField ? window.__tlaField.value : ''"))
	if v != name_field.text:
		name_field.text = v
		_on_name_changed(v)
		if name_field.text != v:
			JavaScriptBridge.eval("window.__tlaField.set(%s)" % JSON.stringify(name_field.text))
	if bool(JavaScriptBridge.eval("window.__tlaField ? window.__tlaField.take() : false")):
		name_submitted.emit(name_field.text)


## Phones: lift the register above the on-screen keyboard while typing.
func _lift_for_keyboard(delta: float) -> void:
	_kb_poll -= delta
	if _kb_poll > 0.0:
		return
	_kb_poll = 0.2
	var kb_px := 0.0
	if OS.has_feature("web"):
		kb_px = float(JavaScriptBridge.eval("Math.max(0, window.innerHeight - (window.visualViewport ? window.visualViewport.height + window.visualViewport.offsetTop : window.innerHeight))"))
		kb_px *= float(DisplayServer.window_get_size().y) / maxf(float(JavaScriptBridge.eval("window.innerHeight")), 1.0)
	elif DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		kb_px = float(DisplayServer.virtual_keyboard_get_height())
	var k := get_viewport().get_visible_rect().size.y / maxf(float(DisplayServer.window_get_size().y), 1.0)
	_viewer_center.offset_bottom = -kb_px * k


func _fill_register() -> void:
	var reg := ClassRegister.new()
	viewer_body.add_child(reg)
	viewer_text_dump = reg.text_dump
	register_view = reg


func hide_viewer() -> void:
	if not viewer.visible:
		return
	viewer.visible = false
	viewer_closed.emit()


func is_viewer_open() -> bool:
	return viewer.visible


# ------------------------------------------------------------------ inventory

func _build_inventory() -> void:
	var m := _modal(0.6)
	inventory_panel = m[0]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	(m[1] as Control).add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var t := _lbl("INVENTORY", 34, Color(0.9, 0.88, 0.8))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(t)
	var close := _button("Close", 30, 170)
	close.pressed.connect(func() -> void: inventory_close_requested.emit())
	head.add_child(close)
	inventory_list = VBoxContainer.new()
	inventory_list.add_theme_constant_override("separation", 8)
	vb.add_child(inventory_list)


func show_inventory(item_ids: Array) -> void:
	for c in inventory_list.get_children():
		inventory_list.remove_child(c)
		c.queue_free()
	if item_ids.is_empty() and not GameState.s.bag_checked:
		inventory_list.add_child(_lbl("(empty)", 30, Color(0.6, 0.6, 0.6)))
	if GameState.s.bag_checked and not item_ids.has("note_01"):
		var slot := _button("Note 01 — slot empty", 32)
		slot.disabled = true
		slot.set_meta("item_id", "note_01_empty")
		inventory_list.add_child(slot)
	for id: String in item_ids:
		var b := _button("Note 01 (unfolded)" if id == "note_01" and GameState.s.note_01_back_read else GameState.ITEM_TITLES.get(id, id), 32)
		b.set_meta("item_id", id)
		b.pressed.connect(func() -> void: inventory_item_chosen.emit(id))
		inventory_list.add_child(b)
	inventory_panel.visible = true


func hide_inventory() -> void:
	inventory_panel.visible = false


## Titles of the items currently listed (for the self-test).
func inventory_titles() -> PackedStringArray:
	var out := PackedStringArray()
	for c in inventory_list.get_children():
		if c is Button:
			out.append((c as Button).text)
	return out


# ------------------------------------------------------------------ pause menu

func _build_pause() -> void:
	var m := _modal(0.78)
	pause_panel = m[0]
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(620, 0)
	(m[1] as Control).add_child(vb)
	var t := _lbl("PAUSED", 46, Color(0.85, 0.83, 0.75))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	vb.add_child(_lbl("Look sensitivity", 28, Color(0.85, 0.83, 0.75)))
	sens_slider = HSlider.new()
	sens_slider.min_value = 0.4
	sens_slider.max_value = 2.5
	sens_slider.step = 0.05
	sens_slider.value = GameState.look_sensitivity
	sens_slider.custom_minimum_size = Vector2(0, TOUCH_MIN)
	sens_slider.value_changed.connect(func(v: float) -> void:
		GameState.look_sensitivity = v
		GameState.save_to_disk())
	vb.add_child(sens_slider)
	invert_check = CheckButton.new()
	invert_check.text = "Invert look up/down"
	invert_check.add_theme_font_size_override("font_size", 30)
	invert_check.custom_minimum_size = Vector2(0, TOUCH_MIN)
	invert_check.button_pressed = GameState.invert_y
	invert_check.toggled.connect(func(on: bool) -> void:
		GameState.invert_y = on
		GameState.save_to_disk())
	vb.add_child(invert_check)
	var resume := _button("Resume", 32)
	resume.pressed.connect(_on_pause_button.bind("resume"))
	vb.add_child(resume)
	# Audio / Quit to title (/ Quit game) share one row so the panel still fits a 720 px screen
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	for spec: Array in [["Hint", "hint"], ["Audio", "audio"], ["Quit to title", "title"], ["Quit game", "quit"]]:
		if spec[1] == "quit" and OS.has_feature("web"):
			continue
		var b := _button(spec[0], 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_pause_button.bind(spec[1]))
		row.add_child(b)
		if spec[1] == "hint":
			hint_button = b


func _on_pause_button(kind: String) -> void:
	if kind == "audio":
		open_audio()
	elif kind == "hint":
		hint_requested.emit()
	elif kind == "resume":
		resume_requested.emit()
	elif kind == "title":
		title_requested.emit()
	else:
		quit_requested.emit()


## Audio options on top of the pause menu (Back returns to it).
func open_audio() -> void:
	if audio_panel != null:
		return
	pause_panel.visible = false
	audio_panel = AudioPanel.new()
	audio_panel.closed.connect(func() -> void:
		audio_panel = null
		hint_button.visible = GameState.hint_mode != "off"
		pause_panel.visible = true)
	add_child(audio_panel)


func show_pause() -> void:
	hint_button.visible = GameState.hint_mode != "off"
	subtitle_panel.modulate.a = 0.0                 # subtitles draw above menus: keep them off the pause buttons
	sens_slider.set_value_no_signal(GameState.look_sensitivity)
	invert_check.set_pressed_no_signal(GameState.invert_y)
	pause_panel.visible = true


func hide_pause() -> void:
	if audio_panel != null:
		audio_panel.close()
	pause_panel.visible = false
	subtitle_panel.modulate.a = 1.0


# ------------------------------------------------------------------ Departure Register (Ch4: signing people out)

const REG_PEOPLE := [["arjun", "ARJUN M."], ["priya", "PRIYA S."], ["karthik", "KARTHIK V."], ["kavin", "KAVIN R."]]
const REG_OUT := {"arjun": "11:41 PM", "priya": "11:44 PM", "karthik": "11:47 PM", "kavin": "11:52 PM"}


func _show_departure_register() -> void:
	viewer_id = "departure_register"
	viewer_title.text = "DEPARTURE REGISTER — C-BLOCK"
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	viewer_body.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vb.add_child(head)
	for spec: Array in [["NAME", 340], ["IN", 170], ["OUT", 190], ["SIGNED BY", 300]]:
		var l := _lbl(spec[0], 28, Color(0.28, 0.25, 0.2))
		l.custom_minimum_size = Vector2(spec[1], 0)
		head.add_child(l)
	var dump: Array[String] = []
	for row: Array in REG_PEOPLE:
		var person: String = row[0]
		var nm: String = row[1]
		var signed: bool = bool(GameState.s.signed.get(person, false))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		vb.add_child(h)
		var n := _lbl(nm, 30, HAND_INK, _hand)
		n.custom_minimum_size = Vector2(340, 0)
		h.add_child(n)
		var tin := _lbl("11:38 PM", 28, Color(0.15, 0.14, 0.12))
		tin.custom_minimum_size = Vector2(170, 0)
		h.add_child(tin)
		var tout := _lbl(REG_OUT[person] if signed else "—", 28, Color(0.15, 0.14, 0.12))
		tout.custom_minimum_size = Vector2(190, 0)
		h.add_child(tout)
		if signed:
			var by := _lbl(GameState.player_name, 28, HAND_INK, _hand)
			by.custom_minimum_size = Vector2(300, 0)
			h.add_child(by)
			dump.append("%s OUT %s SIGNED %s" % [nm, REG_OUT[person], GameState.player_name])
		else:
			var b := _button("Sign OUT", 28, 250)
			b.pressed.connect(func() -> void: sign_requested.emit(person))
			h.add_child(b)
			dump.append("%s OUT blank" % nm)
		dump.append("evidence %s" % str(GameState.evidence_held(person)))
	# the player's own row: IN, never OUT
	var hp := HBoxContainer.new()
	hp.add_theme_constant_override("separation", 8)
	vb.add_child(hp)
	var pn := _lbl(GameState.player_name, 30, HAND_INK, _hand)
	pn.custom_minimum_size = Vector2(340, 0)
	hp.add_child(pn)
	var pin := _lbl("11:38 PM", 28, Color(0.15, 0.14, 0.12))
	pin.custom_minimum_size = Vector2(170, 0)
	hp.add_child(pin)
	var pout := _lbl("—", 28, Color(0.15, 0.14, 0.12))
	pout.custom_minimum_size = Vector2(190, 0)
	hp.add_child(pout)
	var pby := _lbl("—", 28, Color(0.15, 0.14, 0.12))
	pby.custom_minimum_size = Vector2(300, 0)
	hp.add_child(pby)
	dump.append("%s OUT blank (you cannot sign yourself out)" % GameState.player_name)
	register_footer = _lbl("You cannot sign yourself out.  Signed: %d of 4." % GameState.signed_count(), 28,
			Color(0.32, 0.29, 0.24))
	vb.add_child(register_footer)
	viewer_text_dump = "DEPARTURE REGISTER " + " | ".join(dump)


## Rebuild the register in place after a signature.
func refresh_register() -> void:
	if viewer.visible and viewer_id == "departure_register":
		_clear_viewer()
		_show_departure_register()


# ------------------------------------------------------------------ Chapter 5: the roll call

func _build_rollcall() -> void:
	var m := _modal(0.86)
	rollcall_panel = m[0]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper_style())
	panel.custom_minimum_size = Vector2(900, 0)
	(m[1] as Control).add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)
	var t := _lbl("ROLL CALL — CLASSROOM 101", 40, INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	rollcall_name_label = _lbl("", 62, Color(0.4, 0.05, 0.05), _hand)
	rollcall_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rollcall_name_label.custom_minimum_size = Vector2(860, 100)
	vb.add_child(rollcall_name_label)
	rollcall_hint_label = _lbl("", 30, Color(0.28, 0.25, 0.2))
	rollcall_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rollcall_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rollcall_hint_label.custom_minimum_size = Vector2(840, 0)
	vb.add_child(rollcall_hint_label)
	rollcall_bar = ProgressBar.new()
	rollcall_bar.min_value = 0.0
	rollcall_bar.max_value = 1.5
	rollcall_bar.value = 0.0
	rollcall_bar.show_percentage = false
	rollcall_bar.custom_minimum_size = Vector2(500, 16)
	var bc := CenterContainer.new()
	bc.add_child(rollcall_bar)
	vb.add_child(bc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	rollcall_silent_button = _button("Stay silent", 34, 320)
	rollcall_silent_button.pressed.connect(func() -> void: rollcall_choose("silent"))
	row.add_child(rollcall_silent_button)
	rollcall_present_button = _button("Say \"Present\"  (hold)", 34, 360)
	rollcall_present_button.button_down.connect(func() -> void:
		rollcall_holding = true
		rollcall_hold_t = 0.0)
	rollcall_present_button.button_up.connect(func() -> void:
		rollcall_holding = false
		rollcall_hold_t = 0.0
		rollcall_bar.value = 0.0)
	row.add_child(rollcall_present_button)
	rollcall_panel.visible = false


func show_rollcall(person: String) -> void:
	rollcall_person = person
	rollcall_holding = false
	rollcall_hold_t = 0.0
	rollcall_bar.value = 0.0
	var who := GameState.player_name if person == "player" else person.capitalize()
	rollcall_name_label.text = "P.A.:  \"%s.\"" % who
	rollcall_hint_label.text = "Tap to stay silent.  Hold \"Present\" for 1.5 seconds to answer for %s." \
			% ("yourself" if person == "player" else "them")
	rollcall_panel.visible = true


func hide_rollcall() -> void:
	rollcall_panel.visible = false
	rollcall_holding = false


func rollcall_open() -> bool:
	return rollcall_panel != null and rollcall_panel.visible


func rollcall_choose(choice: String) -> void:
	if not rollcall_open():
		return
	var p := rollcall_person
	hide_rollcall()
	rollcall_chosen.emit(p, choice)


## Tests: complete the 1.5 s hold without a real finger.
func rollcall_hold_complete() -> void:
	if rollcall_open():
		rollcall_hold_t = 1.5
		rollcall_choose("present")


func _update_rollcall_hold(delta: float) -> void:
	if not rollcall_holding or not rollcall_open():
		return
	rollcall_hold_t += delta
	rollcall_bar.value = rollcall_hold_t
	if rollcall_hold_t >= 1.5:
		rollcall_hold_t = 1.5
		rollcall_choose("present")


# ------------------------------------------------------------------ Chapter 5: the exit hub

func _build_hub() -> void:
	var m := _modal(0.8)
	hub_panel = m[0]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper_style())
	panel.custom_minimum_size = Vector2(980, 0)
	(m[1] as Control).add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	hub_title = _lbl("THE GLASS DOORS", 44, INK)
	hub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hub_title)
	hub_list = VBoxContainer.new()
	hub_list.add_theme_constant_override("separation", 10)
	vb.add_child(hub_list)
	hub_panel.visible = false


func show_hub(options: Array) -> void:
	for c in hub_list.get_children():
		hub_list.remove_child(c)
		c.queue_free()
	for opt: Dictionary in options:
		var b := _button(str(opt.get("label", "")), 32, 900)
		b.pressed.connect(func() -> void: hub_choose(str(opt["id"])))
		hub_list.add_child(b)
		if str(opt.get("detail", "")) != "":
			var d := _lbl(str(opt["detail"]), 28, Color(0.32, 0.29, 0.24))
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.custom_minimum_size = Vector2(900, 0)
			hub_list.add_child(d)
	hub_panel.visible = true


func hub_open() -> bool:
	return hub_panel != null and hub_panel.visible


func hide_hub() -> void:
	hub_panel.visible = false


func hub_choose(choice: String) -> void:
	if not hub_open():
		return
	hide_hub()
	hub_chosen.emit(choice)


# ------------------------------------------------------------------ endings

const ENDINGS := {
	"A": {"title": "ENDING A — WALK OUT",
			"body": "The guard does not ask how you got out.\nHe opens his late-entry register, writes the time beside your name, and draws a line under it.\n\nThe magnetic lock lets go.\n\nRain. The compound gate. The bus stand.\nYour practical record stays inside, on the desk in 101, exactly where it was never left.\n\nAt 9:00 AM the college marks you present.\nYou do not remember walking home.",
			"final": "PHONE — ATTENDANCE UPDATED: PRESENT 11:38 PM"},
	"B": {"title": "ENDING B — THE WITNESS",
			"body": "You do not go through the glass doors.\n\nYou go back down to Records, open the register, and write the next line yourself.\nThe building accepts it.\n\nThe PA clicks on above you.\n\nNext night, a student stands at the glass with rain in their hair, holding a notebook that is not theirs. You watch them from the CCTV room and press the button.\n\n\"Please return to Classroom 101.\"\n\nIt is your voice now.",
			"final": "PA — ONE STUDENT HAS YET TO COMPLETE ATTENDANCE"},
	"C": {"title": "ENDING C — THE REPLACEMENT",
			"body": "The double is standing at the glass when you get there, holding your practical record.\n\n\"Sign me out,\" it says. \"I'll come back for you.\"\n\nYou open the register. You write the OUT beside your own name.\nThe pen moves easily. It has done this before.\n\nThe doors open. It walks out into the rain with your notebook, and does not look back.\n\nIn the CCTV room, CAM 04 shows Classroom 101.\nOne student is still seated at the second bench, facing the board.",
			"final": "CAM 04 — 101 — ONE STUDENT SEATED"},
	"D": {"title": "ENDING D — THE LOOP",
			"body": "You take the emergency stair because the map says EXIT.\n\nConcrete. Rain. The portico.\n\nIt is 11:38 PM.\nThe guard is at his window with the late-entry register open, and he does not look up.\n\nThe register has one line on it, in your handwriting.\n\nNote 01 is folded on the step.\n\nDAY 2.",
			"final": "11:38 PM — LATE ENTRY"},
	"E": {"title": "ENDING E — PRESENT",
			"body": "You say it.\n\n\"Present.\"\n\nThe PA takes a moment to accept it. The silhouettes settle.\nThe lights come up slowly, morning-grey, and the benches are full of students who are not looking at you.\n\nAnother name is called at the front.\nSomeone answers for them.\n\nYou take your seat at the back and open the register.\nThere is a column for today.\nYou write P beside your name, in your own hand.\n\nIt is already there.",
			"final": "ATTENDANCE — PRESENT"},
	"F": {"title": "ENDING F — DEPARTURE",
			"body": "Kavin is waiting at the gate with the guard.\n\nHe does not say anything at first. He holds out your practical record — the real one, dry, the corner folded exactly the way you fold it.\n\n\"Because nobody signed them out,\" he says.\n\nHe takes the guard's pen and writes the OUT beside your name himself.\n\n\"That's all it ever wanted.\"\n\nThe doors open. The rain has stopped. The sky over C-Block is the colour of a page before anything is written on it.\n\nBy nine, the college will not know where you are.\n\nYour phone says: ATTENDANCE — ABSENT.\n\nFor the first time all night, that is the truth.",
			"final": "PHONE — ATTENDANCE: ABSENT"}
}


func _build_ending() -> void:
	var m := _modal(1.0)
	ending_panel = m[0]
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.015, 0.015, 0.02, 0.0)
	sb.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(1040, 0)
	(m[1] as Control).add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)
	ending_title_label = _lbl("", 56, Color(0.86, 0.82, 0.7))
	ending_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ending_title_label)
	ending_body_label = _lbl("", 34, Color(0.8, 0.79, 0.75))
	ending_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_body_label.custom_minimum_size = Vector2(960, 0)
	vb.add_child(ending_body_label)
	ending_final_label = _lbl("", 30, Color(0.7, 0.28, 0.24))
	ending_final_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ending_final_label)
	var cc := CenterContainer.new()
	ending_closed_button = _button("Return to the title", 32, 360)
	ending_closed_button.pressed.connect(func() -> void: ending_finished.emit())
	cc.add_child(ending_closed_button)
	vb.add_child(cc)
	ending_panel.visible = false


func show_ending(id: String) -> void:
	var d: Dictionary = ENDINGS.get(id, ENDINGS["A"])
	ending_id = id
	ending_title_label.text = d["title"]
	ending_body_label.text = d["body"]
	ending_final_label.text = d["final"]
	ending_text_dump = "%s | %s | %s" % [d["title"], d["body"].replace("\n", " "), d["final"]]
	ending_panel.visible = true


func hide_ending() -> void:
	ending_panel.visible = false


func ending_open() -> bool:
	return ending_panel != null and ending_panel.visible
