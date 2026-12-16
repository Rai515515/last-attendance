extends Control
class_name AudioPanel
## Audio & hints options (start menu and pause menu): Mute all + Music / SFX sliders (0-100 %), and
## Hints: Auto / Manual only / Off. Changes apply live (AudioDirector / GameState) and are saved to
## user://settings.cfg straight away.
## OWNER POLICY: there is no spoken voice acting, so there is deliberately no Voice slider.
## Styled like the pause menu: dimmed backdrop, centred column, 28+ px text, 96 px touch targets.

signal closed

const TEXT := Color(0.85, 0.83, 0.75)
const TOUCH_MIN := 96

var sliders := {}                   # "Music" / "SFX" -> HSlider (tests + web state)
var value_labels := {}
var mute_check: CheckButton
var back_button: Button
var hint_buttons := {}              # "auto" / "manual" / "off" -> Button
var caption_check: CheckButton
var contrast_check: CheckButton
var flicker_check: CheckButton
var size_buttons := {}              # 0.9 / 1.0 / 1.2 -> Button
var graphics_buttons := {}          # "auto" / "high" / "medium" / "low" -> Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # usable while the game is paused
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.93)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 8)
	main_vb.custom_minimum_size = Vector2(760, 0)
	center.add_child(main_vb)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vb.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.custom_minimum_size = Vector2(740, 0)
	scroll.add_child(vb)
	var title := _label("AUDIO & HINTS", 46)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	mute_check = CheckButton.new()
	mute_check.text = "Mute all"
	mute_check.add_theme_font_size_override("font_size", 30)
	mute_check.custom_minimum_size = Vector2(0, TOUCH_MIN)
	mute_check.button_pressed = AudioDirector.mute_all
	mute_check.toggled.connect(func(on: bool) -> void: AudioDirector.set_mute_all(on))
	vb.add_child(mute_check)
	for spec: Array in [["Music", "Music"], ["SFX", "Sound effects"]]:
		vb.add_child(_slider_row(spec[0], spec[1]))
	vb.add_child(_hints_row())
	vb.add_child(_accessibility_rows())
	back_button = Button.new()
	back_button.text = "Back"
	back_button.add_theme_font_size_override("font_size", 32)
	back_button.custom_minimum_size = Vector2(0, TOUCH_MIN)
	back_button.pressed.connect(close)
	main_vb.add_child(back_button)
	if not GameState.touch_enabled():
		back_button.grab_focus()


