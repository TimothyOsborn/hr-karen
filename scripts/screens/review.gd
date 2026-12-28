extends Control
## Chapter-end "Performance Review": Karen's five-star self-assessment beside the chronicle of
## what actually happened. In the chronicle, her portrait gains one stage of clown makeup per
## chapter.

signal finished(next: String)

const MAX_FACTS := 4
const PILLAR_STATES := ["intact", "cracked", "fractured", "crumbling", "tottering", "FALLEN"]
const ENDING_NAMES := {"utopia": "Utopia Achieved", "ratiod": "Ratio'd", "touch_grass": "Touch Grass", "manager_of_reality": "Speak to the Manager of Reality"}

var data: Dictionary
var r: Dictionary


func _init(content: Dictionary) -> void:
	data = content
	r = data["review"]
	Style.full_rect(self)


func _ready() -> void:
	Audio.set_reality(false, 1.0)
	var bg := ColorRect.new()
	Style.full_rect(bg)
	bg.color = Color("2a2140")
	add_child(bg)
	var header := Style.label(r["header"], 26, Color.WHITE, Style.ui_font(900))
	header.position = Vector2(0, 18)
	header.size = Vector2(1280, 40)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(header)
	add_child(_karen_card())
	add_child(_chronicle_card())
	var cont := Style.button("Continue »", 22, Style.LILAC_DARK)
	cont.position = Vector2(560, 650)
	cont.custom_minimum_size = Vector2(160, 50)
	cont.pressed.connect(func(): finished.emit("next"))
	add_child(cont)
	cont.grab_focus.call_deferred()
	Audio.play("impact")
	_stamps.call_deferred()


## The Chronicle's verdict, stamped on after a beat: the chapter's Damage Grade and the pillar
## that fell in the debate.
func _stamps() -> void:
	var score := GameState.chapter_score(data["index"])
	await get_tree().create_timer(0.7).timeout
	if not is_inside_tree():
		return
	var fallen: String = data.get("debate", {}).get("effects", {}).get("pillar_fall", "")
	if fallen != "":
		_stamp(["%s HAS FALLEN" % fallen], [30], Vector2(1000, 66), 9.0)
		await get_tree().create_timer(0.45).timeout
	if score < 0.0:
		return
	var best := GameState.record_best(data["id"], score)
	var parts := []
	var s: Dictionary = GameState.scores.get(str(data["index"]), {})
	for k in [["room", "Room"], ["minigame", "Mini-game"], ["debate", "Debate"]]:
		if s.has(k[0]):
			parts.append("%s %d" % [k[1], roundi(s[k[0]])])
	var g: Array = GameState.gags.get(str(data["index"]), [])
	if not g.is_empty():
		parts.append("Grievances logged %d/%d" % g)
	var missed := preload("res://scripts/screens/room.gd").fix_count(data) - _count_fixed()
	var lines := ["DAMAGE GRADE", GameState.grade(score), "  ·  ".join(parts)]
	var sizes := [18, 84, 13]
	if missed > 0:
		lines.append("%d fix%s left undone. Replay to finish the job." % [missed, "" if missed == 1 else "es"])
		sizes.append(12)
	if best:
		lines.append("NEW PERSONAL BEST")
		sizes.append(14)
	if GameState.settings["relaxed"]:
		lines.append("RELAXED TIMERS")
		sizes.append(14)
	_stamp(lines, sizes, Vector2(985, 392), -9.0)
	GameState.trace("grade %s" % GameState.grade(score))


func _stamp(lines: Array, sizes: Array, pos: Vector2, angle: float) -> void:
	var p := PanelContainer.new()
	var sb := Style.panel(Color(1, 0.96, 0.9, 0.82), 10, Style.BLOOD, 5)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	p.add_child(v)
	for i in lines.size():
		var l := Style.label(lines[i], sizes[i], Style.BLOOD, Style.ui_font(900))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	add_child(p)
	p.reset_size()
	p.position = Vector2(minf(pos.x, 1255.0 - p.size.x), pos.y)
	p.pivot_offset = p.size / 2.0
	p.rotation_degrees = angle
	p.scale = Vector2(2.2, 2.2)
	p.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(p, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(p, "modulate:a", 1.0, 0.1)
	await t.finished
	Audio.play("stamp")


func _stat_value(spec: String) -> String:
	if spec.begins_with("="):
		return spec.substr(1)
	if spec == "#fixes":
		return str(_count_fixed())
	return str(GameState.stat(spec))


func _karen_card() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Style.panel(Color("fff7fd"), 24, Style.LILAC, 4))
	card.position = Vector2(40, 72)
	card.custom_minimum_size = Vector2(580, 560)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(Style.label(r.get("karen_title", "KAREN'S SELF-ASSESSMENT"), 22, Style.LILAC_DARK, Style.ui_font(900)))
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(300, 44)
	stars.draw.connect(func():
		for i in 5:
			_draw_star(stars, Vector2(22 + i * 46, 22), 19, Color("f6c14b")))
	v.add_child(stars)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var portrait := TextureRect.new()
	portrait.texture = Style.karen_tex("smug")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	portrait.custom_minimum_size = Vector2(130, 360)
	h.add_child(portrait)
	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	h.add_child(stats)
	var rows: Array = [["Belonging Score", "belonging"]] + r.get("rows", [])
	for row in rows:
		var line := HBoxContainer.new()
		var name_label := Style.label(row[0], 18, Style.INK, Style.ui_font(700))
		name_label.custom_minimum_size = Vector2(250, 0)
		line.add_child(name_label)
		line.add_child(Style.label(_stat_value(row[1]), 22, Style.LILAC_DARK, Style.ui_font(900)))
		stats.add_child(line)
	var quote := Style.label(r["quote"], 18, Style.INK, Style.ui_font(600))
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.custom_minimum_size = Vector2(380, 0)
	stats.add_child(quote)
	var cert := Style.label(r["award"], 15, Style.LILAC_DARK, Style.ui_font(900))
	cert.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cert.custom_minimum_size = Vector2(530, 0)
	v.add_child(cert)
	return card


