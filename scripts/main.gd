extends Control
## Screen flow (title → café → debate → ladder → review → end card), input actions, fades and
## the "Wellness Break" pause menu.
## Dev shortcut: `-- --start=debate` (or ladder, review, end_card) jumps straight to a screen.

const CONTENT_PATH := "res://data/prologue.json"
const SCREENS := {
	"title": preload("res://scripts/screens/title.gd"),
	"cafe": preload("res://scripts/screens/cafe.gd"),
	"debate": preload("res://scripts/screens/debate.gd"),
	"ladder": preload("res://scripts/screens/ladder.gd"),
	"review": preload("res://scripts/screens/review.gd"),
	"end_card": preload("res://scripts/screens/end_card.gd"),
}

var content: Dictionary
var _current: Control
var _fade: ColorRect
var _pause: Control
var _pause_line: Label
var _manager_lines := 0
var _switching := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	content = load_content()
	_fade = ColorRect.new()
	Style.full_rect(_fade)
	_fade.color = Color(0.1, 0.07, 0.14, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 100
	add_child(_fade)
	_build_pause()
	var start := "title"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start="):
			start = arg.trim_prefix("--start=")
	goto(start)


func _exit_tree() -> void:
	Style.clear_cache()


static func load_content() -> Dictionary:
	var text := FileAccess.get_file_as_string(CONTENT_PATH)
	var parsed = JSON.parse_string(text)
	assert(parsed is Dictionary, "Could not parse %s" % CONTENT_PATH)
	return parsed


func _setup_input() -> void:
	var actions := {
		"advance": [_key(KEY_SPACE), _key(KEY_ENTER), _key(KEY_KP_ENTER), _pad(JOY_BUTTON_A)],
		"lens": [_key(KEY_TAB), _key(KEY_R), _pad(JOY_BUTTON_Y)],
		"pause": [_key(KEY_ESCAPE), _pad(JOY_BUTTON_START)],
		"verb_next": [_pad(JOY_BUTTON_RIGHT_SHOULDER)],
		"verb_prev": [_pad(JOY_BUTTON_LEFT_SHOULDER)],
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for ev in actions[action]:
			InputMap.action_add_event(action, ev)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func goto(screen: String) -> void:
	if _switching or not SCREENS.has(screen):
		return
	_switching = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.25 if _current else 0.0)
	await t.finished
	if _current:
		_current.queue_free()
	if screen == "title":
		GameState.reset()
		Audio.stop_music()
	elif screen != "cafe" and not GameState.has_flag("started"):
		# Jumping straight to a later screen (dev shortcut): give it a plausible state.
		_fake_progress()
	if screen == "cafe":
		GameState.set_flag("started")
	_current = SCREENS[screen].new(content)
	_current.process_mode = Node.PROCESS_MODE_PAUSABLE
	_current.finished.connect(goto)
	add_child(_current)
	move_child(_current, 0)
	if screen != "title":
		Audio.start_music()
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.35)
	await t2.finished
	_switching = false
	GameState.trace("screen " + screen)


func _fake_progress() -> void:
	GameState.set_flag("started")
	for flag in ["menu_fixed", "espresso_fixed", "tipjar_fixed"]:
		for h in content["hotspots"]:
			for v in h["verbs"].values():
				if v.get("once", "") == flag:
					GameState.apply(v.get("effects", {}))
					GameState.set_flag(flag)


func _build_pause() -> void:
	_pause = Control.new()
	Style.full_rect(_pause)
	_pause.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_pause.z_index = 90
	_pause.hide()
	add_child(_pause)
	var dim := ColorRect.new()
	Style.full_rect(dim)
	dim.color = Color(0.1, 0.07, 0.15, 0.7)
	_pause.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.panel(Color(1, 1, 1, 0.97), 24, Style.LILAC, 4))
	panel.position = Vector2(400, 150)
	panel.custom_minimum_size = Vector2(480, 0)
	_pause.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var title := Style.label("WELLNESS BREAK", 34, Style.LILAC_DARK, Style.ui_font(900))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := Style.label("The game is paused. So is civilisation, briefly.", 16, Style.INK, Style.ui_font(600))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	for spec in [["Resume", _toggle_pause], ["Speak to the Manager", _speak_to_manager], ["Quit to Title", _quit_to_title], ["Quit Game", func(): get_tree().quit()]]:
		var b := Style.button(spec[0], 20, Style.LILAC_DARK)
		b.pressed.connect(spec[1])
		v.add_child(b)
	_pause_line = Style.label("", 16, Style.INK, Style.ui_font(700))
	_pause_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_line.custom_minimum_size = Vector2(440, 48)
	v.add_child(_pause_line)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _current and not (_current.get_script() == SCREENS["title"]):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	_pause.visible = paused
	_pause_line.text = ""
	if paused:
		(_pause.find_children("*", "Button", true, false)[0] as Button).grab_focus()


func _speak_to_manager() -> void:
	var lines: Array = content["pause_manager"]
	_pause_line.text = lines[mini(_manager_lines, lines.size() - 1)]
	_manager_lines += 1
	GameState.meta += 1
	Audio.play("blip_karen")


func _quit_to_title() -> void:
	_toggle_pause()
	goto("title")
