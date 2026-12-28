extends Control
## Boss debate (Ace Attorney parody): the chapter's boss makes an argument, the player picks
## Karen's rhetorical move. The right move lands an "EXCUSE ME?!"; wrong moves get a rebuttal and
## a retry. The boss, backdrop, moves and rounds come from the chapter's `debate` data.

signal finished(next: String)
signal _move_chosen(id: String)

var data: Dictionary
var dialogue: Dialogue
var _stage: Node2D
var _boss: Sprite2D
var _karen: Sprite2D
var _moves: GridContainer
var _prompt: Label
var _argument: Label
var _composure := 3
var _d: Dictionary
var _composure_bar: HBoxContainer
var _flash: ColorRect
var _slam: Label
var _lines: Control


func _init(content: Dictionary) -> void:
	data = content
	_d = data["debate"]
	_composure = _d["rounds"].size()
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_stage = Node2D.new()
	add_child(_stage)
	var bg := Sprite2D.new()
	bg.texture = load(_d["bg"])
	bg.centered = false
	bg.modulate = Color(0.55, 0.45, 0.7)
	_stage.add_child(bg)
	_lines = Control.new()
	_lines.size = Vector2(1280, 720)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_speed_lines)
	_stage.add_child(_lines)
	_karen = _portrait("res://assets/art/karen.png", Vector2(300, 760), 1.35)
	var boss: Dictionary = _d["boss"]
	_boss = _portrait(boss["tex"], Vector2(boss["feet"][0], boss["feet"][1]), boss.get("scale", 1.35))
	_boss.flip_h = boss.get("flip", false)

	var vs := Style.label("VS", 64, Color.WHITE, Style.ui_font(900))
	vs.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
	vs.add_theme_constant_override("outline_size", 14)
	vs.position = Vector2(600, 150)
	add_child(vs)

	var top := VBoxContainer.new()
	top.position = Vector2(860, 24)
	add_child(top)
	top.add_child(Style.label("%s'S COMPOSURE" % boss["label"], 18, Color.WHITE, Style.ui_font(900)))
	_composure_bar = HBoxContainer.new()
	_composure_bar.add_theme_constant_override("separation", 6)
	top.add_child(_composure_bar)
	for i in _composure:
		var seg := Panel.new()
		seg.custom_minimum_size = Vector2(330.0 / _composure, 18)
		seg.add_theme_stylebox_override("panel", Style.panel(Style.MINT, 6, Color.WHITE, 2, false))
		_composure_bar.add_child(seg)
	var title := Style.label(_d.get("title", "STAKEHOLDER DIALOGUE"), 30, Color.WHITE, Style.ui_font(900))
	title.add_theme_color_override("font_outline_color", Style.INK)
	title.add_theme_constant_override("outline_size", 8)
	title.position = Vector2(40, 24)
	add_child(title)

	var arg_panel := PanelContainer.new()
	arg_panel.add_theme_stylebox_override("panel", Style.panel(Color(1, 1, 1, 0.94), 16, Color("2f5f9c"), 3))
	arg_panel.position = Vector2(150, 290)
	arg_panel.custom_minimum_size = Vector2(980, 0)
	add_child(arg_panel)
	_argument = Style.label("", 20, Style.INK, Style.ui_italic())
	_argument.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_argument.custom_minimum_size = Vector2(940, 0)
	arg_panel.add_child(_argument)
	_prompt = Style.label("Choose Karen's rhetorical move:", 20, Color.WHITE, Style.ui_font(900))
	_prompt.add_theme_color_override("font_outline_color", Style.INK)
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.position = Vector2(150, 384)
	add_child(_prompt)
	var moves: Array = _d["moves"]
	_moves = GridContainer.new()
	_moves.columns = moves.size() if moves.size() <= 4 else 3
	_moves.position = Vector2(150, 420)
	_moves.add_theme_constant_override("h_separation", 12)
	_moves.add_theme_constant_override("v_separation", 10)
	add_child(_moves)
	for m in moves:
		var b := Style.button(m["label"], 19, Style.LILAC_DARK)
		b.custom_minimum_size = Vector2(232 if _moves.columns == 4 else 318, 52)
		b.pressed.connect(func(): _move_chosen.emit(m["id"]))
		_moves.add_child(b)
	_show_moves(false)

	_flash = ColorRect.new()
	Style.full_rect(_flash)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_slam = Style.label("EXCUSE ME?!", 110, Color("fff176"), Style.ui_font(900))
	_slam.add_theme_color_override("font_outline_color", Style.BLOOD)
	_slam.add_theme_constant_override("outline_size", 24)
	_slam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slam.size = Vector2(1280, 160)
	_slam.position = Vector2(0, 200)
	_slam.pivot_offset = Vector2(640, 80)
	_slam.rotation_degrees = -6
	_slam.hide()
	add_child(_slam)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_run.call_deferred()


