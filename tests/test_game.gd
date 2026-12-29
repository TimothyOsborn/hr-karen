extends SceneTree
## Headless checks for every chapter's content and the shared state logic.
## Run: godot --headless --path . --script res://tests/test_game.gd

const SCREENS := ["cold_open", "stinger", "doorbell", "baggage", "grwm", "card", "room", "debate", "ladder", "rename_game", "calendar", "redact", "pileon", "acknowledge", "review", "ending", "epilogue"]
const ENDINGS := ["utopia", "ratiod", "touch_grass", "manager_of_reality"]
## Screens whose data lives under a differently named section.
const SECTIONS := {"ending": "endings"}

var failures := 0


func _initialize() -> void:
	var chapters: Array = load("res://scripts/content.gd").load_chapters()
	var state: Node = load("res://scripts/game_state.gd").new()
	check(chapters.size() >= 2, "expected the prologue plus at least one chapter")
	var ids := {}
	for c in chapters:
		check(not ids.has(c["id"]), "duplicate chapter id %s" % c["id"])
		ids[c["id"]] = true
		_test_chapter(c)
		_test_impact_gate(c, state)
	check(chapters[-1].has("end_card"), "the last chapter needs an end_card")
	check(chapters[-1].has("endings") and chapters[-1].has("epilogue"), "the last chapter needs the endings and the epilogue")
	_test_endings(state)
	_test_save_round_trip(state)
	_test_scores(state)
	_test_settings(state)
	await _test_ladder(chapters[0])
	await _test_debate_shuffle(chapters[0])
	_test_crowd_clamp()
	_test_scripts_compile("res://scripts")
	state.free()
	print("%s: %d failure(s) across %d chapter(s)" % ["FAIL" if failures else "PASS", failures, chapters.size()])
	quit(1 if failures else 0)


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("  ✗ " + msg)


