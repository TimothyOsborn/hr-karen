class_name SettingsPanel
extends Control
## Settings overlay, shared by the title screen and the Wellness Break: volumes, fullscreen, text
## speed, Relaxed Timers and the streamer's name. Every change is saved straight away.

signal closed

const SPEEDS := [[0.5, "Slow"], [1.0, "Normal"], [2.0, "Fast"]]

var _speed: Button
var _relaxed: Button
var _full: Button


func _init() -> void:
	Style.full_rect(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 95


func _ready() -> void:
	var dim := ColorRect.new()
	Style.full_rect(dim)
	dim.color = Color(0.1, 0.07, 0.15, 0.6)
	add_child(dim)
	var panel := PanelContainer.new()
	var sb := Style.panel(Color("fbf8ff"), 24, Style.LILAC, 4)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 18
	sb.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(370, 90)
	panel.custom_minimum_size = Vector2(540, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Style.label("SETTINGS", 32, Style.LILAC_DARK, Style.ui_font(900))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(_slider_row("Music", "music"))
	v.add_child(_slider_row("Sound effects", "sfx"))
	v.add_child(_slider_row("Rhythm offset", "audio_offset", -250.0, 250.0, 10.0))
	_full = Style.button("", 18, Style.LILAC)
	_full.pressed.connect(func():
		GameState.set_setting("fullscreen", not _is_fullscreen())
		_refresh())
	v.add_child(_full)
	_speed = Style.button("", 18, Style.LILAC)
	_speed.pressed.connect(_cycle_speed)
	v.add_child(_speed)
	_relaxed = Style.button("", 18, Style.LILAC)
	_relaxed.pressed.connect(func():
		GameState.set_setting("relaxed", not GameState.settings["relaxed"])
		_refresh())
	v.add_child(_relaxed)
	var note := Style.label("Relaxed Timers: every timer is 1.5x longer. Grades are marked RELAXED and don't count as personal bests. Rhythm offset: raise it if Pile-On feels early on wireless headphones.", 13, Color("5a4a6a"), Style.ui_font(700))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(480, 0)
	v.add_child(note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Style.label("Streamer name", 17, Style.INK, Style.ui_font(800))
	lbl.custom_minimum_size = Vector2(150, 0)
	row.add_child(lbl)
	var name := LineEdit.new()
	name.text = GameState.settings["streamer"]
	name.placeholder_text = "Karen will call you \"you\""
	name.max_length = 16
	name.custom_minimum_size = Vector2(320, 36)
	name.add_theme_font_override("font", Style.ui_font(700))
	name.add_theme_font_size_override("font_size", 17)
	name.text_changed.connect(func(t: String):
		var clean := ""
		for ch in t:
			if ch.is_valid_identifier() or ch.is_valid_int() or ch == " ":
				clean += ch
		if clean != t:
			name.text = clean
			name.caret_column = clean.length()
		GameState.set_setting("streamer", clean.strip_edges()))
	row.add_child(name)
	v.add_child(row)
	var snote := Style.label("Streamer name also turns on a CHAT DECIDES countdown at every choice.", 13, Color("5a4a6a"), Style.ui_font(700))
	snote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	snote.custom_minimum_size = Vector2(480, 0)
	v.add_child(snote)
	var keys := Style.label("Controls: left-click use · right-click look · Space or Enter to continue · Tab for the Reality Lens · Esc to pause · on a controller, Rename Everything deals letters to the face buttons", 13, Style.INK, Style.ui_font(800))
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keys.custom_minimum_size = Vector2(480, 0)
	v.add_child(keys)
	var close := Style.button("Done", 20, Style.LILAC_DARK)
	close.pressed.connect(func():
		closed.emit()
		queue_free())
	v.add_child(close)
	_refresh()
	close.grab_focus.call_deferred()


func _slider_row(text: String, key: String, lo := 0.0, hi := 1.0, step := 0.05) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Style.label(text, 17, Style.INK, Style.ui_font(800))
	lbl.custom_minimum_size = Vector2(150, 0)
	row.add_child(lbl)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = GameState.settings[key]
	s.custom_minimum_size = Vector2(320, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track := Style.panel(Color("ece4f7"), 6, Color.TRANSPARENT, 0, false)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", Style.panel(Style.LILAC_DARK, 6, Color.TRANSPARENT, 0, false))
	s.add_theme_stylebox_override("grabber_area_highlight", Style.panel(Style.LILAC, 6, Color.TRANSPARENT, 0, false))
	var ms: Label = null
	if hi > 1.0:
		s.custom_minimum_size.x = 240
		ms = Style.label("%+d ms" % int(s.value), 15, Style.INK, Style.ui_font(800))
		ms.custom_minimum_size = Vector2(70, 0)
		ms.tooltip_text = "Raise it if Pile-On notes feel early (wireless headphones)."
	s.value_changed.connect(func(val: float):
		GameState.set_setting(key, val)
		if ms:
			ms.text = "%+d ms" % int(val)
		if key == "sfx":
			Audio.play("click"))
	row.add_child(s)
	if ms:
		row.add_child(ms)
	return row


func _cycle_speed() -> void:
	var cur: float = GameState.settings["text_speed"]
	var i := 0
	for n in SPEEDS.size():
		if is_equal_approx(SPEEDS[n][0], cur):
			i = n
	GameState.set_setting("text_speed", SPEEDS[(i + 1) % SPEEDS.size()][0])
	_refresh()


## The window can be fullscreen from the command line or the OS without the setting knowing.
func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


func _refresh() -> void:
	var label := "Normal"
	for s in SPEEDS:
		if is_equal_approx(s[0], GameState.settings["text_speed"]):
			label = s[1]
	_speed.text = "Text speed: %s" % label
	_full.text = "Fullscreen: %s" % ("On" if _is_fullscreen() else "Off")
	_relaxed.text = "Relaxed Timers: %s" % ("On" if GameState.settings["relaxed"] else "Off")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		closed.emit()
		queue_free()
