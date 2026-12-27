class_name Towns
extends RefCounted
## The towns where people live: data/towns.json, by the id of their built place. Who lives there and what they do all day
## is in data/folk/<id>.map, planned by tools/folk/plan.py and read when somebody comes near.
## Houses are the buildings beside a town, or far from any, where somebody serves players: Meridian offices, salons and
## restaurants (data/houses.json, tools/folk/houses.py). The people of a house beside a town belong to the crowd of that town.

static var _d := {}
static func all() -> Dictionary: ## place id -> card
	if _d.is_empty():
		if not FileAccess.file_exists("res://data/towns.json"): return _d
		for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/towns.json")).towns: _d[q.id] = q
	return _d
static func of(id: String) -> Dictionary: return all().get(id, houses().get(id, {})) if id else {} ## a town or a house

static var _h := {}
static func houses() -> Dictionary: ## place id -> card
	if _h.is_empty() and FileAccess.file_exists("res://data/houses.json"):
		for q in JSON.parse_string(FileAccess.get_file_as_string("res://data/houses.json")).houses: _h[q.id] = q
	return _h
## The houses whose people are part of this crowd and which this world has.
static func beside(crowd: String) -> Array: return houses().values().filter(func(h): return (h.get("by", "") == crowd or h.id == crowd) and not Data.places_off.has(h.id))
## Whose crowd somebody with this home lives in: that of the town, or of a house that stands alone.
static func crowd(home: String) -> String:
	var by: String = houses().get(home, {}).get("by", "")
	return home if by == "" or Data.places_off.has(by) else by

## The town at this place, "" if there is none. more: blocks around it that still count.
static func at(b: int, x: float, z: float, more := 0.0) -> String:
	if b < 0: return ""
	var p: Dictionary = Data.planets[b]
	for t in all().values():
		if t.world != p.id or Data.places_off.has(t.id) or absf(float(t.z) - z) > float(t.r) + more: continue
		if Vector2(Space.wrap_dx(p, x - float(t.x)), z - float(t.z)).length() < float(t.r) + more: return t.id
	return ""

## The house at this place, {} if there is none. With more, the closest one.
static func house(b: int, x: float, z: float, more := 0.0) -> Dictionary:
	if b < 0: return {}
	var p: Dictionary = Data.planets[b]
	var best := {}
	var far := more
	for h in houses().values():
		if h.world != p.id or absf(float(h.z) - z) > float(h.r) + more or Data.places_off.has(h.id): continue
		var d := Vector2(Space.wrap_dx(p, x - float(h.x)), z - float(h.z)).length() - float(h.r)
		if d < far:
			far = d
			best = h
	return best

## The crowd of people around this place: a town, or a house and its town. "" if nobody lives here.
static func folk(b: int, x: float, z: float, more := 0.0) -> String:
	var t := at(b, x, z, more)
	if t != "": return t
	var h := house(b, x, z, more)
	return "" if h.is_empty() else crowd(h.id)
