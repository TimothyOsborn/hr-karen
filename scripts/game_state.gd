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

var _trace: FileAccess


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--trace="):
			_trace = FileAccess.open(arg.trim_prefix("--trace="), FileAccess.WRITE)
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

const _SAVED := ["belonging", "complaints", "renames", "likes", "counts", "chapter", "pillars", "crime", "decline", "headlines", "purity", "grass", "meta", "flags"]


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
		elif key == "flags":
			flags = d[key]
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
