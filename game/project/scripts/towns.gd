class_name Towns
extends RefCounted
## The towns where people live: data/towns.json, by the id of their built place. Who lives there and what they do all day
## is in data/folk/<id>.json, planned by tools/folk/plan.py and read when somebody comes near.

static var _d := {}
static func all() -> Dictionary: ## place id -> card
	if _d.is_empty():
		if not FileAccess.file_exists("res://data/towns.json"): return _d
		for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/towns.json")).towns: _d[q.id] = q
	return _d
static func of(id: String) -> Dictionary: return all().get(id, {}) if id else {}
