class_name VerbBar
extends Control
## SCUMM-style verb bar with Karen's toolkit, plus the sentence line ("Rename It: menu board").

signal verb_changed(verb: String)
signal lens_pressed

var verb := "look"
var _buttons := {}
var _sentence: Label
var _labels := {}
var _lens_button: Button


func _init(verbs: Array) -> void:
	Style.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for v in verbs:
		_labels[v["id"]] = v["label"]


func _ready() -> void:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Style.panel(Color(0.18, 0.14, 0.27, 0.92), 0, Color.TRANSPARENT, 0, false))
	bar.position = Vector2(0, 652)
	bar.size = Vector2(1280, 68)
	add_child(bar)
	var h := HBoxContainer.new()
	# Later chapters carry up to six verbs; shrink the type so the bar still fits 1280 px.
	var font_size: int = {4: 18, 5: 16}.get(_labels.size(), 15 if _labels.size() > 5 else 18)
	h.add_theme_constant_override("separation", 10 if _labels.size() <= 4 else 7)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(h)
	for id in _labels:
		var b := Style.button(_labels[id], font_size, Style.LILAC_DARK)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(0, 46)
		b.pressed.connect(select.bind(id))
		h.add_child(b)
		_buttons[id] = b
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(24, 0)
	h.add_child(spacer)
	_lens_button = Style.button("Reality Lens [TAB]", font_size, Color("4b4b4b"))
	_lens_button.custom_minimum_size = Vector2(0, 46)
	_lens_button.focus_mode = Control.FOCUS_ALL
	_lens_button.pressed.connect(func(): lens_pressed.emit())
	h.add_child(_lens_button)

	_sentence = Style.label("", 20, Color.WHITE, Style.ui_font(800))
	_sentence.add_theme_color_override("font_outline_color", Style.INK)
	_sentence.add_theme_constant_override("outline_size", 6)
	_sentence.position = Vector2(0, 618)
	_sentence.size = Vector2(1280, 30)
	_sentence.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_sentence)
	select("look")


func select(id: String) -> void:
	verb = id
	for k in _buttons:
		_buttons[k].button_pressed = (k == id)
	Audio.play("click", 1.2, -8.0)
	verb_changed.emit(id)
	set_target("")


func set_target(target_name: String) -> void:
	_sentence.text = _labels[verb] + (": " + target_name if target_name != "" else "")


func set_lens(on: bool) -> void:
	_lens_button.text = "Karen View [TAB]" if on else "Reality Lens [TAB]"
	var bg := Style.LILAC if on else Color("4b4b4b")
	_lens_button.add_theme_stylebox_override("normal", Style.panel(bg, 14))
	_lens_button.add_theme_stylebox_override("hover", Style.panel(bg.lightened(0.15), 14))


func cycle(step: int) -> void:
	var ids := _labels.keys()
	select(ids[(ids.find(verb) + step + ids.size()) % ids.size()])


func set_enabled(on: bool) -> void:
	for b in _buttons.values():
		b.disabled = not on
	_lens_button.disabled = not on


func _input(event: InputEvent) -> void:
	if not _lens_button or _lens_button.disabled:
		return
	if get_viewport().gui_get_focus_owner() != null:
		return
	for action in ["ui_left", "ui_right", "ui_up", "ui_down"]:
		if event.is_action_pressed(action):
			(_buttons[verb] as Button).grab_focus()
			get_viewport().set_input_as_handled()
			return
