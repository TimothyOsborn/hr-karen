extends Control
## Chapter 2 mini-game, "Calendar Tetris": drop meetings into the founder's week until he has no
## time left to work. Click a day (or pick one with the arrow keys and press Space) to drop the
## next meeting into it. The next two meetings are previewed, a ghost shows where the current one
## would land (red if it would double-book), the biggest meeting is announced from the start, and
## the week packs exactly if you plan.
## A meeting that doesn't fit is double-booked, which Karen counts as extra belonging; one left
## waiting too long is scheduled by Stapley. The clock gets shorter as the week fills.

signal finished(next: String)

const DAYS := ["MON", "TUE", "WED", "THU", "FRI"]
const HOURS := 8
const GRID := Rect2(330, 160, 900, 416)
const COLORS := ["b79ce0", "8fd6c1", "f7b89a", "f6d27a", "a9c8f0", "e9a6c9"]

var data: Dictionary
var g: Dictionary
var dialogue: Dialogue
var _free: Array = []
var _cells: Control
var _highlight: ColorRect
var _next_label: Label
var _timer_bar: ProgressBar
var _focus: Label
var _pop: Label
var _cursor := 0
var _picked := -1
var _active := false
var _time_left := 0.0
var _time_total := 1.0
var _doubles := 0
var _autos := 0
var _ghost: Panel
var _hours := 0
var _warning: Label
var _big := -1


func _init(content: Dictionary) -> void:
	data = content
	g = data["calendar"]
	Style.full_rect(self)
	for d in DAYS:
		_free.append(HOURS)


func _col_w() -> float:
	return GRID.size.x / DAYS.size()


func _row_h() -> float:
	return GRID.size.y / HOURS


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load(data["room"]["bg"])
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.5, 0.45, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := Style.label("CALENDAR TETRIS", 34, Color.WHITE, Style.ui_font(900))
	title.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
	title.add_theme_constant_override("outline_size", 10)
	title.position = Vector2(40, 22)
	add_child(title)
	var owner := Style.label(g.get("owner", ""), 20, Color.WHITE, Style.ui_font(800))
	owner.position = Vector2(44, 74)
	owner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner.custom_minimum_size = Vector2(250, 0)
	owner.size = Vector2(250, 0)
	add_child(owner)
	_focus = Style.label("", 22, Color.WHITE, Style.ui_font(900))
	_focus.position = Vector2(640, 30)
	_focus.size = Vector2(600, 30)
	_focus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_focus)

	_next_label = Style.label("", 22, Color.WHITE, Style.ui_font(900))
	_next_label.add_theme_color_override("font_outline_color", Style.INK)
	_next_label.add_theme_constant_override("outline_size", 6)
	_next_label.position = Vector2(GRID.position.x, 48)
	_next_label.size = Vector2(1260 - GRID.position.x, 60)
	_next_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_next_label)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.position = Vector2(GRID.position.x, 112)
	_timer_bar.size = Vector2(GRID.size.x, 10)
	_timer_bar.max_value = 1.0
	_timer_bar.add_theme_stylebox_override("background", Style.panel(Color("ece4f7"), 6, Color.TRANSPARENT, 0, false))
	_timer_bar.add_theme_stylebox_override("fill", Style.panel(Style.PEACH, 6, Color.TRANSPARENT, 0, false))
	add_child(_timer_bar)

	var sheet := Panel.new()
	sheet.add_theme_stylebox_override("panel", Style.panel(Color(1, 1, 1, 0.95), 10, Style.LILAC, 3))
	sheet.position = GRID.position - Vector2(8, 34)
	sheet.size = GRID.size + Vector2(16, 42)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	for d in DAYS.size():
		var h := Style.label(DAYS[d], 16, Style.LILAC_DARK, Style.ui_font(900))
		h.position = Vector2(GRID.position.x + d * _col_w(), GRID.position.y - 30)
		h.size = Vector2(_col_w(), 24)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(h)
	for r in HOURS:
		var line := ColorRect.new()
		line.color = Color("ece4f7")
		line.position = Vector2(GRID.position.x, GRID.position.y + r * _row_h())
		line.size = Vector2(GRID.size.x, 1)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
		var hour := Style.label("%d:00" % (9 + r), 14, Color.WHITE, Style.ui_font(800))
		hour.position = Vector2(GRID.position.x - 66, GRID.position.y + r * _row_h() + 2)
		add_child(hour)
	for d in range(1, DAYS.size()):
		var line := ColorRect.new()
		line.color = Color("ece4f7")
		line.position = Vector2(GRID.position.x + d * _col_w(), GRID.position.y)
		line.size = Vector2(1, GRID.size.y)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(line)
	_highlight = ColorRect.new()
	_highlight.color = Color(Style.LILAC, 0.18)
	_highlight.size = Vector2(_col_w(), GRID.size.y)
	_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_highlight.hide()
	add_child(_highlight)
	_cells = Control.new()
	_cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cells)
	_ghost = Panel.new()
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.hide()
	add_child(_ghost)
	var blocks: Array = g["blocks"]
	for i in blocks.size():
		if _big < 0 or int(blocks[i]["hours"]) > int(blocks[_big]["hours"]):
			_big = i
	_warning = Style.label("COMING FRIDAY-ISH: %s (%d h). Keep a whole day clear." % [blocks[_big]["name"], int(blocks[_big]["hours"])], 15, Color("fff176"), Style.ui_font(900))
	_warning.add_theme_color_override("font_outline_color", Style.INK)
	_warning.add_theme_constant_override("outline_size", 6)
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning.position = Vector2(44, 150)
	_warning.size = Vector2(215, 80)
	add_child(_warning)

	_pop = Style.label("", 24, Style.MINT, Style.ui_font(900))
	_pop.add_theme_color_override("font_outline_color", Style.INK)
	_pop.add_theme_constant_override("outline_size", 8)
	_pop.position = Vector2(GRID.position.x, GRID.end.y + 14)
	_pop.size = Vector2(GRID.size.x, 36)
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
	_update_focus()
	_run.call_deferred()


