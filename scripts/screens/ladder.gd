extends Control
## Micro mini-game: the Escalation Ladder. Hit the arrow prompts (arrow keys, WASD, the d-pad or
## the on-screen pads) to fill Karen's Outrage before each person's Patience runs out. A wrong
## arrow costs Outrage. Running out puts Karen on hold and retries the rung; it can't be failed.

signal finished(next: String)

const OUTRAGE_DECAY := 0.04
const DIRS := ["left", "down", "up", "right"]
const DIR_KEYS := [[KEY_LEFT, KEY_A], [KEY_DOWN, KEY_S], [KEY_UP, KEY_W], [KEY_RIGHT, KEY_D]]
const DIR_PADS := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT]
const SHOUTS := ["MANAGER!", "UNACCEPTABLE!", "I KNOW PEOPLE!", "REFUND!", "LAWYER!", "LISTEN!", "SUPERVISOR!", "NOT OKAY!"]
const LADDER_X := 210.0
const BOTTOM_Y := 600.0
const TOP_Y := 140.0

var data: Dictionary
var rungs: Array
var dialogue: Dialogue
var _index := 0
var _outrage := 0.0
var _patience := 1.0
var _state := "intro"  # intro, calling, hold, done
var _holds := 0
var _karen_icon: Sprite2D
var _canvas: Control
var _caller_name: Label
var _caller_title: Label
var _bark: Label
var _outrage_bar: ProgressBar
var _patience_bar: ProgressBar
var _status: Label
var _skip: Button
var _panel: PanelContainer
var _prompts: Array = []
var _prompt_row: HBoxContainer
var _need := 6
var _wrong := 0
var _rng := RandomNumberGenerator.new()


func _init(content: Dictionary) -> void:
	data = content
	rungs = data["ladder"]["rungs"]
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var sky := Gradient.new()
	sky.colors = PackedColorArray([Color("9cc4ee"), Color("5a5a9c"), Color("2a2140")])
	sky.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = sky
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	var bg := TextureRect.new()
	bg.texture = tex
	Style.full_rect(bg)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_canvas = Control.new()
	Style.full_rect(_canvas)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_ladder)
	add_child(_canvas)
	_karen_icon = Sprite2D.new()
	_karen_icon.texture = load("res://assets/art/karen.png")
	_karen_icon.scale = Vector2(0.3, 0.3)
	_karen_icon.position = Vector2(LADDER_X, _rung_y(0) - 60)
	add_child(_karen_icon)

	var title := Style.label("THE ESCALATION LADDER", 34, Color.WHITE, Style.ui_font(900))
	title.position = Vector2(560, 40)
	add_child(title)
	title.add_theme_color_override("font_outline_color", Style.INK)
	title.add_theme_constant_override("outline_size", 10)
	var how := Style.label("Hit the ARROWS (or WASD / click the pads) to escalate before they hang up!", 18, Color.WHITE, Style.ui_font(800))
	how.add_theme_color_override("font_outline_color", Style.INK)
	how.add_theme_constant_override("outline_size", 7)
	how.position = Vector2(560, 88)
	add_child(how)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Style.panel(Color(1, 1, 1, 0.95), 22, Style.LILAC, 3))
	_panel.position = Vector2(560, 140)
	_panel.custom_minimum_size = Vector2(640, 300)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	v.add_child(Style.label("NOW CALLING", 14, Color(0.5, 0.45, 0.65), Style.ui_font(900)))
	_caller_name = Style.label("", 34, Style.INK, Style.ui_font(900))
	v.add_child(_caller_name)
	_caller_title = Style.label("", 18, Style.LILAC_DARK, Style.ui_font(700))
	v.add_child(_caller_title)
	_bark = Style.label("", 20, Style.INK, Style.serif_font(600))
	_bark.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bark.custom_minimum_size = Vector2(600, 56)
	v.add_child(_bark)
	v.add_child(Style.label("THEIR PATIENCE", 14, Style.BLOOD, Style.ui_font(900)))
	_patience_bar = _bar(Color("e46f6f"))
	v.add_child(_patience_bar)
	v.add_child(Style.label("KAREN'S OUTRAGE", 14, Style.LILAC_DARK, Style.ui_font(900)))
	_outrage_bar = _bar(Style.LILAC_DARK)
	v.add_child(_outrage_bar)
	_prompt_row = HBoxContainer.new()
	_prompt_row.add_theme_constant_override("separation", 14)
	_prompt_row.position = Vector2(560, 470)
	add_child(_prompt_row)
	_rng.seed = 7

	_status = Style.label("", 28, Color("fff176"), Style.ui_font(900))
	_status.position = Vector2(860, 462)
	_status.size = Vector2(400, 80)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_status)
	_skip = Style.button("Skip (Karen will claim credit anyway)", 16, Color("6b6b80"))
	_skip.position = Vector2(560, 600)
	_skip.hide()
	_skip.pressed.connect(_finish)
	add_child(_skip)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_begin_rung()


