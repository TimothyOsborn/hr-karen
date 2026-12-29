extends Control
## Chapter 4 mini-game, "Pile-On": a three-lane rhythm game. The Prodigal Son posted two thousand
## years ago and Karen has only just seen it. Dunks slide along the lanes; press the lane's key
## (Left/A, Down/S, Right/D, or click its pad) as each one reaches the line to quote-post it.
## Missed dunks are posted by Karen anyway. After the father posts, kind replies ("hearts") ride
## the lanes too: let those pass, because hitting one quote-dunks a well-wisher. The lanes speed up
## once the father forgives him. You can't lose; the son goes home regardless.

signal finished(next: String)

const HIT_X := 680.0
const SPAWN_X := 1300.0
const LANE_Y := [318.0, 414.0, 510.0]
const LANE_KEYS := [[KEY_LEFT, KEY_A], [KEY_DOWN, KEY_S], [KEY_RIGHT, KEY_D]]
const LANE_PADS := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT]
const LANE_GLYPHS := ["<\nA", "v\nS", ">\nD"]
const LANE_COLORS := ["f7b89a", "8fd6c1", "b79ce0"]
const PAD := 76.0
const WINDOW := 0.10
const RELAXED_WINDOW := 0.18
const PERFECT := 0.045
## Misses and stray presses in a row before Karen is shadowbanned (a score penalty and a flash).
const SHADOWBAN_AFTER := 8
const FEED := Rect2(40, 96, 560, 500)
const FEED_MAX := 4

var data: Dictionary
var g: Dictionary
var dialogue: Dialogue
var _notes: Array = []
var _pads: Array[Panel] = []
var _feed: VBoxContainer
var _post_stats: Label
var _father: PanelContainer
var _counter: Label
var _pop: Label
var _start_ms := 0
var _paused_ms := 0
var _running := false
var _travel := 1.8
var _next_tick := 0
var _beat := 0.5
var _lead := 2.5
var _hits := 0
var _posts := 0
var _combo := 0
var _best_combo := 0
var _father_shown := false
var _hearts_hit := 0
var _hearts_spared := 0
var _travel_fast := 1.35
var _perfects := 0
## Dunks that landed, [text, perfect], for the TOP DUNKS recap.
var _landed: Array = []
var _strays := 0
var _cold := 0
var _shadowbans := 0


func _init(content: Dictionary) -> void:
	data = content
	g = data["pileon"]
	Style.full_rect(self)
	_beat = float(g.get("beat", 0.5))
	_lead = float(g.get("lead", 2.5))
	_travel = float(g.get("travel", 1.8))
	_travel_fast = float(g.get("travel_fast", _travel))


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load(data["room"]["bg"])
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.45, 0.42, 0.58)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := Style.label(g.get("title", "PILE-ON"), 34, Color.WHITE, Style.ui_font(900))
	title.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
	title.add_theme_constant_override("outline_size", 10)
	title.position = Vector2(40, 22)
	add_child(title)
	_counter = Style.label("", 22, Color.WHITE, Style.ui_font(900))
	_counter.position = Vector2(640, 30)
	_counter.size = Vector2(600, 30)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_counter)
	var hint := Style.label("%s  (now %+d ms)" % [g.get("hint", ""), int(GameState.settings.get("audio_offset", 0))], 16, Color.WHITE, Style.ui_font(800))
	hint.position = Vector2(HIT_X - PAD / 2.0, 226)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size = Vector2(560, 48)
	add_child(hint)

	_build_feed()
	_build_lanes()

	_pop = Style.label("", 24, Style.MINT, Style.ui_font(900))
	_pop.add_theme_color_override("font_outline_color", Style.INK)
	_pop.add_theme_constant_override("outline_size", 8)
	_pop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pop.position = Vector2(HIT_X - PAD / 2.0, 572)
	_pop.size = Vector2(SPAWN_X - 40 - HIT_X, 60)
	_pop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_pop)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_update_counter()
	_run.call_deferred()


func _card(handle: String, age: String, text: String, avatar: Color, initial: String) -> PanelContainer:
	var card := PanelContainer.new()
	var sb := Style.panel(Color.WHITE, 12, Color("e3dbf0"), 2, false)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	card.add_child(h)
	var av := PanelContainer.new()
	av.add_theme_stylebox_override("panel", Style.panel(avatar, 20, Color.TRANSPARENT, 0, false))
	av.custom_minimum_size = Vector2(40, 40)
	av.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var il := Style.label(initial, 20, Color.WHITE, Style.ui_font(900))
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av.add_child(il)
	h.add_child(av)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Style.label("%s  ·  %s" % [handle, age], 14, Color("7a6f99"), Style.ui_font(800)))
	var body := Style.label(text, 17, Style.INK, Style.ui_font(700))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(FEED.size.x - 110, 0)
	v.add_child(body)
	return card


