extends Control
## Chapter title card: number, title, Karen's take and the Chronicle's, over the chapter's room.

signal finished(next: String)

var data: Dictionary


func _init(content: Dictionary) -> void:
	data = content
	Style.full_rect(self)


func _ready() -> void:
	var c: Dictionary = data["card"]
	var bg := TextureRect.new()
	bg.texture = load(data["room"]["bg"])
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.32, 0.27, 0.4)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(200, 130)
	v.custom_minimum_size = Vector2(880, 0)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	for spec in [[c["number"], 26, Style.MINT, Style.ui_font(900)], [c["title"], 72, Color.WHITE, Style.ui_font(900)], [c["tagline"], 24, Color.WHITE, Style.ui_font(650)]]:
		var l := Style.label(spec[0], spec[1], spec[2], spec[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(880, 0)
		if spec[1] == 72:
			l.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
			l.add_theme_constant_override("outline_size", 16)
		v.add_child(l)
	var parchment := PanelContainer.new()
	var sb := Style.panel(Style.PARCHMENT, 6, Style.SEPIA, 2)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	parchment.add_theme_stylebox_override("panel", sb)
	var n := Style.label(c["narrator"], 21, Style.SEPIA, Style.serif_italic())
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(830, 0)
	parchment.add_child(n)
	v.add_child(parchment)
	var go := Style.button("Begin »", 24, Style.LILAC_DARK)
	go.custom_minimum_size = Vector2(180, 52)
	go.pressed.connect(func(): finished.emit("next"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(go)
	v.add_child(row)
	go.grab_focus.call_deferred()
	Audio.play("impact", 0.8, -4.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance"):
		get_viewport().set_input_as_handled()
		finished.emit("next")
