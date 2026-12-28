extends Node
## Global run state: Karen's dashboard metrics, the hidden reality metrics and story flags.

signal changed
signal toast(text: String)
signal headline(text: String)
signal narrator(text: String)
signal pillar_cracked(pillar: String, stage: int)

const PILLARS := ["LEX", "LOGOS", "CARITAS"]
const PILLAR_MAX := 5
const PRODUCTIVITY_BASE := 120.0
const SAVE_PATH := "user://save.json"
const RECORDS_PATH := "user://records.json"
const SETTINGS_PATH := "user://settings.cfg"
const GRADES := [[92.0, "S"], [78.0, "A"], [58.0, "B"], [38.0, "C"], [0.0, "D"]]
const SCORE_WEIGHTS := {"room": 0.30, "minigame": 0.35, "debate": 0.35}

# Karen's view. `impact` and `impact_goal` are per chapter; the rest accumulate over the game.
var impact := 0
var impact_goal := 3
var belonging := 0
var complaints := 0
var renames := 0
var likes := 0
var counts := {}

# Reality. Productivity is measured per chapter (coffees, permits, tasks...).
var chapter := 0
var pillars := {}
var productivity := PRODUCTIVITY_BASE
var productivity_history: Array[float] = []
var productivity_label := "Output / hour"
var crime := 0
var decline := 0.0
var headlines: Array[String] = []

# Hidden ending drivers (see plan section 5).
var purity := 0
var grass := 0
var meta := 0

var flags := {}
var lens_on := false

# Per-chapter scores (0-100) for the room, the mini-game and the debate, keyed by chapter index.
var scores := {}
## Per chapter, [bespoke verb gags tried, total] in the room ("Grievances logged"). Session only.
var gags := {}
# Kept across runs: endings seen, the best score per chapter, and raccoon receipts found.
var records := {"endings": [], "best": {}, "receipts": [], "moves": {}}
# A run started from chapter select: scores count, endings don't.
var practice := false
## Player settings, saved apart from the run. `relaxed` makes every timer 1.5x longer, marks grades
## RELAXED and keeps them out of the personal bests.
var settings := {"music": 0.8, "sfx": 0.9, "fullscreen": false, "text_speed": 1.0, "relaxed": false, "streamer": "", "audio_offset": 0.0}

var _trace: FileAccess


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--trace="):
			_trace = FileAccess.open(arg.trim_prefix("--trace="), FileAccess.WRITE)
	_load_records()
	_load_settings()
	reset()


## Writes a UI event to the --trace file, so scripted playthroughs can wait for the game
## instead of guessing timings. No-op unless the game was started with --trace=<path>.
func trace(event: String) -> void:
	if _trace:
		_trace.store_line(event)
		_trace.flush()


func reset() -> void:
	impact = 0
	impact_goal = 3
	belonging = 12
	complaints = 0
	renames = 0
	likes = 0
	counts = {}
	chapter = 0
	pillars = {}
	for p in PILLARS:
		pillars[p] = 0
	productivity = PRODUCTIVITY_BASE
	productivity_history = [PRODUCTIVITY_BASE]
	crime = 0
	decline = 0.0
	headlines = ["COMMON GROUNDS CAFÉ MARKS 50 YEARS WITHOUT INCIDENT"]
	purity = 0
	grass = 0
	meta = 0
	flags = {}
	lens_on = false
	scores = {}
	practice = false
	changed.emit()


## Called when a chapter's room opens: a fresh impact goal and a fresh productivity graph.
func start_chapter(index: int, goal: int, label: String) -> void:
	chapter = index
	impact = 0
	impact_goal = goal
	productivity = PRODUCTIVITY_BASE
	productivity_history = [PRODUCTIVITY_BASE]
	productivity_label = label
	# Each new location starts mostly intact in the Reality view; the rot is local.
	decline = 0.0 if index == 0 else 0.1
	lens_on = false
	changed.emit()


## A dashboard or review statistic by name: a built-in counter or a chapter-specific one.
func stat(key: String) -> int:
	if key in ["belonging", "complaints", "renames", "likes", "crime", "purity", "grass", "meta"]:
		return int(get(key))
	return int(counts.get(key, 0))


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


func set_flag(flag: String) -> void:
	flags[flag] = true


## Applies an effects dictionary from data/prologue.json. Unknown keys are ignored so writers
## can annotate entries freely.
func apply(effects: Dictionary) -> void:
	if effects.is_empty():
		return
	impact += int(effects.get("impact", 0))
	belonging += int(effects.get("belonging", 0))
	complaints += int(effects.get("complaint", 0))
	renames += int(effects.get("rename", 0))
	likes += int(effects.get("likes", 0))
	crime += int(effects.get("crime", 0))
	purity += int(effects.get("purity", 0))
	grass += int(effects.get("grass", 0))
	meta += int(effects.get("meta", 0))
	decline = clampf(decline + float(effects.get("decline", 0.0)), 0.0, 1.0)
	for key in effects.get("count", {}):
		counts[key] = int(counts.get(key, 0)) + int(effects["count"][key])
	if effects.has("productivity"):
		productivity = maxf(0.0, productivity + float(effects["productivity"]))
		productivity_history.append(productivity)
	if effects.has("flag"):
		var f = effects["flag"]
		for flag in (f if f is Array else [f]):
			set_flag(flag)
	if effects.has("pillar"):
		crack(effects["pillar"])
	if effects.has("pillar_fall"):
		crack(effects["pillar_fall"], PILLAR_MAX)
	if effects.has("headline"):
		headlines.append(effects["headline"])
		headline.emit(effects["headline"])
	if effects.has("toast"):
		toast.emit(effects["toast"])
	changed.emit()


