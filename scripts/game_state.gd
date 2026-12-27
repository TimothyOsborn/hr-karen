extends Node
## Global run state: Karen's dashboard metrics, the hidden reality metrics and story flags.

signal changed
signal toast(text: String)
signal headline(text: String)
signal narrator(text: String)
signal pillar_cracked(pillar: String, stage: int)

const PILLARS := ["LEX", "LOGOS", "CARITAS"]
const PILLAR_MAX := 3
const IMPACT_GOAL := 3

# Karen's view.
var impact := 0
var belonging := 0
var complaints := 0
var renames := 0
var likes := 0

# Reality.
var pillars := {}
var productivity := 120.0
var productivity_history: Array[float] = []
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
	belonging = 12
	complaints = 0
	renames = 0
	likes = 0
	pillars = {}
	for p in PILLARS:
		pillars[p] = 0
	productivity = 120.0
	productivity_history = [120.0]
	crime = 0
	decline = 0.0
	headlines = ["COMMON GROUNDS CAFÉ MARKS 50 YEARS WITHOUT INCIDENT"]
	purity = 0
	grass = 0
	meta = 0
	flags = {}
	lens_on = false
	changed.emit()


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
	if effects.has("productivity"):
		productivity = maxf(0.0, productivity + float(effects["productivity"]))
		productivity_history.append(productivity)
	if effects.has("flag"):
		set_flag(effects["flag"])
	if effects.has("pillar"):
		crack(effects["pillar"])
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
	return impact >= IMPACT_GOAL


func productivity_change_percent() -> int:
	return roundi((productivity - 120.0) / 120.0 * 100.0)


## The ending a full game would branch to, computed from the hidden variables.
func ending_preview() -> String:
	if meta >= 3:
		return "manager_of_reality"
	if purity >= 4:
		return "ratiod"
	if grass >= 5:
		return "touch_grass"
	return "utopia"
