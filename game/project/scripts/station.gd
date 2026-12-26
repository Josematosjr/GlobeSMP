class_name Station
extends RefCounted
## What client and server both know about the station: its pads, places and arrival points.
## The files are made by tools/station/build.py. Nothing here changes while the game runs.

const FAR := 700.0 ## ships enter station coordinates this close to its middle
static var info: Dictionary = {}

static func data() -> Dictionary:
	if info.is_empty(): info = JSON.parse_string(FileAccess.get_file_as_string("res://data/station.json"))
	return info
static func layout() -> PackedByteArray: return unpack("station.map")
static func unpack(file: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://data/" + file).decompress_dynamic(128000000, FileAccess.COMPRESSION_GZIP)
static func block_ids() -> PackedInt32Array:
	var out := PackedInt32Array()
	for n in data().palette: out.append(Data.bid(n))
	return out

static func body() -> int:
	for p in Data.planets: if p.kind == "station": return p.index
	return -1
static func pads() -> Array: return data().pads
static func pad(id: int) -> Dictionary: return pads()[id] if id >= 0 and id < pads().size() else {}
static func place(id: String) -> Dictionary: return data().places.get(id, data().spawn)
## Where people without a place of their own appear.
static func spawn() -> Array: return data().spawn.pos.duplicate()

## True for a spot no walker can stand at: off the decks, or under everything.
static func lost(pos: Array) -> bool:
	return pos[1] < 30.0 or Vector2(pos[0] - 256.0, pos[2] - 256.0).length() > 330.0

## True in the doorways to the docks and at the mouth of the storage hangar, where people get their ship.
static func at_exit(pos: Array) -> bool:
	var x: float = pos[0] - 256.0
	var z: float = pos[2] - 256.0
	if pos[1] < 80.0: return x > 34.0 and absf(z) < 17.0 and pos[1] > 60.0
	var r := Vector2(x, z).length()
	if r < 176.0 or r > 199.0 or pos[1] < 106.0 or pos[1] > 116.0: return false
	var off := fposmod(rad_to_deg(atan2(x, -z)), 30.0) - 15.0
	return absf(deg_to_rad(off)) * r < 6.0

## Nearest pad with room, or -1. taken holds pad numbers.
static func free_pad(pos: Array, taken: Dictionary) -> int:
	var best := -1
	var bd := INF
	for p in pads():
		if taken.has(int(p.id)): continue
		var d: float = Space.dist(p.pos, pos)
		if d < bd:
			bd = d
			best = int(p.id)
	return best

# ------------------------------------------------------------------ the way to a pad
const HIGH := 266.0 ## above the tallest tower
const ROUND := 290.0 ## from the centre: outside of everything

## Points a landing ship flies through, ending above and outside the pad. Never through the station.
static func route(w: GlobeWorld, from: Vector3, pad: Dictionary) -> Array:
	var far := Vector3(pad.pos[0], pad.pos[1], pad.pos[2]) + Vector3(pad.dir[0], 0, pad.dir[1]) * 30.0 + Vector3(0, 40, 0)
	if clear(w, from, far): return [far]
	var c := Vector3(256, 0, 256)
	var out := Vector3(from.x - 256.0, 0, from.z - 256.0)
	var r := out.length()
	out = out / r if r > 1.0 else Vector3.FORWARD
	var first := from
	if r < ROUND - 12.0 and from.y < HIGH - 6.0: # among the towers: the first free way out
		var tries := [c + out * ROUND + Vector3(0, from.y, 0), Vector3(from.x, HIGH, from.z), c + out * ROUND + Vector3(0, HIGH, 0), c + out * ROUND + Vector3(0, 30, 0), Vector3(from.x, -20, from.z)]
		for i in 12: tries.append(from + Vector3(sin(i * TAU / 12.0), 0.5, cos(i * TAU / 12.0)) * 300.0)
		first = tries[1]
		for t in tries:
			if clear(w, from, t):
				first = t
				break
	var way := [] if first == from else [first]
	if first.y >= HIGH - 6.0:
		way.append(Vector3(far.x, maxf(HIGH, minf(first.y, 330.0)), far.z))
	else:
		var a := atan2(first.x - 256.0, first.z - 256.0)
		var turn := wrapf(atan2(far.x - 256.0, far.z - 256.0) - a, -PI, PI)
		var n := maxi(1, ceili(absf(turn) / deg_to_rad(25.0)))
		for i in range(1, n + 1):
			var b := a + turn * i / n
			way.append(Vector3(256.0 + sin(b) * ROUND, lerpf(first.y, far.y, float(i) / n), 256.0 + cos(b) * ROUND))
	way.append(far)
	return way

## No blocks on the straight way, with room for the biggest ship.
static func clear(w: GlobeWorld, a: Vector3, b: Vector3) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 3.0))
	for i in n + 1: if touches(w, a.lerp(b, float(i) / n), 8.0): return false
	return true

static func touches(w: GlobeWorld, at: Vector3, r: float) -> bool:
	if at.y > 260.0 or absf(at.x - 256.0) > 262.0 + r or absf(at.z - 256.0) > 262.0 + r: return false
	var x := -r
	while x <= r:
		var z := -r
		while z <= r:
			var bx := int(floor(at.x + x))
			var bz := int(floor(at.z + z))
			if bx >= 0 and bz >= 0 and bx < 512 and bz < 512:
				w.ensure(bx >> 5, bz >> 5)
				var y := 0.5
				while y < 7.0:
					var by := int(floor(at.y + y))
					if by >= 0 and by < 256 and w.get_block(bx, by, bz) > 0: return true
					y += 3.0
			z += 2.0
		x += 2.0
	return false
