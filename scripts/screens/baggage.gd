extends Control
## Chapter 5's arrival, "Excess Baggage": Todd's security scale measures Karen's virtue signal and
## she's over the limit. The player clicks her accessories off one at a time onto the conveyor;
## the spray tan comes off last, in one sheet. What's left is beige and terrified, so she
## buys it all back at duty free. Data: `baggage` in the chapter file.

signal finished(next: String)
signal _removed(index: int)

const KAREN_FEET := Vector2(628, 566)
const BELT_IN := Vector2(700, 430)
const BELT_OUT := Vector2(1080, 380)
## Texture after each accessory comes off. Missing files keep the current sprite so the scene
## still runs before the art lands. The tan still peels to karen_stripped.png in `_peel()`.
const BAG_TEX := {
	"lanyards": "res://assets/art/karen_bag_nolanyards.png",
	"pins": "res://assets/art/karen_bag_nopins.png",
	"septum": "res://assets/art/karen_bag_noseptum.png",
	"streak": "res://assets/art/karen_bag_nostreak.png",
	"cards": "res://assets/art/karen_bag_nocards.png",
}

var data: Dictionary
var g: Dictionary
var dialogue: Dialogue
var _karen: Sprite2D
var _todd: Sprite2D
var _readout: Label
var _limit: Label
var _caption: Label
var _chips: Control
var _left := 0



func _init(content: Dictionary) -> void:
	data = content
	g = data["baggage"]
	Style.full_rect(self)


func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load(g.get("bg", "res://assets/art/summit_security.jpg"))
	Style.full_rect(bg)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var sign := Style.label(g.get("sign", "VIBE SECURITY\nALL CONCERN MUST BE DECLARED"), 18, Style.INK, Style.ui_font(900))
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign.position = Vector2(615, 22)
	sign.size = Vector2(370, 130)
	add_child(sign)
	var head := Style.label("VIRTUE SIGNAL", 18, Style.INK, Style.ui_font(900))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.position = Vector2(334, 124)
	head.size = Vector2(184, 24)
	add_child(head)
	_readout = Style.label("", 46, Style.BLOOD, Style.ui_font(900))
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_readout.position = Vector2(334, 148)
	_readout.size = Vector2(184, 64)
	add_child(_readout)
	_limit = Style.label("", 13, Style.INK, Style.ui_font(800))
	_limit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_limit.position = Vector2(334, 212)
	_limit.size = Vector2(184, 24)
	add_child(_limit)

	_karen = _sprite(Style.karen_tex(), KAREN_FEET, 1.12)
	_todd = _sprite("res://assets/art/responder.png", Vector2(1170, 700), 1.08)
	_todd.flip_h = true

	_chips = Control.new()
	Style.full_rect(_chips)
	_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chips)
	_caption = Style.label("", 22, Color.WHITE, Style.ui_italic(800))
	_caption.add_theme_color_override("font_outline_color", Style.INK)
	_caption.add_theme_constant_override("outline_size", 8)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.position = Vector2(140, 612)
	_caption.size = Vector2(1000, 80)
	add_child(_caption)
	dialogue = Dialogue.new(data["speakers"])
	add_child(dialogue)
	_set_signal(int(g.get("start", 940)))
	_run.call_deferred()


func _sprite(path: Variant, feet: Vector2, k: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = path if path is Texture2D else load(path)
	s.centered = false
	s.scale = Vector2(k, k)
	_fit(s)
	s.position = feet
	add_child(s)
	return s


static func _fit(s: Sprite2D) -> void:
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())


func _set_signal(v: int) -> void:
	var limit := int(g.get("limit", 100))
	_readout.text = "%d dB" % v
	_readout.add_theme_color_override("font_color", Style.BLOOD if v > limit else Color("2f8f4e"))
	_limit.text = ("LIMIT %d dB  ·  OVER" % limit) if v > limit else "CLEARED"


func _run() -> void:
	await get_tree().create_timer(0.4).timeout
	Audio.play("buzzer")
	await dialogue.play(g["intro"])
	var items: Array = g["items"]
	var last := items.size() - 1
	_left = last
	for i in last:
		_chip(i, items[i])
	Style.arm_buttons(_chips)
	while _left > 0:
		await _removed
	_caption.text = ""
	await dialogue.play(g.get("before_tan", []))
	_chip(last, items[last])
	Style.arm_buttons(_chips)
	await _removed
	await get_tree().create_timer(0.9).timeout
	_caption.text = ""
	await dialogue.play(g["stripped"])
	await _duty_free()
	await dialogue.play(g["outro"])
	finished.emit("next")


