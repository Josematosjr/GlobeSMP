class_name PlaceGuard
## New places must never land on top of something players made. Each save remembers which places it has met. A place
## that is new to a save and comes near changed or claimed ground or a parked ship stays switched off in that
## world for good. Runs while the save is opened, before anything makes land.

const NEAR := 64 ## blocks kept free around the edge of a place

## Returns "" or the reason why the save can't be opened.
static func prepare(store: Store) -> String:
	var known := _list(store, "places_known")
	var off := _list(store, "places_off")
	var used := {} # planet id -> [Rect2i]
	for p in Data.planets:
		for q in Data.places.get(p.id, []):
			if not q.has("pieces") or known.has(q.id): continue
			if used.is_empty(): used = _used(store)
			known[q.id] = true
			if used[p.id].any(func(r): return _near(p, q, r)): off[q.id] = true
	store.set_meta_value("places_known", JSON.stringify(known.keys()))
	store.set_meta_value("places_off", JSON.stringify(off.keys()))
	Data.leave_out(off)
	_courses(store, used)
	return store.trouble

## The same for the courses of races: on their ground nobody may claim or build, so a course that is new to a save and
## touches the plot of anything players made is left out in that world for good. Their land stays as free as it was.
static func _courses(store: Store, used: Dictionary) -> void:
	var known := _list(store, "courses_known")
	var off := _list(store, "courses_off")
	for q in Race.all():
		if known.has(q.id): continue
		if used.is_empty(): used = _used(store)
		known[q.id] = true
		var wide: int = Data.planets[Data.planet_index[q.world]].width
		var plots := {}
		for r in used[q.world]:
			for x in [r.position.x, r.end.x - 1]: for z in [r.position.y, r.end.y - 1]: plots[Vector2i(posmod(x, wide) >> 6, z >> 6)] = true
		if Race.squares(q).keys().any(func(k): return plots.has(Vector2i(posmod(k.x * 16, wide) >> 6, k.y >> 2))): off[q.id] = true
	store.set_meta_value("courses_known", JSON.stringify(known.keys()))
	store.set_meta_value("courses_off", JSON.stringify(off.keys()))
	Race.leave_out(off)

static func _list(store: Store, key: String) -> Dictionary:
	var out := {}
	for id in JSON.parse_string(store.meta(key, "[]")): out[id] = true
	return out

static func _near(planet: Dictionary, q: Dictionary, r: Rect2i) -> bool:
	var dx := absf(Space.wrap_dx(planet, r.position.x + r.size.x * 0.5 - q.x)) - r.size.x * 0.5
	var dz := absf(r.position.y + r.size.y * 0.5 - q.z) - r.size.y * 0.5
	return Vector2(maxf(dx, 0), maxf(dz, 0)).length() < q.r + NEAR

## Every patch of ground that belongs to players by now.
static func _used(store: Store) -> Dictionary:
	var out := {}
	for p in Data.planets: out[p.id] = []
	for r in store.db.query("SELECT body, cx, cz FROM chunks"):
		if out.has(r.body): out[r.body].append(Rect2i(int(r.cx) * 32, int(r.cz) * 32, 32, 32))
	for k in store.things("claim"):
		var c: PackedStringArray = k.split(":")
		out[Data.planets[int(c[0])].id].append(Rect2i(int(c[1]) * 32, int(c[2]) * 32, 32, 32))
	var land := store.things("land") # {holder: {world id: plot numbers}}
	for o in land: for id in land[o]: if out.has(id): for k in land[o][id]: out[id].append(Rect2i(Plots.at(k), Vector2i.ONE * Plots.SIZE))
	var ships := store.things("ship")
	for k in ships:
		var d: Dictionary = ships[k]
		if int(d.b) >= 0: out[Data.planets[int(d.b)].id].append(Rect2i(int(d.pos[0]) - 8, int(d.pos[2]) - 8, 16, 16))
		elif d.has("away") and not d.away.space and out.has(d.away.near): out[d.away.near].append(Rect2i(int(d.away.pos[0]) - 8, int(d.away.pos[2]) - 8, 16, 16))
	for d in store.things("pad").values(): out[Data.planets[int(d.b)].id].append(Rect2i(int(d.pos[0]) - 9, int(d.pos[2]) - 9, 18, 18))
	return out