func crack(pillar: String, amount := 1) -> void:
	if not pillars.has(pillar):
		push_warning("Unknown pillar %s" % pillar)
		return
	pillars[pillar] = mini(PILLAR_MAX, pillars[pillar] + amount)
	pillar_cracked.emit(pillar, pillars[pillar])


func impact_goal_met() -> bool:
	return impact >= impact_goal


func productivity_change_percent() -> int:
	return roundi((productivity - PRODUCTIVITY_BASE) / PRODUCTIVITY_BASE * 100.0)


# --- Save / continue: one autosave at the start of each chapter -----------------------------

const _SAVED := ["belonging", "complaints", "renames", "likes", "counts", "chapter", "pillars", "crime", "decline", "headlines", "purity", "grass", "meta", "flags", "scores"]


func save_game() -> void:
	var d := {}
	for key in _SAVED:
		d[key] = get(key)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func saved_chapter() -> int:
	if not FileAccess.file_exists(SAVE_PATH):
		return -1
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return int(d.get("chapter", -1)) if d is Dictionary else -1


func load_game() -> bool:
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH)) if FileAccess.file_exists(SAVE_PATH) else null
	if not d is Dictionary:
		return false
	reset()
	for key in _SAVED:
		if not d.has(key):
			continue
		if key == "headlines":
			headlines.assign(d[key])
		elif key in ["counts", "pillars"]:
			var ints := {}
			for k in d[key]:
				ints[k] = int(d[key][k])
			set(key, ints)
		elif key == "flags" or key == "scores":
			set(key, d[key])
		elif key == "decline":
			decline = float(d[key])
		else:
			set(key, int(d[key]))
	changed.emit()
	return true


## The ending a full game would branch to, computed from the hidden variables.
func ending_preview() -> String:
	if meta >= 3:
		return "manager_of_reality"
	if purity >= 4:
		return "ratiod"
	if grass >= 5:
		return "touch_grass"
	return "utopia"


# --- Scores and the Damage Grade -------------------------------------------------------------

func record_score(kind: String, value: float) -> void:
	var key := str(chapter)
	if not scores.has(key):
		scores[key] = {}
	scores[key][kind] = clampf(value, 0.0, 100.0)


## The weighted average of whatever the chapter recorded, or -1 when it recorded nothing.
func chapter_score(index: int) -> float:
	var s: Dictionary = scores.get(str(index), {})
	if s.is_empty():
		return -1.0
	var total := 0.0
	var weight := 0.0
	for k in s:
		var w: float = SCORE_WEIGHTS.get(k, 0.3)
		total += float(s[k]) * w
		weight += w
	return total / weight


func overall_score() -> float:
	var total := 0.0
	var n := 0
	for key in scores:
		var v := chapter_score(int(key))
		if v >= 0.0:
			total += v
			n += 1
	return total / n if n > 0 else -1.0


static func grade(score: float) -> String:
	for g in GRADES:
		if score >= g[0]:
			return g[1]
	return "D"


## Stores a chapter's score if it beats the best so far; returns true for a new best.
func record_best(chapter_id: String, score: float) -> bool:
	if settings["relaxed"]:
		return false
	var best: Dictionary = records["best"]
	if score <= float(best.get(chapter_id, -1.0)):
		return false
	best[chapter_id] = score
	_save_records()
	return true


func record_ending(id: String) -> void:
	if not id in records["endings"]:
		records["endings"].append(id)
		_save_records()


func _load_records() -> void:
	if not FileAccess.file_exists(RECORDS_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(RECORDS_PATH))
	if d is Dictionary:
		records["endings"] = d.get("endings", [])
		records["best"] = d.get("best", {})
		records["receipts"] = d.get("receipts", [])
		records["moves"] = d.get("moves", {})


func record_receipt(chapter_id: String) -> void:
	if not chapter_id in records["receipts"]:
		records["receipts"].append(chapter_id)
		_save_records()


## Debate moves landed, across every run: a move's "beats:" tell hides once it has landed twice.
func count_move(id: String) -> void:
	records["moves"][id] = int(records["moves"].get(id, 0)) + 1
	_save_records()


func move_count(id: String) -> int:
	return int(records["moves"].get(id, 0))


## Keeps the highest value seen for a run statistic (best combo and so on).
func count_max(key: String, value: int) -> void:
	counts[key] = maxi(int(counts.get(key, 0)), value)


func timer_scale() -> float:
	return 1.5 if settings["relaxed"] else 1.0


## The streamer's name for Karen to use, or "you" when none is set.
func streamer_vars() -> Dictionary:
	var name: String = settings["streamer"]
	if name == "":
		return {"streamer": "you", "Streamer": "You", "streamers": "your"}
	return {"streamer": name, "Streamer": name, "streamers": name + "'s"}


func set_setting(key: String, value) -> void:
	settings[key] = value
	apply_settings(key)
	var cfg := ConfigFile.new()
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)


func apply_settings(only := "") -> void:
	if only in ["", "music", "sfx"]:
		Audio.set_volumes(settings["music"], settings["sfx"])
	if only == "fullscreen" or (only == "" and settings["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for k in settings:
		var v = cfg.get_value("settings", k, settings[k])
		if typeof(v) == typeof(settings[k]):
			settings[k] = v


func _save_records() -> void:
	var f := FileAccess.open(RECORDS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(records))
