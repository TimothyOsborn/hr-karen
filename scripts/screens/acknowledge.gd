extends Control
## Chapter 5 mini-game, "The Acknowledgements": Karen's keynote, which never starts. Hold Space
## (or the mouse button) to acknowledge each thing on the list; let go early and the meter drains
## while Karen loses her place. The list only grows, the audience leaves and the clock runs past
## the keynote's start. Leave it alone long enough and Karen acknowledges things herself.
## You can't lose: the summit ends either way, unstarted.

signal finished(next: String)

const PANEL := Rect2(330, 150, 900, 330)

var data: Dictionary
var g: Dictionary
var dialogue: Dialogue
var _item: Label
var _meter: ProgressBar
var _clock: Label
var _audience: Label
var _done_list: VBoxContainer
var _pop: Label
var _active := false
var _held := 0.0
var _need := 1.0
var _idle := 0.0
var _elapsed := 0.0
var _crowd := 0
var _was_holding := false


func _init(content: Dictionary) -> void:
	data = content
	g = data["acknowledge"]
	Style.full_rect(self)
	_crowd = int(g.get("audience", 4000))


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load(data["room"]["bg"])
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.5, 0.45, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := Style.label(g.get("title", "THE ACKNOWLEDGEMENTS"), 34, Color.WHITE, Style.ui_font(900))
	title.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
	title.add_theme_constant_override("outline_size", 10)
	title.position = Vector2(40, 22)
	add_child(title)
	_clock = Style.label("", 22, Color.WHITE, Style.ui_font(900))
	_clock.position = Vector2(640, 24)
	_clock.size = Vector2(600, 30)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_clock)
	_audience = Style.label("", 18, Color.WHITE, Style.ui_font(800))
	_audience.position = Vector2(640, 56)
	_audience.size = Vector2(600, 26)
	_audience.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_audience)
	var hint := Style.label(g.get("hint", "Hold SPACE (or the mouse button) to acknowledge"), 18, Color.WHITE, Style.ui_font(800))
	hint.position = Vector2(PANEL.position.x, 100)
	add_child(hint)

	var panel := PanelContainer.new()
	var sb := Style.panel(Color(1, 1, 1, 0.96), 16, Style.LILAC, 3)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = PANEL.position
	panel.custom_minimum_size = PANEL.size
	panel.size = PANEL.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	v.add_child(Style.label(g.get("lead", "Before we begin, I'd like to acknowledge..."), 22, Style.LILAC_DARK, Style.ui_italic(700)))
	_item = Style.label("", 34, Style.INK, Style.ui_font(900))
	_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_item.custom_minimum_size = Vector2(PANEL.size.x - 60, 96)
	v.add_child(_item)
	_meter = ProgressBar.new()
	_meter.show_percentage = false
	_meter.custom_minimum_size = Vector2(PANEL.size.x - 60, 22)
	_meter.max_value = 1.0
	_meter.add_theme_stylebox_override("background", Style.panel(Color("ece4f7"), 10, Color.TRANSPARENT, 0, false))
	_meter.add_theme_stylebox_override("fill", Style.panel(Style.MINT, 10, Color.TRANSPARENT, 0, false))
	v.add_child(_meter)
	_done_list = VBoxContainer.new()
	_done_list.add_theme_constant_override("separation", 2)
	v.add_child(_done_list)

	_pop = Style.label("", 24, Style.MINT, Style.ui_font(900))
	_pop.add_theme_color_override("font_outline_color", Style.INK)
	_pop.add_theme_constant_override("outline_size", 8)
	_pop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pop.position = Vector2(PANEL.position.x, PANEL.end.y + 16)
	_pop.size = Vector2(PANEL.size.x, 60)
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
	_update_hud()
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(0.3).timeout
	await dialogue.play(g["intro"])
	var items: Array = g["items"]
	for i in items.size():
		await _play_item(i)
	_active = false
	_item.text = g.get("final", "...and that concludes the summit.")
	_meter.value = 1.0
	_pop.add_theme_color_override("font_color", Style.MINT)
	_pop.text = g.get("done", "The summit has ended. The keynote never started.")
	Audio.play("objection")
	GameState.trace("acknowledge_done")
	await get_tree().create_timer(2.4).timeout
	await dialogue.play(g["outro"])
	GameState.apply(g["effects"])
	finished.emit("next")


func _play_item(i: int) -> void:
	var it: Dictionary = g["items"][i]
	_item.text = it["text"]
	_need = float(it["hold"])
	_held = 0.0
	_idle = 0.0
	_meter.value = 0.0
	_was_holding = _holding()
	_active = true
	GameState.trace("ack %d %.2f" % [i, _need])
	while _active:
		await get_tree().process_frame
	GameState.apply(g.get("per_item", {}))
	_crowd = maxi(0, _crowd - int(it.get("leave", 300)))
	var done := Style.label("+ " + String(it["text"]), 14, Color("7a6f99"), Style.ui_font(700))
	_done_list.add_child(done)
	while _done_list.get_child_count() > 3:
		var old := _done_list.get_child(0)
		_done_list.remove_child(old)
		old.queue_free()
	if it.has("pop"):
		_pop.add_theme_color_override("font_color", Style.PEACH)
		_pop.text = it["pop"]
	Audio.play("impact", 1.0 + 0.03 * i, -6.0)
	GameState.trace("ack_done %d" % i)
	_update_hud()
	await get_tree().create_timer(0.45).timeout


func _holding() -> bool:
	return Input.is_action_pressed("advance") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	var holding := _holding()
	if holding:
		_idle = 0.0
		_held += delta
	else:
		_idle += delta
		if _was_holding and _held > 0.0 and _held < _need:
			_pop.add_theme_color_override("font_color", Style.PEACH)
			_pop.text = g.get("lost_place", "...sorry, where was I? From the top.")
		_held = maxf(0.0, _held - delta * 2.0)
		if _idle >= float(g.get("auto_after", 3.0)):
			_held += delta * 3.0
	_was_holding = holding
	_meter.value = clampf(_held / _need, 0.0, 1.0)
	if _held >= _need:
		_active = false
	_update_hud()


func _update_hud() -> void:
	var minutes := int(-float(g.get("minutes_to_start", 15)) + _elapsed * float(g.get("minutes_per_second", 4)))
	if minutes < 0:
		_clock.text = "Keynote starts in %d min" % -minutes
	else:
		_clock.text = "Keynote overdue by %dh %02dm" % [minutes / 60, minutes % 60]
	_audience.text = "Audience: %s" % String.num_int64(_crowd)
