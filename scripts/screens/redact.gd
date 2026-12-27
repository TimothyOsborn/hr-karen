extends Control
## Chapter 3 mini-game, "Sensitivity Read": red-pen the classics against the clock. Click words
## to redact them; when time runs out Karen finishes the job herself, and redacts everything
## except "the". You can't lose: the canon always ends up as "the".

signal finished(next: String)

const PAGE := Rect2(300, 150, 920, 380)

var data: Dictionary
var g: Dictionary
var dialogue: Dialogue
var _flow: HFlowContainer
var _source: Label
var _counter: Label
var _timer_bar: ProgressBar
var _pop: Label
var _words: Array[Button] = []
var _redacted := 0
var _total_redacted := 0
var _active := false
var _time_left := 0.0
var _time_total := 1.0


func _init(content: Dictionary) -> void:
	data = content
	g = data["redact"]
	Style.full_rect(self)


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load(data["room"]["bg"])
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.5, 0.45, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := Style.label(g.get("title", "SENSITIVITY READ"), 34, Color.WHITE, Style.ui_font(900))
	title.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
	title.add_theme_constant_override("outline_size", 10)
	title.position = Vector2(40, 22)
	add_child(title)
	_counter = Style.label("", 22, Color.WHITE, Style.ui_font(900))
	_counter.position = Vector2(640, 30)
	_counter.size = Vector2(600, 30)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_counter)

	var page := PanelContainer.new()
	var sb := Style.panel(Style.PARCHMENT, 10, Style.SEPIA, 3)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	page.add_theme_stylebox_override("panel", sb)
	page.position = PAGE.position
	page.custom_minimum_size = PAGE.size
	add_child(page)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	page.add_child(v)
	_source = Style.label("", 18, Style.SEPIA, Style.serif_italic())
	v.add_child(_source)
	_flow = HFlowContainer.new()
	_flow.add_theme_constant_override("h_separation", 12)
	_flow.add_theme_constant_override("v_separation", 10)
	_flow.custom_minimum_size = Vector2(PAGE.size.x - 68, 0)
	v.add_child(_flow)

	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.position = Vector2(PAGE.position.x, 112)
	_timer_bar.size = Vector2(PAGE.size.x, 12)
	_timer_bar.max_value = 1.0
	_timer_bar.add_theme_stylebox_override("background", Style.panel(Color("ece4f7"), 6, Color.TRANSPARENT, 0, false))
	_timer_bar.add_theme_stylebox_override("fill", Style.panel(Style.BLOOD, 6, Color.TRANSPARENT, 0, false))
	add_child(_timer_bar)
	var hint := Style.label(g.get("hint", "Click words to redact them"), 18, Color.WHITE, Style.ui_font(800))
	hint.position = Vector2(PAGE.position.x, 78)
	add_child(hint)

	_pop = Style.label("", 24, Style.MINT, Style.ui_font(900))
	_pop.add_theme_color_override("font_outline_color", Style.INK)
	_pop.add_theme_constant_override("outline_size", 8)
	_pop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pop.position = Vector2(PAGE.position.x, PAGE.end.y + 14)
	_pop.size = Vector2(PAGE.size.x, 60)
	_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_pop)

	var karen := TextureRect.new()
	karen.texture = load("res://assets/art/karen.png")
	karen.position = Vector2(40, 300)
	karen.scale = Vector2(0.9, 0.9)
	karen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(karen)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_update_counter()
	_run.call_deferred()


static func _is_the(word: String) -> bool:
	return word.to_lower().strip_edges().rstrip(",.;:!?'\"").lstrip("'\"") == "the"


func _run() -> void:
	await get_tree().create_timer(0.3).timeout
	await dialogue.play(g["intro"])
	var passages: Array = g["passages"]
	for i in passages.size():
		await _play_passage(i)
	_timer_bar.hide()
	_source.text = g.get("final_source", "What remains of the Western canon:")
	for b in _words:
		b.queue_free()
	_words.clear()
	var the := Style.label("the", 64, Style.SEPIA, Style.serif_font(600))
	_flow.add_child(the)
	_pop.text = g.get("done", "The canon is now safe. It is also 'the'.")
	Audio.play("objection")
	GameState.trace("redact_done")
	await get_tree().create_timer(2.0).timeout
	await dialogue.play(g["outro"])
	GameState.apply(g["effects"])
	finished.emit("next")


func _play_passage(i: int) -> void:
	var p: Dictionary = g["passages"][i]
	for b in _words:
		b.queue_free()
	_words.clear()
	_redacted = 0
	_pop.text = ""
	_source.text = p["source"]
	for w in String(p["text"]).split(" ", false):
		var b := Button.new()
		b.text = w
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Style.serif_font(600))
		b.add_theme_font_size_override("font_size", 32)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, Style.INK)
		b.add_theme_color_override("font_hover_color", Style.BLOOD)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_redact.bind(b, true))
		_flow.add_child(b)
		_words.append(b)
	await get_tree().process_frame
	await get_tree().process_frame
	for j in _words.size():
		var r := _words[j].get_global_rect()
		GameState.trace("word %d %d %d %d" % [i, j, int(r.get_center().x), int(r.get_center().y)])
	_time_total = float(p.get("time", g.get("time", 12.0)))
	_time_left = _time_total
	_active = true
	GameState.trace("passage %d" % i)
	while _active:
		await get_tree().process_frame
	# Karen finishes the job: everything but "the".
	for b in _words:
		if not b.has_meta("redacted") and not _is_the(b.text):
			_redact(b, false)
			await get_tree().create_timer(0.05).timeout
	_pop.text = p.get("verdict", "")
	GameState.apply({"count": {"redactions": _redacted}, "belonging": _redacted})
	GameState.trace("passage_done %d" % i)
	await get_tree().create_timer(2.6).timeout


func _redact(b: Button, by_player: bool) -> void:
	if b.has_meta("redacted"):
		return
	if by_player and not _active:
		return
	b.set_meta("redacted", true)
	b.flat = false
	var bar := Style.panel(Style.INK, 3, Color.TRANSPARENT, 0, false)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, bar)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(state, Style.INK)
	b.disabled = true
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_redacted += 1
	_total_redacted += 1
	_update_counter()
	Audio.play("click", randf_range(0.8, 1.1), -8.0 if by_player else -14.0)
	if by_player and _words.all(func(w): return w.has_meta("redacted") or _is_the(w.text)):
		_active = false


func _update_counter() -> void:
	_counter.text = "Words redacted: %d" % _total_redacted


func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta
	_timer_bar.value = maxf(0.0, _time_left / _time_total)
	if _time_left <= 0.0:
		_active = false
