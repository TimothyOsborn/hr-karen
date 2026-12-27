extends Control
## Prologue: Common Grounds Café. Point-and-click with Karen verbs, the Impact Dashboard vs the
## Reality Lens, and the escalation into the manager debate.

signal finished(next: String)

const FLOOR_Y := 700.0
const WALK_MIN := 110.0
const WALK_MAX := 1010.0
const WALK_SPEED := 300.0

var data: Dictionary
var busy := false
var lens_amount := 0.0
var _lens_tween: Tween
var _shown_lens_line := false
var _walking := false
var _walk_time := 0.0
var _hover := ""

var world: Node2D
var bg_reality: Sprite2D
var karen: Sprite2D
var manager: Sprite2D
var raccoon: Sprite2D
var glove: Sprite2D
var menu_text: VBoxContainer
var signs := {}
var lens_overlay: ColorRect
var sparkles: CPUParticles2D
var dashboard: Dashboard
var reality_hud: RealityHud
var verb_bar: VerbBar
var dialogue: Dialogue


func _init(content: Dictionary) -> void:
	data = content
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	world = Node2D.new()
	add_child(world)
	_sprite("res://assets/art/cafe_karen.jpg", Vector2(640, 720))
	bg_reality = _sprite("res://assets/art/cafe_reality.jpg", Vector2(640, 720))
	bg_reality.modulate.a = 0.0
	_build_menu_board()
	_build_signs()
	var herb := _sprite("res://assets/art/old_man.png", Vector2(380, 560))
	herb.scale = Vector2(0.9, 0.9)
	glove = _sprite("res://assets/art/glove.png", Vector2(294, 612))
	_sprite("res://assets/art/barista.png", Vector2(1192, 648))
	raccoon = _sprite("res://assets/art/raccoon.png", Vector2(905, 700))
	raccoon.modulate.a = 0.0
	raccoon.scale = Vector2(0.72, 0.72)
	manager = _sprite("res://assets/art/manager.png", Vector2(1400, 660))
	manager.hide()
	karen = _sprite("res://assets/art/karen.png", Vector2(560, FLOOR_Y))

	sparkles = _make_sparkles()
	add_child(sparkles)
	lens_overlay = ColorRect.new()
	Style.full_rect(lens_overlay)
	lens_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/reality_lens.gdshader")
	lens_overlay.material = mat
	add_child(lens_overlay)

	reality_hud = RealityHud.new()
	reality_hud.modulate.a = 0.0
	reality_hud.hide()
	add_child(reality_hud)
	dashboard = Dashboard.new()
	add_child(dashboard)
	verb_bar = VerbBar.new(data["verbs"])
	verb_bar.lens_pressed.connect(toggle_lens)
	verb_bar.verb_changed.connect(func(_v): _update_hover(get_local_mouse_position()))
	add_child(verb_bar)
	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)

	_refresh_props()
	GameState.changed.connect(_refresh_props)
	Audio.start_music()
	_intro.call_deferred()


func _intro() -> void:
	busy = true
	verb_bar.set_enabled(false)
	await get_tree().create_timer(0.4).timeout
	await dialogue.play(data["intro"])
	verb_bar.set_enabled(true)
	busy = false
	GameState.trace("idle")


# --- World construction -------------------------------------------------------------------

