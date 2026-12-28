class_name HeadlineSpin
extends Control
## The full-screen spinning newspaper that lands after each of Karen's fixes.

signal _done

const HOLD := 1.8

var _text: String
var _paper: PanelContainer
var _closing := false


static func show_on(parent: Node, text: String) -> void:
	var spin := HeadlineSpin.new(text)
	parent.add_child(spin)
	await spin._done
	spin.queue_free()


func _init(text: String) -> void:
	_text = text
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40


func _ready() -> void:
	var dim := ColorRect.new()
	Style.full_rect(dim)
	dim.color = Color(0.08, 0.06, 0.1, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_paper = PanelContainer.new()
	var sb := Style.panel(Color("#f3ecd9"), 2, Color("#2b2418"), 3)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 18
	sb.content_margin_bottom = 22
	_paper.add_theme_stylebox_override("panel", sb)
	_paper.custom_minimum_size = Vector2(760, 0)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_paper.add_child(v)
	var mast := Style.label("THE DAILY DECLINE", 46, Color("#2b2418"), Style.serif_font(800))
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mast)
	var issue := Style.label("LATE EDITION  ·  EST. BEFORE KAREN  ·  PRICE: YOUR DIGNITY", 13, Color("#5a4c33"), Style.ui_font(800))
	issue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(issue)
	var rule := ColorRect.new()
	rule.color = Color("#2b2418")
	rule.custom_minimum_size = Vector2(0, 3)
	v.add_child(rule)
	var head := Style.label(_text, 40, Color("#1d1810"), Style.serif_font(900))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(690, 0)
	v.add_child(head)
	_paper.reset_size()
	_paper.position = Vector2(640, 330) - _paper.size / 2.0
	_paper.pivot_offset = _paper.size / 2.0
	_paper.scale = Vector2(0.05, 0.05)
	_paper.rotation = -TAU * 3.0

	Audio.play("whoosh", 0.7, -2.0)
	var t := create_tween().set_parallel()
	t.tween_property(_paper, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_paper, "rotation", deg_to_rad(-3.0), 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await t.finished
	Audio.play("stamp", 0.9, -4.0)
	GameState.trace("headline")
	var held := 0.0
	while held < HOLD and not _closing:
		await get_tree().process_frame
		held += get_process_delta_time() * (6.0 if Dialogue.skipping() else 1.0)
	_close()


func _close() -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_paper, "position:x", _paper.position.x + 1400, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_paper, "rotation", deg_to_rad(12.0), 0.25)
	await t.finished
	_done.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_closing = true
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance"):
		_closing = true
		get_viewport().set_input_as_handled()
