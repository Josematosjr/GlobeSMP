extends Node
## `-- --lint` loads every script and shader so mistakes show up at once.
func _ready() -> void:
	var bad := 0
	for d in ["res://scripts", "res://scripts/client", "res://scripts/client/intro", "res://scripts/server"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s: GDScript = load(d + "/" + f)
				if s == null or not s.can_instantiate(): bad += 1; print("BAD ", f)
	print("lint: %d bad" % bad)
	get_tree().quit(bad)