func _chronicle_card() -> Control:
	var card := PanelContainer.new()
	var sb := Style.panel(Style.PARCHMENT, 6, Style.SEPIA, 3)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	card.add_theme_stylebox_override("panel", sb)
	card.position = Vector2(660, 72)
	card.custom_minimum_size = Vector2(580, 560)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(Style.label(r.get("chronicle_title", "THE CHRONICLE"), 22, Style.SEPIA, Style.serif_font(800)))
	var body := [r["chronicle_intro"]]
	var facts: Array = r["facts"].filter(func(f): return GameState.has_flag(f["flag"]))
	# At most MAX_FACTS: the debate and the genuine moment always make the cut.
	var key := facts.filter(func(f): return f["flag"].ends_with("_debate_won") or f["flag"].begins_with("grass"))
	var rest := facts.filter(func(f): return not f in key)
	var shown := rest.slice(0, maxi(0, MAX_FACTS - key.size())) + key
	for fact in facts:
		if fact in shown:
			body.append(fact["text"])
	body.append(r["chronicle_close"])
	var text := Style.label("\n".join(body), 17, Style.SEPIA, Style.serif_font(500))
	text.add_theme_constant_override("line_spacing", 2)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(530, 0)
	v.add_child(text)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(90, 150)
	var tex: Texture2D = Style.karen_tex("smug")
	var stage: int = data["index"] + 1
	portrait.draw.connect(func():
		var k := 150.0 / tex.get_height()
		var w := tex.get_width() * k
		portrait.draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(w, 150)), false, Color(0.75, 0.68, 0.58))
		_draw_clown(portrait, w, stage))
	h.add_child(portrait)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 0)
	h.add_child(pv)
	for p in GameState.PILLARS:
		pv.add_child(Style.label("%s  %s" % [p, PILLAR_STATES[GameState.pillars[p]]], 16, Style.SEPIA, Style.serif_font(700)))
	pv.add_child(Style.label("Productivity  %d%%" % GameState.productivity_change_percent(), 16, Style.BLOOD, Style.serif_font(700)))
	pv.add_child(Style.label("Crime  +%d%%" % (GameState.crime * 4), 16, Style.BLOOD, Style.serif_font(700)))
	var grass := "Genuine moments: %d / 5" % GameState.grass if GameState.grass > 0 else "Genuine moments: ???"
	pv.add_child(Style.label(grass, 14, Style.SEPIA, Style.serif_font(500)))
	pv.add_child(Style.label("Trajectory: %s" % ENDING_NAMES[GameState.ending_preview()], 14, Style.SEPIA, Style.serif_font(500)))
	return card


## "Putting on clown makeup", one panel per chapter: nose, cheeks, face paint, grin, wig, hat.
static func _draw_clown(c: Control, w: float, stage: int) -> void:
	var face := Vector2(w * 0.63, 150 * 0.16)
	if stage >= 3:
		c.draw_circle(face + Vector2(0, 1), 6.5, Color(1, 1, 1, 0.75))
	if stage >= 2:
		c.draw_circle(face + Vector2(-4, 2), 1.8, Color("f08a9a"))
		c.draw_circle(face + Vector2(4, 2), 1.8, Color("f08a9a"))
	if stage >= 4:
		c.draw_arc(face + Vector2(0, 2), 3.8, 0.2, PI - 0.2, 8, Color("d0201a"), 1.6)
	if stage >= 5:
		for i in 5:
			var a := PI + i * PI / 4
			c.draw_circle(face + Vector2(0, -2) + Vector2.from_angle(a) * 8, 3.2, [Color("3cb4e6"), Color("f6c14b"), Color("e64980"), Color("51cf66"), Color("845ef7")][i])
	if stage >= 6:
		var top := face + Vector2(0, -11)
		c.draw_colored_polygon(PackedVector2Array([top + Vector2(-5, 2), top + Vector2(5, 2), top + Vector2(0, -10)]), Color("e03131"))
	c.draw_circle(face + Vector2(0, -0.5), 2.6, Color("e0301e"))


func _count_fixed() -> int:
	var n := 0
	for h in data.get("hotspots", []):
		for e in h["verbs"].values():
			if e.has("once") and e.get("effects", {}).get("impact", 0) > 0 and GameState.has_flag(e["once"]):
				n += 1
	return n


func _draw_star(c: Control, center: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := rad if i % 2 == 0 else rad * 0.45
		pts.append(center + Vector2.from_angle(-PI / 2 + i * PI / 5) * rr)
	c.draw_colored_polygon(pts, col)
