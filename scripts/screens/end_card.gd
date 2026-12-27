extends Control
## "To be continued" card after the prologue.

signal finished(next: String)

var data: Dictionary


func _init(content: Dictionary) -> void:
	data = content
	Style.full_rect(self)


func _ready() -> void:
	var e: Dictionary = data["end_card"]
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/title_art.jpg")
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.35, 0.3, 0.42)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(240, 120)
	v.custom_minimum_size = Vector2(800, 0)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	for spec in [[e["title"], 64, Color.WHITE, Style.ui_font(900)], [e["subtitle"], 34, Style.MINT, Style.ui_font(900)], [e["teaser"], 22, Color.WHITE, Style.ui_font(600)]]:
		var l := Style.label(spec[0], spec[1], spec[2], spec[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(800, 0)
		v.add_child(l)
	var parchment := PanelContainer.new()
	parchment.add_theme_stylebox_override("panel", Style.panel(Style.PARCHMENT, 6, Style.SEPIA, 2))
	var n := Style.label(e["narrator"], 20, Style.SEPIA, Style.serif_font(500))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parchment.add_child(n)
	v.add_child(parchment)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	v.add_child(buttons)
	var again := Style.button("Play Again", 22, Style.LILAC_DARK)
	again.pressed.connect(func(): finished.emit("title"))
	buttons.add_child(again)
	var quit := Style.button("Quit", 22, Color("8a7fa8"))
	quit.pressed.connect(func(): get_tree().quit())
	buttons.add_child(quit)
	again.grab_focus.call_deferred()
	var credits := Style.label("Prototype v0.4 (Prologue + Chapters 1-3)  ·  All art AI-generated  ·  Audio synthesised in code  ·  Fonts: Nunito, EB Garamond (SIL OFL)  ·  Made with Godot Engine", 13, Color(0.85, 0.8, 0.95), Style.ui_font(600))
	credits.position = Vector2(0, 690)
	credits.size = Vector2(1280, 20)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(credits)
	Audio.play("grass")
