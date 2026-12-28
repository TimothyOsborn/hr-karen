extends Control
## Chapter 5 mini-game, "The Acknowledgements": Karen's keynote, which never starts. Hold Space
## (or the mouse button) and let go inside the green zone to acknowledge each thing on the list.
## Let go early and Karen starts again from the top; hold too long and she gets carried away and
## adds another acknowledgement. The zone shrinks, the audience leaves and the clock runs past
## the keynote's start. The summit ends either way, unstarted; the score is how cleanly it didn't.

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
var _armed := false
var _zone := 0.3
var _zone_rect: ColorRect
var _queue: Array = []
var _extras: Array = []
var _restarts := 0
var _overshoots := 0
var _outcome := ""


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
	_meter.add_theme_stylebox_override("fill", Style.panel(Style.LILAC, 10, Color.TRANSPARENT, 0, false))
	v.add_child(_meter)
	_zone_rect = ColorRect.new()
	_zone_rect.color = Color(Style.MINT, 0.75)
	_zone_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.add_child(_zone_rect)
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
	_queue = g["items"].duplicate()
	_extras = g.get("extras", []).duplicate()
	var i := 0
	while i < _queue.size() and _crowd > 0:
		await _play_item(i)
		match _outcome:
			"early":
				await _from_the_top(i)
			"over":
				_finish_item(i)
				if not _extras.is_empty():
					_queue.insert(i + 1, _extras.pop_front())
				i += 1
			_:
				_finish_item(i)
				i += 1
		await get_tree().create_timer(0.45).timeout
	_active = false
	GameState.record_score("minigame", 100.0 - _restarts * 12.0 - _overshoots * 6.0)
	_item.text = g.get("final", "...and that concludes the summit.")
	_meter.value = 1.0
	_pop.add_theme_color_override("font_color", Style.MINT)
	if i < _queue.size():
		_pop.text = g.get("empty_room", "Everyone has left. Karen acknowledges the empty room. It does not acknowledge her back.")
	else:
		_pop.text = g.get("done", "The summit has ended. The keynote never started.")
	Audio.play("objection")
	GameState.trace("acknowledge_done")
	await get_tree().create_timer(2.4).timeout
	await dialogue.play(g["outro"])
	GameState.apply(g["effects"])
	finished.emit("next")


func _play_item(i: int) -> void:
	var it: Dictionary = _queue[i]
	_item.text = it["text"]
	# The hold time wobbles a little (unannounced) so the bar has to be read, not memorised; the
	# green window is set in seconds so it really does shrink as the holds get longer.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 + i
	_need = float(it.get("hold", 1.4)) * rng.randf_range(0.75, 1.25)
	var t := clampf(float(i) / maxf(1.0, g["items"].size() - 1.0), 0.0, 1.0)
	_zone = clampf(float(it.get("window", lerpf(0.40, 0.14, t))) * GameState.timer_scale() / _need, 0.06, 0.5)
	_held = 0.0
	_idle = 0.0
	_meter.value = 0.0
	_outcome = ""
	_armed = not _holding()
	_was_holding = _holding()
	_active = true
	GameState.trace("ack %d %.2f %.2f" % [i, _need, _zone])
	while _active:
		await get_tree().process_frame


## Each early release sends Karen back to the top of the list, which she re-reads at speed.
func _from_the_top(i: int) -> void:
	_restarts += 1
	_pop.add_theme_color_override("font_color", Style.PEACH)
	_pop.text = g.get("lost_place", "...sorry, where was I? FROM THE TOP.")
	Audio.play("scratch", 1.0, -4.0)
	GameState.trace("ack_restart %d" % i)
	for k in i:
		_item.text = "%s (again)" % _queue[k]["text"]
		_meter.value = 1.0
		Audio.play("blip_karen", 1.6, -10.0)
		_elapsed += 0.6
		_update_hud()
		await get_tree().create_timer(0.16).timeout
	_crowd = maxi(0, _crowd - int(g.get("restart_leave", 120)))
	_update_hud()


func _finish_item(i: int) -> void:
	var it: Dictionary = _queue[i]
	GameState.apply(g.get("per_item", {}))
	_crowd = maxi(0, _crowd - int(it.get("leave", 300)))
	var done := Style.label("+ " + String(it["text"]), 14, Color("7a6f99"), Style.ui_font(700))
	_done_list.add_child(done)
	while _done_list.get_child_count() > 3:
		var old := _done_list.get_child(0)
		_done_list.remove_child(old)
		old.queue_free()
	if _outcome == "over":
		_pop.add_theme_color_override("font_color", Style.PEACH)
		_pop.text = g.get("carried_away", "Karen got carried away. NEW ACKNOWLEDGEMENT ADDED.")
	elif it.has("pop"):
		_pop.add_theme_color_override("font_color", Style.PEACH)
		_pop.text = it["pop"]
	else:
		_pop.add_theme_color_override("font_color", Style.MINT)
		_pop.text = "PERFECT ACKNOWLEDGEMENT" if _meter.value > 1.0 - _zone * 0.35 else "Acknowledged."
	Audio.play("impact", 1.0 + 0.03 * i, -6.0)
	GameState.trace("ack_done %d" % i)
	_update_hud()


func _holding() -> bool:
	return Input.is_action_pressed("advance") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	var w := _meter.size.x
	_zone_rect.position = Vector2(w * (1.0 - _zone), 0)
	_zone_rect.size = Vector2(w * _zone, _meter.size.y)
	var holding := _holding()
	if not _armed:
		_armed = not holding
	elif holding:
		_idle = 0.0
		_held += delta
	elif _was_holding and _held > 0.0:
		_outcome = "ok" if _held / _need >= 1.0 - _zone else "early"
		_active = false
	else:
		_idle += delta
	_was_holding = holding
	_meter.value = clampf(_held / _need, 0.0, 1.0)
	if _held >= _need:
		_overshoots += 1
		_outcome = "over"
		_active = false
	_update_hud()


func _update_hud() -> void:
	var minutes := int(-float(g.get("minutes_to_start", 15)) + _elapsed * float(g.get("minutes_per_second", 4)))
	if minutes < 0:
		_clock.text = "Keynote starts in %d min" % -minutes
	else:
		_clock.text = "Keynote overdue by %dh %02dm" % [minutes / 60, minutes % 60]
	_audience.text = "Audience: %s" % String.num_int64(_crowd)
