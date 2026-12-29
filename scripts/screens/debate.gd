extends Control
## Boss debate (Ace Attorney parody): the chapter's boss makes an argument, the player picks
## Karen's rhetorical move against the clock (which waits a moment so the argument can be read).
## The right move lands a hit (the chapter's `hits` caption in a strip under the HUD); a wrong move
## or a timeout costs Credibility, and losing all of it gets Karen escorted out by raccoon
## security, then back in for the same round. Each move lists its "tells" (the kind of argument it
## beats) under its button until it has landed twice, across runs (always with Relaxed Timers).
## The last hit is a knockout: freeze, zoom, K.O. stamp, caption. Every pick is shouted in a comic
## cut-in, and a wrong one gets the boss's counter-shout. A pre-empted move stays clickable as a
## trap that costs two Credibility. The boss, backdrop, moves and rounds come from the chapter's
## `debate` data; `consume_moves` retires each move once it has been used.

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
var _hud: Array[CanvasItem] = []
var _slam: Label
var _lines: Control
var _cred := CREDIBILITY
var _cred_bar: HBoxContainer
var _timer_bar: ProgressBar
var _teach_label: Label
var _time_left := 0.0
var _timing := false
var _combo := 0
var _combo_label: Label
var _wrong := 0
var _timeouts := 0
var _escorts := 0
var _instant := 0
var _boss_x := 0.0
var _consume_noted := false
var _grace := 0.0

const CREDIBILITY := 3
const ANSWER_TIME := 8.0
const ARG_BOTTOM := 548.0
const CUT_Y := 500.0
const SLAMS := ["EXCUSE ME?!", "EXCUSE ME?!?!", "I'M SORRY, WHAT?!", "MANAGER. NOW."]
const INSTANT_TIME := 2.0
const SHOUTS := {
	"problematic": "PROBLEMATIC!",
	"unsafe": "I FEEL UNSAFE!",
	"lived": "LIVED EXPERIENCE!",
	"your_manager": "YOUR MANAGER. NOW.",
	"research": "DO YOUR OWN RESEARCH!",
	"tears": "*SOB* *SOB* *CHECKS PHONE*",
}
const STAMPS := ["ESCORTED OUT", "ESCORTED OUT (AGAIN)", "BANNED FROM THE BUILDING", "RACCOON SECURITY KNOWS HER BY NAME"]
const RETURNS := ["Return, Angrier", "Return, Even Angrier", "Return in a Wig", "Return in a Different Wig"]
const PREEMPT_LINES := [
	{"who": "system", "text": "It was pre-empted. Karen used it anyway. Two Credibility, gone. The crowd is filming vertically."},
]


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
	bg.material = _desaturate(0.6)
	_stage.add_child(bg)
	var wash := ColorRect.new()
	wash.size = Vector2(1280, 720)
	wash.color = Color(_d.get("wash", "#2D2446"), 0.45 if not _d.has("wash") else 0.3)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(wash)
	_lines = Control.new()
	_lines.size = Vector2(1280, 720)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_speed_lines)
	_stage.add_child(_lines)
	_karen = _portrait("res://assets/art/karen.png", Vector2(300, 760), 1.35)
	_karen.texture = Style.karen_tex()
	var boss: Dictionary = _d["boss"]
	_boss = _portrait(boss["tex"], Vector2(boss["feet"][0], boss["feet"][1]), boss.get("scale", 1.35))
	_boss.flip_h = boss.get("flip", false)
	_boss_x = _boss.position.x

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
	arg_panel.position = Vector2(150, ARG_BOTTOM - 70)
	arg_panel.custom_minimum_size = Vector2(980, 0)
	arg_panel.resized.connect(func(): arg_panel.position.y = ARG_BOTTOM - arg_panel.size.y)
	add_child(arg_panel)
	_argument = Style.label("", 20, Style.INK, Style.ui_italic())
	_argument.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_argument.custom_minimum_size = Vector2(940, 0)
	arg_panel.add_child(_argument)
	_prompt = Style.label("Choose Karen's rhetorical move:", 16, Color.WHITE, Style.ui_font(900))
	_prompt.add_theme_color_override("font_outline_color", Style.INK)
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.position = Vector2(150, ARG_BOTTOM + 2)
	add_child(_prompt)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.position = Vector2(440, ARG_BOTTOM + 6)
	_timer_bar.size = Vector2(690, 14)
	_timer_bar.max_value = _answer_time()
	_timer_bar.add_theme_stylebox_override("background", Style.panel(Color(0, 0, 0, 0.45), 8, Color.WHITE, 2, false))
	_timer_bar.add_theme_stylebox_override("fill", Style.panel(Style.MINT, 8, Color.WHITE, 0, false))
	_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_timer_bar)
	var moves: Array = _d["moves"]
	_moves = GridContainer.new()
	_moves.columns = moves.size() if moves.size() <= 4 else 3
	_moves.position = Vector2(150, ARG_BOTTOM + 28)
	_moves.add_theme_constant_override("h_separation", 12)
	_moves.add_theme_constant_override("v_separation", 8)
	add_child(_moves)
	for m in moves:
		var b := Style.button(m["label"], 17 if _moves.columns == 4 else 19, Style.LILAC_DARK)
		var w := 236.0 if _moves.columns == 4 else 318.0
		b.custom_minimum_size = Vector2(w, 50)
		b.clip_text = true
		b.add_theme_stylebox_override("disabled", Style.panel(Color(0.32, 0.28, 0.42), 14))
		b.set_meta("label", m["label"])
		b.set_meta("id", m["id"])
		var tag: String = m.get("tag", "") if _show_tag(m["id"]) else ""
		if tag != "":
			b.custom_minimum_size.y = 62
			for st in ["normal", "hover", "pressed", "focus", "disabled"]:
				(b.get_theme_stylebox(st) as StyleBoxFlat).content_margin_bottom = 18
			var tl := Style.label(tag, 11 if _moves.columns == 4 else 12, Color(1, 1, 1, 0.78), Style.ui_font(700))
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tl.position = Vector2(0, 40)
			tl.size = Vector2(w, 18)
			tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(tl)
		b.pressed.connect(func(): _move_chosen.emit(m["id"]))
		_moves.add_child(b)
	_show_moves(false)
	for c in get_children():
		if c != _stage:
			_hud.append(c)

	_flash = ColorRect.new()
	Style.full_rect(_flash)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_slam = Style.label("", 54, Color("fff176"), Style.impact_font())
	_slam.add_theme_color_override("font_outline_color", Style.INK)
	_slam.add_theme_constant_override("outline_size", 12)
	_slam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slam.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0.1, 0.06, 0.16, 0.85)
	strip.border_color = Style.HAZARD
	strip.border_width_top = 4
	strip.border_width_bottom = 4
	_slam.add_theme_stylebox_override("normal", strip)
	_slam.size = Vector2(1280, 84)
	_slam.position = Vector2(0, 318)
	_slam.pivot_offset = Vector2(640, 42)
	_slam.hide()
	add_child(_slam)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_run.call_deferred()


