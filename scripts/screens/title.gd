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
	var logo := Control.new()
	logo.position = Vector2(560, 14)
	add_child(logo)
	var karen := Style.label("KAREN", 150, Style.HAZARD, Style.ui_font(900))
	karen.add_theme_color_override("font_outline_color", Style.INK)
	karen.add_theme_constant_override("outline_size", 14)
	karen.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.67))
	karen.add_theme_constant_override("shadow_offset_x", 6)
	karen.add_theme_constant_override("shadow_offset_y", 8)
	karen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	karen.size = Vector2(700, 180)
	karen.pivot_offset = Vector2(350, 90)
	karen.rotation_degrees = -4
	logo.add_child(karen)
	var saves := Style.label("SAVES THE WORLD", 54, Color.WHITE, Style.ui_font(900))
	saves.add_theme_color_override("font_outline_color", Style.INK)
	saves.add_theme_constant_override("outline_size", 10)
	saves.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	saves.size = Vector2(700, 70)
	saves.position = Vector2(0, 168)
	logo.add_child(saves)
	var sticker := PanelContainer.new()
	var ssb := Style.panel(Style.PARCHMENT, 6, Style.SEPIA, 2)
	ssb.content_margin_left = 12
	ssb.content_margin_right = 12
	sticker.add_theme_stylebox_override("panel", ssb)
	sticker.add_child(Style.label("*citation needed", 26, Style.SEPIA, Style.serif_italic()))
	sticker.position = Vector2(520, 230)
	sticker.rotation_degrees = 8
	logo.add_child(sticker)
	var sub := Style.label(data.get("subtitle", ""), 20, Color.WHITE, Style.ui_font(800))
	sub.add_theme_stylebox_override("normal", Style.panel(Color(Style.INK, 0.88), 17, Color.TRANSPARENT, 0, false))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.size = Vector2(420, 36)
	sub.position = Vector2(110, 286)
	logo.add_child(sub)
	var buttons := VBoxContainer.new()
	_buttons = buttons
	buttons.position = Vector2(760, 350)
	buttons.custom_minimum_size = Vector2(300, 0)
	buttons.add_theme_constant_override("separation", 10)
	add_child(buttons)
	var start := Style.button("Start", 28, Style.LILAC_DARK)
	start.add_theme_stylebox_override("normal", Style.panel(Style.LILAC_DARK, 14, Color.WHITE, 3))
	start.pressed.connect(func(): finished.emit("start"))
	buttons.add_child(start)
	if data.get("continue", "") != "":
		var cont := Style.button("Continue: %s" % data["continue"], 18, Style.CREAM, Style.LILAC_DARK)
		cont.pressed.connect(func(): finished.emit("continue"))
		buttons.add_child(cont)
	if not GameState.records["best"].is_empty() and data.has("chapters"):
		var sel := Style.button("Chapter Select", 18, Style.CREAM, Style.LILAC_DARK)
		sel.pressed.connect(_open_select)
		buttons.add_child(sel)
	var settings := Style.button("Settings", 18, Style.CREAM, Style.LILAC_DARK)
	settings.pressed.connect(func(): add_child(SettingsPanel.new()))
	buttons.add_child(settings)
	var quit := Button.new()
	quit.text = "Quit"
	quit.flat = true
	quit.add_theme_font_override("font", Style.ui_font(800))
	quit.add_theme_font_size_override("font_size", 16)
	quit.add_theme_color_override("font_color", Color.WHITE)
	quit.add_theme_color_override("font_outline_color", Style.INK)
	quit.add_theme_constant_override("outline_size", 5)
	quit.pressed.connect(func(): get_tree().quit())
	buttons.add_child(quit)
	for b in buttons.get_children():
		if b != start and b != quit:
			b.add_theme_stylebox_override("focus", Style.panel(Style.CREAM, 14, Style.LILAC_DARK, 3))
	start.grab_focus.call_deferred()
	GameState.trace("title_buttons " + ",".join(buttons.get_children().map(func(b): return b.text.get_slice(":", 0))))
	var gallery := _gallery()
	gallery.hide()
	add_child(gallery)
	var seen: Array = GameState.records["endings"]
	var receipts: Array = GameState.records.get("receipts", [])
	var badge := Style.button("ENDINGS %d/%d  ·  RECEIPTS %d/%d" % [seen.size(), ENDINGS.size(), receipts.size(), data.get("chapters", []).size()], 15, Style.INK)
	badge.position = Vector2(960, 664)
	badge.custom_minimum_size = Vector2(300, 40)
	badge.pressed.connect(func(): gallery.visible = not gallery.visible)
	badge.mouse_entered.connect(func(): gallery.show())
	badge.mouse_exited.connect(func(): gallery.hide())
	add_child(badge)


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
	panel.position = Vector2(940, 380)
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
	_select.position = Vector2(700, 196)
	_select.custom_minimum_size = Vector2(420, 0)
	add_child(_select)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_select.add_child(v)
	v.add_child(Style.label("CHAPTER SELECT (practice: no save; endings still count)", 14, Style.LILAC_DARK, Style.ui_font(900)))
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
		if i == data["chapters"].size() - 1 and reached and not GameState.records["endings"].is_empty():
			for path in [["posting", "Finale as Posting Karen (every good deed, posted)"], ["offline", "Finale as Offline Karen (kindness, unposted)"]]:
				var pb := Style.button(path[1], 14, Style.LILAC)
				pb.pressed.connect(func(): finished.emit("chapter:%d:%s" % [i, path[0]]))
				v.add_child(pb)
	var back := Style.button("Back", 16, Color("8a7fa8"))
	back.pressed.connect(func():
		_select.queue_free()
		_buttons.show()
		_buttons.get_child(0).grab_focus())
	v.add_child(back)
	if first:
		first.grab_focus.call_deferred()