func _portrait(path: String, feet: Vector2, k: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = feet
	s.scale = Vector2(k, k)
	_stage.add_child(s)
	return s


func _draw_speed_lines() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var center := Vector2(640, 300)
	for i in 70:
		var a := rng.randf() * TAU
		var r0 := rng.randf_range(260, 420)
		var p0 := center + Vector2.from_angle(a) * r0
		var p1 := center + Vector2.from_angle(a) * 1400
		_lines.draw_line(p0, p1, Color(1, 1, 1, rng.randf_range(0.05, 0.16)), rng.randf_range(2, 10))


func _show_moves(on: bool) -> void:
	_moves.visible = on
	_prompt.visible = on
	_argument.get_parent().visible = on
	if on:
		for b in _moves.get_children():
			b.disabled = true
		Style.arm_buttons(_moves)
	else:
		var focused := get_viewport().gui_get_focus_owner()
		if focused:
			focused.release_focus()


func _input(event: InputEvent) -> void:
	Style.focus_first_on_nav(_moves, event)


func _run() -> void:
	var d := _d
	var boss: Dictionary = d["boss"]
	await get_tree().create_timer(0.3).timeout
	await dialogue.play(d["intro"])
	for round in d["rounds"]:
		while true:
			await dialogue.play([{"who": boss["speaker"], "text": round["argument"]}])
			_argument.text = "%s: \"%s\"" % [boss["label"], round["argument"]]
			_show_moves(true)
			var move: String = await _move_chosen
			_show_moves(false)
			Audio.play("click")
			if move == round["answer"]:
				await _excuse_me()
				await dialogue.play(round["win"])
				_lose_composure()
				break
			GameState.apply({"count": {"fumbles": 1}})
			await dialogue.play(round["wrong"].get(move, d["wrong_default"]))
	await get_tree().create_timer(0.4).timeout
	GameState.set_flag("%s_debate_won" % data["id"])
	GameState.apply(d.get("effects", {}))
	await dialogue.play(d["outro"])
	finished.emit("next")


func _excuse_me() -> void:
	Audio.play("objection")
	_slam.show()
	_slam.scale = Vector2(3, 3)
	_flash.color.a = 0.85
	var t := create_tween().set_parallel(true)
	t.tween_property(_slam, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_flash, "color:a", 0.0, 0.35)
	for i in 8:
		_stage.position = Vector2(randf_range(-14, 14), randf_range(-10, 10))
		await get_tree().create_timer(0.03).timeout
	_stage.position = Vector2.ZERO
	await get_tree().create_timer(0.7).timeout
	_slam.hide()


func _lose_composure() -> void:
	_composure -= 1
	var seg: Panel = _composure_bar.get_child(_composure)
	seg.add_theme_stylebox_override("panel", Style.panel(Color(0.3, 0.3, 0.3, 0.6), 6, Color.WHITE, 2, false))
	if _composure == 0:
		Audio.play("sad_trombone", 1.0, -8.0)
	else:
		Audio.play("crack", 1.3, -6.0)
	var t := create_tween()
	t.tween_property(_boss, "rotation", -0.06, 0.08)
	t.tween_property(_boss, "rotation", 0.04, 0.08)
	t.tween_property(_boss, "rotation", 0.0, 0.08)
	_boss.modulate = Color(1, 0.9, 0.9).darkened(0.36 * (1.0 - float(_composure) / _d["rounds"].size()))
