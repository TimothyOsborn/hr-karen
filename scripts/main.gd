extends Control
## Screen flow, input actions, fades and the "Wellness Break" pause menu.
## Each chapter's data lists its screens in `sequence` (card, room, mini-game, debate, review);
## screens emit `finished("next")` and this script walks the chapters in order.
## Dev shortcut: `-- --start=<chapter id>[:<screen>]`, e.g. `--start=town_hall:debate`, or just a
## prologue screen (`--start=debate`). Earlier chapters are fast-forwarded with plausible state.
## Add `--ending=<id>` to force one of the four endings.

const SCREENS := {
	"title": preload("res://scripts/screens/title.gd"),
	"cold_open": preload("res://scripts/screens/cold_open.gd"),
	"stinger": preload("res://scripts/screens/stinger.gd"),
	"doorbell": preload("res://scripts/screens/doorbell.gd"),
	"baggage": preload("res://scripts/screens/baggage.gd"),
	"grwm": preload("res://scripts/screens/grwm.gd"),
	"card": preload("res://scripts/screens/card.gd"),
	"room": preload("res://scripts/screens/room.gd"),
	"debate": preload("res://scripts/screens/debate.gd"),
	"ladder": preload("res://scripts/screens/ladder.gd"),
	"rename_game": preload("res://scripts/screens/rename_game.gd"),
	"calendar": preload("res://scripts/screens/calendar.gd"),
	"redact": preload("res://scripts/screens/redact.gd"),
	"pileon": preload("res://scripts/screens/pileon.gd"),
	"acknowledge": preload("res://scripts/screens/acknowledge.gd"),
	"review": preload("res://scripts/screens/review.gd"),
	"ending": preload("res://scripts/screens/ending.gd"),
	"epilogue": preload("res://scripts/screens/epilogue.gd"),
	"end_card": preload("res://scripts/screens/end_card.gd"),
}

