class_name Style
extends RefCounted
## Shared fonts, colours and widget factories. Karen's UI is a pastel SaaS parody;
## the Reality UI and the narrator use parchment and serif type.

const LILAC := Color("b79ce0")
const LILAC_DARK := Color("6d4fa8")
const MINT := Color("8fd6c1")
const PEACH := Color("f7b89a")
const CREAM := Color("fff6e9")
const INK := Color("2d2446")
const PARCHMENT := Color("efe3c6")
const SEPIA := Color("4a3620")
const BLOOD := Color("9c2f2f")
const STONE := Color("cfc8bb")
## Reserved for Karen (her name, her credibility, her stamps) so she is the loudest thing on screen.
const HAZARD := Color("ff3d7f")

static var _cache := {}


## Karen's sprite for a mood ("smug", "outraged", "filming", "escorted"); "" is her default pose.
## The chapter's outfit for Karen's neutral sprite ("blue" in chapter 3: the clip-on streak).
static var outfit := ""


static func karen_tex(mood := "") -> Texture2D:
	var path := "res://assets/art/karen_%s.png" % (mood if mood != "" else outfit)
	if (mood == "" and outfit == "") or not ResourceLoader.exists(path):
		path = "res://assets/art/karen.png"
	return load(path)


static func clear_cache() -> void:
	_cache.clear()


static func ui_font(weight := 700) -> Font:
	return _variation("res://assets/fonts/Nunito.ttf", weight)


static func serif_font(weight := 500) -> Font:
	return _variation("res://assets/fonts/EBGaramond.ttf", weight)


static func ui_italic(weight := 650) -> Font:
	return _variation("res://assets/fonts/Nunito-Italic.ttf", weight)


static func serif_italic(weight := 500) -> Font:
	return _variation("res://assets/fonts/EBGaramond-Italic.ttf", weight)


## Heavy condensed display face for stamps and hit captions.
static func impact_font() -> Font:
	return load("res://assets/fonts/Anton.ttf")


static func _variation(path: String, weight: int) -> Font:
	var key := "%s:%d" % [path, weight]
	if not _cache.has(key):
		var f := FontVariation.new()
		f.base_font = load(path)
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_cache[key] = f
	return _cache[key]


static func panel(bg: Color, radius := 18, border := Color.TRANSPARENT, border_w := 0, shadow := true) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.25)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
	return sb


static func label(text: String, size := 20, color := INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font else ui_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, size := 20, bg := LILAC, fg := Color.WHITE) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", ui_font(800))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	b.add_theme_stylebox_override("normal", panel(bg, 14))
	b.add_theme_stylebox_override("hover", panel(bg.lightened(0.15), 14))
	b.add_theme_stylebox_override("pressed", panel(bg.darkened(0.2), 14))
	b.add_theme_stylebox_override("focus", panel(bg.lightened(0.1), 14, Color.WHITE, 3))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


## Enables freshly shown choice buttons after a short delay, so a key press meant to advance the
## previous line can't pick an option by accident. Arrow keys / D-pad then focus the first one.
static func arm_buttons(container: Control, delay := 0.4) -> void:
	await container.get_tree().create_timer(delay).timeout
	for b in container.get_children():
		if b is Button and not b.has_meta("locked"):
			b.disabled = false
	GameState.trace("buttons")


static func focus_first_on_nav(container: Control, event: InputEvent) -> void:
	if not container.visible or container.get_viewport().gui_get_focus_owner() != null:
		return
	for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		if event.is_action_pressed(action):
			for b in container.get_children():
				if b is Button and not b.disabled:
					b.grab_focus()
					container.get_viewport().set_input_as_handled()
					return


static func full_rect(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c