func _bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0
	b.custom_minimum_size = Vector2(600, 22)
	var bg := Style.panel(Color("ece4f7"), 8, Color.TRANSPARENT, 0, false)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	var fill := Style.panel(color, 8, Color.TRANSPARENT, 0, false)
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	return b


func _rung_y(i: int) -> float:
	return BOTTOM_Y - (BOTTOM_Y - TOP_Y) * i / float(rungs.size() - 1)


func _draw_ladder() -> void:
	for cx in [Vector2(120, 92), Vector2(180, 70), Vector2(250, 82), Vector2(160, 104), Vector2(220, 106)]:
		_canvas.draw_circle(cx, 34, Color(1, 1, 1, 0.9))
	_canvas.draw_line(Vector2(LADDER_X - 50, BOTTOM_Y + 60), Vector2(LADDER_X - 50, TOP_Y - 20), Color("c9a46c"), 10)
	_canvas.draw_line(Vector2(LADDER_X + 50, BOTTOM_Y + 60), Vector2(LADDER_X + 50, TOP_Y - 20), Color("c9a46c"), 10)
	var font := Style.ui_font(800)
	for i in rungs.size():
		var y := _rung_y(i)
		var col := Style.MINT if i < _index else (Color("fff176") if i == _index else Color("c9a46c"))
		_canvas.draw_line(Vector2(LADDER_X - 50, y), Vector2(LADDER_X + 50, y), col, 8)
		_canvas.draw_string(font, Vector2(LADDER_X + 70, y + 6), rungs[i]["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)


func _begin_rung() -> void:
	var r: Dictionary = rungs[_index]
	_caller_name.text = r["name"]
	_caller_title.text = r["title"]
	_bark.text = "\"%s\"" % r["bark"]
	_outrage = 0.0
	_patience = 1.0
	_need = 5 + _index
	_prompts = []
	for i in _need:
		_prompts.append(_rng.randi_range(0, 3))
	_render_prompts()
	_status.text = "RING RING..."
	Audio.play("ring", 1.0 + _index * 0.05, -4.0)
	_canvas.queue_redraw()
	_state = "calling"
	GameState.trace("prompt %d" % _prompts[0])


## The next arrows to hit: the first one large and lit, the following ones smaller.
func _render_prompts() -> void:
	for c in _prompt_row.get_children():
		c.queue_free()
	for i in mini(4, _prompts.size()):
		var dir: int = _prompts[i]
		var size := 78.0 if i == 0 else 52.0
		var tile := Panel.new()
		tile.custom_minimum_size = Vector2(size, size)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile.add_theme_stylebox_override("panel", Style.panel(Color("fff176") if i == 0 else Color(1, 1, 1, 0.5), 14, Color.WHITE, 3))
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.draw.connect(func(): _draw_arrow(tile, dir, size))
		_prompt_row.add_child(tile)


static func _draw_arrow(c: Control, dir: int, size: float) -> void:
	var m := size / 2.0
	var r := size * 0.3
	var pts := PackedVector2Array([Vector2(-r, -r * 0.9), Vector2(r, 0), Vector2(-r, r * 0.9)])
	var angle: float = [PI, PI / 2.0, -PI / 2.0, 0.0][dir]
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(m, m) + p.rotated(angle))
	c.draw_colored_polygon(out, Style.INK)


func _press(dir: int) -> void:
	get_viewport().set_input_as_handled()
	if _prompts.is_empty():
		return
	if dir == _prompts[0]:
		_prompts.pop_front()
		_outrage = minf(1.0, _outrage + 1.0 / _need)
		Audio.play("blip_karen", 1.0 + 0.08 * (_need - _prompts.size()), -8.0)
		_karen_icon.scale = Vector2(0.34, 0.34)
		_status.text = SHOUTS[_rng.randi_range(0, SHOUTS.size() - 1)]
		if _prompts.is_empty():
			_outrage = 1.0
			_outrage_bar.value = 1.0
			_escalated()
			return
		GameState.trace("prompt %d" % _prompts[0])
	else:
		_wrong += 1
		_outrage = maxf(0.0, _outrage - 1.0 / _need)
		_prompts.push_front(_rng.randi_range(0, 3))
		_status.text = "WRONG BUTTON. Karen calls back."
		Audio.play("buzzer", 1.4, -10.0)
		GameState.trace("prompt %d" % _prompts[0])
	_render_prompts()


func _input(event: InputEvent) -> void:
	if _state != "calling":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		for d in DIR_KEYS.size():
			if event.keycode in DIR_KEYS[d] or event.physical_keycode in DIR_KEYS[d]:
				_press(d)
				return
	elif event is InputEventJoypadButton and event.pressed:
		var d := DIR_PADS.find(event.button_index)
		if d >= 0:
			_press(d)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _prompt_row.get_child_count() > 0 and _prompt_row.get_child(0).get_global_rect().has_point(event.position):
			_press(_prompts[0])


func _process(delta: float) -> void:
	_karen_icon.scale = _karen_icon.scale.move_toward(Vector2(0.3, 0.3), delta)
	if _state != "calling":
		return
	var r: Dictionary = rungs[_index]
	_patience -= delta / (float(r["patience"]) * GameState.timer_scale())
	_outrage = maxf(0.0, _outrage - OUTRAGE_DECAY * delta)
	_patience_bar.value = _patience
	_outrage_bar.value = _outrage
	if _outrage >= 1.0:
		_escalated()
	elif _patience <= 0.0:
		_on_hold()


func _escalated() -> void:
	_state = "climbing"
	_status.text = "ESCALATED!"
	Audio.play("impact", 1.0 + _index * 0.08, -4.0)
	_index += 1
	if _index >= rungs.size():
		_finish()
		return
	var t := create_tween()
	t.tween_property(_karen_icon, "position:y", _rung_y(_index) - 60, 0.4).set_trans(Tween.TRANS_BACK)
	await t.finished
	_begin_rung()


func _on_hold() -> void:
	_state = "hold"
	_holds += 1
	_status.text = "...You have been placed on hold."
	Audio.play("sad_trombone", 1.0, -10.0)
	if _holds >= 1:
		_skip.show()
	await get_tree().create_timer(1.6).timeout
	if _state == "hold":
		_begin_rung()


func _finish() -> void:
	if _state == "done":
		return
	_state = "done"
	GameState.record_score("minigame", 100.0 - _holds * 20.0 - _wrong * 8.0)
	GameState.trace("ladder_done")
	_skip.hide()
	_index = rungs.size()
	_canvas.queue_redraw()
	var t := create_tween()
	t.tween_property(_karen_icon, "position:y", TOP_Y - 70, 0.6).set_trans(Tween.TRANS_BACK)
	_status.text = "HEAD OF ESCALATIONS REACHED"
	_panel.hide()
	_prompt_row.hide()
	_status.position = Vector2(450, 200)
	_status.size.x = 780
	await t.finished
	await _heaven()
	GameState.set_flag("ladder_done")
	GameState.apply({"pillar": "LEX", "decline": 0.1, "belonging": 40, "headline": "WOMAN REACHES 'HEAD OF ESCALATIONS'; HEAVEN ISSUES STATEMENT"})
	await dialogue.play(data["ladder"]["outro"])
	finished.emit("next")


## The payoff: a white flash, a synthesised choir, and Heaven's certificate dropping from above.
func _heaven() -> void:
	var flash := ColorRect.new()
	Style.full_rect(flash)
	flash.color = Color(1, 1, 1, 0.95)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	Audio.play("choir", 1.0, -2.0)
	create_tween().tween_property(flash, "color:a", 0.0, 0.9)
	var cert := PanelContainer.new()
	var sb := Style.panel(Color("fff4c2"), 12, Color("d4a017"), 6)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 16
	sb.content_margin_bottom = 18
	cert.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	cert.add_child(v)
	for line in [["CERTIFICATE OF ESCALATION", 30], ["awarded to KAREN", 20], ["for reaching the Head of Escalations in one phone call", 16], ["(please stop calling)", 14]]:
		var l := Style.label(line[0], line[1], Color("7a5a00"), Style.serif_font(700))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	add_child(cert)
	cert.reset_size()
	cert.position = Vector2(860 - cert.size.x / 2.0, -260)
	cert.rotation_degrees = -4
	GameState.trace("heaven")
	var drop := create_tween()
	drop.tween_property(cert, "position:y", 300.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	await drop.finished
	await get_tree().create_timer(0.8 if not Dialogue.skipping() else 0.2).timeout