func _build_feed() -> void:
	var phone := PanelContainer.new()
	var sb := Style.panel(Color("f4f0fa"), 18, Style.LILAC, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	phone.add_theme_stylebox_override("panel", sb)
	phone.position = FEED.position
	phone.custom_minimum_size = FEED.size
	phone.size = FEED.size
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.clip_contents = true
	add_child(phone)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	phone.add_child(v)
	var post: Dictionary = g["post"]
	var card := _card(post["handle"], post["age"], post["text"], Color("c9a66b"), post.get("initial", "P"))
	v.add_child(card)
	_post_stats = Style.label("", 14, Style.LILAC_DARK, Style.ui_font(900))
	v.add_child(_post_stats)
	var father: Dictionary = g["father"]
	_father = _card(father["handle"], father["age"], father["text"], Color("8fa66b"), father.get("initial", "F"))
	_father.hide()
	v.add_child(_father)
	_feed = VBoxContainer.new()
	_feed.add_theme_constant_override("separation", 6)
	v.add_child(_feed)


func _build_lanes() -> void:
	for lane in LANE_Y.size():
		var y: float = LANE_Y[lane]
		var strip := ColorRect.new()
		strip.color = Color(Color(LANE_COLORS[lane]), 0.16)
		strip.position = Vector2(HIT_X - PAD / 2.0 - 10, y - PAD / 2.0 - 4)
		strip.size = Vector2(SPAWN_X - HIT_X + PAD, PAD + 8)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(strip)
		var pad := Panel.new()
		pad.add_theme_stylebox_override("panel", Style.panel(Color(LANE_COLORS[lane]), 14, Color.WHITE, 3))
		pad.position = Vector2(HIT_X - PAD / 2.0, y - PAD / 2.0)
		pad.size = Vector2(PAD, PAD)
		pad.pivot_offset = pad.size / 2.0
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pad)
		var gl := Style.label(LANE_GLYPHS[lane], 18, Style.INK, Style.ui_font(900))
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		gl.size = pad.size
		pad.add_child(gl)
		_pads.append(pad)


func _run() -> void:
	await get_tree().create_timer(0.3).timeout
	await dialogue.play(g["intro"])
	var fast_from := float(g["father"].get("beat", 16))
	for i in g["notes"].size():
		var n: Array = g["notes"][i]
		var heart: bool = n.size() > 3 and n[3] == "heart"
		var travel := _travel_fast if float(n[0]) >= fast_from else _travel
		_notes.append({"i": i, "t": _lead + float(n[0]) * _beat, "lane": int(n[1]), "text": String(n[2]), "node": null, "done": false, "heart": heart, "travel": travel})
	if g.has("track"):
		Audio.play_track(g["track"])
	_start_ms = Time.get_ticks_msec()
	_running = true
	GameState.trace("pileon_start %.3f" % Time.get_unix_time_from_system())
	while _running:
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	if g.has("track"):
		Audio.stop_track()
		Audio.start_music()
	_pop.add_theme_color_override("font_color", Style.MINT)
	_pop.text = String(g.get("done", "RATIO'D. {posts} quote-posts. The son went home anyway.")).format({"posts": _posts, "hits": _hits})
	Audio.play("objection")
	var dunks := _notes.filter(func(n): return not n["heart"]).size()
	GameState.record_score("minigame", (_hits + 0.5 * _perfects) * 100.0 / maxf(1.0, dunks) - _hearts_hit * 15.0 - _strays * 2.0 - _shadowbans * 10.0)
	GameState.trace("pileon_done %d %d" % [_hits, _notes.size()])
	_top_dunks()
	await get_tree().create_timer(3.2).timeout
	await dialogue.play(g["outro"])
	GameState.apply(g["effects"])
	finished.emit("next")