func _run() -> void:
	await get_tree().create_timer(0.3).timeout
	await dialogue.play(g["intro"])
	var blocks: Array = g["blocks"]
	for i in blocks.size():
		await _play_block(i)
	_next_label.text = ""
	GameState.record_score("minigame", 100.0 - _doubles * 15.0 - _autos * 10.0)
	_timer_bar.hide()
	_highlight.hide()
	_pop.text = g.get("done", "Calendar Tetris!")
	Audio.play("objection")
	GameState.trace("calendar_done")
	await get_tree().create_timer(1.6).timeout
	await dialogue.play(g["outro"])
	GameState.apply(g["effects"])
	finished.emit("next")


func _play_block(i: int) -> void:
	var b: Dictionary = g["blocks"][i]
	_picked = -1
	_hours = int(b["hours"])
	_warning.visible = i < _big
	var blocks: Array = g["blocks"]
	var then := blocks.slice(i + 1, i + 3).map(func(x): return "%s (%dh)" % [x["name"], int(x["hours"])])
	_next_label.text = "Next: %s  ·  %d h" % [b["name"], int(b["hours"])] + ("\nThen: " + ",  ".join(then) if not then.is_empty() else "")
	var t := float(i) / maxf(1.0, blocks.size() - 1.0)
	_time_total = lerpf(float(g.get("time", 6.0)), float(g.get("time_end", g.get("time", 6.0))), t) * GameState.timer_scale()
	_time_left = _time_total
	_active = true
	GameState.trace("block %d" % i)
	while _active:
		await get_tree().process_frame
	_ghost.hide()
	var auto := _picked < 0
	_place(_best_day(int(b["hours"])) if auto else _picked, b, i, auto)
	GameState.apply(g.get("per_block", {}))
	await get_tree().create_timer(0.35).timeout