var chapters: Array
var chapter := 0
var step := 0
var _current: Control
var _fade: ColorRect
var _pause: Control
var _pause_line: Label
var _manager_lines := 0
var _switching := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	chapters = Content.load_chapters()
	_fade = ColorRect.new()
	Style.full_rect(_fade)
	_fade.color = Color(0.1, 0.07, 0.14, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.z_index = 100
	add_child(_fade)
	_build_pause()
	GameState.apply_settings()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start="):
			_dev_start(arg.trim_prefix("--start="))
			return
	goto("title")


func _exit_tree() -> void:
	Style.clear_cache()


func _setup_input() -> void:
	var actions := {
		"advance": [_key(KEY_SPACE), _key(KEY_ENTER), _key(KEY_KP_ENTER), _pad(JOY_BUTTON_A)],
		"lens": [_key(KEY_TAB), _key(KEY_R), _pad(JOY_BUTTON_Y)],
		"pause": [_key(KEY_ESCAPE), _pad(JOY_BUTTON_START)],
		"skip": [_key(KEY_CTRL), _pad(JOY_BUTTON_X)],
		"verb_next": [_pad(JOY_BUTTON_RIGHT_SHOULDER)],
		"verb_prev": [_pad(JOY_BUTTON_LEFT_SHOULDER)],
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for ev in actions[action]:
			InputMap.action_add_event(action, ev)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


## `next` advances through the current chapter's sequence and then into the next chapter;
## `start` and `continue` come from the title screen; anything else is a screen name.
func goto(target: String) -> void:
	if _switching:
		return
	match target:
		"start":
			GameState.reset()
			_enter(0, 0)
		"continue":
			if GameState.load_game() and GameState.chapter < chapters.size():
				_enter(GameState.chapter, 0)
		"next":
			var seq: Array = chapters[chapter]["sequence"]
			if step + 1 < seq.size():
				_show(chapter, step + 1)
			elif chapter + 1 < chapters.size():
				_enter(chapter + 1, 0)
			else:
				_switch("end_card", chapters[chapter])
		"title":
			GameState.reset()
			Audio.stop_music()
			_switch("title", _title_content())
		_:
			if target.begins_with("chapter:"):
				var parts := target.split(":")
				_practice(int(parts[1]), parts[2] if parts.size() > 2 else "")
			else:
				_switch(target, chapters[chapter])


## Chapter select: earlier chapters are fast-forwarded and the run is a practice run, so it keeps
## scores and bests but never touches the save. Endings reached in practice still count; `path`
## ("posting" or "offline") replays the finale as if the earlier choices had gone that way.
func _practice(index: int, path := "") -> void:
	GameState.reset()
	GameState.practice = true
	for i in index:
		_fast_forward(chapters[i], true)
	if path == "posting":
		GameState.purity = 4
	elif path == "offline":
		GameState.grass = 5
	_enter(index, 0)


func _enter(index: int, at_step: int) -> void:
	_begin_chapter(index)
	_show(index, at_step)


func _begin_chapter(index: int) -> void:
	var c: Dictionary = chapters[index]
	GameState.start_chapter(index, int(c.get("impact_goal", 3)), c["room"].get("productivity_label", "Output / hour"))
	if not GameState.practice:
		GameState.save_game()


func _show(index: int, at_step: int) -> void:
	chapter = index
	Style.outfit = chapters[index].get("karen_outfit", "")
	step = at_step
	_switch(chapters[index]["sequence"][at_step], chapters[index])


func _switch(screen: String, content: Dictionary) -> void:
	if not SCREENS.has(screen):
		push_error("Unknown screen %s" % screen)
		return
	_switching = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.25 if _current else 0.0)
	await t.finished
	if _current:
		_current.queue_free()
	_current = SCREENS[screen].new(content)
	_current.process_mode = Node.PROCESS_MODE_PAUSABLE
	_current.finished.connect(goto)
	add_child(_current)
	move_child(_current, 0)
	if screen != "title":
		Audio.start_music()
	var t2 := create_tween()
	t2.tween_property(_fade, "color:a", 0.0, 0.35)
	await t2.finished
	_switching = false
	GameState.trace("screen " + screen)


func _title_content() -> Dictionary:
	var saved := GameState.saved_chapter()
	return {
		"subtitle": "%d chapters  ·  4 endings  ·  1 manager" % chapters.size(),
		"continue": chapters[saved]["title"] if saved > 0 and saved < chapters.size() else "",
		"chapters": chapters.map(func(c): return {"id": c["id"], "title": c["title"]}),
	}


func _dev_start(spec: String) -> void:
	var parts := spec.split(":")
	var index := 0
	var screen := parts[0]
	for i in chapters.size():
		if chapters[i]["id"] == parts[0]:
			index = i
			screen = parts[1] if parts.size() > 1 else chapters[i]["sequence"][0]
	if screen == "title" or screen == "end_card":
		goto(screen)
		return
	var seq: Array = chapters[index]["sequence"]
	var at := maxi(seq.find(screen), 0)
	GameState.reset()
	for i in index:
		_fast_forward(chapters[i], true)
	_begin_chapter(index)
	if at > seq.find("room"):
		_fast_forward(chapters[index], false)
	_show(index, at)


## Applies a chapter's fixes (all of them for finished chapters, just enough for the impact goal
## otherwise) so a jumped-to screen has a plausible state behind it.
func _fast_forward(c: Dictionary, finished_chapter: bool) -> void:
	var applied := 0
	var chain: Array = load("res://scripts/screens/room.gd").goal_chain(c)
	for h in c.get("hotspots", []):
		for e in h["verbs"].values():
			if e.get("once", "") in chain and not GameState.has_flag(e["once"]):
				GameState.apply(e.get("effects", {}))
				GameState.set_flag(e["once"])
				if e.get("effects", {}).get("impact", 0) > 0:
					applied += 1
	for h in c.get("hotspots", []):
		for e in h["verbs"].values():
			if not e.has("once") or e.get("effects", {}).get("impact", 0) <= 0 or GameState.has_flag(e["once"]):
				continue
			if not finished_chapter and applied >= int(c.get("impact_goal", 3)):
				continue
			GameState.apply(e["effects"])
			GameState.set_flag(e["once"])
			applied += 1
	if finished_chapter:
		GameState.scores[str(chapters.find(c))] = {"room": 72.0, "debate": 80.0}
	if finished_chapter and c.has("debate"):
		GameState.set_flag("%s_debate_won" % c["id"])
		GameState.apply(c["debate"].get("effects", {}))


func _build_pause() -> void:
	_pause = Control.new()
	Style.full_rect(_pause)
	_pause.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_pause.z_index = 90
	_pause.hide()
	add_child(_pause)
	var dim := ColorRect.new()
	Style.full_rect(dim)
	dim.color = Color(0.1, 0.07, 0.15, 0.7)
	_pause.add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.panel(Color(1, 1, 1, 0.97), 24, Style.LILAC, 4))
	panel.position = Vector2(400, 150)
	panel.custom_minimum_size = Vector2(480, 0)
	_pause.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var title := Style.label("WELLNESS BREAK", 34, Style.LILAC_DARK, Style.ui_font(900))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := Style.label("The game is paused. So is civilisation, briefly.", 16, Style.INK, Style.ui_font(600))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	for spec in [["Resume", _toggle_pause], ["Settings", func(): _pause.add_child(SettingsPanel.new())], ["Speak to the Manager", _speak_to_manager], ["Quit to Title", _quit_to_title], ["Quit Game", func(): get_tree().quit()]]:
		var b := Style.button(spec[0], 20, Style.LILAC_DARK)
		b.pressed.connect(spec[1])
		v.add_child(b)
	_pause_line = Style.label("", 16, Style.INK, Style.ui_font(700))
	_pause_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_line.custom_minimum_size = Vector2(440, 48)
	v.add_child(_pause_line)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _current and not _switching and not (_current.get_script() == SCREENS["title"]):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	_pause.visible = paused
	_pause_line.text = ""
	if paused:
		(_pause.find_children("*", "Button", true, false)[0] as Button).grab_focus()


func _speak_to_manager() -> void:
	var lines: Array = chapters[chapter]["pause_manager"]
	_manager_lines += 1
	GameState.meta += 1
	var count: Array = ["", " (That's ONE.)", " (That's TWO.)", " (That's THREE. Something has changed.)"]
	_pause_line.text = String(lines[mini(_manager_lines - 1, lines.size() - 1)]).format(GameState.streamer_vars()) + (count[_manager_lines] if _manager_lines < count.size() else "")
	Audio.play("blip_karen")


func _quit_to_title() -> void:
	_toggle_pause()
	goto("title")
