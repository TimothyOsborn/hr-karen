extends Control
## A data-driven sequence of illustrated slides (the cold open, the "Meanwhile..." stingers, the
## endings and the epilogue). Each slide can have a background, character props, a big title, a
## centred card, a social feed, a form or a store review, plus dialogue lines; slides without lines
## hold for `hold` seconds. A `freeze` slide zooms in on a point and circles it in red, like the
## meme. A `phone` slide shows a vertical video with a like counter and comments popping in.
## Subclasses pick the slides.

signal finished(next: String)

var data: Dictionary
var dialogue: Dialogue
var _layer: Control
var _bg_layer: Control
var _likes := 0
var _mouse_idle := 9.0


func _init(content: Dictionary) -> void:
	data = content
	Style.full_rect(self)


## Overridden by subclasses: the slide list to play.
func _slides() -> Array:
	return []


func _ready() -> void:
	var black := ColorRect.new()
	black.color = Color(0.1, 0.07, 0.14)
	Style.full_rect(black)
	add_child(black)
	_bg_layer = Control.new()
	Style.full_rect(_bg_layer)
	_bg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_layer)
	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_run.call_deferred()


## Cutscenes hide the cursor so clips don't show it; moving the mouse brings it back briefly.
func _process(delta: float) -> void:
	_mouse_idle += delta
	var want := Input.MOUSE_MODE_VISIBLE if _mouse_idle < 1.5 or dialogue._choosing else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative.length() > 2.0:
		_mouse_idle = 0.0


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _run() -> void:
	await get_tree().create_timer(0.3).timeout
	var slides := _slides()
	for i in slides.size():
		await _show(slides[i])
		GameState.trace("slide %d" % i)
		var s: Dictionary = slides[i]
		if s.has("sfx"):
			Audio.play(s["sfx"])
		if s.get("lines", []).is_empty():
			await get_tree().create_timer(float(s.get("hold", 2.5))).timeout
		else:
			await get_tree().create_timer(float(s.get("pause", 0.6))).timeout
			dialogue.narrator_bottom = s.get("chronicle", "") == "bottom"
			dialogue.compact = s.get("compact_box", false)
			await dialogue.play(s["lines"])
	_done()


func _done() -> void:
	finished.emit("next")


func _show(s: Dictionary) -> void:
	var layer := Control.new()
	Style.full_rect(layer)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.modulate.a = 0.0
	_bg_layer.add_child(layer)
	if s.has("bg"):
		var bg := TextureRect.new()
		bg.texture = load(s["bg"])
		Style.full_rect(bg)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.modulate = Color(s.get("tint", "#ffffff"))
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(bg)
	for p in s.get("props", []):
		var tex: Texture2D = load(p["tex"])
		var k: float = p.get("scale", 1.0)
		var r := TextureRect.new()
		r.texture = tex
		r.flip_h = p.get("flip", false)
		r.size = tex.get_size()
		r.scale = Vector2(k, k)
		r.position = Vector2(p["feet"][0] - tex.get_width() * k / 2.0, p["feet"][1] - tex.get_height() * k)
		r.modulate = Color(p.get("modulate", "#ffffff"))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(r)
	if s.has("title"):
		var t := Style.label(s["title"], int(s.get("title_size", 44)), Color.WHITE, Style.ui_font(900))
		t.add_theme_color_override("font_outline_color", Style.INK)
		t.add_theme_constant_override("outline_size", 12)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.position = Vector2(0, 30)
		t.size = Vector2(1280, 60)
		layer.add_child(t)
		if s.has("subtitle"):
			var st := Style.label(s["subtitle"], 22, Style.MINT, Style.ui_font(800))
			st.add_theme_color_override("font_outline_color", Style.INK)
			st.add_theme_constant_override("outline_size", 8)
			st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			st.position = Vector2(0, 92)
			st.size = Vector2(1280, 30)
			layer.add_child(st)
	if s.has("card"):
		layer.add_child(_card(s["card"]))
	if s.has("posts"):
		layer.add_child(_feed(s["posts"]))
	if s.has("form"):
		layer.add_child(_form(s["form"]))
	if s.has("steam_review"):
		layer.add_child(_steam_review(s["steam_review"]))
	if s.has("phone"):
		_phone(layer, s["phone"])
	var old: Array = _bg_layer.get_children().slice(0, -1)
	var tw := create_tween()
	tw.tween_property(layer, "modulate:a", 1.0, float(s.get("fade", 0.7)))
	await tw.finished
	for o in old:
		o.queue_free()
	if s.has("freeze"):
		_freeze(layer, s["freeze"])


