extends Control
## A chapter's explorable room: point-and-click with Karen verbs, the Impact Dashboard vs the
## Reality Lens, and the escalation event that ends the room. Everything placed in the room
## (actors, text boards, signs, hotspots, events) comes from the chapter's data file.

signal finished(next: String)

const FLOOR_Y := 700.0
const WALK_SPEED := 300.0
const IDLE_BARK_AFTER := 30.0
## Seconds without a new fix before Karen points at one that is ready to do.
const HINT_AFTER := 75.0
## Verb gags tried for the full "Grievances logged" points; the rest are for completionists.
const GAG_TARGET := 12
const HINTS := ["That %s has had ZERO oversight. Somebody should look into it.", "Is nobody going to do anything about the %s? Fine. Point me at it.", "The %s is looking at me. It knows what it did."]

var data: Dictionary
var room: Dictionary
var busy := false
var lens_amount := 0.0
var _lens_tween: Tween
var _walking := false
var _walk_time := 0.0
var _hover := ""
var _walk_min := 110.0
var _walk_max := 1010.0
var _idle_time := 0.0
var _since_fix := 0.0
var _found := -1
var _hinted := {}
var _barks_played := 0
var _tabbed_out := false
var _tried := {}

var world: Node2D
var bg_reality: Sprite2D
var karen: Sprite2D
var actors := {}
var _actor_shown := {}
var _boards: Array = []
var signs := {}
var lens_overlay: ColorRect
## Karen ignores reality: under the lens a copy of her is drawn above the grime, with a glow.
var _karen_above: Node2D
var _karen_copy: Sprite2D
var _karen_glow: Sprite2D
var sparkles: CPUParticles2D
var dashboard: Dashboard
var reality_hud: RealityHud
var verb_bar: VerbBar
var dialogue: Dialogue


func _init(content: Dictionary) -> void:
	data = content
	room = data["room"]
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var walk: Array = room.get("walk", [110, 1010])
	_walk_min = walk[0]
	_walk_max = walk[1]
	world = Node2D.new()
	add_child(world)
	_sprite(room["bg"], Vector2(640, 720))
	bg_reality = _sprite(room["bg_reality"], Vector2(640, 720))
	bg_reality.modulate.a = 0.0
	for b in room.get("boards", []):
		_build_board(b)
	for s in room.get("signs", []):
		signs[s["flag"]] = _sign(s)
	for a in room.get("actors", []):
		var s := _sprite(a["tex"], _v(a["feet"]))
		var k: float = a.get("scale", 1.0)
		s.scale = Vector2(k, k)
		s.flip_h = a.get("flip", false)
		if a.get("hidden", false):
			s.hide()
		actors[a["id"]] = s
	karen = _sprite("res://assets/art/karen.png", Vector2(room.get("karen_x", 560), FLOOR_Y))
	karen.texture = Style.karen_tex()

	sparkles = _make_sparkles()
	add_child(sparkles)
	lens_overlay = ColorRect.new()
	Style.full_rect(lens_overlay)
	lens_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/reality_lens.gdshader")
	lens_overlay.material = mat
	add_child(lens_overlay)
	_karen_above = Node2D.new()
	_karen_above.visible = false
	add_child(_karen_above)
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.width = 320
	glow.height = 520
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.7, 1.0, 0.55))
	g.set_color(1, Color(0.85, 0.7, 1.0, 0.0))
	glow.gradient = g
	_karen_glow = Sprite2D.new()
	_karen_glow.texture = glow
	_karen_above.add_child(_karen_glow)
	_karen_copy = Sprite2D.new()
	_karen_copy.centered = false
	_karen_above.add_child(_karen_copy)

	reality_hud = RealityHud.new()
	reality_hud.modulate.a = 0.0
	reality_hud.hide()
	add_child(reality_hud)
	dashboard = Dashboard.new(room.get("dashboard_subtitle", ""), room.get("dashboard_rows", []), fixes(data).map(func(f): return f["flag"]), room.get("goal", {}))
	add_child(dashboard)
	dashboard.grievance(_tried.size(), _gag_target(), false)
	verb_bar = VerbBar.new(data["verbs"])
	verb_bar.lens_pressed.connect(toggle_lens)
	verb_bar.verb_changed.connect(func(_v): _update_hover(get_local_mouse_position()))
	add_child(verb_bar)
	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)

	_refresh_props(true)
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

static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