## Sprites are anchored at their bottom-centre ("feet") so they can be placed on the floor line.
func _sprite(path: String, feet: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = feet
	world.add_child(s)
	return s


func _build_menu_board() -> void:
	menu_text = VBoxContainer.new()
	menu_text.position = Vector2(462, 156)
	menu_text.custom_minimum_size = Vector2(258, 160)
	menu_text.size = Vector2(258, 160)
	menu_text.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_text.add_theme_constant_override("separation", 2)
	menu_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(menu_text)


func _set_menu(lines: Array, title: String, size: int) -> void:
	for c in menu_text.get_children():
		c.queue_free()
	var t := Style.label(title, 24, Color("fff8e1"), Style.ui_font(900))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_text.add_child(t)
	for line in lines:
		var l := Style.label(line, size, Color(1, 1, 1, 0.92), Style.ui_font(700))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(258, 0)
		menu_text.add_child(l)


func _build_signs() -> void:
	signs["espresso_fixed"] = _sign("ON WELLNESS BREAK", Vector2(778, 318), -6.0, Style.PEACH)
	signs["tipjar_fixed"] = _sign("GRATITUDE-FREE\nSAFE SPACE", Vector2(918, 400), 4.0, Style.MINT)
	signs["door_fixed"] = _sign("FOR ALL WHO\nHAVE PURCHASED,\nHAVE NOT, OR\nSIMPLY WANDERED IN", Vector2(146, 300), -3.0, Style.LILAC)
	signs["pastry_fixed"] = _sign("FOOD-FREE\nFOOD SPACE", Vector2(1040, 312), 5.0, Color("f6d27a"))


func _sign(text: String, pos: Vector2, degrees: float, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Style.panel(color, 8, Color.WHITE, 2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var l := Style.label(text, 12, Style.INK, Style.ui_font(900))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.position = pos
	p.rotation_degrees = degrees
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.hide()
	world.add_child(p)
	return p


func _make_sparkles() -> CPUParticles2D:
	var s := CPUParticles2D.new()
	s.amount = 36
	s.lifetime = 5.0
	s.preprocess = 5.0
	s.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	s.emission_rect_extents = Vector2(640, 300)
	s.position = Vector2(640, 340)
	s.direction = Vector2(0, -1)
	s.spread = 30
	s.gravity = Vector2(0, -8)
	s.initial_velocity_min = 4
	s.initial_velocity_max = 14
	s.scale_amount_min = 2
	s.scale_amount_max = 5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.5, 1))
	curve.add_point(Vector2(1, 0))
	s.scale_amount_curve = curve
	s.color = Color(1, 1, 1, 0.85)
	return s


func _refresh_props() -> void:
	if GameState.has_flag("menu_fixed"):
		_set_menu(["Coffee of the Americas (All 35, Equally)", "Flat Beverage, Colour Withheld", "Crescent-Shaped Pastry Experience"], "OFFERINGS", 15)
	else:
		_set_menu(["Americano ........ 4.00", "Flat White ........ 4.50", "Croissant ......... 3.50"], "MENU", 19)
	for flag in signs:
		signs[flag].visible = GameState.has_flag(flag)
	glove.visible = not GameState.has_flag("glove_gone")
	if GameState.has_flag("tipjar_fixed"):
		# Up on the counter, making off with the jar.
		raccoon.position = Vector2(905, 402)
		raccoon.flip_h = false
	elif GameState.has_flag("door_fixed"):
		raccoon.position = Vector2(230, 520)
		raccoon.flip_h = true


# --- Input ------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	# Handled before GUI focus navigation so TAB always toggles the lens.
	if event.is_action_pressed("lens"):
		toggle_lens()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if busy or dialogue.active:
		return
	if event is InputEventMouseMotion:
		_update_hover(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_click(event.position, verb_bar.verb)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_click(event.position, "look")
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			verb_bar.cycle(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			verb_bar.cycle(-1)
	elif event.is_action_pressed("verb_next"):
		verb_bar.cycle(1)
	elif event.is_action_pressed("verb_prev"):
		verb_bar.cycle(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var idx: int = event.keycode - KEY_1
		if idx >= 0 and idx < data["verbs"].size():
			verb_bar.select(data["verbs"][idx]["id"])


func _hotspot_at(pos: Vector2) -> Dictionary:
	var spots: Array = data["hotspots"]
	# Later entries are smaller props drawn on top of larger ones, so test the small ones first.
	var ordered := spots.duplicate()
	ordered.sort_custom(func(a, b): return a["rect"][2] * a["rect"][3] < b["rect"][2] * b["rect"][3])
	for h in ordered:
		if h.has("hidden_flag") and GameState.has_flag(h["hidden_flag"]):
			continue
		var r: Array = h["rect"]
		if Rect2(r[0], r[1], r[2], r[3]).has_point(pos):
			return h
	return {}


func _update_hover(pos: Vector2) -> void:
	var h := _hotspot_at(pos)
	var id: String = h.get("id", "")
	if id != _hover:
		_hover = id
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if id != "" else Control.CURSOR_ARROW
	verb_bar.set_target(h.get("name", ""))


func _click(pos: Vector2, verb: String) -> void:
	if pos.y > 645:
		return
	var h := _hotspot_at(pos)
	if h.is_empty():
		if pos.y > 470:
			_walk_to(pos.x)
		return
	_interact(h, verb)


# --- Interaction ------------------------------------------------------------------------

func _walk_to(x: float) -> void:
	x = clampf(x, WALK_MIN, WALK_MAX)
	var dist := absf(x - karen.position.x)
	if dist < 4:
		return
	karen.flip_h = x < karen.position.x
	_walking = true
	var t := create_tween()
	t.tween_property(karen, "position:x", x, dist / WALK_SPEED)
	await t.finished
	_walking = false


func _interact(h: Dictionary, verb: String) -> void:
	busy = true
	verb_bar.set_enabled(false)
	await _walk_to(float(h["walk_x"]))
	var r: Array = h["rect"]
	karen.flip_h = (r[0] + r[2] / 2.0) < karen.position.x
	var vars := {"name": h["name"], "impact": GameState.impact, "goal": GameState.IMPACT_GOAL}
	var verbs: Dictionary = h["verbs"]
	if not verbs.has(verb):
		await dialogue.play(data["defaults"][verb], vars)
	else:
		var entry: Dictionary = verbs[verb]
		if entry.has("once") and GameState.has_flag(entry["once"]):
			await dialogue.play(entry.get("done", entry["lines"]), vars)
		elif entry.get("gate", "") == "impact" and not GameState.impact_goal_met():
			await dialogue.play(entry["locked"], vars)
		elif entry.has("choice"):
			await dialogue.play(entry["lines"], vars)
			var labels: Array = entry["choice"].map(func(o): return o["label"])
			var picked := await dialogue.choose(labels)
			var option: Dictionary = entry["choice"][picked]
			await _play_with_effects(option["lines"], option.get("effects", {}), vars)
		else:
			await _play_with_effects(entry["lines"], entry.get("effects", {}), vars, entry.get("once", ""))
			if entry.get("event", "") == "manager_arrives":
				await manager_arrives()
				return
	verb_bar.set_enabled(true)
	busy = false
	GameState.trace("idle")
	_update_hover(get_local_mouse_position())


## Plays lines, applying effects just before the narrator's first comment so the dashboard
## celebrates (and the pillars crack) before the chronicle weighs in.
func _play_with_effects(lines: Array, effects: Dictionary, vars: Dictionary, once := "") -> void:
	var split := lines.size()
	for i in lines.size():
		if lines[i].get("who") == "narrator":
			split = i
			break
	await dialogue.play(lines.slice(0, split), vars)
	if once != "":
		GameState.set_flag(once)
		GameState.changed.emit()
	if not effects.is_empty():
		GameState.apply(effects)
		if effects.has("sfx"):
			Audio.play(effects["sfx"])
		if effects.has("pillar") and not GameState.lens_on:
			Audio.play("crack", 0.7, -16.0)
		await get_tree().create_timer(0.5).timeout
	await dialogue.play(lines.slice(split), vars)


func manager_arrives() -> void:
	manager.show()
	manager.flip_h = false
	Audio.play("whoosh")
	var t := create_tween()
	t.tween_property(manager, "position:x", 1060.0, 1.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	await dialogue.play(data["manager_arrives"])
	Audio.play("objection")
	finished.emit("debate")


func toggle_lens() -> void:
	if dialogue._choosing:
		return
	GameState.lens_on = not GameState.lens_on
	var on := GameState.lens_on
	Audio.set_reality(on)
	Audio.play("whoosh", 0.8 if on else 1.2, -6.0)
	verb_bar.set_lens(on)
	if on:
		reality_hud.show()
	else:
		dashboard.show()
	if _lens_tween:
		_lens_tween.kill()
	_lens_tween = create_tween()
	_lens_tween.tween_property(self, "lens_amount", 1.0 if on else 0.0, 0.45)
	_lens_tween.tween_callback(func():
		reality_hud.visible = GameState.lens_on
		dashboard.visible = not GameState.lens_on)
	if on and not _shown_lens_line and not busy and not dialogue.active:
		_shown_lens_line = true
		busy = true
		await get_tree().create_timer(0.6).timeout
		await dialogue.play(data["lens_first_time"])
		busy = false
		GameState.trace("idle")


func _process(delta: float) -> void:
	var mat := lens_overlay.material as ShaderMaterial
	mat.set_shader_parameter("amount", lens_amount)
	mat.set_shader_parameter("decline", GameState.decline)
	lens_overlay.visible = lens_amount > 0.001
	bg_reality.modulate.a = lens_amount * clampf(GameState.decline * 1.15, 0.0, 1.0)
	var raccoon_here := GameState.has_flag("tipjar_fixed") or GameState.has_flag("door_fixed")
	raccoon.modulate.a = lens_amount if raccoon_here else 0.0
	sparkles.modulate.a = 1.0 - lens_amount
	dashboard.modulate.a = 1.0 - lens_amount
	reality_hud.modulate.a = lens_amount
	if _walking:
		_walk_time += delta
		karen.offset.y = -karen.texture.get_height() - absf(sin(_walk_time * 11.0)) * 7.0
		karen.rotation = sin(_walk_time * 11.0) * 0.025
	else:
		karen.offset.y = -karen.texture.get_height()
		karen.rotation = 0.0
