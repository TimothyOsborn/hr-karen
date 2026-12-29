class_name Dashboard
extends Control
## Karen's view: a pastel SaaS "Impact Dashboard" card with toasts and confetti.

const DEFAULT_ROWS := [["Complaints Filed", "complaints"], ["Things Renamed", "renames"], ["Likes", "likes"]]

var _belonging_shown := 0.0
var _rows := {}
var _subtitle: String
var _row_specs: Array
var _goal_bar: ProgressBar
var _goal_label: Label
var _card: PanelContainer
var _toasts: VBoxContainer
var _confetti: CPUParticles2D
var _fix_flags: Array
var _fixes_label: Label
var _gags_label: Label
var _goal: Dictionary
var _goal_text: Label


## `rows` lists [label, GameState.stat key] pairs shown under the Belonging Score. `fix_flags` are
## the room's fixes, counted on a "Fixes found" line so completionists know to keep looking.
func _init(subtitle := "", rows := [], fix_flags := [], goal := {}) -> void:
	_goal = goal
	_subtitle = subtitle
	_row_specs = rows if not rows.is_empty() else DEFAULT_ROWS
	_fix_flags = fix_flags


func _ready() -> void:
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card = PanelContainer.new()
	var card_panel := Style.panel(Color(1, 1, 1, 0.93), 18, Style.LILAC, 3)
	card_panel.content_margin_left = 12
	card_panel.content_margin_right = 12
	card_panel.content_margin_top = 6
	card_panel.content_margin_bottom = 6
	_card.add_theme_stylebox_override("panel", card_panel)
	# Narrower and tighter so the card ends above the right-hand speaker's head
	# (Jess in the café and the summit, Bev in the town hall, Derek in the parish).
	_card.position = Vector2(1004, 8)
	_card.custom_minimum_size = Vector2(264, 0)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_card.add_child(v)
	v.add_child(Style.label("IMPACT DASHBOARD", 15, Style.LILAC_DARK, Style.ui_font(900)))
	v.add_child(Style.label(_subtitle, 11, Color(0.5, 0.45, 0.65)))
	_goal_text = Style.label("", 13, Style.HAZARD, Style.ui_font(900))
	_goal_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal_text.custom_minimum_size = Vector2(240, 0)
	_goal_text.visible = _goal.has("text")
	v.add_child(_goal_text)
	_goal_label = Style.label("", 14, Style.INK, Style.ui_font(800))
	v.add_child(_goal_label)
	_goal_bar = ProgressBar.new()
	_goal_bar.show_percentage = false
	_goal_bar.custom_minimum_size = Vector2(0, 12)
	_goal_bar.max_value = GameState.impact_goal
	var bg := Style.panel(Color("ece4f7"), 7, Color.TRANSPARENT, 0, false)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	var fill := Style.panel(Style.MINT, 7, Color.TRANSPARENT, 0, false)
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	_goal_bar.add_theme_stylebox_override("background", bg)
	_goal_bar.add_theme_stylebox_override("fill", fill)
	v.add_child(_goal_bar)
	_fixes_label = Style.label("", 12, Color(0.5, 0.45, 0.65), Style.ui_font(800))
	_fixes_label.visible = not _fix_flags.is_empty()
	v.add_child(_fixes_label)
	_gags_label = Style.label("", 12, Color(0.5, 0.45, 0.65), Style.ui_font(800))
	_gags_label.hide()
	v.add_child(_gags_label)
	for key in ["Belonging Score"] + _row_specs.map(func(r): return r[0]):
		var h := HBoxContainer.new()
		var name_label := Style.label(key, 13, Style.INK, Style.ui_font(650))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(name_label)
		var value := Style.label("0", 15, Style.LILAC_DARK, Style.ui_font(900))
		h.add_child(value)
		v.add_child(h)
		_rows[key] = value

	_toasts = VBoxContainer.new()
	_toasts.custom_minimum_size = Vector2(264, 0)
	_toasts.add_theme_constant_override("separation", 6)
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toasts)
	# The card grows with the goal text and the Grievances line, so the toasts follow its bottom edge.
	_card.resized.connect(_place_toasts)
	_place_toasts()

	_confetti = CPUParticles2D.new()
	_confetti.emitting = false
	_confetti.one_shot = true
	_confetti.amount = 90
	_confetti.lifetime = 1.6
	_confetti.explosiveness = 0.95
	_confetti.position = Vector2(1136, 90)
	_confetti.direction = Vector2(0, -1)
	_confetti.spread = 80
	_confetti.initial_velocity_min = 220
	_confetti.initial_velocity_max = 420
	_confetti.gravity = Vector2(0, 520)
	_confetti.scale_amount_min = 4
	_confetti.scale_amount_max = 8
	_confetti.angular_velocity_min = -300
	_confetti.angular_velocity_max = 300
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Style.LILAC, Style.MINT, Style.PEACH, Color("f6d27a"), Color("f59ac0")])
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_confetti.color_initial_ramp = ramp
	add_child(_confetti)

	GameState.changed.connect(_refresh)
	GameState.toast.connect(_on_toast)
	_belonging_shown = GameState.belonging
	_rows["Belonging Score"].text = str(GameState.belonging)
	_refresh()


