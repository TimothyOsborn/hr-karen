extends Control
## Chapter 1 mini-game, "Rename Everything": type Karen's new name for each street sign before
## the timer runs out. Each typo costs time. Names get longer; the last one cannot be typed in
## time, which is the joke. A missed sign is left blank, and Karen counts that as a win too.
## On a controller (Steam Deck) the next letter is one of four on the face buttons, the rest decoys;
## spaces and punctuation fill themselves in.

signal finished(next: String)

var data: Dictionary
var g: Dictionary
var dialogue: Dialogue
var _sign: PanelContainer
var _old: Label
var _target: RichTextLabel
var _timer_bar: ProgressBar
var _counter: Label
var _score: Label
var _pop: Label
var _index := -1
var _typed := 0
var _time_left := 0.0
var _time_total := 1.0
var _active := false
var _renamed := 0
var _typos := 0
var _sign_start := 0

const TYPO_COST := 1.0
## Picking a letter among four is slower than typing it, so a pad gets more time and a softer typo.
const PAD_TIME := 1.7
const PAD_TYPO_COST := 0.5
## Face-button diamond cells in a 3x3 grid: A bottom, B right, X left, Y top.
const PAD_CELLS := [7, 5, 3, 1]
const PAD_BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]
const PAD_NAMES := ["A", "B", "X", "Y"]

var _pad := false
var _choices: Array = []
var _choice_row: GridContainer


func _init(content: Dictionary) -> void:
	data = content
	g = data["rename_game"]
	Style.full_rect(self)


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load(data["room"]["bg"])
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.5, 0.45, 0.6)
	add_child(bg)
	var title := Style.label("RENAME EVERYTHING", 34, Color.WHITE, Style.ui_font(900))
	title.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
	title.add_theme_constant_override("outline_size", 10)
	title.position = Vector2(40, 22)
	add_child(title)
	_counter = Style.label("", 20, Color.WHITE, Style.ui_font(800))
	_counter.position = Vector2(44, 74)
	add_child(_counter)
	_score = Style.label("", 20, Color.WHITE, Style.ui_font(800))
	_score.position = Vector2(540, 30)
	_score.size = Vector2(700, 30)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_score)

	var pole := ColorRect.new()
	pole.color = Color("8a7fa8")
	pole.position = Vector2(630, 250)
	pole.size = Vector2(20, 470)
	add_child(pole)
	_sign = PanelContainer.new()
	var sb := Style.panel(Color("2e7d4f"), 12, Color.WHITE, 6)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_sign.add_theme_stylebox_override("panel", sb)
	_sign.position = Vector2(240, 140)
	_sign.custom_minimum_size = Vector2(800, 110)
	_sign.pivot_offset = Vector2(400, 0)
	add_child(_sign)
	_old = Style.label("", 46, Color.WHITE, Style.ui_font(900))
	_old.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_old.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_old.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_old.custom_minimum_size = Vector2(740, 90)
	_sign.add_child(_old)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.panel(Color(1, 1, 1, 0.95), 18, Style.LILAC, 3))
	panel.position = Vector2(330, 300)
	panel.custom_minimum_size = Vector2(880, 0)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(Style.label("Karen's new name (just type it):", 18, Style.LILAC_DARK, Style.ui_font(900)))
	_target = RichTextLabel.new()
	_target.bbcode_enabled = true
	_target.fit_content = true
	_target.scroll_active = false
	_target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_target.custom_minimum_size = Vector2(840, 0)
	_target.add_theme_font_override("normal_font", Style.ui_font(800))
	_target.add_theme_font_size_override("normal_font_size", 32)
	_target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_target)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0, 16)
	_timer_bar.max_value = 1.0
	_timer_bar.add_theme_stylebox_override("background", Style.panel(Color("ece4f7"), 8, Color.TRANSPARENT, 0, false))
	_timer_bar.add_theme_stylebox_override("fill", Style.panel(Style.PEACH, 8, Color.TRANSPARENT, 0, false))
	v.add_child(_timer_bar)
	_choice_row = GridContainer.new()
	_choice_row.columns = 3
	_choice_row.add_theme_constant_override("h_separation", 6)
	_choice_row.add_theme_constant_override("v_separation", 4)
	_choice_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_choice_row.hide()
	v.add_child(_choice_row)
	panel.hide()
	_target.set_meta("panel", panel)

	_pop = Style.label("", 26, Style.MINT, Style.ui_font(900))
	_pop.add_theme_color_override("font_outline_color", Style.INK)
	_pop.add_theme_constant_override("outline_size", 8)
	_pop.position = Vector2(0, 470)
	_pop.size = Vector2(1280, 40)
	_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_pop)

	var karen := TextureRect.new()
	karen.texture = Style.karen_tex("filming")
	karen.position = Vector2(20, 363)
	karen.scale = Vector2(0.85, 0.85)
	add_child(karen)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_update_score()
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(0.3).timeout
	await dialogue.play(g["intro"])
	_target.get_meta("panel").show()
	var signs: Array = g["signs"]
	for i in signs.size():
		await _play_sign(i)
		await get_tree().create_timer(0.9).timeout
	_target.get_meta("panel").hide()
	_pop.text = ""
	var doable: int = g["signs"].filter(func(x): return not x.has("timeout")).size()
	GameState.record_score("minigame", _renamed * 100.0 / maxf(1.0, doable) - _typos * 3.0)
	await dialogue.play(g["outro"])
	GameState.apply(g["effects"])
	finished.emit("next")