## The three best dunks, perfects first then the longest, with numbers Karen will screenshot.
func _top_dunks() -> void:
	if _landed.is_empty():
		return
	var ranked := _landed.duplicate()
	ranked.sort_custom(func(a, b): return a[1] and not b[1] if a[1] != b[1] else String(a[0]).length() > String(b[0]).length())
	var dim := ColorRect.new()
	Style.full_rect(dim)
	dim.color = Color(Style.INK, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.6, 0.25)
	var panel := PanelContainer.new()
	var sb := Style.panel(Color(1, 1, 1, 0.97), 14, Style.HAZARD, 4)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(560, 0)
	panel.position = Vector2(360, 150)
	panel.rotation_degrees = -2
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var head := Style.label("TOP DUNKS", 30, Style.HAZARD, Style.ui_font(900))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(head)
	var likes: Array[int] = []
	for i in mini(3, ranked.size()):
		likes.append(int((18000.0 if ranked[i][1] else 3500.0) * (1.0 + String(ranked[i][0]).length() / 40.0) * randf_range(0.6, 1.5) / (i + 1)))
	likes.sort()
	likes.reverse()
	for i in mini(3, ranked.size()):
		var row := Style.label("%d.  %s" % [i + 1, ranked[i][0]], 19, Style.INK, Style.ui_font(800))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.custom_minimum_size = Vector2(516, 0)
		v.add_child(row)
		var stat := Style.label("%s likes%s" % [_short(likes[i]), "  ·  PERFECT RATIO" if ranked[i][1] else ""], 13, Style.LILAC_DARK, Style.ui_font(800))
		v.add_child(stat)
	add_child(panel)
	panel.scale = Vector2(0.6, 0.6)
	panel.pivot_offset = Vector2(280, 120)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	Audio.play("stamp", 1.1, -4.0)


static func _short(n: int) -> String:
	if n >= 1000:
		return "%.1fK" % (n / 1000.0)
	return str(n)


func _notification(what: int) -> void:
	if not _running:
		return
	if what == NOTIFICATION_PAUSED:
		_paused_ms = Time.get_ticks_msec()
		Audio.pause_track(true)
	elif what == NOTIFICATION_UNPAUSED and _paused_ms > 0:
		_start_ms += Time.get_ticks_msec() - _paused_ms
		_paused_ms = 0
		Audio.pause_track(false)


## Notes follow the song as heard, shifted by the player's rhythm offset (Bluetooth audio lags).
func _now() -> float:
	var wall := (Time.get_ticks_msec() - _start_ms) / 1000.0
	var t := Audio.track_time() if g.has("track") else -1.0
	# A silent audio driver never advances the track, and a looped track jumps back.
	if t < 0.0 or absf(t - wall) > 0.3:
		t = wall
	return t - float(GameState.settings["audio_offset"]) / 1000.0


func _process(_delta: float) -> void:
	if not _running:
		return
	var now := _now()
	var last_t: float = _notes[-1]["t"]
	while not g.has("track") and _next_tick * _beat <= minf(now, last_t):
		Audio.play("click", 1.5 if _next_tick % 4 == 0 else 1.2, -18.0)
		_next_tick += 1
	if not _father_shown and now >= _lead + float(g["father"].get("beat", 16)) * _beat:
		_father_shown = true
		_father.show()
		_flash(String(g["father"].get("pop", "")), Style.PEACH)
		Audio.play("grass", 1.0, -8.0)
	var pending := false
	for n in _notes:
		if n["done"]:
			continue
		pending = true
		var dt: float = n["t"] - now
		if dt > n["travel"]:
			continue
		if n["node"] == null:
			n["node"] = _make_note(n)
		var node: Control = n["node"]
		node.position.x = HIT_X - PAD / 2.0 + dt / n["travel"] * (SPAWN_X - HIT_X)
		if dt < -_window():
			if n["heart"]:
				_spare(n)
			else:
				_judge(n, false, 1.0)
	if not pending:
		_running = false


