class_name Repute
extends RefCounted
## Reputation: earned by what a player does, never bought. Paths, levels and what counts: data/reputation.json.
## Who counts: server/part_rep.gd.

static var data := {}
static var paths := {} ## id -> path
static func start() -> void:
	if not data.is_empty(): return
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/reputation.json"))
	for p in data.paths: paths[p.id] = p

## 0 is nobody in particular, 10 the highest.
static func level(points: float) -> int:
	var n := 0
	for l in data.levels: if points >= l: n += 1
	return n
## How far on the way to the next level, 0 to 1.
static func part(points: float) -> float:
	var n := level(points)
	if n >= data.levels.size(): return 1.0
	var a: float = data.levels[n - 1] if n > 0 else 0.0
	return (points - a) / (data.levels[n] - a)
static func title(path: String, n: int) -> String: return "%s Lv. %d" % [paths[path].name, n] if n > 0 and paths.has(path) else ""
