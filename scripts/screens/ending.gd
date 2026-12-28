extends "res://scripts/screens/slides.gd"
## The ending, chosen from the hidden variables by GameState.ending_preview().
## Dev override: `-- --ending=<id>` (utopia, ratiod, touch_grass, manager_of_reality).


func _slides() -> Array:
	var id := GameState.ending_preview()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ending="):
			id = arg.trim_prefix("--ending=")
	if not data["endings"].has(id):
		id = "utopia"
	GameState.set_flag("ending_" + id)
	GameState.record_ending(id)
	GameState.trace("ending " + id)
	return data["endings"][id]["slides"]