func _test_chapter(c: Dictionary) -> void:
	var id: String = c["id"]
	var speakers: Dictionary = c["speakers"]
	var verb_ids: Array = c["verbs"].map(func(v): return v["id"])
	for v in verb_ids:
		check(c["defaults"].has(v), "%s: default response missing for verb %s" % [id, v])
	for screen in c["sequence"]:
		check(screen in SCREENS, "%s: unknown screen %s in sequence" % [id, screen])
		if screen != "ladder":
			var section: String = SECTIONS.get(screen, screen)
			check(c.has(section), "%s: sequence uses %s but there is no %s section" % [id, screen, section])

	_check_lines(id + "/intro", c.get("intro", []), speakers)
	_check_lines(id + "/tabout_bark", c["tabout_bark"], speakers)
	for bark in c["idle_barks"]:
		_check_lines(id + "/idle bark", bark, speakers)
	_check_lines(id + "/lens_first_time", c.get("lens_first_time", []), speakers)
	for name in c.get("events", {}):
		_check_lines(id + "/event " + name, c["events"][name]["lines"], speakers)

	var room: Dictionary = c["room"]
	for key in ["bg", "bg_reality"]:
		check(ResourceLoader.exists(room[key]), "%s: missing %s" % [id, room[key]])
	var actor_ids := {}
	for a in room.get("actors", []):
		check(ResourceLoader.exists(a["tex"]), "%s: missing actor texture %s" % [id, a["tex"]])
		actor_ids[a["id"]] = true
	for name in c.get("events", {}):
		var ev: Dictionary = c["events"][name]
		check(not ev.has("actor") or actor_ids.has(ev["actor"]), "%s: event %s uses unknown actor" % [id, name])

	var fixes := 0
	var events_used := 0
	for h in c["hotspots"]:
		check(h["rect"].size() == 4, "%s/%s rect must have 4 numbers" % [id, h["id"]])
		for verb in h["verbs"]:
			check(verb in verb_ids, "%s/%s uses unknown verb %s" % [id, h["id"], verb])
			var e: Dictionary = h["verbs"][verb]
			_check_lines("%s/%s/%s" % [id, h["id"], verb], _all_lines(e), speakers)
			if e.has("once") and e.get("effects", {}).get("impact", 0) > 0:
				fixes += 1
				check(e.has("done"), "%s/%s/%s should have 'done' lines" % [id, h["id"], verb])
			if e.has("event"):
				events_used += 1
				check(c.get("events", {}).has(e["event"]), "%s: unknown event %s" % [id, e["event"]])
				check(e.get("gate", "") == "impact", "%s: the escalation event should be impact-gated" % id)
	check(fixes >= int(c.get("impact_goal", 3)), "%s: need at least impact_goal fixable problems, found %d" % [id, fixes])
	check(events_used == 1, "%s: exactly one hotspot should end the room, found %d" % [id, events_used])
	_test_room_puzzles(c)

	if c.has("debate"):
		var d: Dictionary = c["debate"]
		var moves: Array = d["moves"].map(func(m): return m["id"])
		check(ResourceLoader.exists(d["boss"]["tex"]), "%s: missing debate boss texture" % id)
		check(speakers.has(d["boss"]["speaker"]), "%s: unknown debate boss speaker" % id)
		check(d.get("ko", "") in ["badge", "wig", "autoreply", "tip_over", "kettle", "quill", "blast"], "%s: the boss needs a known K.O. exit" % id)
		_check_lines(id + "/debate intro", d["intro"], speakers)
		_check_lines(id + "/debate outro", d["outro"], speakers)
		_check_lines(id + "/debate wrong_default", d.get("wrong_default", []), speakers)
		var answers := {}
		for r in d["rounds"]:
			check(r["answer"] in moves, "%s: debate answer %s is not a move" % [id, r["answer"]])
			answers[r["answer"]] = true
			_check_lines(id + "/debate win", r["win"], speakers)
			for m in moves:
				check(m == r["answer"] or r["wrong"].has(m), "%s: debate round missing wrong reply for %s" % [id, m])
			for m in r["wrong"]:
				_check_lines(id + "/debate wrong " + m, r["wrong"][m], speakers)
		check(answers.size() == d["rounds"].size(), "%s: each debate round should need a different move" % id)
		for r in d["rounds"]:
			var arg := String(r["argument"]).to_lower()
			for m in d["moves"]:
				var told: bool = m["words"].any(func(w): return arg.contains(w))
				if m["id"] == r["answer"]:
					check(told, "%s: the argument '%s' has no tell for its answer %s" % [id, r["argument"], m["id"]])
				elif m["id"] == r.get("preempt", ""):
					check(told, "%s: the argument '%s' pre-empts %s without its tell" % [id, r["argument"], m["id"]])
				else:
					check(not told, "%s: the argument '%s' also shows a tell for %s" % [id, r["argument"], m["id"]])
			check(r.get("preempt", "") != r["answer"], "%s: a round cannot pre-empt its own answer" % id)
			check(d.has("boss_fall"), "%s: the debate needs a boss_fall caption" % id)

	if c.has("rename_game"):
		var g: Dictionary = c["rename_game"]
		_check_lines(id + "/rename intro", g["intro"], speakers)
		_check_lines(id + "/rename outro", g["outro"], speakers)
		check(g["signs"].size() >= 3, "%s: the rename game needs signs" % id)
		for s in g["signs"]:
			check(s["new"].length() > 0 and float(s["time"]) > 0.0, "%s: bad rename sign %s" % [id, s["old"]])

	if c.has("calendar"):
		var cal: Dictionary = c["calendar"]
		_check_lines(id + "/calendar intro", cal["intro"], speakers)
		_check_lines(id + "/calendar outro", cal["outro"], speakers)
		var hours := 0
		for b in cal["blocks"]:
			check(int(b["hours"]) >= 1 and int(b["hours"]) <= 8, "%s: bad meeting length for %s" % [id, b["name"]])
			hours += int(b["hours"])
		check(hours >= 40, "%s: the meetings should fill the whole 40-hour week, got %d" % [id, hours])

	if c.has("redact"):
		var rd: Dictionary = c["redact"]
		_check_lines(id + "/redact intro", rd["intro"], speakers)
		_check_lines(id + "/redact outro", rd["outro"], speakers)
		for p in rd["passages"]:
			check(" the " in (" " + String(p["text"]).to_lower() + " "), "%s: every passage should contain 'the' (it's what survives)" % id)
			check(p.has("source"), "%s: passages need a source" % id)
			var rd_script: GDScript = load("res://scripts/screens/redact.gd")
			var hits: int = Array(String(p["text"]).split(" ", false)).filter(func(w): return rd_script.matches(p["rule"], w)).size()
			check(hits >= 3, "%s: the Guideline '%s' should cover at least 3 words, covers %d" % [id, p["rule"].get("label", ""), hits])

	if c.has("pileon"):
		var po: Dictionary = c["pileon"]
		_check_lines(id + "/pileon intro", po["intro"], speakers)
		_check_lines(id + "/pileon outro", po["outro"], speakers)
		var last := -1.0
		for n in po["notes"]:
			check(int(n[1]) >= 0 and int(n[1]) < 3, "%s: pile-on lanes are 0-2" % id)
			check(float(n[0]) > last, "%s: pile-on notes must be in time order" % id)
			last = float(n[0])
		check(float(po["father"]["beat"]) < last, "%s: the father must post before the last note" % id)
		check(not po.has("track") or FileAccess.file_exists("res://assets/audio/%s.wav" % po["track"]), "%s: missing pile-on track" % id)

	if c.has("acknowledge"):
		var ack: Dictionary = c["acknowledge"]
		_check_lines(id + "/acknowledge intro", ack["intro"], speakers)
		_check_lines(id + "/acknowledge outro", ack["outro"], speakers)
		var hold := 0.0
		var left := 0
		for it in ack["items"]:
			check(float(it["hold"]) >= hold, "%s: acknowledgements should never get quicker" % id)
			hold = float(it["hold"])
			left += int(it.get("leave", 300))
		check(left == int(ack.get("audience", 4000)), "%s: the whole audience should leave by the end, %d left" % [id, left])

	if c.has("endings"):
		for e in ENDINGS:
			check(c["endings"].has(e), "%s: ending %s is missing" % [id, e])
			_check_slides("%s/ending %s" % [id, e], c["endings"].get(e, {}).get("slides", []), speakers)
	if c.has("epilogue"):
		_check_slides(id + "/epilogue", c["epilogue"]["slides"], speakers)
	for section in ["cold_open", "stinger"]:
		if c.has(section):
			_check_slides("%s/%s" % [id, section], c[section]["slides"], speakers)
	if c.has("doorbell"):
		var db: Dictionary = c["doorbell"]
		for key in ["intro", "heist", "payoff", "outro"]:
			_check_lines("%s/doorbell %s" % [id, key], db.get(key, []), speakers)
		check(db["choices"].size() > int(db.get("picks", 2)), "%s: the doorbell needs more escalations than picks, so one is left unseen" % id)
		for ch in db["choices"]:
			check(ch["id"] in ["lens", "manager", "film"], "%s: unknown doorbell escalation %s" % [id, ch["id"]])
			_check_lines("%s/doorbell %s" % [id, ch["id"]], ch["lines"], speakers)
		check(db["post"].has("kicker") and db["post"]["kicker"].begins_with("RACCOON HEIST"), "%s: the doorbell clip is this chapter's raccoon heist" % id)
	if c.has("baggage"):
		var bg: Dictionary = c["baggage"]
		for key in ["intro", "before_tan", "stripped", "outro"]:
			_check_lines("%s/baggage %s" % [id, key], bg.get(key, []), speakers)
		var items: Array = bg["items"]
		check(items[-1].get("last", false) and items.filter(func(it): return it.get("last", false)).size() == 1, "%s: the spray tan comes off last, and only it" % id)
		var sig := int(bg["start"])
		for it in items:
			check(int(it["signal"]) < sig, "%s: each item off the scale should lower the signal" % id)
			sig = int(it["signal"])
		check(sig == 0 and int(bg["after"]) > int(bg["start"]), "%s: stripped Karen reads zero, and duty free puts her over where she started" % id)

	var review: Dictionary = c["review"]
	for f in review.get("facts", []):
		check(f.has("flag") and f.has("text"), "%s: review facts need flag and text" % id)


