extends Control
## Title screen (DESIGN_V2 §10 saves): New game / Continue (from the last chapter autosave) / Quit.
## The name is no longer asked here: the player writes it in the guard's late-entry register (T01).

const MAIN_SCENE := "res://scenes/main.tscn"

var new_button: Button
var continue_button: Button
var credits_button: Button
var credits_panel: Control
var audio_button: Button
var audio_panel: AudioPanel
var subtitle: Label


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	TouchBridge.gameplay_active = false
	AudioDirector.stop_ambience()
	AudioDirector.play_music("drone_ch1", 2.0, -6.0)

	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.custom_minimum_size = Vector2(760, 0)
	center.add_child(box)

	var title := Label.new()
	title.text = "THE LAST ATTENDANCE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(0.82, 0.8, 0.72))
	box.add_child(title)
	var rule := ColorRect.new()
	rule.color = Color(0.45, 0.08, 0.08)
	rule.custom_minimum_size = Vector2(0, 3)
	box.add_child(rule)
	subtitle = Label.new()
	subtitle.text = "It records who is present. It never records who leaves."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 28)
	subtitle.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	box.add_child(subtitle)

	if GameState.has_checkpoint():
		continue_button = _button("Continue — " + GameState.checkpoint_label(), 40)
		continue_button.pressed.connect(_continue)
		box.add_child(continue_button)
	new_button = _button("New game", 40)
	new_button.pressed.connect(_new_game)
	box.add_child(new_button)
	var hunted := _button("Hunted: the night campus" + (" (resume)" if GameState.has_checkpoint("hunted") else ""), 34)
	hunted.pressed.connect(func() -> void:
		_new_game_as("campus"))
	if GameState.has_checkpoint("hunted"):             # resume, or wipe only the Hunted save
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 14)
		box.add_child(pair)
		hunted.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(hunted)
		var again := _button("Restart", 30)
		again.pressed.connect(func() -> void:
			GameState.clear_checkpoint("hunted")
			_new_game_as("campus"))
		pair.add_child(again)
	else:
		box.add_child(hunted)
	audio_button = _button("Audio", 32)
	audio_button.pressed.connect(open_audio)
	var row := HBoxContainer.new()                  # Audio and Quit share a row: the menu has to fit 720 px
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	audio_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(audio_button)
	credits_button = _button("Credits", 30)
	credits_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_button.pressed.connect(open_credits)
	row.add_child(credits_button)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		var quit_button := _button("Quit", 30)
		quit_button.flat = true
		quit_button.pressed.connect(func() -> void: get_tree().quit())
		quit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(quit_button)
	var credit := Label.new()                       # CC BY 4.0 needs visible attribution
	credit.text = "Creature and character models made with Meshy (CC BY 4.0)"
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override("font_size", 28)
	credit.add_theme_color_override("font_color", Color(0.45, 0.45, 0.45))
	box.add_child(credit)
	if not GameState.touch_enabled():
		(continue_button if continue_button != null else new_button).grab_focus()


## Everything CREDITS.md lists, scrollable, with a Close button big enough for a thumb.
func open_credits() -> void:
	if credits_panel != null:
		return
	credits_panel = ColorRect.new()
	(credits_panel as ColorRect).color = Color(0.03, 0.03, 0.04, 0.98)
	credits_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(credits_panel)
	var text := RichTextLabel.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.offset_left = 120.0
	text.offset_right = -120.0
	text.offset_top = 30.0
	text.offset_bottom = -140.0
	text.add_theme_font_size_override("normal_font_size", 26)
	var raw := FileAccess.get_file_as_string("res://CREDITS.md")
	var shown := raw.get_slice("<!-- in-game:start -->", 1).get_slice("<!-- in-game:end -->", 0).strip_edges()
	text.text = shown if shown != "" else "Credits file missing."
	credits_panel.add_child(text)
	var close := _button("Close", 34)
	close.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	close.offset_left = 480.0
	close.offset_right = -480.0
	close.offset_top = -124.0
	close.offset_bottom = -20.0
	close.pressed.connect(close_credits)
	credits_panel.add_child(close)
	close.grab_focus()


func close_credits() -> void:
	if credits_panel != null:
		credits_panel.queue_free()
		credits_panel = null
		credits_button.grab_focus()


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 104)
	return b


func open_audio() -> void:
	if audio_panel != null:
		return
	audio_panel = AudioPanel.new()
	audio_panel.closed.connect(func() -> void:
		audio_panel = null
		if not GameState.touch_enabled():
			audio_button.grab_focus())
	add_child(audio_panel)


func _new_game() -> void:
	_new_game_as("new")


func _new_game_as(mode: String) -> void:
	if mode == "new":
		GameState.clear_checkpoint()       # Hunted has its own save and leaves the story alone
	GameState.reset_run()
	GameState.boot_mode = mode
	get_tree().change_scene_to_file(MAIN_SCENE)


func _continue() -> void:
	GameState.boot_mode = "continue"
	get_tree().change_scene_to_file(MAIN_SCENE)
