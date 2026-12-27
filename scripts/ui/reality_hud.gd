class_name RealityHud
extends Control
## Reality view: three marble columns (LEX, LOGOS, CARITAS) that crack, a productivity graph,
## a crime counter and a scrolling headline ticker.

const PANEL_RECT := Rect2(978, 40, 288, 318)
const COLUMN_W := 52.0
const COLUMN_H := 120.0

var _ticker: Label
var _ticker_text := ""
var _shake := {}


func _ready() -> void:
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := ColorRect.new()
	strip.color = Color(0.08, 0.06, 0.05, 0.85)
	strip.position = Vector2(0, 0)
	strip.size = Vector2(1280, 30)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	var tag := Style.label(" BREAKING ", 15, Color.WHITE, Style.ui_font(900))
	var tag_bg := PanelContainer.new()
	tag_bg.add_theme_stylebox_override("panel", Style.panel(Style.BLOOD, 0, Color.TRANSPARENT, 0, false))
	tag_bg.position = Vector2(0, 0)
	tag_bg.size = Vector2(120, 30)
	tag_bg.z_index = 1
	tag_bg.add_child(tag)
	add_child(tag_bg)
	_ticker = Style.label("", 16, Color("f3e6c8"), Style.serif_font(700))
	_ticker.position = Vector2(1280, 3)
	_ticker.clip_contents = false
	add_child(_ticker)
	for p in GameState.PILLARS:
		_shake[p] = 0.0
	GameState.changed.connect(queue_redraw)
	GameState.headline.connect(func(_t): _rebuild_ticker())
	GameState.pillar_cracked.connect(_on_crack)
	_rebuild_ticker()


func _rebuild_ticker() -> void:
	var items: Array[String] = GameState.headlines.duplicate()
	items.reverse()
	_ticker_text = "     •     ".join(items) + "     •     "
	_ticker.text = _ticker_text


func _on_crack(pillar: String, _stage: int) -> void:
	_shake[pillar] = 0.6
	if visible:
		Audio.play("crack", randf_range(0.9, 1.1), -2.0)


func _process(delta: float) -> void:
	_ticker.position.x -= delta * 90.0
	if _ticker.position.x < -_ticker.size.x:
		_ticker.position.x = 1280
	var redraw := false
	for p in _shake:
		if _shake[p] > 0.0:
			_shake[p] = maxf(0.0, _shake[p] - delta)
			redraw = true
	if redraw:
		queue_redraw()


func _draw() -> void:
	var r := PANEL_RECT
	draw_style_box(Style.panel(Color(Style.PARCHMENT, 0.95), 6, Style.SEPIA, 2), r)
	var serif := Style.serif_font(700)
	draw_string(serif, r.position + Vector2(14, 26), "PILLARS OF CIVILISATION", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Style.SEPIA)
	var names := {"LEX": "Roman Law", "LOGOS": "Greek Reason", "CARITAS": "Christian Grace"}
	for i in GameState.PILLARS.size():
		var p: String = GameState.PILLARS[i]
		var stage: int = GameState.pillars[p]
		var jitter: Vector2 = Vector2(randf_range(-3, 3), 0) * float(_shake[p]) / 0.6
		var base: Vector2 = r.position + Vector2(22 + i * 88, 40) + jitter
		_draw_column(base, stage)
		draw_string(serif, base + Vector2(-8, COLUMN_H + 34), p, HORIZONTAL_ALIGNMENT_CENTER, COLUMN_W + 16, 14, Style.SEPIA)
		draw_string(Style.serif_font(500), base + Vector2(-14, COLUMN_H + 50), names[p], HORIZONTAL_ALIGNMENT_CENTER, COLUMN_W + 28, 11, Style.SEPIA)
	var g := Rect2(r.position + Vector2(14, 246), Vector2(150, 60))
	draw_rect(g, Color(0, 0, 0, 0.06))
	draw_string(serif, g.position + Vector2(0, -4), "%s: %d" % [GameState.productivity_label, roundi(GameState.productivity)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Style.SEPIA)
	var hist := GameState.productivity_history
	if hist.size() >= 1:
		var pts := PackedVector2Array()
		var n := maxi(hist.size() - 1, 1)
		for k in hist.size():
			pts.append(g.position + Vector2(g.size.x * k / n, g.size.y * (1.0 - hist[k] / GameState.PRODUCTIVITY_BASE)))
		if pts.size() == 1:
			pts.append(pts[0] + Vector2(g.size.x, 0))
		draw_polyline(pts, Style.BLOOD, 3.0, true)
	draw_string(serif, r.position + Vector2(176, 258), "CRIME", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Style.SEPIA)
	draw_string(Style.serif_font(800), r.position + Vector2(176, 294), "+%d%%" % (GameState.crime * 4), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Style.BLOOD)


func _draw_column(pos: Vector2, stage: int) -> void:
	var w := COLUMN_W
	var h := COLUMN_H
	var fallen := stage >= GameState.PILLAR_MAX
	var stone := Style.STONE.darkened(0.05 * stage)
	if not fallen:
		draw_rect(Rect2(pos + Vector2(-8, 0), Vector2(w + 16, 12)), stone.darkened(0.1))
		draw_rect(Rect2(pos + Vector2(-4, 12), Vector2(w + 8, 6)), stone)
	var shaft_h := h - 30
	if fallen:
		shaft_h *= 0.55
	var shaft_top := pos.y + 18 + (h - 30 - shaft_h)
	draw_rect(Rect2(Vector2(pos.x, shaft_top), Vector2(w, shaft_h)), stone)
	for f in 4:
		var fx := pos.x + 8 + f * 12
		draw_line(Vector2(fx, shaft_top + 2), Vector2(fx, shaft_top + shaft_h - 2), stone.darkened(0.15), 2)
	draw_rect(Rect2(pos + Vector2(-8, h - 12), Vector2(w + 16, 12)), stone.darkened(0.1))
	if fallen:
		# Fallen capital lying beside the broken shaft.
		draw_rect(Rect2(pos + Vector2(w - 2, h - 24), Vector2(28, 12)), stone.darkened(0.15))
	var crack := Color(0.2, 0.12, 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 31)
	for c in stage * 2:
		var p := Vector2(pos.x + rng.randf_range(6, w - 6), shaft_top + rng.randf_range(4, 20))
		for s in 5:
			var q := p + Vector2(rng.randf_range(-9, 9), rng.randf_range(8, 16))
			q.x = clampf(q.x, pos.x + 2, pos.x + w - 2)
			draw_line(p, q, crack, 2.0)
			p = q
