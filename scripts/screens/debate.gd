extends Control
## Boss debate (Ace Attorney parody): the chapter's boss makes an argument, the player picks
## Karen's rhetorical move against the clock. The right move lands an "EXCUSE ME?!" (bigger on a
## combo); a wrong move or a timeout costs Credibility, and losing all of it gets Karen escorted
## out by raccoon security, then back in for the same round. The boss, backdrop, moves and rounds
## come from the chapter's `debate` data.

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
var _cred := CREDIBILITY
var _cred_bar: HBoxContainer
var _timer_bar: ProgressBar
var _time_left := 0.0
var _timing := false
var _combo := 0
var _combo_label: Label
var _wrong := 0
var _timeouts := 0
var _escorts := 0

const CREDIBILITY := 3
const ANSWER_TIME := 8.0
const SLAMS := ["EXCUSE ME?!", "EXCUSE ME?!?!", "I'M SORRY, WHAT?!", "MANAGER. NOW."]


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
	var cred_box := VBoxContainer.new()
	cred_box.position = Vector2(40, 72)
	add_child(cred_box)
	var cred_title := Style.label("KAREN'S CREDIBILITY", 18, Color.WHITE, Style.ui_font(900))
	cred_title.add_theme_color_override("font_outline_color", Style.INK)
	cred_title.add_theme_constant_override("outline_size", 6)
	cred_box.add_child(cred_title)
	_cred_bar = HBoxContainer.new()
	_cred_bar.add_theme_constant_override("separation", 6)
	cred_box.add_child(_cred_bar)
	for i in CREDIBILITY:
		var seg := Panel.new()
		seg.custom_minimum_size = Vector2(70, 18)
		_cred_bar.add_child(seg)
	_paint_cred()
	_combo_label = Style.label("", 34, Color("fff176"), Style.ui_font(900))
	_combo_label.add_theme_color_override("font_outline_color", Style.BLOOD)
	_combo_label.add_theme_constant_override("outline_size", 10)
	_combo_label.position = Vector2(40, 128)
	add_child(_combo_label)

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
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.position = Vector2(560, 390)
	_timer_bar.size = Vector2(570, 20)
	_timer_bar.max_value = ANSWER_TIME
	_timer_bar.add_theme_stylebox_override("background", Style.panel(Color(0, 0, 0, 0.45), 8, Color.WHITE, 2, false))
	_timer_bar.add_theme_stylebox_override("fill", Style.panel(Style.MINT, 8, Color.WHITE, 0, false))
	_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_timer_bar)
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
	_timer_bar.visible = on
	_timing = on
	_time_left = ANSWER_TIME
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
		var first_try := true
		while true:
			await dialogue.play([{"who": boss["speaker"], "text": round["argument"]}])
			_argument.text = "%s: \"%s\"" % [boss["label"], round["argument"]]
			_show_moves(true)
			GameState.trace("debate_moves")
			var move: String = await _move_chosen
			_show_moves(false)
			Audio.play("click")
			if move == round["answer"]:
				_combo = _combo + 1 if first_try else 1
				await _excuse_me()
				await dialogue.play(round["win"])
				_lose_composure()
				break
			first_try = false
			_combo = 0
			_combo_label.text = ""
			GameState.apply({"count": {"fumbles": 1}})
			if move == "":
				_timeouts += 1
				Audio.play("buzzer", 1.0, -4.0)
				await dialogue.play(d.get("timeout", COMMON_TIMEOUT))
			else:
				_wrong += 1
				Audio.play("buzzer", 1.2, -8.0)
				await dialogue.play(round["wrong"].get(move, d["wrong_default"]))
			await _lose_credibility()
	await get_tree().create_timer(0.4).timeout
	GameState.record_score("debate", 100.0 - _wrong * 15.0 - _timeouts * 10.0 - _escorts * 20.0)
	GameState.set_flag("%s_debate_won" % data["id"])
	GameState.apply(d.get("effects", {}))
	await dialogue.play(d["outro"])
	finished.emit("next")


func _excuse_me() -> void:
	Audio.play("objection")
	var power := mini(_combo, SLAMS.size())
	_slam.text = SLAMS[power - 1]
	_slam.show()
	_slam.scale = Vector2(3, 3)
	_flash.color.a = 0.85
	var t := create_tween().set_parallel(true)
	t.tween_property(_slam, "scale", Vector2.ONE * (1.0 + 0.08 * (power - 1)), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_flash, "color:a", 0.0, 0.35)
	_stage.scale = Vector2.ONE
	t.tween_property(_stage, "scale", Vector2.ONE * (1.08 + 0.04 * power), 0.12)
	t.tween_property(_stage, "position", -Vector2(990, 400) * (0.08 + 0.04 * power), 0.12)
	if _combo >= 2:
		_combo_label.text = "COMBO x%d" % _combo
		Audio.play("combo", 0.9 + 0.1 * power, -4.0)
		_combo_label.pivot_offset = Vector2(80, 20)
		_combo_label.scale = Vector2(1.6, 1.6)
		create_tween().tween_property(_combo_label, "scale", Vector2.ONE, 0.25)
	await t.finished
	var base := _stage.position
	for i in 10:
		_stage.position = base + Vector2(randf_range(-18, 18), randf_range(-12, 12)) * (1.0 + 0.3 * power)
		await get_tree().create_timer(0.03).timeout
	await get_tree().create_timer(0.5).timeout
	var back := create_tween().set_parallel(true)
	back.tween_property(_stage, "scale", Vector2.ONE, 0.2)
	back.tween_property(_stage, "position", Vector2.ZERO, 0.2)
	_slam.hide()
	GameState.trace("excuse_me %d" % _combo)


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