## Gated fixes must unlock from another fix in the same room, and every room hides exactly one
## Reality-Lens-only receipt that appears once one of the room's fixes is done.
func _test_room_puzzles(c: Dictionary) -> void:
	var id: String = c["id"]
	var fix_flags := {}
	var once_flags := {}
	for h in c["hotspots"]:
		for e in h["verbs"].values():
			if e.has("once"):
				once_flags[e["once"]] = true
			if e.has("once") and e.get("effects", {}).get("impact", 0) > 0:
				fix_flags[e["once"]] = true
	var gated := 0
	var receipts := 0
	for h in c["hotspots"]:
		for e in h["verbs"].values():
			if e.has("requires"):
				gated += 1
				var nudged: bool = e.has("requires_hint") and once_flags.has(e["requires"])
				check((fix_flags.has(e["requires"]) or nudged) and e["requires"] != e.get("once", ""), "%s/%s requires %s, which no other fix sets (or no requires_hint)" % [id, h["id"], e["requires"]])
				check(e.has("locked"), "%s/%s needs 'locked' lines to hint at what is missing" % [id, h["id"]])
		if h.get("lens_only", false):
			receipts += 1
			check(not h.has("show_flag") or fix_flags.has(h["show_flag"]), "%s: the receipt should appear after a fix" % id)
			check(h["verbs"].values().any(func(e): return e.has("once") and e.get("effects", {}).get("impact", 0) == 0), "%s: the receipt should be collectable and not count as a fix" % id)
	check(gated >= 2, "%s: the room needs at least two gates that depend on something learned" % id)
	check(receipts == 1, "%s: the room should hide exactly one receipt, found %d" % [id, receipts])

	var goal: Dictionary = c["room"].get("goal", {})
	check(goal.has("text") and goal.has("locked") and once_flags.has(goal.get("flag", "")), "%s: the room needs one goal, set by a once flag in the room, with locked lines" % id)
	var chain: Array = load("res://scripts/screens/room.gd").goal_chain(c)
	check(chain.size() >= 2, "%s: the goal should wait on an earlier step, chain %s" % [id, chain])
	var herrings: Array = c["hotspots"].filter(func(h): return h.get("herring", false))
	check(herrings.size() == 1, "%s: the room needs exactly one red herring, found %d" % [id, herrings.size()])
	for h in herrings:
		check(not h["verbs"].values().any(func(e): return e.has("once")), "%s: the red herring %s must not hide a fix" % [id, h["id"]])
	if c["index"] > 0:
		var newest: String = c["verbs"][-1]["id"]
		var opens := 0
		for h in c["hotspots"]:
			if h["verbs"].has(newest) and fix_flags.has(h["verbs"][newest].get("once", "")):
				opens += 1
		check(opens == 1, "%s: the newest verb %s should open exactly one fix, opens %d" % [id, newest, opens])
		for h in c["hotspots"]:
			if h.get("lens_only", false):
				for v in h["verbs"]:
					if h["verbs"][v].has("once"):
						check(v != newest, "%s: the receipt should use an older verb than %s" % [id, newest])
						var look: String = " ".join(h["verbs"]["look"]["lines"].map(func(l): return l["text"])).to_lower()
						check(not look.contains(v), "%s: the receipt's Look line names its verb %s" % [id, v])


