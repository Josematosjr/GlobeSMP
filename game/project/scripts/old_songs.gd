class_name OldSongs
extends RefCounted
## Song stones: a column with eight rings that stands in ruins and in the finest places under the ground, and hums four notes.
## The rings are the eight heights of an instrument (tunes.gd). Whoever plays the four notes back opens it. Every forgotten
## people has one song, so have the places that nobody built, one for each world. Where a stone stands is worked out from the
## land when somebody comes near: nothing is built into it, and nobody can break it.
## Server: server/part_songs.gd. Players: client/part_songs.gd. Shape: client/song_art.gd.

const PLACES := {"arches": "", "tower": "", "home": "", "hall": "", "mine": "", "city": "", "ring": "the stone rings", "garden": "the sunken gardens", "pool": "the still lakes"} ## kinds of hidden places that have one
const NOTES := 4
const HOLD := 0.5 ## seconds a height has to be held until it counts, so nobody trips over the ones on the way
const WRONG := 1.1 ## and until a wrong one does
const REACH := 10.0 ## blocks from which a stone listens
const COLORS := {"earth": "#ffc65a", "oruna": "#ff8fd0", "luna": "#a8d4ff", "ashka": "#ff8a4a", "mirel": "#7ff0e0"}

static var _all := {}

## The song that belongs to this hidden place, "" for none. An id is in saves.
static func of(world: String, kind: String, people: String) -> String:
	if not PLACES.has(kind): return ""
	return people if people != "" else "%s:%s" % [world, kind]

## Every song there is: id -> {"name", "world", "notes"}.
static func all() -> Dictionary:
	if _all.is_empty():
		for pl in Data.planets: for k in pl.get("hidden", []):
			var id := of(pl.id, k.kind, k.get("people", ""))
			if id != "" and not _all.has(id): _all[id] = {"name": "Song of %s" % ("the " + id.trim_prefix("The ") if k.get("people", "") != "" else PLACES[k.kind]), "world": pl.id, "notes": []}
		var had := []
		for id in _all:
			var i := 0
			while _all[id].notes.is_empty() or _all[id].notes in had:
				_all[id].notes = _compose(id, i)
				i += 1
			had.append(_all[id].notes)
	return _all

## Its four heights, 0 low to 7 high. Neighbours are never close together, and none goes back and forth.
static func phrase(id: String) -> Array: return all()[id].notes
static func _compose(id: String, again: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash() + again
	var out := [rng.randi_range(1, 6)]
	while out.size() < NOTES:
		var n := rng.randi_range(0, Tunes.LEVELS - 1)
		if absi(n - out[-1]) in [2, 3, 4] and (out.size() < 2 or n != out[-2]): out.append(n)
	return out

## Half tones from the middle C.
static func semi(level: int) -> int: return Tunes.semi(Tunes.FIVE[level % 5] + 7 * (level / 5))

## Open floor in this hidden place, three blocks high, where one can walk around the stone and away from it: [x, y, z], or [].
## The land has to be loaded there.
static func spot(w: GlobeWorld, h: Dictionary) -> Array:
	var best := []
	var least := 1e9
	var shut := 0
	var turn := float(posmod(hash(h.key), 628)) / 100.0
	for i in range(6, 150):
		var r := 0.95 * sqrt(i)
		if r > float(h.r): break
		var x := floori(h.x + 0.5 + cos(turn + i * 2.4) * r)
		var z := floori(h.z + 0.5 + sin(turn + i * 2.4) * r)
		if not w.is_loaded(x, z): continue
		for d in [0, 1, -1, 2, -2, 3, -3, 4, 5, 6]:
			var far := absf(d) * 3.0 + r
			if far >= least: break
			var y: int = h.y + d
			if y < 3 or not _free(w, x, y, z): continue
			if w.pocket(x + 0.5, y, z + 0.5, 2500) != 0: # a closed corner
				shut += 1
				if shut > 5: return best
				continue
			least = far
			best = [x + 0.5, float(y), z + 0.5]
	return best

static func _free(w: GlobeWorld, x: int, y: int, z: int) -> bool:
	if not _firm(w, x, y - 1, z) or not _air(w, x, y + 2, z): return false
	for dz in [0, 1, -1]: for dx in [0, 1, -1]: if not _air(w, x + dx, y, z + dz) or not _air(w, x + dx, y + 1, z + dz): return false
	for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]: if not _firm(w, x + q[0], y - 1, z + q[1]): return false
	return true
static func _firm(w: GlobeWorld, x: int, y: int, z: int) -> bool:
	var id := w.get_block(x, y, z)
	return id > 0 and Data.blocks[id].solid and Data.blocks[id].get("shape", "cube") == "cube"
static func _air(w: GlobeWorld, x: int, y: int, z: int) -> bool:
	var id := w.get_block(x, y, z)
	return id == 0 or (id > 0 and not Data.blocks[id].solid and Data.blocks[id].get("shape", "cube") != "liquid")