func _make_note(n: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	var heart: bool = n["heart"]
	var sb := Style.panel(Color.WHITE if heart else Color(LANE_COLORS[n["lane"]]), 14, Color("e64980") if heart else Color.WHITE, 4 if heart else 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(PAD, PAD - 12)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Style.label(("<3 " + n["text"]) if heart else n["text"], 18, Color("c2255c") if heart else Style.INK, Style.ui_font(900))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.position = Vector2(SPAWN_X, float(LANE_Y[n["lane"]]) - (PAD - 12) / 2.0)
	add_child(p)
	return p


## A kind reply that the player let pass.
func _spare(n: Dictionary) -> void:
	n["done"] = true
	_hearts_spared += 1
	_flash(String(g.get("spared", "Restraint! You let a kind word through.")), Style.MINT)
	GameState.trace("spare %d" % n["i"])
	var node: Control = n["node"]
	if node:
		var t := create_tween()
		t.tween_property(node, "modulate:a", 0.0, 0.18)
		t.tween_callback(node.queue_free)


## Hitting a kind reply: Karen quote-dunks a well-wisher. The worst kind of hit.
func _dunk_heart(n: Dictionary) -> void:
	n["done"] = true
	_hearts_hit += 1
	_combo = 0
	_flash(String(g.get("heart_hit", "You dunked on '{text}'. Even the chat thinks that's too far.")).format({"text": n["text"]}), Style.BLOOD)
	Audio.play("buzzer", 1.0, -6.0)
	GameState.trace("heart_hit %d" % n["i"])
	var node: Control = n["node"]
	if node:
		node.queue_free()
	var shake := create_tween()
	for k in 6:
		shake.tween_property(self, "position", Vector2(randf_range(-10, 10), randf_range(-6, 6)), 0.03)
	shake.tween_property(self, "position", Vector2.ZERO, 0.03)
	_add_quote_post("\"%s\"? Cringe. Blocked." % n["text"], true)
	_update_counter()


func _judge(n: Dictionary, hit: bool, err: float) -> void:
	n["done"] = true
	_posts += 1
	var node: Control = n["node"]
	if hit:
		_hits += 1
		_combo += 1
		_cold = 0
		if err <= PERFECT:
			_perfects += 1
		_landed.append([n["text"], err <= PERFECT])
		_best_combo = maxi(_best_combo, _combo)
		GameState.apply(g.get("per_hit", {}))
		_flash(("PERFECT RATIO! x1.5" if err <= PERFECT else "QUOTE-POSTED!") + ("  x%d" % _combo if _combo >= 3 else ""), Style.MINT)
		Audio.play("impact", randf_range(0.95, 1.15), -6.0)
		var pad := _pads[n["lane"]]
		pad.scale = Vector2(1.18, 1.18)
		create_tween().tween_property(pad, "scale", Vector2.ONE, 0.15)
		GameState.trace("hit %d" % n["i"])
	else:
		_combo = 0
		GameState.apply(g.get("per_miss", {}))
		_flash(String(g.get("miss", "Karen posted it anyway.")), Style.PEACH)
		GameState.trace("miss %d" % n["i"])
		_go_cold()
	if node:
		var t := create_tween()
		t.tween_property(node, "modulate:a", 0.0, 0.18)
		t.tween_callback(node.queue_free)
	_add_quote_post(n["text"], hit)
	_update_counter()


func _add_quote_post(text: String, hit: bool) -> void:
	var me: Dictionary = g["me"]
	var card := _card(me["handle"], "now", text + ("" if hit else "  (posted anyway)"), Style.LILAC_DARK, me.get("initial", "K"))
	_feed.add_child(card)
	_feed.move_child(card, 0)
	while _feed.get_child_count() > FEED_MAX:
		var old := _feed.get_child(_feed.get_child_count() - 1)
		_feed.remove_child(old)
		old.queue_free()


func _flash(text: String, color: Color) -> void:
	_pop.add_theme_color_override("font_color", color)
	_pop.text = text


func _update_counter() -> void:
	_counter.text = "Quote-posts: %d   Best streak: %d" % [_posts, _best_combo]
	_post_stats.text = String(g["post"].get("stats", "{posts} quote-posts  ·  1 like (his dad)")).format({"posts": _posts})


func _press(lane: int) -> void:
	var now := _now()
	var best: Dictionary = {}
	var best_err := _window() + 1.0
	for n in _notes:
		if n["done"] or n["lane"] != lane:
			continue
		var err: float = absf(n["t"] - now)
		if err < best_err:
			best_err = err
			best = n
	if not best.is_empty() and best_err <= _window():
		if best["heart"]:
			_dunk_heart(best)
		else:
			_judge(best, true, best_err)
	else:
		_strays += 1
		_combo = 0
		Audio.play("click", 0.8, -14.0)
		_flash("Posted into the void. Streak lost.", Style.PEACH)
		GameState.trace("stray")
		_go_cold()


## Too many misses or stray presses in a row: the algorithm buries Karen.
func _go_cold() -> void:
	_cold += 1
	if _cold < SHADOWBAN_AFTER:
		return
	_cold = 0
	_shadowbans += 1
	_flash("SHADOWBANNED. -10. The algorithm has seen enough.", Style.BLOOD)
	Audio.play("buzzer", 0.8, -4.0)
	GameState.trace("shadowban")


func _input(event: InputEvent) -> void:
	if not _running:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		for lane in LANE_KEYS.size():
			if event.keycode in LANE_KEYS[lane] or event.physical_keycode in LANE_KEYS[lane]:
				_press(lane)
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventJoypadButton and event.pressed:
		var lane := LANE_PADS.find(event.button_index)
		if lane >= 0:
			_press(lane)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for lane in LANE_Y.size():
			if absf(event.position.y - float(LANE_Y[lane])) <= PAD / 2.0 and event.position.x >= HIT_X - PAD:
				_press(lane)
				get_viewport().set_input_as_handled()
				return


func _window() -> float:
	return RELAXED_WINDOW if GameState.settings["relaxed"] else WINDOW
