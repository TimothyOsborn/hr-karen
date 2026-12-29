extends Control
## Chapter 3 mini-game, "Sensitivity Read": red-pen the classics against the clock. Each passage
## comes with a mechanical Guideline (capitalised words, long words, negatives, syllables, then
## everything), so the targets are worked out from the text, not hand-tagged. Redacting a word the
## Guideline doesn't cover is a paperwork error. When time runs out (or the Guideline is satisfied)
## Karen finishes the job herself and redacts everything except "the", which is always safe.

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
var _rule: Label
var _spec: Dictionary = {}
var _hits := 0
var _errors := 0
var _target_total := 0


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
	_rule = Style.label(g.get("hint", "Click words to redact them"), 20, Color("fff176"), Style.ui_font(900))
	_rule.add_theme_color_override("font_outline_color", Style.INK)
	_rule.add_theme_constant_override("outline_size", 6)
	_rule.position = Vector2(PAGE.position.x, 76)
	add_child(_rule)

	_pop = Style.label("", 24, Style.MINT, Style.ui_font(900))
	_pop.add_theme_color_override("font_outline_color", Style.INK)
	_pop.add_theme_constant_override("outline_size", 8)
	_pop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pop.position = Vector2(PAGE.position.x, PAGE.end.y + 14)
	_pop.size = Vector2(PAGE.size.x, 60)
	_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_pop)

	var karen := TextureRect.new()
	karen.texture = Style.karen_tex("filming")
	karen.position = Vector2(36, 342)
	karen.scale = Vector2(0.8, 0.8)
	karen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(karen)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_update_counter()
	_run.call_deferred()


static func _bare(word: String) -> String:
	return word.to_lower().strip_edges().rstrip(",.;:!?'\"").lstrip("'\"")


static func _is_the(word: String) -> bool:
	return _bare(word) == "the"


func _is_target(b: Button) -> bool:
	return matches(_spec, b.text)


## Whether a Guideline covers a word. Rule types: caps, min_len (n), list (words), syllables
## (more than one), all_but_the.
static func matches(rule: Dictionary, word: String) -> bool:
	var bare := _bare(word)
	if bare == "the" or bare == "":
		return false
	match rule.get("type", ""):
		"caps":
			var w := word.strip_edges().lstrip("'\"")
			return w.length() > 0 and w[0] != w[0].to_lower()
		"min_len":
			return bare.length() >= int(rule["n"])
		"list":
			return bare in rule["words"]
		"syllables":
			return syllables(bare) > 1
		"all_but_the":
			return true
	return false


## Vowel groups, less a silent final "e"; good enough for a Guideline written by Karen.
static func syllables(word: String) -> int:
	var groups := 0
	var prev := false
	for ch in word:
		var v := ch in "aeiouy"
		if v and not prev:
			groups += 1
		prev = v
	if groups > 1 and word.ends_with("e") and not word.ends_with("le"):
		groups -= 1
	return maxi(1, groups)


func _run() -> void:
	await get_tree().create_timer(0.3).timeout
	await dialogue.play(g["intro"])
	var passages: Array = g["passages"]
	for i in passages.size():
		await _play_passage(i)
	_timer_bar.hide()
	GameState.record_score("minigame", (_hits - _errors * 0.5) * 100.0 / maxf(1.0, _target_total))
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
	_spec = p["rule"]
	_rule.text = "GUIDELINE: " + _spec["label"]
	for w in String(p["text"]).split(" ", false):
		var b := Button.new()
		b.text = w
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_override("font", Style.serif_font(600))
		b.add_theme_font_size_override("font_size", 32)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, Style.INK)
		b.add_theme_color_override("font_hover_color", Style.BLOOD)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(_redact.bind(b, true))
		_flow.add_child(b)
		_words.append(b)
		if _is_target(b):
			_target_total += 1
	await get_tree().process_frame
	await get_tree().process_frame
	_focus_word(0)
	for j in _words.size():
		var r := _words[j].get_global_rect()
		GameState.trace("word %d %d %d %d" % [i, j, int(r.get_center().x), int(r.get_center().y)])
	_time_total = float(p.get("time", g.get("time", 12.0))) * GameState.timer_scale()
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
	_pop.add_theme_color_override("font_color", Style.MINT)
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
	if not by_player:
		Audio.play("click", randf_range(0.8, 1.1), -14.0)
		return
	if _is_target(b):
		_hits += 1
		Audio.play("click", randf_range(0.8, 1.1), -8.0)
		_pop.add_theme_color_override("font_color", Style.MINT)
		_pop.text = "Redacted per Guideline."
	else:
		_errors += 1
		bar.bg_color = Style.BLOOD
		Audio.play("buzzer", 1.5, -12.0)
		_pop.add_theme_color_override("font_color", Style.PEACH)
		_pop.text = "'%s' isn't in the Guideline. Karen has to fill in a form about that." % _bare(b.text)
	if _words.all(func(w): return w.has_meta("redacted") or not _is_target(w)):
		_active = false


func _update_counter() -> void:
	_counter.text = "Words redacted: %d" % _total_redacted


func _focus_word(i: int) -> void:
	if _words.is_empty():
		return
	i = clampi(i, 0, _words.size() - 1)
	_words[i].grab_focus()


func _focused_index() -> int:
	var owner := get_viewport().gui_get_focus_owner()
	return _words.find(owner)


## D-pad / arrows: left and right walk words, up and down walk lines. A redacts. Start submits.
func _input(event: InputEvent) -> void:
	if not _active or _words.is_empty():
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_active = false
		get_viewport().set_input_as_handled()
		return
	var idx := _focused_index()
	if idx < 0:
		idx = 0
	if event.is_action_pressed("ui_left"):
		_focus_word(idx - 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_focus_word(idx + 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_focus_word(_word_on_line(idx, -1))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_focus_word(_word_on_line(idx, 1))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A):
		_redact(_words[idx], true)
		get_viewport().set_input_as_handled()
		_focus_next_open(idx)


func _word_on_line(idx: int, step: int) -> int:
	var y := _words[idx].get_global_rect().get_center().y
	var x := _words[idx].get_global_rect().get_center().x
	var best := idx
	var best_dx := INF
	for i in _words.size():
		var c := _words[i].get_global_rect().get_center()
		if step < 0 and c.y >= y - 8.0:
			continue
		if step > 0 and c.y <= y + 8.0:
			continue
		var dx := absf(c.x - x)
		if dx < best_dx:
			best_dx = dx
			best = i
	return best


func _focus_next_open(from: int) -> void:
	for i in range(from + 1, _words.size()):
		if not _words[i].has_meta("redacted"):
			_focus_word(i)
			return
	for i in _words.size():
		if not _words[i].has_meta("redacted"):
			_focus_word(i)
			return


func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta
	_timer_bar.value = maxf(0.0, _time_left / _time_total)
	if _time_left <= 0.0:
		_active = false