static func _desaturate(amount: float) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float amount;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(c.rgb, vec3(g), amount), c.a);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("amount", amount)
	return m


## Fades the bars, prompt and move buttons out of the way of a freeze frame (or back in).
func _set_hud(on: bool) -> void:
	var t := create_tween().set_parallel(true)
	for c in _hud:
		t.tween_property(c, "modulate:a", 1.0 if on else 0.0, 0.12)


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
	_time_left = _answer_time()
	_timer_bar.value = _time_left
	(_timer_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Style.MINT
	_argument.get_parent().visible = on
	if on:
		if is_instance_valid(_teach_label):
			_teach_label.queue_free()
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
	var rounds: Array = d["rounds"]
	for ri in rounds.size():
		var round: Dictionary = rounds[ri]
		var later: Array = rounds.slice(ri + 1).map(func(r): return r["answer"])
		var first_try := true
		while true:
			_argument.text = "%s: \"%s\"" % [boss["label"], round["argument"]]
			_grace = clampf(0.35 * round["argument"].split(" ", false).size() / 3.0, 1.2, 3.0) * GameState.timer_scale()
			Audio.play("blip_npc", 0.8, -6.0)
			_preempt(round.get("preempt", ""))
			_set_karen("")
			_show_moves(true)
			GameState.trace("debate_moves")
			var move: String = await _move_chosen
			var took := _answer_time() - _time_left
			_show_moves(false)
			var trapped: bool = move != "" and move == round.get("preempt", "")
			_preempt("")
			Audio.play("click")
			if move != "":
				await _cut_in(SHOUTS.get(move, "EXCUSE ME?!"), load("res://assets/art/karen_bust_outraged.png"), true)
			if d.get("consume_moves", false) and move != "" and not move in later:
				_retire(move)
			if move == round["answer"]:
				GameState.count_move(move)
				_combo = _combo + 1 if first_try else 1
				GameState.count_max("best_combo", _combo)
				var instant := first_try and took <= INSTANT_TIME
				if instant:
					_instant += 1
				_set_karen("smug")
				await _excuse_me(instant, ri)
				await dialogue.play(round["win"])
				await _lose_composure()
				await _note_retired()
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
				_set_karen("outraged")
				await _cut_in(_d.get("counter", "NO, MA'AM."), _boss.texture, false)
				Audio.play("buzzer", 1.2, -8.0)
				await dialogue.play(round["wrong"].get(move, d["wrong_default"]))
				if trapped:
					GameState.trace("preempt_trap")
					await dialogue.play(PREEMPT_LINES)
					if _cred > 1:
						await _lose_credibility()
			await _lose_credibility()
			await _teach(round["answer"])
			await _note_retired()
	await get_tree().create_timer(0.4).timeout
	GameState.record_score("debate", 100.0 - _wrong * 20.0 - _timeouts * 10.0 - _escorts * 20.0 + _instant * 5.0)
	GameState.set_flag("%s_debate_won" % data["id"])
	GameState.apply(d.get("effects", {}))
	await dialogue.play(d["outro"])
	finished.emit("next")


## Retires a used move for the rest of the debate (the finale's Chronicle records every argument).
func _retire(move: String) -> void:
	for b in _moves.get_children():
		if b is Button and b.has_meta("label") and _move_id(b) == move:
			b.set_meta("locked", true)
			b.disabled = true
			b.text = "RECORDED: %s" % b.get_meta("label")


## The boss shuts one move down before Karen can use it, so the player has to read past the
## obvious keyword. The button stays live as a trap. An empty move restores every pre-empted button.
func _preempt(move: String) -> void:
	for b in _moves.get_children():
		if not (b is Button and b.has_meta("label")):
			continue
		if b.has_meta("preempted"):
			b.remove_meta("preempted")
			b.text = b.get_meta("label")
			b.modulate = Color.WHITE
		if move != "" and _move_id(b) == move and not b.has_meta("locked"):
			b.set_meta("preempted", true)
			b.text = "PRE-EMPTED (-2)"
			b.modulate = Color(1, 0.75, 0.75, 0.8)
			GameState.trace("preempt " + move)


func _move_id(b: Button) -> String:
	return String(b.get_meta("id"))


## After an escort the four buttons change seats, so the retry is a read, not the same click.
## The tell still names the same move; only the seats change.
func _shuffle_moves() -> void:
	var buttons: Array = _moves.get_children()
	buttons.shuffle()
	for i in buttons.size():
		_moves.move_child(buttons[i], i)


func _note_retired() -> void:
	if _consume_noted or not _d.get("consume_moves", false):
		return
	_consume_noted = true
	await dialogue.play(_d.get("consume_line", [{"who": "system", "text": "The Chronicle has recorded that argument. Karen cannot use it again."}]))


func _excuse_me(instant := false, round_index := 0) -> void:
	Audio.play("objection")
	var power := mini(_combo, SLAMS.size())
	var hits: Array = _d.get("hits", [])
	_slam.text = hits[round_index] if round_index < hits.size() else SLAMS[power - 1]
	_slam.visible = _slam.text != ""
	var fs := 54
	while fs > 28 and _slam.get_theme_font("font").get_string_size(_slam.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 1080.0:
		fs -= 2
	_slam.add_theme_font_size_override("font_size", fs)
	_slam.scale = Vector2(1.0, 2.2)
	_flash.color.a = 0.85
	var t := create_tween().set_parallel(true)
	t.tween_property(_slam, "scale", Vector2.ONE * (1.0 + 0.08 * (power - 1)), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_flash, "color:a", 0.0, 0.35)
	_stage.scale = Vector2.ONE
	t.tween_property(_stage, "scale", Vector2.ONE * (1.08 + 0.04 * power), 0.12)
	t.tween_property(_stage, "position", -Vector2(990, 400) * (0.08 + 0.04 * power), 0.12)
	var tags := []
	if _combo >= 2:
		tags.append("COMBO x%d" % _combo)
	if instant:
		tags.append("INSTANT TAKE +5")
		_float_text("\"You're welcome, %s. That was ME.\"" % GameState.streamer_vars()["streamer"], Vector2(380, 430), Color.WHITE, 22)
	_combo_label.text = "   ".join(tags)
	if not tags.is_empty():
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


## The boss takes the hit: knocked back and squashed, "-1 COMPOSURE" floats up, and on the last
## round they topple (or, for the kind ones, simply excuse themselves) under a caption.
func _lose_composure() -> void:
	_composure -= 1
	var seg: Panel = _composure_bar.get_child(_composure)
	seg.add_theme_stylebox_override("panel", Style.panel(Color(0.3, 0.3, 0.3, 0.6), 6, Color.WHITE, 2, false))
	var k: float = _d["boss"].get("scale", 1.35)
	var push: float = 26.0 * (_d["rounds"].size() - _composure)
	var t := create_tween()
	t.tween_property(_boss, "position:x", _boss_x + push, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_boss, "scale", Vector2(k * 1.12, k * 0.88), 0.1)
	t.parallel().tween_property(_boss, "rotation", deg_to_rad(5.0 * (_d["rounds"].size() - _composure)), 0.1)
	t.tween_property(_boss, "scale", Vector2(k, k), 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_boss.modulate = Color(1, 0.9, 0.9).darkened(0.36 * (1.0 - float(_composure) / _d["rounds"].size()))
	if _composure > 0:
		_float_text("-1 COMPOSURE", Vector2(_boss_x - 40, 150), Color("fff176"))
		Audio.play("crack", 1.3, -6.0)
		return
	await t.finished
	await _knockout()
	Audio.play("sad_trombone", 1.0, -8.0)
	var exit_time := _boss_exit(_d.get("ko", "blast" if _d.get("boss_topple", true) else ""))
	if _d.has("boss_fall"):
		var cap := Style.label(_d["boss_fall"], 40, Color.WHITE, Style.ui_font(900))
		cap.add_theme_color_override("font_outline_color", Style.BLOOD)
		cap.add_theme_constant_override("outline_size", 12)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.size = Vector2(1280, 60)
		# Above Karen's face (her head starts near y 193) and clear of the hidden HUD.
		cap.position = Vector2(0, 36)
		cap.pivot_offset = Vector2(640, 30)
		cap.scale = Vector2(1.8, 1.8)
		cap.z_index = 6
		add_child(cap)
		GameState.trace("boss_fall")
		var ct := create_tween()
		ct.tween_property(cap, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		ct.tween_interval(2.0 if not Dialogue.skipping() else 0.4)
		ct.tween_property(cap, "modulate:a", 0.0, 0.4)
		ct.tween_callback(cap.queue_free)
		await ct.finished
	else:
		await get_tree().create_timer(maxf(1.2, exit_time) if not Dialogue.skipping() else 0.3).timeout
	_set_hud(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Fighting-game finish on the last hit: white flash, the frame freezes and pushes in on the boss,
## and a K.O. stamp lands before the caption.
func _knockout() -> void:
	GameState.trace("knockout")
	var quick := Dialogue.skipping()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_flash.color.a = 1.0
	Audio.play("impact", 0.6, -2.0)
	var z := create_tween().set_parallel(true)
	z.tween_property(_flash, "color:a", 0.0, 0.25)
	z.tween_property(_stage, "scale", Vector2(1.2, 1.2), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var mid := (_karen.position.x + _boss_x) / 2.0
	var focus := (Vector2(640, 330) - Vector2(mid, 330) * 1.2).clamp(Vector2(1280, 720) * -0.2, Vector2.ZERO)
	_set_hud(false)
	z.tween_property(_stage, "position", focus, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	z.tween_property(_stage, "modulate", Color(0.8, 0.78, 0.85), 0.25)
	await z.finished
	var ko := Style.label("K.O.", 280, Color("ffd23f"), Style.impact_font())
	ko.add_theme_color_override("font_outline_color", Style.INK)
	ko.add_theme_constant_override("outline_size", 30)
	ko.add_theme_color_override("font_shadow_color", Style.BLOOD)
	ko.add_theme_constant_override("shadow_offset_x", 12)
	ko.add_theme_constant_override("shadow_offset_y", 12)
	ko.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ko.size = Vector2(1280, 420)
	ko.position = Vector2(0, 120)
	ko.pivot_offset = Vector2(640, 210)
	ko.rotation_degrees = -10
	ko.scale = Vector2(3, 3)
	add_child(ko)
	Audio.play("stamp", 0.8)
	var k := create_tween()
	k.tween_property(ko, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
	k.tween_interval(0.2 if quick else 1.2)
	k.tween_property(ko, "modulate:a", 0.0, 0.2)
	k.tween_callback(ko.queue_free)
	await k.finished
	var back := create_tween().set_parallel(true)
	back.tween_property(_stage, "scale", Vector2.ONE, 0.25)
	back.tween_property(_stage, "position", Vector2.ZERO, 0.25)
	back.tween_property(_stage, "modulate", Color.WHITE, 0.25)
	await back.finished


## Each boss leaves in character (data key `ko`). Starts the gag's tweens and returns how long
## the caption should hold so the gag plays out before the review.
func _boss_exit(kind: String) -> float:
	var k := _boss.scale.x
	var head := _boss.position + Vector2(0, -_boss.texture.get_height() * k)
	match kind:
		"badge":
			_ko_badge(head, k)
			return 1.9
		"wig":
			_ko_wig(head, k)
			return 1.8
		"autoreply":
			_ko_autoreply()
			return 2.1
		"tip_over":
			_ko_tip_over(head, k)
			return 1.8
		"kettle":
			_ko_kettle(head, k)
			return 2.0
		"quill":
			_ko_quill(head, k)
			return 1.9
		"blast":
			_blast_off()
	return 1.2


func _ko_prop(path: String, pos: Vector2, k := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.position = pos
	s.scale = Vector2(k, k)
	_stage.add_child(s)
	return s


func _ko_tag(text: String, size: int, fill: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Style.panel(fill, 8, Style.INK, 3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var l := Style.label(text, size, fg, Style.ui_font(900))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	p.reset_size()
	p.pivot_offset = p.size / 2.0
	return p


## Gary: his MANAGER badge flips to FORMER, he shrinks and scurries off.
func _ko_badge(head: Vector2, k: float) -> void:
	var badge := _ko_tag("MANAGER", 26, Color("fff176"), Style.INK)
	badge.position = Vector2(_boss_x - badge.size.x / 2.0, head.y + 150)
	var label: Label = badge.get_child(0)
	var t := create_tween()
	t.tween_property(badge, "scale:x", 0.0, 0.14).set_delay(0.15)
	t.tween_callback(func():
		label.text = "FORMER MANAGER"
		badge.reset_size()
		badge.position.x = _boss_x - badge.size.x / 2.0
		badge.pivot_offset = badge.size / 2.0
		Audio.play("stamp", 1.4, -6.0))
	t.tween_property(badge, "scale:x", 1.0, 0.14)
	t.tween_property(_boss, "scale", Vector2(k, k) * 0.45, 0.25).set_trans(Tween.TRANS_BACK)
	t.tween_property(badge, "position:y", 600.0, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(badge, "rotation", 0.3, 0.35)
	var x := _boss.position.x
	for i in 4:
		x += 120.0
		t.tween_callback(func(): Audio.play("blip_npc", 2.2, -8.0))
		t.tween_property(_boss, "position", Vector2(x - 60.0, _boss.position.y - 40.0), 0.09)
		t.tween_property(_boss, "position", Vector2(x, _boss.position.y), 0.09)


## Judge Marsh: drops through the floor and his wig hangs in the air for a beat before falling.
func _ko_wig(head: Vector2, k: float) -> void:
	var wig := _ko_prop("res://assets/art/ko_wig.png", head + Vector2(-6, 58), k * 0.85)
	wig.modulate.a = 0.0
	Audio.play("whoosh", 0.6, -4.0)
	var t := create_tween()
	t.tween_property(_boss, "position:y", _boss.position.y + 720.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(wig, "modulate:a", 1.0, 0.05)
	t.tween_property(wig, "rotation", 0.12, 0.1)
	t.tween_property(wig, "rotation", -0.12, 0.2)
	t.tween_property(wig, "rotation", 0.0, 0.1)
	t.tween_interval(0.6)
	t.tween_property(wig, "position:y", 760.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(wig, "rotation", 2.6, 0.35)
	t.tween_callback(func(): Audio.play("crack", 0.6, -6.0))


## Dale: greys out while out-of-office replies bounce around the screen.
func _ko_autoreply() -> void:
	var t0 := create_tween().set_parallel(true)
	t0.tween_property(_boss, "modulate", Color(0.55, 0.55, 0.6, 0.35), 0.4)
	var panels: Array = []
	var starts := [Vector2(140, 120), Vector2(620, 360), Vector2(300, 470)]
	var vels := [Vector2(520, 380), Vector2(-460, 420), Vector2(400, -500)]
	for i in 3:
		var p := _ko_tag("AUTOMATIC REPLY: Dale is OUT OF OFFICE.\nFor urgent matters, please contact Karen.", 20, Color.WHITE, Style.INK)
		p.position = starts[i]
		p.scale = Vector2.ZERO
		panels.append(p)
		var pop := create_tween()
		pop.tween_interval(0.18 * i)
		pop.tween_callback(func(): Audio.play("ring", 1.6 + 0.2 * i, -10.0))
		pop.tween_property(p, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	var move := func(t: float) -> void:
		for i in panels.size():
			var p: PanelContainer = panels[i]
			var span := Vector2(1280, 650) - p.size
			var raw: Vector2 = starts[i] + vels[i] * t
			p.position = Vector2(_bounce(raw.x, span.x), _bounce(raw.y, span.y))
	var tw := create_tween()
	tw.tween_method(move, 0.0, 1.9, 1.9)
	for p in panels:
		tw.parallel().tween_property(p, "modulate:a", 0.0, 0.3).set_delay(1.7)
	tw.tween_callback(func():
		for p in panels:
			p.queue_free())


static func _bounce(v: float, span: float) -> float:
	var m := fposmod(v, span * 2.0)
	return m if m <= span else span * 2.0 - m


## Socrates: tips over backwards and his chamomile goes flying; then he is muted.
func _ko_tip_over(head: Vector2, k: float) -> void:
	var cup := _ko_prop("res://assets/art/ko_cup.png", Vector2(_boss_x - 70, head.y + 250), k * 0.8)
	Audio.play("whoosh", 1.3, -6.0)
	var t := create_tween().set_parallel(true)
	# Feet sit below the frame, so he falls forward toward Karen to stay in shot.
	t.tween_property(_boss, "rotation", -1.17, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(cup, "position:x", cup.position.x - 260.0, 0.8)
	t.tween_property(cup, "rotation", -TAU * 1.5, 0.8)
	var arc := create_tween()
	arc.tween_property(cup, "position:y", cup.position.y - 180.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arc.tween_property(cup, "position:y", 700.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	arc.tween_callback(func(): Audio.play("crack", 1.6, -4.0))
	var muted := _ko_tag("MUTED", 40, Color("d8d4e2"), Style.INK)
	muted.position = Vector2(_boss_x - 260, 400)
	muted.scale = Vector2.ZERO
	arc.tween_callback(func(): Audio.play("stamp", 1.2, -4.0))
	arc.tween_property(muted, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)


## The vicar: no hard feelings. He picks up the kettle and pops off to make tea.
func _ko_kettle(head: Vector2, k: float) -> void:
	var kettle := Sprite2D.new()
	kettle.texture = load("res://assets/art/ko_kettle.png")
	kettle.scale = Vector2.ONE * (0.9 / k)
	kettle.position = Vector2(0, -_boss.texture.get_height() * 0.4)
	kettle.modulate.a = 0.0
	_boss.add_child(kettle)
	var bubble := _ko_tag("Back in a tick! Biscuit?", 22, Color.WHITE, Style.INK)
	bubble.position = Vector2(_boss_x - bubble.size.x / 2.0, head.y + 80)
	bubble.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_boss, "rotation", 0.0, 0.2)
	t.parallel().tween_property(_boss, "modulate", Color.WHITE, 0.2)
	t.tween_callback(func():
		_boss.flip_h = not _boss.flip_h
		Audio.play("grass", 1.0, -6.0))
	t.tween_property(kettle, "modulate:a", 1.0, 0.15)
	t.parallel().tween_property(bubble, "modulate:a", 1.0, 0.15)
	t.tween_interval(0.35)
	t.tween_property(_boss, "position:x", 1500.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(bubble, "position:x", 1500.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


## The historian: his quill snaps in two and he is shadowbanned from his own chronicle.
func _ko_quill(head: Vector2, k: float) -> void:
	var tex: Texture2D = load("res://assets/art/ko_quill.png")
	var halves: Array = []
	for i in 2:
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = Rect2(0, 0 if i == 0 else tex.get_height() / 2.0, tex.get_width(), tex.get_height() / 2.0)
		var s := Sprite2D.new()
		s.texture = a
		s.scale = Vector2(k, k) * 0.9
		s.position = Vector2(_boss_x - 90, head.y + 230 + (i * 2 - 1) * tex.get_height() * 0.22 * k)
		_stage.add_child(s)
		halves.append(s)
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_callback(func(): Audio.play("crack", 1.0, -2.0))
	t.tween_property(halves[0], "position", halves[0].position + Vector2(-90, -120), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(halves[0], "rotation", -1.4, 0.5)
	t.parallel().tween_property(halves[1], "position", halves[1].position + Vector2(70, 160), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(halves[1], "rotation", 1.1, 0.5)
	t.tween_property(_boss, "modulate", Color(1, 1, 1, 0.12), 0.45)
	for h in halves:
		t.parallel().tween_property(h, "modulate:a", 0.0, 0.45)
	var hidden := _ko_tag("This account's history\nhas been hidden.", 22, Color("d8d4e2"), Color("4a3620"))
	hidden.position = Vector2(_boss_x - hidden.size.x / 2.0, head.y + 140)
	hidden.modulate.a = 0.0
	t.tween_property(hidden, "modulate:a", 1.0, 0.2)


## Cartoon exit: the beaten boss spins up and out of frame and leaves a twinkle behind.
func _blast_off() -> void:
	Audio.play("impact", 0.7, -4.0)
	var k := _boss.scale.x
	var fly := create_tween().set_parallel(true)
	fly.tween_property(_boss, "position", Vector2(1200, 150), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.tween_property(_boss, "rotation", TAU * 2.5, 0.7)
	fly.tween_property(_boss, "scale", Vector2(k, k) * 0.08, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fly.finished
	_boss.hide()
	var star := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(Vector2.from_angle(i * TAU / 8.0) * (34.0 if i % 2 == 0 else 8.0))
	star.polygon = pts
	star.color = Color("fff6a8")
	star.position = Vector2(1200, 150)
	star.scale = Vector2.ZERO
	add_child(star)
	Audio.play("combo", 2.0, -6.0)
	var tw := create_tween()
	tw.tween_property(star, "scale", Vector2.ONE * 1.4, 0.12)
	tw.parallel().tween_property(star, "rotation", PI / 2.0, 0.5)
	tw.tween_property(star, "scale", Vector2.ZERO, 0.3)
	tw.tween_callback(star.queue_free)


## After a miss, shows which move would have landed, so a failure teaches the tell.
func _teach(answer: String) -> void:
	var m: Dictionary = {}
	for mv in _d["moves"]:
		if mv["id"] == answer:
			m = mv
	if m.is_empty():
		return
	var text := "IT WAS: %s" % m["label"]
	if m.get("tag", "") != "":
		text += "   (%s)" % m["tag"]
	var l := Style.label(text, 26, Color("fff176"), Style.ui_font(900))
	l.add_theme_color_override("font_outline_color", Style.INK)
	l.add_theme_constant_override("outline_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(1280, 40)
	l.position = Vector2(0, 410)
	l.z_index = 4
	add_child(l)
	_teach_label = l
	GameState.trace("teach " + answer)
	var t := create_tween()
	t.tween_interval(1.4 if not Dialogue.skipping() else 0.3)
	t.tween_property(l, "modulate:a", 0.0, 0.3)
	t.tween_callback(l.queue_free)
	await get_tree().create_timer(0.9 if not Dialogue.skipping() else 0.2).timeout


func _float_text(text: String, pos: Vector2, color: Color, size := 30) -> Label:
	var l := Style.label(text, size, color, Style.ui_font(900))
	l.add_theme_color_override("font_outline_color", Style.INK)
	l.add_theme_constant_override("outline_size", 8)
	l.position = pos
	add_child(l)
	var t := create_tween().set_parallel(true)
	t.tween_property(l, "position:y", pos.y - 60.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.6)
	t.chain().tween_callback(l.queue_free)
	return l


const COMMON_TIMEOUT := [
	{"who": "karen", "text": "I... ummm... The thing is... you're... BAD?"},
	{"who": "system", "text": "Karen has frozen. The crowd has noticed. Someone is filming."},
]
const ESCORT_LINES := [
	{"who": "system", "text": "Karen has run out of Credibility. Raccoon Security has been called. Nobody called them."},
	{"who": "karen", "text": "Unhand me! Do you know who I am? I am a STAKEHOLDER!"},
	{"who": "raccoon", "text": "Ma'am. You're making a scene. That's OUR job."},
]
const ESCORT_REPEAT := [
	{"who": "system", "text": "Raccoon Security has sent more raccoons. They are not paid more."},
	{"who": "raccoon", "text": "Ma'am, this is your third time. We've started a punch card."},
]
const RETURN_LINES := [
	"I'm BACK. I went to my car, I took my earrings out, and I'm ANGRIER.",
	"I'm back. My sunglasses are now ON my FACE. That's a different Karen.",
	"I'm back. I called my sister. She AGREES with me.",
]


func _process(delta: float) -> void:
	if not _timing or dialogue.active:
		return
	if _grace > 0.0:
		_grace -= delta
		return
	_time_left -= delta
	_timer_bar.value = _time_left
	var fill := _timer_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = Style.MINT if _time_left > _answer_time() * 0.35 else Style.BLOOD
	if _time_left <= 0.0:
		_timing = false
		_move_chosen.emit("")


func _paint_cred() -> void:
	for i in CREDIBILITY:
		var on := i < _cred
		var seg: Panel = _cred_bar.get_child(i)
		seg.add_theme_stylebox_override("panel", Style.panel(Style.HAZARD if on else Color(0.3, 0.3, 0.3, 0.6), 6, Color.WHITE, 2, false))


func _lose_credibility() -> void:
	_cred -= 1
	_paint_cred()
	_karen.modulate = Color(1.0, 0.55, 0.55)
	create_tween().tween_property(_karen, "modulate", Color.WHITE, 0.4)
	_flush()
	var barks: Array = data.get("strike_barks", [])
	if _cred > 0 and not barks.is_empty():
		_float_text("\"%s\"" % barks[(_wrong + _timeouts) % barks.size()], Vector2(70, 200), Color.WHITE, 22)
	var t := create_tween()
	for i in 4:
		t.tween_property(_karen, "position:x", 300.0 + (12.0 if i % 2 == 0 else -12.0), 0.04)
	t.tween_property(_karen, "position:x", 300.0, 0.04)
	if _cred > 0:
		return
	await _escorted_out()
	_cred = CREDIBILITY
	_paint_cred()
	_flush()


## Karen's skin goes blotchier with every strike (jacket and hair keep their colour), so any
## frame of a debate shows who is losing.
func _flush() -> void:
	if _karen.material == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
uniform float amount = 0.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float ratio = c.g / max(c.r, 0.001);
	float skin = (1.0 - smoothstep(0.66, 0.74, ratio)) * smoothstep(0.4, 0.5, ratio) * step(0.45, c.r);
	float blotch = 0.5 + 0.5 * sin(UV.x * 61.0 + sin(UV.y * 37.0) * 3.0) * sin(UV.y * 53.0 + UV.x * 11.0);
	vec3 hot = c.rgb * vec3(1.12, 0.72, 0.7);
	COLOR = vec4(mix(c.rgb, hot, clamp(amount * skin * blotch, 0.0, 0.85)), c.a);
}"""
		_karen.material = ShaderMaterial.new()
		(_karen.material as ShaderMaterial).shader = sh
		(_karen.material as ShaderMaterial).set_shader_parameter("amount", 0.0)
	var lost := float(CREDIBILITY - _cred) / CREDIBILITY
	create_tween().tween_method(func(v: float): (_karen.material as ShaderMaterial).set_shader_parameter("amount", v),
			float((_karen.material as ShaderMaterial).get_shader_parameter("amount")), lost, 0.4)


## The fail state: raccoon security lifts Karen like a plank and the frame freezes on it. More
## raccoons come each time. She returns, angrier.
func _escorted_out() -> void:
	_escorts += 1
	GameState.apply({"count": {"escorts": 1}})
	GameState.trace("escorted_out")
	Audio.play("siren", 1.0, -6.0)
	var lines: Array = _d.get("escort", ESCORT_LINES)
	if _escorts == 1:
		await dialogue.play(lines.slice(0, 1))
	else:
		await dialogue.play([ESCORT_REPEAT[mini(_escorts - 2, ESCORT_REPEAT.size() - 1)]])
	var count := mini(2 * _escorts, 6)
	var guards: Array[Sprite2D] = []
	var targets: Array[float] = []
	for i in count:
		var left := i % 2 == 0
		var row := i / 2
		var r := _portrait("res://assets/art/raccoon.png", Vector2(-120.0 - 80.0 * row if left else 1400.0 + 80.0 * row, 690.0 - 14.0 * row), 1.35 - 0.12 * row)
		r.flip_h = not left
		r.z_index = -row
		guards.append(r)
		targets.append(330.0 - 90.0 * row if left else 640.0 + 90.0 * row)
	var badge := Style.label("RACCOON SECURITY (UNLICENSED)", 22, Color.WHITE, Style.ui_font(900))
	badge.add_theme_color_override("font_outline_color", Style.INK)
	badge.add_theme_constant_override("outline_size", 8)
	badge.position = Vector2(120, 330)
	add_child(badge)
	var t := create_tween().set_parallel(true)
	for i in count:
		t.tween_property(guards[i], "position:x", targets[i], 0.6 + 0.12 * (i / 2)).set_trans(Tween.TRANS_BACK)
	await t.finished
	var sign: Control = null
	if count >= 6:
		sign = _wet_floor()
	if _escorts == 1:
		await dialogue.play(lines.slice(1))
	# The front pair of guards hoists her: one combined sprite of two raccoons carrying the plank.
	var carried := _portrait("res://assets/art/karen_escorted_raccoons.png", Vector2(480, 720), 1.15)
	carried.z_index = 2
	_karen.visible = false
	for g in guards.slice(0, 2):
		g.visible = false
	var lift := create_tween()
	lift.tween_property(carried, "position:y", 655.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await lift.finished
	badge.queue_free()
	# Freeze frame on the plank, then the stamp lands on her.
	Audio.play("scratch")
	_set_hud(false)
	_flash.color.a = 0.9
	var zoom := create_tween().set_parallel(true)
	zoom.tween_property(_flash, "color:a", 0.0, 0.3)
	zoom.tween_property(_stage, "modulate", Color(0.62, 0.6, 0.66), 0.12)
	zoom.tween_property(_stage, "scale", Vector2(1.12, 1.12), 0.12)
	zoom.tween_property(_stage, "position", Vector2(-70, -55), 0.12)
	await zoom.finished
	var rec := _camcorder()
	var stamp_text: String = STAMPS[mini(_escorts - 1, STAMPS.size() - 1)]
	var stamp := Style.label(stamp_text, 120 if stamp_text.length() <= 20 else 72, Style.HAZARD, Style.impact_font())
	stamp.add_theme_color_override("font_outline_color", Color.WHITE)
	stamp.add_theme_constant_override("outline_size", 18)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.size = Vector2(1280, 150)
	stamp.position = Vector2(0, 70)
	stamp.pivot_offset = Vector2(640, 75)
	stamp.rotation_degrees = -8
	stamp.scale = Vector2(2.5, 2.5)
	stamp.z_index = 5
	add_child(stamp)
	Audio.play("stamp")
	create_tween().tween_property(stamp, "scale", Vector2.ONE, 0.15)
	var tally := Style.label("Times escorted out: %d" % GameState.stat("escorts"), 22, Color.WHITE, Style.ui_font(900))
	tally.add_theme_color_override("font_outline_color", Style.BLOOD)
	tally.add_theme_constant_override("outline_size", 8)
	tally.position = Vector2(820, 640)
	tally.z_index = 5
	add_child(tally)
	var retry := Style.button(RETURNS[mini(_escorts - 1, RETURNS.size() - 1)], 26, Style.BLOOD)
	retry.position = Vector2(500, 620)
	retry.custom_minimum_size = Vector2(280, 64)
	retry.z_index = 5
	add_child(retry)
	retry.grab_focus()
	GameState.trace("buttons")
	await retry.pressed
	retry.queue_free()
	stamp.queue_free()
	tally.queue_free()
	rec.queue_free()
	var unfreeze := create_tween().set_parallel(true)
	unfreeze.tween_property(_stage, "modulate", Color.WHITE, 0.15)
	unfreeze.tween_property(_stage, "scale", Vector2.ONE, 0.15)
	unfreeze.tween_property(_stage, "position", Vector2.ZERO, 0.15)
	_set_hud(true)
	var away := create_tween().set_parallel(true)
	away.tween_property(carried, "position:x", carried.position.x + 1100.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for n in guards:
		away.tween_property(n, "position:x", n.position.x - 1000.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await away.finished
	carried.queue_free()
	for g in guards:
		g.queue_free()
	_karen.visible = true
	if sign:
		sign.queue_free()
	_karen.rotation = 0.0
	_karen.z_index = 0
	_set_karen("")
	_karen.position = Vector2(-200, 760)
	Audio.play("whoosh")
	var back := create_tween()
	back.tween_property(_karen, "position", Vector2(300, 760), 0.4).set_trans(Tween.TRANS_BACK)
	await back.finished
	await dialogue.play([{"who": "karen", "text": RETURN_LINES[(GameState.stat("escorts") - 1) % RETURN_LINES.size()]}])
	_shuffle_moves()


func _wet_floor() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.panel(Color("ffd54f"), 6, Style.INK, 3))
	var l := Style.label("CAUTION\nWET FLOOR\n(ma'am)", 18, Style.INK, Style.ui_font(900))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.position = Vector2(560, 560)
	p.rotation_degrees = 5
	add_child(p)
	return p


func _answer_time() -> float:
	return float(_d.get("answer_time", ANSWER_TIME)) * GameState.timer_scale()


func _show_tag(move: String) -> bool:
	return GameState.settings["relaxed"] or GameState.move_count(move) < 2


func _set_karen(mood: String) -> void:
	_karen.texture = Style.karen_tex(mood)
	_karen.offset = Vector2(-_karen.texture.get_width() / 2.0, -_karen.texture.get_height())


## A 0.7 s comic panel slammed across the screen: Karen's shout from the left, or the boss's
## counter-shout from the right.
func _cut_in(text: String, tex: Texture2D, from_left: bool) -> void:
	GameState.trace("shout " + text)
	var band := Control.new()
	band.size = Vector2(1280, 720)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	var speaker: Sprite2D = _karen if from_left else _boss
	speaker.visible = false
	var col := Style.HAZARD if from_left else Color("2f5f9c")
	var strip := Panel.new()
	strip.add_theme_stylebox_override("panel", Style.panel(col, 0, Color.WHITE, 8, false))
	strip.size = Vector2(1700, 210)
	strip.pivot_offset = strip.size / 2.0
	strip.position = Vector2(640, CUT_Y) - strip.size / 2.0
	strip.rotation_degrees = -5 if from_left else 5
	band.add_child(strip)
	var face := TextureRect.new()
	face.texture = tex
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.size = Vector2(440, 470) if from_left else Vector2(320, 560)
	face.flip_h = not from_left and _boss.flip_h
	face.position = Vector2(10, CUT_Y - 260) if from_left else Vector2(920, CUT_Y - 330)
	band.add_child(face)
	var l := Style.label(text, 76 if text.length() < 18 else 54, Color.WHITE, Style.ui_font(900))
	l.add_theme_color_override("font_outline_color", Style.INK)
	l.add_theme_constant_override("outline_size", 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = Vector2(820, 200)
	l.position = Vector2(420 if from_left else 80, CUT_Y - 100)
	l.pivot_offset = l.size / 2.0
	l.rotation_degrees = -5 if from_left else 5
	band.add_child(l)
	band.position.x = -1400 if from_left else 1400
	Audio.play("scratch" if from_left else "stamp", 1.0, -4.0)
	var t := create_tween()
	t.tween_property(band, "position:x", 0.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.45 if not Dialogue.skipping() else 0.1)
	t.tween_property(band, "modulate:a", 0.0, 0.15)
	var base := _stage.position
	for i in 6:
		_stage.position = base + Vector2(randf_range(-10, 10), randf_range(-8, 8))
		await get_tree().create_timer(0.03).timeout
	_stage.position = base
	await t.finished
	speaker.visible = true
	band.queue_free()


## The escort freeze frame as a bystander's phone video: corner brackets, REC and a timecode.
func _camcorder() -> Control:
	var c := Control.new()
	c.size = Vector2(1280, 720)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stamp := Time.get_ticks_msec() / 1000
	c.draw.connect(func():
		var w := Color(1, 1, 1, 0.9)
		for corner in [Vector2(40, 40), Vector2(1240, 40), Vector2(40, 680), Vector2(1240, 680)]:
			var sx := 1.0 if corner.x < 640 else -1.0
			var sy := 1.0 if corner.y < 360 else -1.0
			c.draw_line(corner, corner + Vector2(70 * sx, 0), w, 5)
			c.draw_line(corner, corner + Vector2(0, 70 * sy), w, 5)
		c.draw_circle(Vector2(1100, 84), 11, Style.HAZARD))
	var rec := Style.label("REC", 30, Color.WHITE, Style.ui_font(900))
	rec.position = Vector2(1120, 64)
	c.add_child(rec)
	var tc := Style.label("00:%02d:%02d:%02d  ·  1 viewer (Dennis)" % [stamp / 60 % 60, stamp % 60, randi() % 30], 20, Color.WHITE, Style.ui_font(800))
	tc.position = Vector2(70, 650)
	tc.add_theme_color_override("font_outline_color", Style.INK)
	tc.add_theme_constant_override("outline_size", 6)
	c.add_child(tc)
	c.z_index = 5
	add_child(c)
	return c
