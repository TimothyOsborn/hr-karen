extends Control
## Title screen.

signal finished(next: String)

## {"subtitle": String, "continue": chapter title to resume, or "", "chapters": [{id, title}]}
## The ending gallery, receipts and chapter select read GameState.records, which persist across runs.
var data: Dictionary
var _buttons: VBoxContainer
var _select: PanelContainer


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
	_buttons = buttons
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
	if not GameState.records["best"].is_empty() and data.has("chapters"):
		var sel := Style.button("Chapter Select", 18, Style.LILAC)
		sel.pressed.connect(_open_select)
		buttons.add_child(sel)
	var settings := Style.button("Settings", 18, Style.LILAC)
	settings.pressed.connect(func(): add_child(SettingsPanel.new()))
	buttons.add_child(settings)
	var quit := Style.button("Quit", 20, Color("8a7fa8"))
	quit.pressed.connect(func(): get_tree().quit())
	buttons.add_child(quit)
	start.grab_focus.call_deferred()
	add_child(_gallery())
	var hint := Style.label("Click: act  ·  right-click: look  ·  1-9 / wheel: verbs  ·  TAB: Reality Lens  ·  hold CTRL: fast-forward  ·  ESC: Wellness Break", 15, Style.INK, Style.ui_font(700))
	hint.position = Vector2(0, 686)
	hint.size = Vector2(1280, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	var studio := Style.label("a [Pseudonymous Studio TBD] production", 14, Color(0.3, 0.25, 0.4), Style.serif_font(600))
	studio.position = Vector2(20, 660)
	add_child(studio)


const ENDINGS := [
	["utopia", "Utopia Achieved", "Just keep saving the world. What could go wrong?"],
	["ratiod", "Ratio'd", "Post every good deed. Every single one."],
	["touch_grass", "Touch Grass", "Some kindnesses are better left unposted."],
	["manager_of_reality", "Speak to the Manager of Reality", "The pause menu has a manager. Be persistent."],
]


func _gallery() -> Control:
	var seen: Array = GameState.records["endings"]
	var panel := PanelContainer.new()
	var sb := Style.panel(Color(1, 1, 1, 0.9), 16, Style.LILAC, 3)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(930, 380)
	panel.custom_minimum_size = Vector2(320, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	v.add_child(Style.label("ENDINGS FOUND  %d / %d" % [seen.size(), ENDINGS.size()], 18, Style.LILAC_DARK, Style.ui_font(900)))
	for e in ENDINGS:
		var found: bool = e[0] in seen
		v.add_child(Style.label(e[1] if found else "???", 16, Style.INK if found else Color(0.45, 0.4, 0.55), Style.ui_font(900)))
		if not found:
			var hint := Style.label(e[2], 13, Color(0.45, 0.4, 0.55), Style.ui_italic(600))
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.custom_minimum_size = Vector2(288, 0)
			v.add_child(hint)
	var receipts: Array = GameState.records.get("receipts", [])
	var r := Style.label("RACCOON RECEIPTS  %d / %d" % [receipts.size(), data.get("chapters", []).size()], 15, Style.LILAC_DARK, Style.ui_font(900))
	v.add_child(r)
	if receipts.is_empty():
		var rh := Style.label("Some things only show up in the Reality Lens.", 13, Color(0.45, 0.4, 0.55), Style.ui_italic(600))
		rh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rh.custom_minimum_size = Vector2(288, 0)
		v.add_child(rh)
	return panel


## Replay any chapter that has been reached, with its best Damage Grade and receipt shown.
func _open_select() -> void:
	_buttons.hide()
	_select = PanelContainer.new()
	var sb := Style.panel(Color("fbf8ff"), 18, Style.LILAC_DARK, 3)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	_select.add_theme_stylebox_override("panel", sb)
	_select.position = Vector2(430, 300)
	_select.custom_minimum_size = Vector2(420, 0)
	add_child(_select)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_select.add_child(v)
	v.add_child(Style.label("CHAPTER SELECT (practice: no endings, no save)", 14, Style.LILAC_DARK, Style.ui_font(900)))
	var best: Dictionary = GameState.records["best"]
	var receipts: Array = GameState.records.get("receipts", [])
	var first: Button = null
	for i in data["chapters"].size():
		var c: Dictionary = data["chapters"][i]
		var reached: bool = i == 0 or best.has(data["chapters"][i - 1]["id"])
		var grade: String = GameState.grade(float(best[c["id"]])) if best.has(c["id"]) else "-"
		var b := Style.button("%s    %s%s" % [c["title"], grade, "   + receipt" if c["id"] in receipts else ""], 16, Style.LILAC if reached else Color("b0a8c4"))
		b.disabled = not reached
		b.pressed.connect(func(): finished.emit("chapter:%d" % i))
		v.add_child(b)
		if first == null and reached:
			first = b
	var back := Style.button("Back", 16, Color("8a7fa8"))
	back.pressed.connect(func():
		_select.queue_free()
		_buttons.show()
		_buttons.get_child(0).grab_focus())
	v.add_child(back)
	if first:
		first.grab_focus.call_deferred()