func _check_lines(where: String, lines: Array, speakers: Dictionary) -> void:
	for line in lines:
		check(speakers.has(line.get("who", "")), "%s has unknown speaker %s" % [where, line.get("who")])
		check(str(line.get("text", "")).length() > 0, "%s has an empty line" % where)


func _check_slides(where: String, slides: Array, speakers: Dictionary) -> void:
	check(slides.size() > 0, "%s has no slides" % where)
	for s in slides:
		_check_lines(where, s.get("lines", []), speakers)
		if s.has("bg"):
			check(ResourceLoader.exists(s["bg"]), "%s: missing slide background %s" % [where, s["bg"]])
		for p in s.get("props", []):
			check(ResourceLoader.exists(p["tex"]), "%s: missing slide prop %s" % [where, p["tex"]])
		check(s.has("lines") or s.has("card") or s.has("title") or s.has("steam_review"), "%s: a slide needs lines, a card, a title or a review" % where)
		if s.has("steam_review"):
			var stats := {"streamer": "x", "Streamer": "x", "streamers": "x", "hours": 1, "complaint_hours": 1, "escorts": 0, "grade": "A", "receipts": 6, "escort_line": "x"}
			for key in s["steam_review"]:
				check(not String(s["steam_review"][key]).format(stats).contains("{"), "%s: unfilled placeholder in steam_review.%s" % [where, key])