func _freeze(layer: Control, f: Dictionary) -> void:
	var target := Vector2(f["target"][0], f["target"][1])
	var radius: float = f.get("radius", 100.0)
	layer.pivot_offset = target
	if f.get("zoom", true):
		create_tween().tween_property(layer, "scale", Vector2(1.3, 1.3), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = target
	ring.draw.connect(func():
		ring.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color("e53935"), 7.0, true)
		ring.draw_arc(Vector2(3, -2), radius + 6, 0.4, TAU - 0.2, 64, Color("e53935", 0.6), 3.0, true))
	ring.scale = Vector2(0.2, 0.2)
	_bg_layer.add_child(ring)
	var label := Style.label(f.get("label", ""), 44, Color("e53935"), Style.ui_font(900))
	label.add_theme_color_override("font_outline_color", Color.WHITE)
	label.add_theme_constant_override("outline_size", 10)
	label.position = Vector2(f["label_at"][0], f["label_at"][1]) if f.has("label_at") else target + Vector2(radius * 1.3 + 10, -radius * 1.3 - 10)
	label.rotation_degrees = -8
	label.modulate.a = 0.0
	_bg_layer.add_child(label)
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_property(ring, "scale", Vector2(1.3, 1.3), 0.15).set_trans(Tween.TRANS_BACK)
	t.tween_property(label, "modulate:a", 1.0, 0.1)


