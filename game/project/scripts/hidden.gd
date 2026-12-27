class_name Hidden
## Hidden places: natural ones that stand on no map until somebody finds them. Where they are and what they look like is
## worked out by the land itself (native/src/secrets.h) from the lists in planets.json ("hidden"). This puts names to them.
## They belong to nobody: people may build and claim there. Only the loot chest in them can't be taken away.

const ROOM := 14 ## this far around it, a player has found it

## Every hidden place within r blocks: {key, kind, title, text, x, y, z, r}. Same names on every server and client.
static func near(b: int, w: GlobeWorld, x: int, z: int, r: int) -> Array:
	var pl: Dictionary = Data.planets[b]
	var kinds: Array = pl.get("hidden", [])
	if kinds.is_empty() or not w.has_method("hidden_near"): return []
	var a: PackedInt32Array = w.hidden_near(x, z, r)
	var out := []
	for i in range(0, a.size(), 5): 
		var h := about("hidden:%s:%d:%d:%d" % [pl.id, a[i], a[i + 1], a[i + 3]])
		h.merge({"y": a[i + 2], "r": a[i + 4]})
		out.append(h)
	return out

## The one this player stands in or before, or {}. Flying past above does not count, nor walking over a hall unaware.
static func found(b: int, w: GlobeWorld, pos: Array) -> Dictionary:
	var pl: Dictionary = Data.planets[b]
	for h in near(b, w, int(floor(pos[0])), int(floor(pos[2])), 64):
		var far := Vector2(Space.wrap_dx(pl, pos[0] - h.x), pos[2] - h.z).length()
		var up: float = pos[1] - h.y
		match h.kind:
			"garden", "heart", "mine", "pool", "city": if far < h.r and up < h.r and up > -h.r: return h # it has to be entered
			"sink": if far < h.r + 4 and up < 6: return h
			_: if far < h.r + ROOM and up < 70 and up > -12: return h
	return {}

## The hidden place whose ground this is, or {}: for a chest, wherever in the building it stands.
static func around(b: int, w: GlobeWorld, x: int, z: int) -> Dictionary:
	var best := {}
	var least := 41.0 # side caves and galleries reach further than the place itself
	for h in near(b, w, x, z, 64):
		var far := maxf(absf(Space.wrap_dx(Data.planets[b], x - h.x)), absf(z - h.z))
		if far < least:
			least = far
			best = h
	return best

## The keepsake of the people who built it, "" for a place that nobody built. Items: design/tools/relics.py.
static func relic(h: Dictionary) -> String: return "" if h.is_empty() else relics().get(h.people, "")

static var _relics := {} ## people -> item
static func relics() -> Dictionary:
	if _relics.is_empty(): for i in Data.items.values(): if i.has("relic"): _relics[i.relic] = i.id
	return _relics

## Name and place from the key alone, for maps and lists of what somebody found: {key, kind, title, text, x, z}, or {}.
## The number in the key counts the world's list, so new entries go at the end of a list in design/tools/hidden.py.
static func about(key: String) -> Dictionary:
	var a := key.split(":")
	if a.size() != 5 or a[0] != "hidden" or not Data.planet_index.has(a[1]): return {}
	var pl: Dictionary = Data.planets[Data.planet_index[a[1]]]
	var k: Dictionary = pl.hidden[clampi(int(a[2]), 0, pl.hidden.size() - 1)]
	var q := absi(hash(a[3] + ":" + a[4]))
	var words: Array = pl.hidden_words
	var name_: String = k.names[(q >> 10) % k.names.size()]
	if "%s" in name_: name_ = name_ % words[q % words.size()]
	return {"key": key, "kind": k.kind, "title": name_, "people": k.get("people", ""), "text": k.say[(q >> 14) % k.say.size()], "x": int(a[3]), "z": int(a[4])}
