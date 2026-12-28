extends Control
## Card after the last chapter: "to be continued" while chapters remain, credits at the finale
## (reworded as a grievance if Karen escalated to the manager of reality). After a scored run the
## credits share the screen with a "my run" card built to be screenshotted.

signal finished(next: String)

const RANKS := {"S": "Manager of the World Ending", "A": "Head of Escalations", "B": "Regional Karen", "C": "Karen (Probationary)", "D": "Asked to Leave the Café"}
const FREQUENT_FLYER := "Raccoon Security Frequent Flyer"

var data: Dictionary
var _card: Control
var _card_buttons: Control
var _card_status: Label
var _summary := ""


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
	var overall := GameState.overall_score()
	var share := overall >= 0.0
	var width := 720.0 if share else 800.0
	var v := VBoxContainer.new()
	v.position = Vector2(40 if share else 240, 60 if e.has("credits") else 120)
	v.custom_minimum_size = Vector2(width, 0)
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	for spec in [[e["title"], 64, Color.WHITE, Style.ui_font(900)], [e["subtitle"], 34, Style.MINT, Style.ui_font(900)], [e["teaser"], 22, Color.WHITE, Style.ui_font(600)]]:
		var l := Style.label(spec[0], spec[1], spec[2], spec[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(width, 0)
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
		c.custom_minimum_size = Vector2(width, 0)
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
	if share:
		add_child(_share_card(overall))
	var credits := Style.label("Version 0.8  ·  All art AI-generated  ·  Audio synthesised in code  ·  Fonts: Nunito, EB Garamond, Anton (SIL OFL)  ·  Made with Godot Engine", 13, Color(0.85, 0.8, 0.95), Style.ui_font(600))
	credits.position = Vector2(0, 690)
	credits.size = Vector2(1280, 20)
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(credits)
	Audio.play("grass")


func _ending_title() -> String:
	for id in data.get("endings", {}):
		if GameState.has_flag("ending_" + id):
			return String(data["endings"][id]["slides"][0].get("title", id)).trim_prefix("ENDING: ")
	return "UNKNOWN (SHE LEFT EARLY)"


func _share_card(overall: float) -> Control:
	var card := PanelContainer.new()
	var sb := Style.panel(Color("fffdf5"), 14, Style.INK, 5)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", sb)
	card.position = Vector2(800, 70)
	card.custom_minimum_size = Vector2(440, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(head)
	var bust := TextureRect.new()
	bust.texture = load("res://assets/art/karen_bust_outraged.png")
	bust.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bust.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bust.custom_minimum_size = Vector2(100, 104)
	head.add_child(bust)
	var logo := VBoxContainer.new()
	logo.add_theme_constant_override("separation", -10)
	logo.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(logo)
	var k_word := Style.label("KAREN", 54, Style.HAZARD, Style.ui_font(900))
	k_word.add_theme_color_override("font_outline_color", Style.INK)
	k_word.add_theme_constant_override("outline_size", 8)
	logo.add_child(k_word)
	var s_word := Style.label("SAVES THE WORLD", 22, Color.WHITE, Style.ui_font(900))
	s_word.add_theme_color_override("font_outline_color", Style.INK)
	s_word.add_theme_constant_override("outline_size", 7)
	logo.add_child(s_word)
	logo.add_child(Style.label("MY RUN", 14, Style.LILAC_DARK, Style.ui_font(900)))
	var letter := GameState.grade(overall)
	var rank: String = FREQUENT_FLYER if GameState.stat("escorts") >= 3 else RANKS.get(letter, RANKS["D"])
	var grade := Style.label(letter, 84, Style.BLOOD, Style.ui_font(900))
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(grade)
	var sub := Style.label("DAMAGE GRADE  ·  %d%% harmful" % roundi(overall), 18, Style.INK, Style.ui_font(900))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var rank_label := Style.label("KAREN RANK: %s" % rank.to_upper(), 17, Style.LILAC_DARK, Style.ui_font(900))
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rank_label)
	var rows := [
		["Ending", _ending_title()],
		["Endings found", "%d / 4" % GameState.records["endings"].size()],
		["Escorted out by raccoons", str(GameState.stat("escorts"))],
		["Best first-try streak", str(GameState.stat("best_combo"))],
		["Raccoon receipts", "%d / 6" % GameState.records.get("receipts", []).size()],
	]
	for r in rows:
		var h := HBoxContainer.new()
		var k := Style.label(r[0], 17, Color("5a4a6a"), Style.ui_font(700))
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(k)
		var val := Style.label(r[1], 17, Style.INK, Style.ui_font(900))
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.custom_minimum_size = Vector2(200, 0)
		h.add_child(val)
		v.add_child(h)
	var foot := Style.label("Screenshot this. Karen already has.", 14, Color("8a7fa8"), Style.ui_font(800))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)
	_summary = "Karen Saves the World · Damage Grade %s (%d%% harmful) · Karen Rank: %s · %s · escorted out %d× · receipts %d/6" % [letter, roundi(overall), rank, _ending_title(), GameState.stat("escorts"), GameState.records.get("receipts", []).size()]
	_card_buttons = HBoxContainer.new()
	_card_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_buttons.add_theme_constant_override("separation", 12)
	var save := Style.button("Save card", 16, Style.LILAC_DARK)
	save.pressed.connect(_save_card)
	_card_buttons.add_child(save)
	var copy := Style.button("Copy", 16, Style.LILAC)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(_summary)
		_card_status.text = "Copied. Paste it somewhere Karen can see.")
	_card_buttons.add_child(copy)
	v.add_child(_card_buttons)
	_card_status = Style.label("", 12, Color("5a4a6a"), Style.ui_font(700))
	_card_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_status.custom_minimum_size = Vector2(388, 0)
	v.add_child(_card_status)
	_card = card
	(func():
		await get_tree().process_frame
		GameState.trace("card_save %d %d" % [save.get_global_rect().get_center().x, save.get_global_rect().get_center().y])).call_deferred()
	return card


## Saves just the card as a PNG in the user folder, with its buttons hidden for the shot.
func _save_card() -> void:
	_card_buttons.modulate.a = 0.0
	_card_status.text = ""
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_card_buttons.modulate.a = 1.0
	var k := Vector2(img.get_size()) / get_viewport_rect().size
	var r := _card.get_global_rect()
	var region := Rect2i(Vector2i(r.position * k), Vector2i(r.size * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var file := "karen-run-%s.png" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var where := "your Pictures folder"
	var path := pictures.path_join(file)
	if pictures == "" or not DirAccess.dir_exists_absolute(pictures):
		path = "user://" + file
		where = "the game's save folder"
	var err := img.get_region(region).save_png(path)
	_card_status.text = ("Saved to %s as %s" % [where, file]) if err == OK else "Couldn't save the card. Karen blames the developer."
	GameState.trace("card_saved")
