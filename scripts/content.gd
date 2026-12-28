class_name Content
extends RefCounted
## Loads the chapter data files and merges the shared data (Karen's verbs, debate moves, common
## speakers and default replies) into each one. Kept free of autoload references so the headless
## tests can load it with `--script`.

const COMMON_PATH := "res://data/common.json"
const CHAPTER_PATHS := [
	"res://data/prologue.json",
	"res://data/ch1_town_hall.json",
	"res://data/ch2_synergroup.json",
	"res://data/ch3_st_agora.json",
	"res://data/ch4_parish.json",
	"res://data/ch5_summit.json",
]


static func load_json(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "Could not parse %s" % path)
	return parsed


static func load_chapters() -> Array:
	var common := load_json(COMMON_PATH)
	var out: Array = []
	for i in CHAPTER_PATHS.size():
		var chapter := merge(common, load_json(CHAPTER_PATHS[i]))
		chapter["index"] = i
		out.append(chapter)
	return out


## Chapter values win over common ones. `verbs` and `debate.moves` are lists of ids in the chapter
## files and come out as [{id, label}] lists; `defaults` and `speakers` are merged key by key.
static func merge(common: Dictionary, chapter: Dictionary) -> Dictionary:
	var c := chapter.duplicate(true)
	var speakers: Dictionary = common["speakers"].duplicate(true)
	speakers.merge(c.get("speakers", {}), true)
	c["speakers"] = speakers
	var defaults := {}
	for id in common["verbs"]:
		defaults[id] = common["verbs"][id]["default"]
	defaults.merge(c.get("defaults", {}), true)
	c["defaults"] = defaults
	c["verbs"] = c["verbs"].map(func(id): return {"id": id, "label": common["verbs"][id]["label"]})
	if c.has("debate"):
		var tells: Dictionary = common.get("move_tells", {})
		c["debate"]["moves"] = c["debate"]["moves"].map(func(id): return {"id": id, "label": common["moves"][id], "tag": tells.get(id, {}).get("tag", ""), "words": tells.get(id, {}).get("words", [])})
	for key in ["pause_manager", "idle_barks", "tabout_bark", "strike_barks"]:
		if not c.has(key):
			c[key] = common[key]
	return c
