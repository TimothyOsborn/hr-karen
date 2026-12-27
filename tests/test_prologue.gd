extends SceneTree
## Headless checks for the prologue content and state logic.
## Run: godot --headless --path . --script res://tests/test_prologue.gd

const CONTENT_PATH := "res://data/prologue.json"

var failures := 0


func _initialize() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONTENT_PATH))
	var state: Node = load("res://scripts/game_state.gd").new()
	state.reset()
	_test_content(content)
	_test_impact_gate(content, state)
	_test_endings(state)
	state.free()
	print("%s: %d failure(s)" % ["FAIL" if failures else "PASS", failures])
	quit(1 if failures else 0)


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("  ✗ " + msg)


func _test_content(c: Dictionary) -> void:
	var verb_ids: Array = c["verbs"].map(func(v): return v["id"])
	for v in verb_ids:
		check(c["defaults"].has(v), "default response missing for verb %s" % v)
	var speakers: Dictionary = c["speakers"]
	var fixes := 0
	for h in c["hotspots"]:
		check(h["rect"].size() == 4, "%s rect must have 4 numbers" % h["id"])
		for verb in h["verbs"]:
			check(verb in verb_ids, "%s uses unknown verb %s" % [h["id"], verb])
			var e: Dictionary = h["verbs"][verb]
			for line in _all_lines(e):
				check(speakers.has(line.get("who", "")), "%s/%s has unknown speaker %s" % [h["id"], verb, line.get("who")])
			if e.has("once") and e.get("effects", {}).get("impact", 0) > 0:
				fixes += 1
				check(e.has("done"), "%s/%s should have 'done' lines" % [h["id"], verb])
	check(fixes >= 3, "need at least IMPACT_GOAL fixable problems, found %d" % fixes)
	for r in c["debate"]["rounds"]:
		var moves: Array = c["debate"]["moves"].map(func(m): return m["id"])
		check(r["answer"] in moves, "debate answer %s is not a move" % r["answer"])
		for m in moves:
			check(m == r["answer"] or r["wrong"].has(m), "debate round missing wrong reply for %s" % m)


func _all_lines(e: Dictionary) -> Array:
	var out: Array = []
	for key in ["lines", "done", "locked"]:
		out.append_array(e.get(key, []))
	for option in e.get("choice", []):
		out.append_array(option["lines"])
	return out


func _test_impact_gate(c: Dictionary, s: Node) -> void:
	s.reset()
	check(not s.impact_goal_met(), "impact goal should start unmet")
	var applied := 0
	for h in c["hotspots"]:
		for e in h["verbs"].values():
			if e.has("once") and applied < 3 and e.get("effects", {}).get("impact", 0) > 0:
				s.apply(e["effects"])
				applied += 1
	check(s.impact_goal_met(), "three fixes should meet the impact goal")
	check(s.productivity < 120.0, "fixes should reduce productivity")
	check(s.decline > 0.0, "fixes should raise decline")
	var cracked := 0
	for p in s.PILLARS:
		cracked += s.pillars[p]
	check(cracked >= 2, "fixes should crack pillars")


func _test_endings(s: Node) -> void:
	s.reset()
	check(s.ending_preview() == "utopia", "default ending should be utopia")
	s.apply({"grass": 5})
	check(s.ending_preview() == "touch_grass", "five grass moments should lead to touch grass")
	s.apply({"purity": 4})
	check(s.ending_preview() == "ratiod", "purity should override grass")
	s.meta = 3
	check(s.ending_preview() == "manager_of_reality", "meta should override everything")
