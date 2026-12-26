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
	if r < 184.0 or r > 198.0 or pos[1] < 106.0 or pos[1] > 116.0: return false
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