func _best_day(hours: int) -> int:
	var best := 0
	for d in DAYS.size():
		if _free[d] >= hours:
			return d
		if _free[d] > _free[best]:
			best = d
	return best


func _place(day: int, b: Dictionary, i: int, auto: bool) -> void:
	var hours := int(b["hours"])
	var fits: int = mini(hours, _free[day])
	var start: int = HOURS - _free[day]
	var double := fits < hours
	var color := Color(COLORS[i % COLORS.size()])
	if fits == 0:
		start = HOURS - hours
		fits = hours
		color = Color(Style.BLOOD, 0.75)
	var block := PanelContainer.new()
	block.add_theme_stylebox_override("panel", Style.panel(color, 8, Color.WHITE, 2, false))
	block.position = Vector2(GRID.position.x + day * _col_w() + 4, GRID.position.y + start * _row_h() + 3)
	block.size = Vector2(_col_w() - 8, fits * _row_h() - 6)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Style.label(b["name"] + ("\nDOUBLE-BOOKED" if double else ""), 13, Style.INK, Style.ui_font(800))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(_col_w() - 20, 0)
	block.add_child(l)
	_cells.add_child(block)
	block.pivot_offset = block.size / 2.0
	block.scale = Vector2(1.15, 1.15)
	create_tween().tween_property(block, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	_free[day] -= mini(hours, _free[day])
	if auto:
		_autos += 1
		_pop.text = g.get("auto", "Stapley scheduled it for you!")
	elif double:
		_doubles += 1
		_pop.text = g.get("double", "Double-booked! That's twice the belonging.")
		GameState.apply(g.get("double_effects", {}))
	else:
		_pop.text = ""
	Audio.play("impact" if not double else "ring", 1.0, -6.0)
	_update_focus()


func _update_focus() -> void:
	var total := 0
	for f in _free:
		total += f
	_focus.text = "%s: %d h" % [g.get("focus_label", "Focus time left"), total]


func _col_at(p: Vector2) -> int:
	if not GRID.has_point(p):
		return -1
	return clampi(int((p.x - GRID.position.x) / _col_w()), 0, DAYS.size() - 1)


func _process(delta: float) -> void:
	if not _active:
		return
	_time_left -= delta
	_timer_bar.value = maxf(0.0, _time_left / _time_total)
	var hover := _col_at(get_local_mouse_position())
	if hover >= 0:
		_cursor = hover
	_highlight.show()
	_highlight.position = Vector2(GRID.position.x + _cursor * _col_w(), GRID.position.y)
	var free: int = _free[_cursor]
	var fits := free >= _hours
	var start: int = HOURS - free if free > 0 else HOURS - _hours
	var rows: int = mini(_hours, free) if free > 0 else _hours
	_ghost.add_theme_stylebox_override("panel", Style.panel(Color(Style.LILAC, 0.25) if fits else Color(Style.BLOOD, 0.3), 8, Color.WHITE if fits else Style.BLOOD, 2, false))
	_ghost.position = Vector2(GRID.position.x + _cursor * _col_w() + 4, GRID.position.y + start * _row_h() + 3)
	_ghost.size = Vector2(_col_w() - 8, rows * _row_h() - 6)
	_ghost.show()
	if _time_left <= 0.0:
		_active = false


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var c := _col_at(event.position)
		if c >= 0:
			_pick(c)
	elif event.is_action_pressed("ui_left"):
		_cursor = posmod(_cursor - 1, DAYS.size())
	elif event.is_action_pressed("ui_right"):
		_cursor = posmod(_cursor + 1, DAYS.size())
	elif event.is_action_pressed("advance"):
		_pick(_cursor)


func _pick(day: int) -> void:
	_picked = day
	_active = false
	get_viewport().set_input_as_handled()