func _play_sign(i: int) -> void:
	var s: Dictionary = g["signs"][i]
	_index = i
	_typed = 0
	_counter.text = "Sign %d / %d" % [i + 1, g["signs"].size()]
	_old.text = s["old"]
	_old.add_theme_font_size_override("font_size", 46)
	_sign.rotation = 0.0
	_pop.text = ""
	_time_total = float(s["time"]) * (GameState.timer_scale() if i < g["signs"].size() - 1 else 1.0)
	_time_left = _time_total
	_render()
	Audio.play("ring", 1.4, -10.0)
	_sign_start = Time.get_ticks_msec()
	_pad = _pad or not Input.get_connected_joypads().is_empty()
	_active = true
	if _pad:
		_pad_time()
		_roll()
	GameState.trace("typing %d" % i)
	while _active:
		await get_tree().process_frame
	_choice_row.hide()
	var done := _typed >= String(s["new"]).length()
	if done:
		_renamed += 1
		GameState.apply(g["per_sign"])
		_pop.add_theme_color_override("font_color", Style.MINT)
		_old.text = s["new"]
		_old.add_theme_font_size_override("font_size", 46 if s["new"].length() < 26 else 32)
		var minutes := (Time.get_ticks_msec() - _sign_start) / 60000.0
		_pop.text = "%s   (%d WPM)" % [s.get("pop", "+ Renamed!"), roundi(String(s["new"]).length() / 5.0 / maxf(minutes, 0.001))]
		Audio.play("impact")
	else:
		_old.text = ""
		_pop.add_theme_color_override("font_color", Style.PEACH)
		_pop.text = s.get("timeout", "Time! The sign is now blank. Karen calls it 'a clean slate'.")
		Audio.play("sad_trombone", 1.0, -10.0)
		var t := create_tween()
		t.tween_property(_sign, "rotation", 0.08, 0.15)
		t.tween_property(_sign, "rotation", 0.0, 0.3)
	_update_score()
	GameState.trace("sign_done %d" % i)


func _render() -> void:
	var target: String = g["signs"][_index]["new"]
	var done := target.substr(0, _typed)
	var rest := target.substr(_typed)
	_target.text = "[color=#2f8f78]%s[/color][color=#6d4fa8][u]%s[/u][/color][color=#9a90b5]%s[/color]" % [done, rest.substr(0, 1), rest.substr(1)]


func _update_score() -> void:
	_score.text = "Streets renamed: %d   ·   Ambulances lost: %d" % [_renamed, _renamed * 3]


func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta
	_timer_bar.value = maxf(0.0, _time_left / _time_total)
	if _time_left <= 0.0:
		_active = false


func _unhandled_input(event: InputEvent) -> void:
	if not _active or not event.is_pressed():
		return
	var got := ""
	if event is InputEventJoypadButton and event.button_index in PAD_BUTTONS:
		if not _pad:
			_pad = true
			_pad_time()
			_roll()
			return
		got = _choices[PAD_BUTTONS.find(event.button_index)]
	elif event is InputEventKey and event.unicode != 0:
		got = String.chr(event.unicode)
	else:
		return
	get_viewport().set_input_as_handled()
	var target: String = g["signs"][_index]["new"]
	var want := target.substr(_typed, 1)
	if got.to_lower() == want.to_lower():
		_typed += 1
		Audio.play("blip_karen", randf_range(1.2, 1.4), -12.0)
		_render()
		if _typed >= target.length():
			_active = false
		elif _pad:
			_roll()
	else:
		GameState.trace("typo %d %s %s" % [_index, want, got])
		_typos += 1
		var cost := PAD_TYPO_COST if _pad else TYPO_COST
		_time_left -= cost
		_pop.add_theme_color_override("font_color", Style.PEACH)
		_pop.text = "TYPO! -%.1fs" % cost
		Audio.play("buzzer", 1.6, -14.0)
		var t := create_tween()
		t.tween_property(_target, "position:x", _target.position.x + 6, 0.04)
		t.tween_property(_target, "position:x", _target.position.x, 0.04)


## The last sign stays impossible on purpose, so it gets no pad allowance.
func _pad_time() -> void:
	if _index >= g["signs"].size() - 1 or _time_total > float(g["signs"][_index]["time"]) * GameState.timer_scale() * 1.01:
		return
	_time_total *= PAD_TIME
	_time_left *= PAD_TIME


## Controller mode: skip what isn't a letter, then deal the right letter and three decoys.
func _roll() -> void:
	var target: String = g["signs"][_index]["new"]
	while _typed < target.length() and target.substr(_typed, 1).to_lower() == target.substr(_typed, 1).to_upper():
		_typed += 1
	_render()
	if _typed >= target.length():
		_active = false
		_choice_row.hide()
		return
	var want := target.substr(_typed, 1).to_lower()
	var pool := []
	for c in "abcdefghijklmnopqrstuvwxyz":
		if c != want:
			pool.append(c)
	pool.shuffle()
	_choices = [want] + pool.slice(0, 3)
	_choices.shuffle()
	for c in _choice_row.get_children():
		c.queue_free()
	for cell in 9:
		var i := PAD_CELLS.find(cell)
		if i < 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(96, 34)
			_choice_row.add_child(gap)
			continue
		var l := Style.label("%s  %s" % [PAD_NAMES[i], _choices[i].to_upper()], 22, Style.INK, Style.ui_font(900))
		l.add_theme_stylebox_override("normal", Style.panel(Color("ece4f7"), 10, Style.LILAC, 2, false))
		l.custom_minimum_size = Vector2(96, 34)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_choice_row.add_child(l)
	_choice_row.show()