func _process(delta: float) -> void:
	if absf(_belonging_shown - GameState.belonging) > 0.5:
		_belonging_shown = move_toward(_belonging_shown, GameState.belonging, delta * 40.0)
		_rows["Belonging Score"].text = str(roundi(_belonging_shown))


func _refresh() -> void:
	var goal_done: bool = not _goal.has("flag") or GameState.has_flag(_goal["flag"])
	if _goal.has("text"):
		_goal_text.text = ("GOAL: %s  ✓" if goal_done else "GOAL: %s") % _goal["text"]
		_goal_text.add_theme_color_override("font_color", Color("2f8f4e") if goal_done else Style.HAZARD)
	_goal_label.text = "Impact: %d / %d%s" % [mini(GameState.impact, GameState.impact_goal), GameState.impact_goal, "  - ESCALATE!" if GameState.impact_goal_met() and goal_done else ""]
	create_tween().tween_property(_goal_bar, "value", float(mini(GameState.impact, GameState.impact_goal)), 0.5)
	for r in _row_specs:
		_rows[r[0]].text = str(GameState.stat(r[1]))
	var found := _fix_flags.filter(func(f): return GameState.has_flag(f)).size()
	_fixes_label.text = "Fixes found: %d / %d%s" % [found, _fix_flags.size(), "  (more to find)" if found < _fix_flags.size() and GameState.impact_goal_met() else ""]


func _place_toasts() -> void:
	_toasts.position = Vector2(_card.position.x, _card.position.y + _card.size.y + 8)


func _on_toast(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.panel(Style.MINT.lightened(0.35), 14, Style.MINT, 2))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Style.label("+ " + text, 15, Style.INK, Style.ui_font(800))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(228, 0)
	p.add_child(l)
	_toasts.add_child(p)
	p.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.25)
	t.tween_interval(3.2)
	t.tween_property(p, "modulate:a", 0.0, 0.5)
	t.tween_callback(p.queue_free)
	if visible:
		_confetti.restart()
		_confetti.emitting = true
		Audio.play("impact", 1.0, -4.0)


## The room's "Grievances logged" collection; `fresh` pops the line for a newly tried gag.
func grievance(count: int, target: int, fresh: bool) -> void:
	_gags_label.show()
	_gags_label.text = "Grievances logged: %d / %d" % [count, target] if count < target else "Grievances logged: %d  (max points)" % count
	if not fresh:
		return
	_gags_label.add_theme_color_override("font_color", Style.HAZARD)
	_gags_label.pivot_offset = Vector2(0, 8)
	var t := create_tween()
	t.tween_property(_gags_label, "scale", Vector2(1.25, 1.25), 0.08)
	t.tween_property(_gags_label, "scale", Vector2.ONE, 0.2)
	t.tween_callback(func(): _gags_label.add_theme_color_override("font_color", Color(0.5, 0.45, 0.65)))
	Audio.play("blip_karen", 1.6, -12.0)