## Sprites are anchored at their bottom-centre ("feet") so they can be placed on the floor line.
func _sprite(path: String, feet: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = feet
	world.add_child(s)
	return s


## A chalkboard-style text area painted onto the background (menus, notice boards, banners).
func _build_board(spec: Dictionary) -> void:
	var box := VBoxContainer.new()
	var r: Array = spec["rect"]
	box.position = Vector2(r[0], r[1])
	box.custom_minimum_size = Vector2(r[2], r[3])
	box.size = Vector2(r[2], r[3])
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(box)
	_boards.append({"box": box, "spec": spec, "shown": ""})


func _fill_board(board: Dictionary, state: Dictionary) -> void:
	var box: VBoxContainer = board["box"]
	var width: float = board["spec"]["rect"][2]
	var color := Color(state.get("color", board["spec"].get("color", "#fff8e1")))
	for c in box.get_children():
		c.queue_free()
	if state.get("title", "") != "":
		var t := Style.label(state["title"], int(state.get("title_size", 24)), color, Style.ui_font(900))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(width, 0)
		box.add_child(t)
	for line in state.get("lines", []):
		var l := Style.label(line, int(state.get("size", 18)), Color(color, 0.92), Style.ui_font(700))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(width, 0)
		box.add_child(l)


func _sign(spec: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Style.panel(Color(spec.get("color", "#b79ce0")), 8, Color.WHITE, 2)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	var l := Style.label(spec["text"], int(spec.get("size", 12)), Style.INK, Style.ui_font(900))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.position = _v(spec["pos"])
	p.rotation_degrees = spec.get("rot", 0.0)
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


## The active state of a stateful spec (board or actor): the first entry whose flag is set.
static func _active_state(spec: Dictionary) -> Dictionary:
	for st in spec.get("states", []):
		if GameState.has_flag(st["flag"]):
			return st
	return {}


func _actor_present(a: Dictionary) -> bool:
	if a.has("hide_flag") and GameState.has_flag(a["hide_flag"]):
		return false
	if a.has("show_flag") and not GameState.has_flag(a["show_flag"]):
		return false
	if a.get("needs_state", false) and _active_state(a).is_empty():
		return false
	return true


func _refresh_props(initial := false) -> void:
	for board in _boards:
		var st := _active_state(board["spec"])
		var key: String = st.get("flag", "")
		if initial or key != board["shown"]:
			board["shown"] = key
			_fill_board(board, st if not st.is_empty() else board["spec"])
	for flag in signs:
		signs[flag].visible = GameState.has_flag(flag)
	for a in room.get("actors", []):
		var s: Sprite2D = actors[a["id"]]
		if a.get("hidden", false) and not s.visible:
			continue
		var present := _actor_present(a)
		var st := _active_state(a)
		var feet := _v(st.get("feet", a["feet"]))
		s.flip_h = st.get("flip", a.get("flip", false))
		var was: bool = _actor_shown.get(a["id"], false)
		_actor_shown[a["id"]] = present
		if not a.get("reality_only", false):
			s.visible = present
		if present and not was and not initial and a.has("enter_from"):
			s.position = Vector2(a["enter_from"], feet.y)
			var t := create_tween()
			t.tween_property(s, "position", feet, float(a.get("enter_time", 2.0)))
		else:
			s.position = feet


# --- Input ------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventJoypadButton:
		_idle_time = 0.0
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
	# Smaller props are drawn on top of larger ones, so test the small ones first.
	var ordered := spots.duplicate()
	ordered.sort_custom(func(a, b): return a["rect"][2] * a["rect"][3] < b["rect"][2] * b["rect"][3])
	for h in ordered:
		if h.has("hidden_flag") and GameState.has_flag(h["hidden_flag"]):
			continue
		if h.has("show_flag") and not GameState.has_flag(h["show_flag"]):
			continue
		if h.get("lens_only", false) and not GameState.lens_on:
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
	x = clampf(x, _walk_min, _walk_max)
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
	var vars := {"name": h["name"], "impact": GameState.impact, "goal": GameState.impact_goal}
	var verbs: Dictionary = h["verbs"]
	if verb != "look" and verbs.has(verb) and not _tried.has("%s:%s" % [h["name"], verb]):
		_tried["%s:%s" % [h["name"], verb]] = true
		GameState.gags[str(GameState.chapter)] = [_tried.size(), _gag_target()]
		dashboard.grievance(_tried.size(), _gag_target(), true)
	if not verbs.has(verb):
		await dialogue.play(data["defaults"][verb], vars)
	else:
		var entry: Dictionary = verbs[verb]
		if entry.has("once") and GameState.has_flag(entry["once"]):
			await dialogue.play(entry.get("done", entry["lines"]), vars)
		elif entry.has("requires") and not GameState.has_flag(entry["requires"]):
			GameState.trace("locked %s" % h["id"])
			await dialogue.play(entry["locked"], vars)
		elif entry.get("gate", "") == "impact" and not goal_met(data):
			var goal: Dictionary = data["room"].get("goal", {})
			await dialogue.play(goal["locked"] if GameState.impact_goal_met() and goal.has("locked") else entry["locked"], vars)
		elif entry.has("choice"):
			await dialogue.play(entry["lines"], vars)
			var labels: Array = entry["choice"].map(func(o): return o["label"])
			var picked := await dialogue.choose(labels)
			var option: Dictionary = entry["choice"][picked]
			await _play_with_effects(option["lines"], option.get("effects", {}), vars)
		else:
			await _play_with_effects(entry["lines"], entry.get("effects", {}), vars, entry.get("once", ""))
			if h.get("lens_only", false) and entry.has("once"):
				GameState.record_receipt(data["id"])
				GameState.trace("receipt")
				if entry.has("done"):
					await dialogue.play(entry["done"], vars)
			if entry.has("event"):
				await _run_event(data["events"][entry["event"]])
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
		if effects.get("impact", 0) > 0:
			Audio.play("mmhmm", 1.0 + 0.06 * GameState.chapter, -2.0)
		if effects.has("sfx"):
			Audio.play(effects["sfx"])
		if effects.has("pillar") and not GameState.lens_on:
			Audio.play("crack", 0.7, -16.0)
		await get_tree().create_timer(0.5).timeout
		if effects.has("headline"):
			await HeadlineSpin.show_on(self, effects["headline"])
	await dialogue.play(lines.slice(split), vars)


## The room's closing beat: the boss walks in, says their piece, and the chapter moves on.
func _run_event(ev: Dictionary) -> void:
	GameState.record_score("room", room_score())
	if ev.has("actor"):
		var s: Sprite2D = actors[ev["actor"]]
		s.show()
		s.flip_h = ev.get("flip", false)
		Audio.play("whoosh")
		var t := create_tween()
		t.tween_property(s, "position:x", float(ev["to_x"]), 1.0).set_trans(Tween.TRANS_SINE)
		await t.finished
	await dialogue.play(ev["lines"])
	Audio.play(ev.get("sfx", "objection"))
	finished.emit("next")


## Every once-only fix that raises impact in a chapter's room.
static func fixes(content: Dictionary) -> Array:
	var out := []
	for h in content.get("hotspots", []):
		for e in h["verbs"].values():
			if e.has("once") and e.get("effects", {}).get("impact", 0) > 0:
				out.append({"name": h["name"], "flag": e["once"], "requires": e.get("requires", ""), "show_flag": h.get("show_flag", ""), "hint": e.get("hint", ""), "requires_hint": e.get("requires_hint", "")})
	return out


## The room's one puzzle: escalation waits for the goal's flag as well as the impact goal.
static func goal_met(content: Dictionary) -> bool:
	var flag: String = content["room"].get("goal", {}).get("flag", "")
	return GameState.impact_goal_met() and (flag == "" or GameState.has_flag(flag))


## The goal's flag and every flag it waits on, last step first.
static func goal_chain(content: Dictionary) -> Array:
	var chain := []
	var flag: String = content["room"].get("goal", {}).get("flag", "")
	while flag != "" and not flag in chain:
		chain.append(flag)
		var next := ""
		for h in content.get("hotspots", []):
			for e in h["verbs"].values():
				if e.get("once", "") == flag:
					next = e.get("requires", "")
		flag = next
	return chain


static func fix_count(content: Dictionary) -> int:
	return fixes(content).size()


func fixes_found() -> int:
	return fixes(data).filter(func(f): return GameState.has_flag(f["flag"])).size()


## The flag set by the room's Reality-Lens-only receipt, or "" when the room has none.
static func receipt_flag(content: Dictionary) -> String:
	for h in content.get("hotspots", []):
		if h.get("lens_only", false):
			for e in h["verbs"].values():
				if e.has("once"):
					return e["once"]
	return ""


## Every bespoke (non-Look) verb gag in a room: the "Grievances logged" collection.
static func gag_count(content: Dictionary) -> int:
	var n := 0
	for h in content.get("hotspots", []):
		n += h["verbs"].keys().filter(func(v): return v != "look").size()
	return n


func _gag_target() -> int:
	return mini(GAG_TARGET, gag_count(data))


## Fixes found are worth 50, grievances logged 30 (GAG_TARGET verb gags earns it all; trying
## things is the point of a comedy room) and the receipt 20. Rooms without a receipt scale to 100.
func room_score() -> float:
	var n := fix_count(data)
	var score := 50.0 * fixes_found() / maxf(1.0, n)
	score += 30.0 * minf(1.0, _tried.size() / maxf(1.0, float(_gag_target())))
	var receipt := receipt_flag(data)
	if receipt == "":
		return score * 100.0 / 80.0
	return score + (20.0 if GameState.has_flag(receipt) else 0.0)


## A free nudge for a player who has stopped finding fixes: once per fix, pointing at the thing,
## not the verb.
func _check_stuck(delta: float) -> void:
	var found := fixes_found()
	if found != _found:
		_found = found
		_since_fix = 0.0
	_since_fix += delta
	if _since_fix < HINT_AFTER or busy:
		return
	_since_fix = 0.0
	var chain := goal_chain(data)
	var ordered := fixes(data)
	ordered.sort_custom(func(a, b): return (a["flag"] in chain) and not (b["flag"] in chain))
	for f in ordered:
		if GameState.has_flag(f["flag"]) or _hinted.has(f["flag"]):
			continue
		if f["requires"] != "" and not GameState.has_flag(f["requires"]):
			# A gate that isn't itself a fix (a conversation) carries its own nudge.
			if f["requires_hint"] != "" and not _hinted.has(f["requires"]):
				_hinted[f["requires"]] = true
				GameState.trace("hint " + f["requires"])
				_bark([{"who": "karen", "text": f["requires_hint"]}])
				return
			continue
		if f["show_flag"] != "" and not GameState.has_flag(f["show_flag"]):
			continue
		_hinted[f["flag"]] = true
		var text: String = f["hint"] if f["hint"] != "" else HINTS[(_hinted.size() - 1) % HINTS.size()] % f["name"]
		GameState.trace("hint " + f["flag"])
		_bark([{"who": "karen", "text": text}])
		return


## Karen gets bored when the player does: barks after a long idle, and once on tabbing back in.
func _bark(lines: Array) -> void:
	busy = true
	verb_bar.set_enabled(false)
	await dialogue.play(lines)
	verb_bar.set_enabled(true)
	busy = false
	_idle_time = 0.0
	GameState.trace("idle")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_tabbed_out = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and _tabbed_out:
		_tabbed_out = false
		if is_inside_tree() and not busy and not dialogue.active and not GameState.has_flag("tabout_bark"):
			GameState.set_flag("tabout_bark")
			_bark.call_deferred(data.get("tabout_bark", []))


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
	var first: Array = data.get("lens_first_time", [])
	if on and not first.is_empty() and not GameState.has_flag("lens_seen") and not busy and not dialogue.active:
		GameState.set_flag("lens_seen")
		busy = true
		await get_tree().create_timer(0.6).timeout
		await dialogue.play(first)
		busy = false
		GameState.trace("idle")


func _process(delta: float) -> void:
	if not busy and not dialogue.active and not get_tree().paused:
		_idle_time += delta
		var barks: Array = data.get("idle_barks", [])
		if _idle_time > IDLE_BARK_AFTER and _barks_played < mini(2, barks.size()):
			_barks_played += 1
			_bark(barks[(_barks_played - 1 + GameState.chapter) % barks.size()])
		_check_stuck(delta)
	var mat := lens_overlay.material as ShaderMaterial
	mat.set_shader_parameter("amount", lens_amount)
	mat.set_shader_parameter("decline", GameState.decline)
	lens_overlay.visible = lens_amount > 0.001
	bg_reality.modulate.a = lens_amount * clampf(GameState.decline * 1.15, 0.0, 1.0)
	for a in room.get("actors", []):
		if a.get("reality_only", false):
			actors[a["id"]].modulate.a = lens_amount if _actor_shown.get(a["id"], false) else 0.0
	sparkles.modulate.a = 1.0 - lens_amount
	dashboard.modulate.a = 1.0 - lens_amount
	reality_hud.modulate.a = lens_amount
	_karen_above.visible = lens_amount > 0.001 and karen.visible
	if _karen_above.visible:
		_karen_above.transform = world.transform
		_karen_above.modulate.a = lens_amount
		_karen_copy.texture = karen.texture
		_karen_copy.position = karen.position
		_karen_copy.offset = karen.offset
		_karen_copy.rotation = karen.rotation
		_karen_copy.scale = karen.scale
		_karen_copy.flip_h = karen.flip_h
		_karen_copy.modulate = karen.modulate
		_karen_glow.position = karen.position + Vector2(0, -karen.texture.get_height() * karen.scale.y * 0.5)
	if _walking:
		_walk_time += delta
		karen.offset.y = -karen.texture.get_height() - absf(sin(_walk_time * 11.0)) * 7.0
		karen.rotation = sin(_walk_time * 11.0) * 0.025
	else:
		karen.offset.y = -karen.texture.get_height()
		karen.rotation = 0.0
