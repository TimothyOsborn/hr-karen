class_name Dialogue
extends Control
## Plays dialogue line arrays from the content data. Character lines appear in a speech box at
## the bottom; narrator lines appear on parchment at the top. Both wait for the player to advance.

signal _advanced
signal _chosen(index: int)

const CHAR_DELAY := 0.016
const NARRATOR_CHAR_DELAY := 0.012

var speakers := {}
## Right-click is also Look: a press that started the line doesn't count as skipping it.
static var _rmb_stale := false
var active := false
## Narrator parchment sits at the bottom instead of the top (slides whose top is taken).
var narrator_bottom := false
## Speech box shrinks to the left two-thirds, leaving the right of the frame for the cast.
var compact := false:
	set(v):
		compact = v
		if _box:
			_box.position.x = 40.0 if v else 150.0
			_box.custom_minimum_size.x = 740.0 if v else 980.0
			_box.size.x = _box.custom_minimum_size.x
			_hint.position.x = 535.0 if v else 905.0
var _typing := false
var _choosing := false

var _box: PanelContainer
var _name: Label
var _text: RichTextLabel
var _hint: Label
var _narr_box: PanelContainer
var _narr_text: RichTextLabel
var _choices: VBoxContainer


func _init(speaker_data: Dictionary) -> void:
	speakers = speaker_data
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Style.full_rect(self)


func _ready() -> void:
	_box = PanelContainer.new()
	_box.add_theme_stylebox_override("panel", Style.panel(Color(1, 0.98, 0.95, 0.96), 22, Style.LILAC, 3))
	_box.position = Vector2(150, 562)
	_box.size = Vector2(980, 128)
	_box.custom_minimum_size = Vector2(980, 128)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(v)
	_name = Style.label("", 18, Style.LILAC_DARK, Style.ui_font(900))
	v.add_child(_name)
	_text = _rich(Style.ui_font(650), 22, Style.INK, Style.ui_italic())
	v.add_child(_text)
	_hint = Style.label("click / space »   hold ctrl to skip", 13, Color(0.45, 0.4, 0.6))
	_hint.position = Vector2(905, 670)
	add_child(_hint)

	_narr_box = PanelContainer.new()
	var parchment := Style.panel(Style.PARCHMENT, 6, Style.SEPIA, 2)
	parchment.content_margin_left = 26
	parchment.content_margin_right = 26
	parchment.content_margin_top = 12
	parchment.content_margin_bottom = 14
	_narr_box.add_theme_stylebox_override("panel", parchment)
	_narr_box.position = Vector2(170, 40)
	_narr_box.custom_minimum_size = Vector2(760, 0)
	_narr_box.size = Vector2(760, 0)
	_narr_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_narr_box)
	var nv := VBoxContainer.new()
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narr_box.add_child(nv)
	var header := Style.label("— THE CHRONICLE —", 14, Style.SEPIA, Style.serif_font(700))
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nv.add_child(header)
	_narr_text = _rich(Style.serif_font(500), 23, Style.SEPIA, Style.serif_italic())
	nv.add_child(_narr_text)

	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 10)
	_choices.position = Vector2(290, 300)
	_choices.custom_minimum_size = Vector2(700, 0)
	add_child(_choices)
	_hide_all()


