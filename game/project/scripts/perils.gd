class_name Perils
extends RefCounted
## Dangers of the land: geysers, ember vents, puffcaps, storm crystals, frost breath and dust devils. Which landscape has
## which: data/perils.json. Where they are and when they burst follows from the place and the shared clock alone, so server and
## players see the same without a word between them, nothing is saved, and the land itself stays as it is.
## Server: server/part_perils.gd (harm). Players: client/part_perils.gd (what one sees, hears, and is carried by).

const EVERY := 64 ## at most one in every square of this size
const ROUND := 13.0 ## blocks from the middle a dust devil wanders
static var _d := {}

static func data() -> Dictionary:
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string("res://data/perils.json"))
	return _d
static func kind(id: String) -> Dictionary: return data().kinds[id]

## The one in this square, or {}: {"kind", "b", "x", "y", "z": its foot, "turn": where frost blows, "shift": seconds}.
static func in_square(b: int, w: GlobeWorld, sx: int, sz: int) -> Dictionary:
	var pl: Dictionary = Data.planets[b]
	var lands: Dictionary = data().lands.get(pl.id, {})
	if lands.is_empty() or sz < 1 or sz >= int(pl.depth) / EVERY - 1: return {}
	sx = posmod(sx, int(pl.width) / EVERY)
	var h := hash(Vector4i(b, sx, sz, 77))
	var x := sx * EVERY + 16 + (h & 31)
	var z := sz * EVERY + 16 + ((h >> 5) & 31)
	var id: String = lands.get(Data.biome_info(pl.id, w.biome(x, z)).get("id", ""), "")
	if id == "" or float((h >> 10) & 1023) / 1024.0 >= float(kind(id).share): return {}
	var y := w.height(x, z)
	if y <= Space.SEA + 1 and pl.get("liquid") != null: return {}
	if Places.no_claim(b, x, z) != "": return {} # towns, monuments and crash sites are safe
	var turn := float((h >> 20) & 63) / 64.0 * TAU
	if id == "frost": # out into the open, not against a wall
		var low := 1e9
		var from := turn
		for i in 8:
			var a := from + i * TAU / 8.0
			var up := 0.0
			for r in [3, 6, 9]: up = maxf(up, absf(w.height(x + roundi(sin(a) * r), z + roundi(cos(a) * r)) - y))
			if up < low:
				low = up
				turn = a
	return {"kind": id, "b": b, "x": x + 0.5, "y": y + 1.0, "z": z + 0.5, "turn": turn, "shift": float((h >> 14) & 1023) / 1024.0 * float(kind(id).every)}

## Those whose square is within r blocks. known: {} to keep between calls on the same world, so the land is asked only once.
static func near(b: int, w: GlobeWorld, x: float, z: float, r: float, known: Dictionary) -> Array:
	var out := []
	for sz in range(floori((z - r) / EVERY), floori((z + r) / EVERY) + 1): for sx in range(floori((x - r) / EVERY), floori((x + r) / EVERY) + 1):
		var key := Vector2i(posmod(sx, int(Data.planets[b].width) / EVERY), sz)
		if not known.has(key):
			if known.size() > 400: known.clear()
			known[key] = in_square(b, w, sx, sz)
		if not known[key].is_empty(): out.append(known[key])
	return out

## [stage, seconds since it began, how many bursts so far]. Stages: "" quiet, "warn", "on".
static func stage(q: Dictionary, time: float) -> Array:
	var k := kind(q.kind)
	var t: float = time + q.shift
	var n := floori(t / float(k.every))
	t -= n * float(k.every)
	if t < float(k.warn): return ["warn", t, n]
	if t < float(k.warn) + float(k.lasts): return ["on", t - float(k.warn), n]
	return ["", t - float(k.warn) - float(k.lasts), n]

## Blocks from its foot to where it is now. Only dust devils walk.
static func off(q: Dictionary, time: float) -> Vector3:
	if q.kind != "whirl": return Vector3.ZERO
	var a: float = q.turn + (time + q.shift) * 0.21
	return Vector3(cos(a), 0, sin(a * 2.0) * 0.6) * ROUND

## Does it reach somebody whose feet are at d, counted from where it is now?
static func reaches(q: Dictionary, d: Vector3) -> bool:
	var k := kind(q.kind)
	if d.y < -2.5 or d.y > float(k.high): return false
	if q.kind == "frost":
		var way := blows(q)
		var on := d.dot(way)
		return on > 0.0 and on < float(k.r) and Vector2(d.x, d.z).length_squared() - on * on < 3.2
	return Vector2(d.x, d.z).length() < float(k.r)
static func blows(q: Dictionary) -> Vector3: return Vector3(sin(q.turn), 0, cos(q.turn))

## A block on top keeps it shut, and where somebody took the ground away there is none.
static func open(w: GlobeWorld, q: Dictionary) -> bool:
	if q.kind == "whirl": return true
	var x := floori(q.x)
	var z := floori(q.z)
	if not w.is_loaded(x, z): return false
	var under := w.get_block(x, int(q.y) - 1, z)
	return under > 0 and Data.blocks[under].solid and not Data.blocks[maxi(0, w.get_block(x, int(q.y), z))].solid and not Data.blocks[maxi(0, w.get_block(x, int(q.y) + 1, z))].solid