const COMMON_TIMEOUT := [
	{"who": "karen", "text": "I... ummm... The thing is... you're... BAD?"},
	{"who": "system", "text": "Karen has frozen. The crowd has noticed. Someone is filming."},
]
const ESCORT_LINES := [
	{"who": "system", "text": "Karen has run out of Credibility. Raccoon Security has been called. Nobody called them."},
	{"who": "karen", "text": "Unhand me! Do you know who I am? I am a STAKEHOLDER!"},
	{"who": "raccoon", "text": "Ma'am. You're making a scene. That's OUR job."},
]


func _process(delta: float) -> void:
	if not _timing or dialogue.active:
		return
	_time_left -= delta
	_timer_bar.value = _time_left
	var fill := _timer_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Style.MINT if _time_left > ANSWER_TIME * 0.35 else Style.BLOOD
	if _time_left <= 0.0:
		_timing = false
		_move_chosen.emit("")


func _paint_cred() -> void:
	for i in CREDIBILITY:
		var on := i < _cred
		var seg: Panel = _cred_bar.get_child(i)
		seg.add_theme_stylebox_override("panel", Style.panel(Color("ff8fb1") if on else Color(0.3, 0.3, 0.3, 0.6), 6, Color.WHITE, 2, false))


func _lose_credibility() -> void:
	_cred -= 1
	_paint_cred()
	var t := create_tween()
	for i in 4:
		t.tween_property(_karen, "position:x", 300.0 + (12.0 if i % 2 == 0 else -12.0), 0.04)
	t.tween_property(_karen, "position:x", 300.0, 0.04)
	if _cred > 0:
		return
	await _escorted_out()
	_cred = CREDIBILITY
	_paint_cred()


## The fail state: raccoon security carries Karen off, then she returns, angrier.
func _escorted_out() -> void:
	_escorts += 1
	GameState.trace("escorted_out")
	Audio.play("siren", 1.0, -6.0)
	var lines: Array = _d.get("escort", ESCORT_LINES)
	await dialogue.play(lines.slice(0, 1))
	var guards: Array[Sprite2D] = []
	for x in [-120.0, 1400.0]:
		var r := _portrait("res://assets/art/raccoon.png", Vector2(x, 760), 1.5)
		r.flip_h = x > 640
		guards.append(r)
	var badge := Style.label("RACCOON SECURITY (UNLICENSED)", 22, Color.WHITE, Style.ui_font(900))
	badge.add_theme_color_override("font_outline_color", Style.INK)
	badge.add_theme_constant_override("outline_size", 8)
	badge.position = Vector2(120, 330)
	add_child(badge)
	var t := create_tween().set_parallel(true)
	t.tween_property(guards[0], "position:x", 170.0, 0.6).set_trans(Tween.TRANS_BACK)
	t.tween_property(guards[1], "position:x", 430.0, 0.6).set_trans(Tween.TRANS_BACK)
	await t.finished
	await dialogue.play(lines.slice(1))
	var lift := create_tween().set_parallel(true)
	lift.tween_property(_karen, "rotation", deg_to_rad(-80.0), 0.35)
	lift.tween_property(_karen, "position:y", 640.0, 0.35)
	await lift.finished
	var away := create_tween().set_parallel(true)
	for n in [_karen, guards[0], guards[1]]:
		away.tween_property(n, "position:x", n.position.x - 900.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await away.finished
	badge.queue_free()
	var stamp := Style.label("ESCORTED OUT", 120, Color("ff5252"), Style.ui_font(900))
	stamp.add_theme_color_override("font_outline_color", Color.WHITE)
	stamp.add_theme_constant_override("outline_size", 18)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.size = Vector2(1280, 160)
	stamp.position = Vector2(0, 220)
	stamp.pivot_offset = Vector2(640, 80)
	stamp.rotation_degrees = -8
	stamp.scale = Vector2(2.5, 2.5)
	add_child(stamp)
	Audio.play("stamp")
	create_tween().tween_property(stamp, "scale", Vector2.ONE, 0.15)
	var retry := Style.button("Return, Angrier", 26, Style.BLOOD)
	retry.position = Vector2(500, 430)
	retry.custom_minimum_size = Vector2(280, 64)
	add_child(retry)
	retry.grab_focus()
	GameState.trace("buttons")
	await retry.pressed
	retry.queue_free()
	stamp.queue_free()
	for g in guards:
		g.queue_free()
	_karen.rotation = 0.0
	_karen.position = Vector2(-200, 760)
	Audio.play("whoosh")
	var back := create_tween()
	back.tween_property(_karen, "position", Vector2(300, 760), 0.4).set_trans(Tween.TRANS_BACK)
	await back.finished
	await dialogue.play([{"who": "karen", "text": "I'm BACK. I went to my car, I took my earrings out, and I'm ANGRIER."}])
