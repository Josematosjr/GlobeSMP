class_name Towns
extends RefCounted
## The towns where people live: data/towns.json, by the id of their built place. Who lives there and what they do all day
## is in data/folk/<id>.map, planned by tools/folk/plan.py and read when somebody comes near.

static var _d := {}
static func all() -> Dictionary: ## place id -> card
	if _d.is_empty():
		if not FileAccess.file_exists("res://data/towns.json"): return _d
		for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/towns.json")).towns: _d[q.id] = q
	return _d
static func of(id: String) -> Dictionary: return all().get(id, {}) if id else {}

## The town at this place, "" if there is none. more: blocks around it that still count.
static func at(b: int, x: float, z: float, more := 0.0) -> String:
	if b < 0: return ""
	var p: Dictionary = Data.planets[b]
	for t in all().values():
		if t.world != p.id or Data.places_off.has(t.id) or absf(float(t.z) - z) > float(t.r) + more: continue
		if Vector2(Space.wrap_dx(p, x - float(t.x)), z - float(t.z)).length() < float(t.r) + more: return t.id
	return ""
