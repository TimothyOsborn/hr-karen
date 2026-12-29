extends Control
## Chapter 1's "Meanwhile..." beat, seen through Karen's own doorbell camera. She rants into the
## lens about a parcel left "hostilely" in the hedge; the player picks her escalations while the
## raccoons, unseen by Karen and ignored by the motion detector, take the parcel. Then the doorbell
## answers back, and Dennis posts the clip. Data: `doorbell` in the chapter file.

signal finished(next: String)

const SHADER := """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float bulge = 0.42;
uniform float zoom = 0.86;
uniform float grain_seed = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV - 0.5;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float r2 = dot(p, p);
	vec2 suv = uv * (1.0 + bulge * r2) * zoom + 0.5;
	vec3 col = texture(screen_tex, clamp(suv, vec2(0.001), vec2(0.999))).rgb;
	float g = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(g), 0.6) * vec3(0.9, 1.0, 0.93);
	float vig = smoothstep(0.98, 0.42, length(p));
	float n = fract(sin(dot(FRAGCOORD.xy + grain_seed, vec2(12.9898, 78.233))) * 43758.5453);
	col = col * vig + (n - 0.5) * 0.07;
	col *= 0.95 + 0.05 * sin(FRAGCOORD.y * 1.6);
	COLOR = vec4(col, 1.0);
}
"""
const PARCEL_FEET := Vector2(272, 500)
const KAREN_FEET := Vector2(640, 860)
const GREEN := Color("39ff14")

var data: Dictionary
var g: Dictionary
var dialogue: Dialogue
var _cam: Control
var _lens: ColorRect
var _karen: Sprite2D
var _parcel: Sprite2D
var _crew: Array[Sprite2D] = []
var _box: Panel
var _box_label: Label
var _clock: Label
var _rec: Label
var _seconds := 0.0
var _shot: ImageTexture
var _zoom := 0.86
var _bulge := 0.42


func _init(content: Dictionary) -> void:
	data = content
	g = data["doorbell"]
	Style.full_rect(self)


func _ready() -> void:
	_cam = Control.new()
	Style.full_rect(_cam)
	_cam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cam)
	var bg := TextureRect.new()
	bg.texture = load(g.get("bg", "res://assets/art/doorstep.jpg"))
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam.add_child(bg)
	_parcel = _sprite("res://assets/art/parcel.png", PARCEL_FEET, 1.05)
	for i in 2:
		var r := _sprite("res://assets/art/raccoon_boss.png" if i == 0 else "res://assets/art/raccoon.png", Vector2(-110 - i * 90, 520), 0.82)
		r.visible = false
		_crew.append(r)
	_karen = _sprite(Style.karen_tex("outraged").resource_path, KAREN_FEET + Vector2(420, 0), 1.55)

	_box = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = GREEN
	sb.set_border_width_all(3)
	_box.add_theme_stylebox_override("panel", sb)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.visible = false
	_cam.add_child(_box)
	_box_label = Style.label("", 17, Color.BLACK, Style.ui_font(900))
	_box_label.add_theme_stylebox_override("normal", Style.panel(GREEN, 0, Color.TRANSPARENT, 0, false))
	_box_label.position = Vector2(0, -28)
	_box.add_child(_box_label)

	_lens = ColorRect.new()
	Style.full_rect(_lens)
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_lens.material = ShaderMaterial.new()
	(_lens.material as ShaderMaterial).shader = sh
	add_child(_lens)

	_clock = _hud("", Vector2(34, 24), 22)
	_hud(g.get("cam", "FRONT DOOR  ·  LIVE"), Vector2(34, 54), 16)
	_rec = _hud("●  REC", Vector2(1110, 24), 22)
	_rec.add_theme_color_override("font_color", Color("ff3030"))
	_hud(g.get("battery", "BATTERY 4%"), Vector2(1110, 54), 16)

	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_run.call_deferred()