func _slider_row(key: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var name_label := _label(text, 30)
	name_label.custom_minimum_size = Vector2(230, 0)
	row.add_child(name_label)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = AudioDirector.volume_pct[key]
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, TOUCH_MIN)
	row.add_child(s)
	var v := _label("%d%%" % int(s.value), 30)
	v.custom_minimum_size = Vector2(100, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	s.value_changed.connect(func(val: float) -> void:
		AudioDirector.set_volume(key, int(val))      # live + saved
		v.text = "%d%%" % int(val))
	sliders[key] = s
	value_labels[key] = v
	return row


## R5 accessibility: captions, high-contrast text, reduced flicker and text size.
func _accessibility_rows() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	caption_check = CheckButton.new()
	caption_check.text = "Captions for sounds"
	caption_check.add_theme_font_size_override("font_size", 30)
	caption_check.custom_minimum_size = Vector2(0, 96)
	caption_check.button_pressed = GameState.captions
	caption_check.toggled.connect(func(on: bool) -> void: GameState.set_captions(on))
	box.add_child(caption_check)
	contrast_check = CheckButton.new()
	contrast_check.text = "High-contrast subtitles"
	contrast_check.add_theme_font_size_override("font_size", 30)
	contrast_check.custom_minimum_size = Vector2(0, 96)
	contrast_check.button_pressed = GameState.high_contrast
	contrast_check.toggled.connect(func(on: bool) -> void: GameState.set_high_contrast(on))
	box.add_child(contrast_check)
	flicker_check = CheckButton.new()
	flicker_check.text = "Reduced flicker and camera shake"
	flicker_check.add_theme_font_size_override("font_size", 30)
	flicker_check.custom_minimum_size = Vector2(0, 96)
	flicker_check.button_pressed = GameState.reduce_flicker
	flicker_check.toggled.connect(func(on: bool) -> void: GameState.set_reduce_flicker(on))
	box.add_child(flicker_check)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var name_label := _label("Text size", 30)
	name_label.custom_minimum_size = Vector2(230, 0)
	row.add_child(name_label)
	var group := ButtonGroup.new()
	for spec: Array in [[0.9, "Small"], [1.0, "Medium"], [1.2, "Large"]]:
		var b := Button.new()
		b.text = str(spec[1])
		b.toggle_mode = true
		b.button_group = group
		b.add_theme_font_size_override("font_size", 28)
		b.custom_minimum_size = Vector2(150, 96)
		b.button_pressed = is_equal_approx(GameState.subtitle_scale, float(spec[0]))
		b.pressed.connect(func() -> void: GameState.set_subtitle_scale(float(spec[0])))
		row.add_child(b)
		size_buttons[float(spec[0])] = b
	box.add_child(row)
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 12)
	var glabel := _label("Graphics", 30)
	glabel.custom_minimum_size = Vector2(230, 0)
	grow.add_child(glabel)
	var ggroup := ButtonGroup.new()
	var gstyle := StyleBoxFlat.new()
	gstyle.bg_color = Color(0.45, 0.08, 0.08)
	gstyle.border_color = Color(0.85, 0.83, 0.75)
	gstyle.set_border_width_all(2)
	gstyle.set_corner_radius_all(4)
	for spec: Array in [["auto", "Auto"], ["high", "High"], ["medium", "Med"], ["low", "Low"]]:
		var gb := Button.new()
		gb.text = spec[1]
		gb.toggle_mode = true
		gb.button_group = ggroup
		gb.add_theme_font_size_override("font_size", 28)
		gb.add_theme_stylebox_override("pressed", gstyle)
		gb.add_theme_stylebox_override("hover_pressed", gstyle)
		gb.custom_minimum_size = Vector2(0, 96)
		gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gb.button_pressed = GameState.quality == spec[0]
		var q: String = spec[0]
		gb.toggled.connect(func(on: bool) -> void:
			if on:
				GameState.set_quality(q))
		grow.add_child(gb)
		graphics_buttons[q] = gb
	box.add_child(grow)
	var drow := HBoxContainer.new()                    # how hard the night hunts
	drow.add_theme_constant_override("separation", 12)
	var dlabel := _label("Difficulty", 30)
	dlabel.custom_minimum_size = Vector2(230, 0)
	drow.add_child(dlabel)
	var dgroup := ButtonGroup.new()
	for i in 3:
		var db := Button.new()
		db.text = ["Story", "Normal", "Hard"][i]
		db.toggle_mode = true
		db.button_group = dgroup
		db.add_theme_font_size_override("font_size", 28)
		db.add_theme_stylebox_override("pressed", gstyle)
		db.add_theme_stylebox_override("hover_pressed", gstyle)
		db.custom_minimum_size = Vector2(0, 96)
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.button_pressed = GameState.difficulty == i
		db.pressed.connect(func() -> void: GameState.set_difficulty(i))
		drow.add_child(db)
	box.add_child(drow)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 12)
	var blabel := _label("Brightness", 30)
	blabel.custom_minimum_size = Vector2(230, 0)
	brow.add_child(blabel)
	var bright := HSlider.new()
	bright.min_value = 0.7
	bright.max_value = 1.6
	bright.step = 0.05
	bright.value = GameState.brightness
	bright.custom_minimum_size = Vector2(0, 96)
	bright.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bright.value_changed.connect(func(v: float) -> void: GameState.set_brightness(v))
	brow.add_child(bright)
	box.add_child(brow)
	return box


func _hints_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var name_label := _label("Hints", 30)
	name_label.custom_minimum_size = Vector2(230, 0)
	row.add_child(name_label)
	var group := ButtonGroup.new()
	var on_style := StyleBoxFlat.new()                 # the chosen option: the title screen's dark red
	on_style.bg_color = Color(0.45, 0.08, 0.08)
	on_style.border_color = Color(0.85, 0.83, 0.75)
	on_style.set_border_width_all(2)
	on_style.set_corner_radius_all(4)
	for spec: Array in [["auto", "Auto"], ["manual", "Manual only"], ["off", "Off"]]:
		var b := Button.new()
		b.text = spec[1]
		b.toggle_mode = true
		b.button_group = group
		b.add_theme_font_size_override("font_size", 28)
		b.add_theme_stylebox_override("pressed", on_style)
		b.add_theme_stylebox_override("hover_pressed", on_style)
		b.custom_minimum_size = Vector2(0, TOUCH_MIN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = GameState.hint_mode == spec[0]
		var mode: String = spec[0]
		b.toggled.connect(func(on: bool) -> void:
			if on:
				GameState.set_hint_mode(mode))
		row.add_child(b)
		hint_buttons[mode] = b
	return row


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", TEXT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