func _all_lines(e: Dictionary) -> Array:
	var out: Array = []
	for key in ["lines", "done", "locked"]:
		out.append_array(e.get(key, []))
	for option in e.get("choice", []):
		out.append_array(option["lines"])
	return out


func _test_impact_gate(c: Dictionary, s: Node) -> void:
	s.reset()
	s.start_chapter(c["index"], int(c.get("impact_goal", 3)), "x")
	check(not s.impact_goal_met(), "%s: impact goal should start unmet" % c["id"])
	var cracked_before := 0
	for p in s.PILLARS:
		cracked_before += s.pillars[p]
	for h in c["hotspots"]:
		for e in h["verbs"].values():
			if e.has("once") and e.get("effects", {}).get("impact", 0) > 0:
				s.apply(e["effects"])
	check(s.impact_goal_met(), "%s: all fixes should meet the impact goal" % c["id"])
	check(s.productivity < s.PRODUCTIVITY_BASE, "%s: fixes should reduce productivity" % c["id"])
	check(s.decline > 0.0, "%s: fixes should raise decline" % c["id"])
	var cracked := 0
	for p in s.PILLARS:
		cracked += s.pillars[p]
	check(cracked > cracked_before, "%s: fixes should crack pillars" % c["id"])


func _test_endings(s: Node) -> void:
	s.reset()
	check(s.ending_preview() == "utopia", "default ending should be utopia")
	s.apply({"grass": 5})
	check(s.ending_preview() == "touch_grass", "five grass moments should lead to touch grass")
	s.apply({"purity": 4})
	check(s.ending_preview() == "ratiod", "purity should override grass")
	s.meta = 3
	check(s.ending_preview() == "manager_of_reality", "meta should override everything")
	check(_choice_purity_only(), "purity should only come from moral choices, so wrong guesses and complaints can't force Ratio'd")


## Purity decides Ratio'd, so only the performative side of a moral choice may raise it.
func _choice_purity_only() -> bool:
	var ok := true
	for c in load("res://scripts/content.gd").load_chapters():
		for h in c["hotspots"]:
			for e in h["verbs"].values():
				if e.get("effects", {}).get("purity", 0) > 0:
					ok = false
	var src := FileAccess.get_file_as_string("res://scripts/screens/debate.gd")
	return ok and not src.contains("\"purity\"")


func _test_save_round_trip(s: Node) -> void:
	# The tests share user:// with the game, so keep any real save intact.
	var existing := FileAccess.get_file_as_string(s.SAVE_PATH) if FileAccess.file_exists(s.SAVE_PATH) else ""
	s.reset()
	s.start_chapter(1, 3, "x")
	s.apply({"belonging": 10, "count": {"committees": 2}, "pillar": "LEX", "flag": ["a", "b"]})
	s.save_game()
	var pillars: Dictionary = s.pillars.duplicate()
	s.reset()
	check(s.load_game(), "load_game should find the save")
	check(s.chapter == 1, "save should keep the chapter")
	check(s.stat("committees") == 2, "save should keep counts")
	check(s.pillars == pillars, "save should keep pillar damage")
	check(s.has_flag("b"), "save should keep flags")
	if existing != "":
		FileAccess.open(s.SAVE_PATH, FileAccess.WRITE).store_string(existing)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(s.SAVE_PATH))


