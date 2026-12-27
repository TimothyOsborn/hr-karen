extends Control
## Title screen.

signal finished(next: String)

## {"subtitle": String, "continue": chapter title to resume, or ""}
var data: Dictionary


func _init(content: Dictionary) -> void:
	data = content
	Style.full_rect(self)


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/title_art.jpg")
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var logo := VBoxContainer.new()
	logo.position = Vector2(420, 90)
	logo.custom_minimum_size = Vector2(520, 0)
	add_child(logo)
	var karen := Style.label("KAREN", 108, Color.WHITE, Style.ui_font(900))
	karen.add_theme_color_override("font_outline_color", Style.LILAC_DARK)
	karen.add_theme_constant_override("outline_size", 22)
	karen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(karen)
	var saves := Style.label("SAVES THE WORLD", 40, Style.LILAC_DARK, Style.ui_font(900))
	saves.add_theme_color_override("font_outline_color", Color.WHITE)
	saves.add_theme_constant_override("outline_size", 12)
	saves.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(saves)
	var sub := Style.label(data.get("subtitle", ""), 20, Style.INK, Style.serif_font(600))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_child(sub)
	var buttons := VBoxContainer.new()
	buttons.position = Vector2(560, 390)
	buttons.custom_minimum_size = Vector2(200, 0)
	buttons.add_theme_constant_override("separation", 12)
	add_child(buttons)
	var start := Style.button("Start", 26, Style.LILAC_DARK)
	start.pressed.connect(func(): finished.emit("start"))
	buttons.add_child(start)
	if data.get("continue", "") != "":
		var cont := Style.button("Continue: %s" % data["continue"], 18, Style.LILAC)
		cont.pressed.connect(func(): finished.emit("continue"))
		buttons.add_child(cont)
		buttons.position.x = 640 - 150
		buttons.custom_minimum_size.x = 300
	var quit := Style.button("Quit", 20, Color("8a7fa8"))
	quit.pressed.connect(func(): get_tree().quit())
	buttons.add_child(quit)
	start.grab_focus.call_deferred()
	var hint := Style.label("Mouse: click to act, right-click to look  ·  number keys / wheel: verbs  ·  TAB: Reality Lens  ·  ESC: Wellness Break", 15, Style.INK, Style.ui_font(700))
	hint.position = Vector2(0, 686)
	hint.size = Vector2(1280, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	var studio := Style.label("a [Pseudonymous Studio TBD] production", 14, Color(0.3, 0.25, 0.4), Style.serif_font(600))
	studio.position = Vector2(20, 660)
	add_child(studio)