func _rich(font: Font, size: int, color: Color, italic: Font) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(700, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", font)
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_override("italics_font", italic)
	r.add_theme_font_size_override("italics_font_size", size)
	r.add_theme_color_override("default_color", color)
	return r


func _hide_all() -> void:
	_box.hide()
	_hint.hide()
	_narr_box.hide()
	_choices.hide()


## Plays a list of {who, text} dictionaries. Placeholders in braces are filled from `vars`.
func play(lines: Array, vars := {}) -> void:
	if lines.is_empty():
		return
	active = true
	_rmb_stale = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	for line in lines:
		await _show_line(line, vars)
	_hide_all()
	active = false


func _show_line(line: Dictionary, vars: Dictionary) -> void:
	var who: String = line.get("who", "system")
	var all := GameState.streamer_vars()
	all.merge(vars, true)
	var text: String = String(line.get("text", "")).format(all)
	var spk: Dictionary = speakers.get(who, speakers.get("system", {}))
	var label: RichTextLabel
	var delay := CHAR_DELAY
	if who == "narrator":
		_box.hide()
		_hint.hide()
		_narr_box.show()
		_narr_text.text = "[i]%s[/i]" % text
		_narr_box.position.y = 40.0
		if narrator_bottom:
			_narr_box.reset_size()
			_narr_box.position.y = 706.0 - maxf(_narr_box.size.y, 96.0)
			(func(): _narr_box.position.y = 706.0 - _narr_box.size.y).call_deferred()
		label = _narr_text
		delay = NARRATOR_CHAR_DELAY
	else:
		_narr_box.hide()
		_box.show()
		_hint.show()
		_name.text = spk.get("name", "")
		_name.add_theme_color_override("font_color", Color(spk.get("color", "#6d4fa8")))
		_text.text = ("[i]%s[/i]" % text) if who == "system" else text
		label = _text
	label.visible_characters = 0
	_typing = true
	var total := label.get_total_character_count()
	var shown := 0
	var blip: String = spk.get("blip", "")
	# Drive the reveal from elapsed time so a hitch skips ahead instead of slowing the line.
	var step := delay / float(GameState.settings["text_speed"])
	var started := Time.get_ticks_msec()
	while _typing:
		if skipping():
			break
		var elapsed := (Time.get_ticks_msec() - started) / 1000.0
		var want := mini(total, int(elapsed / step) + 1)
		while shown < want:
			shown += 1
			label.visible_characters = shown
			if blip != "" and shown % 4 == 1:
				Audio.play(blip, float(spk.get("pitch", 1.0)) * randf_range(0.95, 1.05), -6.0)
		if shown >= total and elapsed >= total * step:
			break
		await get_tree().process_frame
	label.visible_characters = -1
	_typing = false
	GameState.trace("words %d" % text.split(" ", false).size())
	GameState.trace("line " + who)
	await _wait_advance()
	Audio.play("click", 1.0, -10.0)


## Fast-forward: Ctrl, the right mouse button or the pad's X button skips typing and lines.
static func skipping() -> bool:
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if not rmb:
		_rmb_stale = false
	return Input.is_action_pressed("skip") or (rmb and not _rmb_stale)


func _wait_advance() -> void:
	var done := [false]
	var on_advance := func(): done[0] = true
	_advanced.connect(on_advance, CONNECT_ONE_SHOT)
	var held := 0.0
	while not done[0]:
		await get_tree().process_frame
		held = held + get_process_delta_time() if skipping() else 0.0
		if held > 0.07:
			break
	if _advanced.is_connected(on_advance):
		_advanced.disconnect(on_advance)


## Streamer mode: a ten-second "CHAT DECIDES" countdown above the choices. The streamer still clicks.
func _poll_countdown(banner: Label) -> void:
	for left in range(10, 0, -1):
		if not is_instance_valid(banner) or not _choosing:
			return
		banner.text = "CHAT DECIDES: type 1 or 2  ·  %d" % left
		await get_tree().create_timer(1.0).timeout
	if is_instance_valid(banner) and _choosing:
		banner.text = "CHAT HAS SPOKEN. (Probably.) Click it, {0}.".format([GameState.streamer_vars()["streamer"]])


## Shows choice buttons and returns the chosen index.
func choose(labels: Array) -> int:
	active = true
	_choosing = true
	for c in _choices.get_children():
		c.queue_free()
	var poll: bool = GameState.settings["streamer"] != ""
	var banner: Label = null
	if poll:
		banner = Style.label("", 26, Color.WHITE, Style.ui_font(900))
		banner.add_theme_color_override("font_outline_color", Style.HAZARD)
		banner.add_theme_constant_override("outline_size", 10)
		banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_choices.add_child(banner)
	for i in labels.size():
		var b := Style.button(("%d. %s" % [i + 1, labels[i]]) if poll else labels[i], 20, Style.LILAC_DARK)
		b.pressed.connect(func(): _chosen.emit(i))
		b.disabled = true
		_choices.add_child(b)
	_choices.show()
	Style.arm_buttons(_choices)
	if poll:
		_poll_countdown(banner)
	var index: int = await _chosen
	_choices.hide()
	_choosing = false
	active = false
	Audio.play("click")
	return index


func _input(event: InputEvent) -> void:
	if _choosing:
		Style.focus_first_on_nav(_choices, event)
		return
	if not active:
		return
	var advance := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	elif event.is_action_pressed("advance"):
		advance = true
	if advance:
		get_viewport().set_input_as_handled()
		if _typing:
			_typing = false
		else:
			_advanced.emit()