func _test_scripts_compile(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			var script: GDScript = load(dir + "/" + f)
			check(script != null and script.can_instantiate(), "%s/%s does not compile" % [dir, f])
	for d in DirAccess.get_directories_at(dir):
		_test_scripts_compile(dir + "/" + d)


func _test_scores(s: Node) -> void:
	s.reset()
	check(s.chapter_score(0) < 0.0, "a chapter with no scores should report none")
	s.record_score("room", 100.0)
	s.record_score("debate", 40.0)
	s.record_score("minigame", 250.0)
	check(is_equal_approx(s.chapter_score(0), 79.0), "chapter score should weight the clamped parts 30/35/35")
	check(s.grade(95.0) == "S" and s.grade(80.0) == "A" and s.grade(60.0) == "B" and s.grade(40.0) == "C" and s.grade(5.0) == "D", "grade thresholds")
	check(s.grade(91.0) == "A", "S should need 92")
	s.reset()
	check(s.scores.is_empty(), "reset should clear scores")


func _test_ladder(prologue: Dictionary) -> void:
	var rungs: Array = prologue["ladder"]["rungs"]
	check(rungs.size() == 7, "the ladder needs a seventh rung")
	var heaven: Dictionary = rungs[5]
	check(heaven.get("name", "") == "Heaven's Customer Service", "the sixth rung should be Heaven's Customer Service")
	check(heaven.get("mirror", false), "Heaven's Customer Service should mirror the arrows")
	check(is_equal_approx(float(heaven.get("timer_scale", 1.0)), 0.8), "Heaven's Customer Service should run a 0.8x timer")
	check(heaven.get("status", "") == "Heaven has a different keyboard layout.", "the mirrored rung needs its status line")
	check(rungs[6].get("name", "") == "Head of Escalations", "the Head of Escalations stays the last rung")
	var ladder: GDScript = load("res://scripts/screens/ladder.gd")
	check(ladder.fixed_seed_requested(), "the headless test should keep the ladder seed fixed")
	check(ladder.mirror_dir(0) == 3 and ladder.mirror_dir(3) == 0 and ladder.mirror_dir(1) == 1, "mirrored arrows swap left and right only")
	var src := FileAccess.get_file_as_string("res://scripts/screens/ladder.gd")
	check(src.contains("KAREN_LADDER_SEED") and src.contains("_holds >= 2"), "ladder seed flag and Skip-after-two-holds should be in the script")
	var node: Control = ladder.new(prologue)
	root.add_child(node)
	await process_frame
	check(node._rng.seed == 7, "a headless ladder should keep seed 7")
	node.queue_free()


func _test_debate_shuffle(prologue: Dictionary) -> void:
	var debate: GDScript = load("res://scripts/screens/debate.gd")
	var node: Control = debate.new(prologue)
	root.add_child(node)
	await process_frame
	var before: Array = []
	for b in node._moves.get_children():
		before.append(b.get_meta("label"))
		check(node._move_id(b) != "", "each debate button should keep its move id")
	node._shuffle_moves()
	var after: Array = []
	for b in node._moves.get_children():
		after.append(b.get_meta("label"))
		var found := false
		for m in prologue["debate"]["moves"]:
			if m["label"] == b.get_meta("label"):
				check(node._move_id(b) == m["id"], "shuffle must keep the tell's move on the labelled button")
				found = true
		check(found, "shuffled button label %s is still a debate move" % b.get_meta("label"))
	check(before.size() == after.size() and before.size() > 0, "shuffle should keep every move button")
	node.queue_free()


func _test_crowd_clamp() -> void:
	var ack: GDScript = load("res://scripts/screens/acknowledge.gd")
	check(ack.crowd_after(50, 120, true) == 1, "the crowd should stay at least 1 until the last acknowledgement")
	check(ack.crowd_after(50, 120, false) == 0, "the last acknowledgement may empty the room")
	check(ack.crowd_after(10, 4, false) == 6, "a remaining crowd should just subtract")
	var src := FileAccess.get_file_as_string("res://scripts/screens/acknowledge.gd")
	check(src.contains("while i < _queue.size():"), "the acknowledgement queue should finish even if the crowd hits zero")
	check(not src.contains("_crowd > 0"), "the acknowledgement queue should not stop when the crowd hits zero")


func _test_settings(s: Node) -> void:
	var saved: Dictionary = s.settings.duplicate()
	s.settings["relaxed"] = true
	check(is_equal_approx(s.timer_scale(), 1.5), "Relaxed Timers should stretch timers 1.5x")
	var before: Dictionary = s.records["best"].duplicate()
	check(not s.record_best("prologue", 1000.0) and s.records["best"] == before, "relaxed runs must not set personal bests")
	s.settings["relaxed"] = false
	check(is_equal_approx(s.timer_scale(), 1.0), "normal timers")
	s.settings["streamer"] = ""
	check(s.streamer_vars()["Streamer"] == "You" and s.streamer_vars()["streamers"] == "your", "an empty streamer name falls back to 'you'")
	s.settings["streamer"] = "Dee"
	check("{Streamer} tabbed out.".format(s.streamer_vars()) == "Dee tabbed out." and s.streamer_vars()["streamers"] == "Dee's", "streamer name substitution")
	s.settings = saved
