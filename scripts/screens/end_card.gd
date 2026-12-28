extends Control
## Card after the last chapter: "to be continued" while chapters remain, credits at the finale
## (reworded as a grievance if Karen escalated to the manager of reality).

signal finished(next: String)

var data: Dictionary


func _init(content: Dictionary) -> void:
	data = content
	Style.full_rect(self)


func _ready() -> void:
	var e: Dictionary = data["end_card"].duplicate()
	var grievance := GameState.has_flag("ending_manager_of_reality") and e.has("grievance")
	if grievance:
		e.merge(e["grievance"], true)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/art/title_art.jpg")
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.35, 0.3, 0.42)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(240, 60 if e.has("credits") else 120)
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
	for line in e.get("credits", []):
		var c := Style.label(("[REPORTED]  " if grievance else "") + String(line), 17, Color("ffb3a7") if grievance else Color(0.9, 0.86, 0.98), Style.ui_font(700))
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.custom_minimum_size = Vector2(800, 0)
		v.add_child(c)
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
	var overall := GameState.overall_score()
	if overall >= 0.0:
		var grade := Style.label("OVERALL DAMAGE GRADE: %s\nEndings found: %d / 4" % [GameState.grade(overall), GameState.records["endings"].size()], 20, Color("fff176"), Style.ui_font(900))
		grade.add_theme_color_override("font_outline_color", Style.BLOOD)
		grade.add_theme_constant_override("outline_size", 8)
		grade.reset_size()
		grade.position = Vector2(1240 - grade.size.x, 14)
		grade.rotation_degrees = 6
		add_child(grade)
	var credits := Style.label("Version 0.7 (Prologue + Chapters 1-5, four endings)  ·  All art AI-generated  ·  Audio synthesised in code  ·  Fonts: Nunito, EB Garamond (SIL OFL)  ·  Made with Godot Engine", 13, Color(0.85, 0.8, 0.95), Style.ui_font(600))
	credits.position = Vector2(0, 690)
	credits.size = Vector2(1280, 20)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(credits)
	Audio.play("grass")