func _process(delta: float) -> void:
	_seconds += delta
	var s := int(g.get("start_seconds", 85623)) + int(_seconds)
	_clock.text = "%s  %02d:%02d:%02d" % [g.get("date", "14-12-2026"), (s / 3600) % 24, (s / 60) % 60, s % 60]
	_rec.modulate.a = 1.0 if fmod(_seconds, 1.0) < 0.6 else 0.15
	(_lens.material as ShaderMaterial).set_shader_parameter("grain_seed", fmod(_seconds * 61.0, 997.0))


func _sprite(path: String, feet: Vector2, k: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.scale = Vector2(k, k)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = feet
	_cam.add_child(s)
	return s


func _hud(text: String, pos: Vector2, size: int) -> Label:
	var l := Style.label(text, size, Color(0.92, 0.95, 0.92), Style.ui_font(800))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.position = pos
	add_child(l)
	return l


## Draws the motion-detection box around a sprite's top part, with its verdict.
func _track(s: Sprite2D, text: String, height := 0.55) -> void:
	var w := s.texture.get_width() * s.scale.x
	var h := s.texture.get_height() * s.scale.y
	_box.visible = true
	_box_label.text = " %s " % text
	var t := create_tween().set_parallel(true)
	t.tween_property(_box, "position", s.position + Vector2(-w * 0.5, -h), 0.25)
	t.tween_property(_box, "size", Vector2(w, h * height), 0.25)
	Audio.play("beep", 1.0, -10.0)


func _lens_to(zoom: float, bulge: float, time := 0.4) -> void:
	var m := _lens.material as ShaderMaterial
	var t := create_tween().set_parallel(true)
	t.tween_method(func(v: float): m.set_shader_parameter("zoom", v), _zoom, zoom, time)
	t.tween_method(func(v: float): m.set_shader_parameter("bulge", v), _bulge, bulge, time)
	_zoom = zoom
	_bulge = bulge


func _run() -> void:
	await get_tree().create_timer(0.6).timeout
	Audio.play("doorbell")
	var walk := create_tween()
	walk.tween_property(_karen, "position", KAREN_FEET, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await walk.finished
	_track(_karen, g.get("karen_box", "PERSON (LOUD)"))
	await dialogue.play(g["intro"])
	var options: Array = g["choices"].duplicate()
	var picks := int(g.get("picks", 2))
	for i in picks:
		var labels := options.map(func(c): return c["label"])
		var c: Dictionary = options[await dialogue.choose(labels)]
		options.erase(c)
		GameState.trace("doorbell " + c["id"])
		if i == picks - 1:
			_sneak()
		await _escalate(c)
	await _steal()
	await dialogue.play(g["payoff"])
	await RenderingServer.frame_post_draw
	_shot = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	await _post()
	await dialogue.play(g.get("outro", []))
	finished.emit("next")


func _escalate(c: Dictionary) -> void:
	match c["id"]:
		"lens":
			_karen.texture = load("res://assets/art/karen_bust_outraged.png")
			_karen.offset = Vector2(-_karen.texture.get_width() / 2.0, -_karen.texture.get_height())
			_karen.scale = Vector2(1.15, 1.15)
			_karen.position = Vector2(640, 900)
			_lens_to(0.62, 0.9)
			Audio.play("whoosh")
			_track(_karen, c.get("box", "WEATHER EVENT"), 0.7)
			await dialogue.play(c["lines"])
			_lens_to(0.86, 0.42)
			_karen.texture = Style.karen_tex("outraged")
			_karen.offset = Vector2(-_karen.texture.get_width() / 2.0, -_karen.texture.get_height())
			_karen.scale = Vector2(1.55, 1.55)
			_karen.position = KAREN_FEET
			_track(_karen, g.get("karen_box", "PERSON (LOUD)"))
		"manager":
			for k in 3:
				Audio.play("doorbell", 1.0 + 0.08 * k, -2.0)
				_karen.position.x = KAREN_FEET.x + (12 if k % 2 == 0 else -12)
				await get_tree().create_timer(0.22).timeout
			_karen.position = KAREN_FEET
			_track(_karen, c.get("box", "VISITOR: YOU"))
			await dialogue.play(c["lines"])
		"film":
			_karen.texture = Style.karen_tex("filming")
			_karen.offset = Vector2(-_karen.texture.get_width() / 2.0, -_karen.texture.get_height())
			_track(_karen, c.get("box", "CAMERAS: 2  ·  VIEWERS: 0"))
			await _droste()
			await dialogue.play(c["lines"])


## Karen films the doorbell filming her: each frame of the camera lands on her phone, nested.
func _droste() -> void:
	var inset := TextureRect.new()
	inset.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inset.stretch_mode = TextureRect.STRETCH_SCALE
	inset.size = Vector2(256, 144)
	inset.position = Vector2(820, 300)
	inset.rotation_degrees = -6
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(inset)
	move_child(inset, dialogue.get_index())
	for i in 4:
		await RenderingServer.frame_post_draw
		inset.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
		Audio.play("click", 1.4 + 0.1 * i, -8.0)
		await get_tree().create_timer(0.18).timeout
	var t := create_tween()
	t.tween_interval(2.5)
	t.tween_property(inset, "modulate:a", 0.0, 0.3)
	t.tween_callback(inset.queue_free)


## The crew creeps in along the hedge behind her. Nobody tells the motion detector.
func _sneak() -> void:
	var r := _crew[1]
	r.visible = true
	create_tween().tween_property(r, "position:x", PARCEL_FEET.x - 95, 2.4).set_trans(Tween.TRANS_SINE)


func _steal() -> void:
	var boss := _crew[0]
	boss.visible = true
	var t := create_tween()
	t.tween_property(boss, "position:x", PARCEL_FEET.x + 40, 1.1).set_trans(Tween.TRANS_SINE)
	await t.finished
	for r in _crew:
		r.scale.x = -absf(r.scale.x)
	_parcel.reparent(boss)
	var back := create_tween().set_parallel(true)
	for r in _crew:
		back.tween_property(r, "position:x", -200.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_track(boss, g.get("parcel_box", "PARCEL (LEAVING)"), 0.9)
	await dialogue.play(g["heist"])
	if back.is_running():
		await back.finished
	_track(_karen, g.get("karen_box", "PERSON (LOUD)"))


## Dennis posts the clip; the view counter outruns everything Karen has ever posted.
func _post() -> void:
	var p: Dictionary = g["post"]
	var dim := ColorRect.new()
	Style.full_rect(dim)
	dim.color = Color(Style.INK, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	move_child(dim, dialogue.get_index())
	create_tween().tween_property(dim, "color:a", 0.7, 0.3)
	var panel := PanelContainer.new()
	var sb := Style.panel(Color(1, 1, 1, 0.98), 14, Style.INK, 3)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(300, 46)
	panel.custom_minimum_size = Vector2(680, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	move_child(panel, dialogue.get_index())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	if p.has("kicker"):
		v.add_child(Style.label(p["kicker"], 15, Style.HAZARD, Style.ui_font(900)))
	v.add_child(Style.label(p["group"], 20, Style.INK, Style.ui_font(900)))
	v.add_child(Style.label(p["by"], 15, Style.LILAC_DARK, Style.ui_font(800)))
	v.add_child(Style.label(p["caption"], 19, Style.INK, Style.ui_font(700)))
	var thumb := TextureRect.new()
	thumb.texture = _shot
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb.custom_minimum_size = Vector2(640, 250)
	v.add_child(thumb)
	var views := Style.label("0 views", 30, Style.HAZARD, Style.ui_font(900))
	v.add_child(views)
	v.add_child(Style.label(p["karen_best"], 15, Color(0.45, 0.42, 0.5), Style.ui_font(700)))
	panel.scale = Vector2(0.7, 0.7)
	panel.pivot_offset = Vector2(340, 220)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	Audio.play("stamp", 1.1, -4.0)
	var total := float(p.get("views", 4700000))
	var count := create_tween()
	count.tween_method(func(x: float): views.text = "%s views" % _commas(int(x)), 0.0, total, 2.4 if not Dialogue.skipping() else 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	count.tween_callback(func(): Audio.play("combo"))
	await count.finished
	await get_tree().create_timer(float(p.get("hold", 3.0)) if not Dialogue.skipping() else 0.1).timeout


static func _commas(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out
