extends Control
## Micro mini-game: the Escalation Ladder. Mash to fill Karen's Outrage before each person's
## Patience runs out. Running out puts Karen on hold and retries the rung; it can't be failed.

signal finished(next: String)

const OUTRAGE_PER_PRESS := 0.1
const OUTRAGE_DECAY := 0.1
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


func _init(content: Dictionary) -> void:
	data = content
	rungs = data["ladder"]["rungs"]
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var bg := ColorRect.new()
	Style.full_rect(bg)
	bg.color = Color("2a2140")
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
	var how := Style.label("MASH  [SPACE] / CLICK / (A)  to escalate before they hang up!", 18, Style.MINT, Style.ui_font(800))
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

	_status = Style.label("", 28, Color("fff176"), Style.ui_font(900))
	_status.position = Vector2(560, 492)
	add_child(_status)
	_skip = Style.button("Skip (Karen will claim credit anyway)", 16, Color("6b6b80"))
	_skip.position = Vector2(560, 560)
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
	_status.text = "RING RING..."
	Audio.play("ring", 1.0 + _index * 0.05, -4.0)
	_canvas.queue_redraw()
	_state = "calling"


func _input(event: InputEvent) -> void:
	if _state != "calling":
		return
	var mash := event.is_action_pressed("advance")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		mash = not _skip.get_global_rect().has_point(event.position)
	if mash:
		_outrage += OUTRAGE_PER_PRESS
		Audio.play("blip_karen", randf_range(1.1, 1.5), -10.0)
		_karen_icon.scale = Vector2(0.33, 0.33)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_karen_icon.scale = _karen_icon.scale.move_toward(Vector2(0.3, 0.3), delta)
	if _state != "calling":
		return
	var r: Dictionary = rungs[_index]
	_patience -= delta / float(r["patience"])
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
	GameState.trace("ladder_done")
	_skip.hide()
	_index = rungs.size()
	_canvas.queue_redraw()
	var t := create_tween()
	t.tween_property(_karen_icon, "position:y", TOP_Y - 70, 0.6).set_trans(Tween.TRANS_BACK)
	_status.text = "HEAD OF ESCALATIONS REACHED"
	_panel.hide()
	_status.position.y = 200
	await t.finished
	GameState.set_flag("ladder_done")
	GameState.apply({"pillar": "LEX", "decline": 0.1, "belonging": 40, "headline": "WOMAN REACHES 'HEAD OF ESCALATIONS'; HEAVEN ISSUES STATEMENT"})
	await dialogue.play(data["ladder"]["outro"])
	finished.emit("review")