func _chip(i: int, it: Dictionary) -> void:
	var b := Style.button(it["label"], 18, Style.HAZARD if it.get("last", false) else Style.LILAC_DARK)
	var at: Array = it["at"]
	b.position = Vector2(at[0], at[1])
	b.disabled = true
	b.pressed.connect(func(): _remove(b, i, it))
	_chips.add_child(b)
	b.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(b, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


func _remove(b: Button, i: int, it: Dictionary) -> void:
	if b.disabled:
		return
	b.disabled = true
	b.focus_mode = Control.FOCUS_NONE
	GameState.trace("baggage " + it["id"])
	Audio.play("whoosh", 1.1, -4.0)
	var t := create_tween()
	t.tween_property(b, "position", BELT_IN, 0.3).set_trans(Tween.TRANS_QUAD)
	t.tween_property(b, "position", BELT_OUT, 1.1)
	t.parallel().tween_property(b, "modulate:a", 0.0, 0.4).set_delay(0.7)
	t.tween_callback(b.queue_free)
	_set_signal(int(it["signal"]))
	Audio.play("beep", 1.0 - 0.06 * i, -6.0)
	_caption.text = it["quip"]
	if it.get("last", false):
		_peel()
	else:
		_wear(String(it["id"]))
	_left -= 1
	_removed.emit(i)


## Swaps Karen to the matching stripped texture, or keeps the current one if the file is missing.
func _wear(item_id: String) -> void:
	var path: String = BAG_TEX.get(item_id, "")
	if path == "" or not ResourceLoader.exists(path):
		return
	_karen.texture = load(path)
	_fit(_karen)


## The tan comes off in one sheet and leaves a pale, beige Karen holding her phone.
func _peel() -> void:
	var flash := ColorRect.new()
	Style.full_rect(flash)
	flash.color = Color(1, 0.8, 0.55, 0.9)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.5).finished.connect(flash.queue_free)
	Audio.play("scratch")
	_karen.texture = load("res://assets/art/karen_stripped.png")
	_fit(_karen)
	var phone := Style.label(g.get("phone", "1 follower (Greg)"), 18, Style.INK, Style.ui_font(900))
	phone.add_theme_stylebox_override("normal", Style.panel(Color.WHITE, 8, Style.INK, 2))
	phone.position = KAREN_FEET + Vector2(40, -330)
	phone.rotation_degrees = 6
	add_child(phone)
	_karen.set_meta("phone", phone)


func _duty_free() -> void:
	var phone: Control = _karen.get_meta("phone")
	phone.queue_free()
	_karen.flip_h = true
	var run := create_tween()
	run.tween_property(_karen, "position:x", -120.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await run.finished
	Audio.play("ring")
	var p: Dictionary = g["receipt"]
	var panel := PanelContainer.new()
	var sb := Style.panel(Color(1, 1, 0.97), 6, Style.INK, 2)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 14
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(420, 90)
	panel.custom_minimum_size = Vector2(440, 0)
	panel.rotation_degrees = -3
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	move_child(panel, dialogue.get_index())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	v.add_child(Style.label(p["head"], 16, Color(0.45, 0.42, 0.5), Style.ui_font(800)))
	v.add_child(Style.label(p["title"], 24, Style.INK, Style.ui_font(900)))
	for line in p["lines"]:
		v.add_child(Style.label("·  " + String(line), 16, Style.INK, Style.ui_font(700)))
	v.add_child(Style.label(p["total"], 22, Style.HAZARD, Style.ui_font(900)))
	panel.scale = Vector2(0.6, 0.6)
	panel.pivot_offset = Vector2(220, 160)
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK)
	Audio.play("stamp", 1.0, -4.0)
	await get_tree().create_timer(2.6 if not Dialogue.skipping() else 0.3).timeout
	create_tween().tween_property(panel, "modulate:a", 0.0, 0.25).finished.connect(panel.queue_free)
	_karen.texture = Style.karen_tex()
	_fit(_karen)
	_karen.scale = Vector2(1.18, 1.18)
	_karen.flip_h = false
	var back := create_tween()
	back.tween_property(_karen, "position:x", KAREN_FEET.x, 0.9).set_trans(Tween.TRANS_SINE)
	await back.finished
	Audio.play("buzzer")
	_set_signal(int(g.get("after", 1280)))
	_limit.text = g.get("after_limit", "OVER  ·  DUTY FREE EXEMPT")