func _card(c: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var parchment: bool = c.get("parchment", true)
	var sb := Style.panel(Style.PARCHMENT if parchment else Color(1, 1, 1, 0.96), 10, Style.SEPIA if parchment else Style.LILAC, 3)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)
	var w: float = c.get("width", 760)
	panel.custom_minimum_size = Vector2(w, 0)
	panel.position = Vector2((1280 - w) / 2.0 + float(c.get("dx", 0)), float(c.get("y", 170)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var ink := Style.SEPIA if parchment else Style.INK
	if c.has("kicker"):
		var k := Style.label(c["kicker"], int(c.get("kicker_size", 18)), Color(ink, 0.75), Style.serif_italic() if parchment else Style.ui_font(800))
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(k)
	if c.has("title"):
		var t := Style.label(c["title"], int(c.get("title_size", 36)), ink, Style.serif_font(700) if parchment else Style.ui_font(900))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(w - 72, 0)
		v.add_child(t)
	if c.has("text"):
		var b := Style.label(c["text"], int(c.get("size", 22)), ink, Style.serif_font(500) if parchment else Style.ui_font(700))
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(w - 72, 0)
		v.add_child(b)
	return panel


func _feed(posts: Array) -> Control:
	var phone := PanelContainer.new()
	var sb := Style.panel(Color("f4f0fa"), 18, Style.LILAC, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	phone.add_theme_stylebox_override("panel", sb)
	phone.position = Vector2(660, 120)
	phone.custom_minimum_size = Vector2(560, 0)
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	phone.add_child(v)
	for p in posts:
		var card := PanelContainer.new()
		var csb := Style.panel(Color.WHITE, 12, Color("e3dbf0"), 2, false)
		csb.content_margin_left = 12
		csb.content_margin_right = 12
		csb.content_margin_top = 8
		csb.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", csb)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		card.add_child(col)
		col.add_child(Style.label(p["handle"], 14, Color(p.get("color", "#7a6f99")), Style.ui_font(900)))
		var body := Style.label(p["text"], 17, Style.INK, Style.ui_font(700))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(500, 0)
		col.add_child(body)
		if p.has("stats"):
			col.add_child(Style.label(p["stats"], 13, Style.LILAC_DARK, Style.ui_font(800)))
		v.add_child(card)
	return phone


func _form(f: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var sb := Style.panel(Color("fffdf4"), 4, Color("9aa7c7"), 2)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 26
	sb.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(300, float(f.get("y", 165)))
	panel.custom_minimum_size = Vector2(680, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var t := Style.label(f["title"], 30, Color("2b3a67"), Style.ui_font(900))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for field in f["fields"]:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row.add_child(Style.label(String(field[0]).to_upper(), 12, Color("6b7799"), Style.ui_font(900)))
		var val := Style.label(field[1], 24, Color("2a3fb0"), Style.serif_italic(500))
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.custom_minimum_size = Vector2(600, 0)
		row.add_child(val)
		var rule := ColorRect.new()
		rule.color = Color("c9d0e4")
		rule.custom_minimum_size = Vector2(600, 1)
		row.add_child(rule)
		v.add_child(row)
	if f.has("stamp"):
		var st := Style.label(f["stamp"], 26, Style.BLOOD, Style.ui_font(900))
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		st.rotation_degrees = -6
		v.add_child(st)
	return panel


func _phone(layer: Control, p: Dictionary) -> void:
	var tex: Texture2D = load(p["img"])
	var blur := TextureRect.new()
	blur.texture = tex
	Style.full_rect(blur)
	blur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blur.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	blur.modulate = Color(0.35, 0.3, 0.4)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(blur)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", Style.panel(Style.INK, 26, Color("111111"), 10))
	frame.position = Vector2(482, 14)
	frame.size = Vector2(316, 540)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(frame)
	var video := TextureRect.new()
	video.texture = tex
	video.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	video.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	video.position = Vector2(12, 12)
	video.size = Vector2(292, 516)
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(video)
	var top := Style.label("REC  " + String(p.get("live", "LIVE")), 15, Color.WHITE, Style.ui_font(900))
	top.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	top.add_theme_constant_override("outline_size", 6)
	top.position = Vector2(26, 22)
	frame.add_child(top)
	var likes := Style.label("", 20, Color.WHITE, Style.ui_font(900))
	likes.add_theme_color_override("font_outline_color", Style.BLOOD)
	likes.add_theme_constant_override("outline_size", 8)
	likes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	likes.position = Vector2(90, 488)
	likes.size = Vector2(200, 30)
	frame.add_child(likes)
	var target: int = p.get("likes", 0)
	var from := _likes
	_likes = target
	create_tween().tween_method(func(n: float): likes.text = _short(int(n)) + " LIKES", float(from), float(target), 1.6)
	for i in p.get("comments", []).size():
		var c := PanelContainer.new()
		var sb := Style.panel(Color(1, 1, 1, 0.94), 12, Color("e3dbf0"), 2, false)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		c.add_theme_stylebox_override("panel", sb)
		var l := Style.label(p["comments"][i], 17, Style.INK, Style.ui_font(800))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(330, 0)
		c.add_child(l)
		c.position = Vector2(830, 110 + i * 92)
		c.rotation_degrees = [-3.0, 2.0, -1.5, 3.0][i % 4]
		c.modulate.a = 0.0
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(c)
		var t := create_tween()
		t.tween_interval(0.9 + 1.1 * i)
		t.tween_callback(func(): Audio.play("blip_npc", 1.6, -10.0))
		t.tween_property(c, "modulate:a", 1.0, 0.15)


static func _short(n: int) -> String:
	if n >= 1000000:
		return "%.1fM" % (n / 1000000.0)
	if n >= 1000:
		return "%.1fK" % (n / 1000.0)
	return str(n)


## A store-page user review, in the dark style every PC gamer will recognise.
func _steam_review(r: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var sb := Style.panel(Color("1b2838"), 4, Color("2a475e"), 2, false)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(220, float(r.get("y", 150)))
	panel.custom_minimum_size = Vector2(840, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	var thumb := PanelContainer.new()
	thumb.add_theme_stylebox_override("panel", Style.panel(Color("a34c25"), 4, Color.TRANSPARENT, 0, false))
	thumb.custom_minimum_size = Vector2(56, 56)
	var down := Style.label("-1", 26, Color.WHITE, Style.ui_font(900))
	down.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	down.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	thumb.add_child(down)
	head.add_child(thumb)
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 0)
	head.add_child(who)
	who.add_child(Style.label(r.get("verdict", "Not Recommended"), 26, Color("d6d7d8"), Style.ui_font(800)))
	var stats := _review_stats()
	who.add_child(Style.label(String(r.get("hours", "")).format(stats), 15, Color("8f98a0"), Style.ui_font(700)))
	v.add_child(Style.label(String(r.get("author", "")).format(stats), 14, Color("66c0f4"), Style.ui_font(800)))
	var body := Style.label(String(r["text"]).format(stats), 20, Color("acb2b8"), Style.ui_font(600))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(790, 0)
	v.add_child(body)
	var rule := ColorRect.new()
	rule.color = Color("2a475e")
	rule.custom_minimum_size = Vector2(790, 1)
	v.add_child(rule)
	v.add_child(Style.label(String(r.get("footer", "")).format(stats), 14, Color("8f98a0"), Style.ui_font(700)))
	return panel


## The player's own numbers, so no two screenshots of Karen's review are the same.
func _review_stats() -> Dictionary:
	var hours := Time.get_ticks_msec() / 3600000.0
	var overall := GameState.overall_score()
	var escorts := GameState.stat("escorts")
	var stats := GameState.streamer_vars()
	stats.merge({
		"hours": "%.1f" % hours,
		"complaint_hours": "%.1f" % (hours * 6.0),
		"escorts": escorts,
		"grade": GameState.grade(overall) if overall >= 0.0 else "C",
		"receipts": GameState.records.get("receipts", []).size(),
		"escort_line": "Never escorted out once, which proves the raccoons were scared of me." if escorts == 0 else "Escorted out %d time%s by raccoon security. Unprovoked." % [escorts, "" if escorts == 1 else "s"],
	})
	return stats
