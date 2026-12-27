class_name Ships
## Sizes of every craft, used by the server (is there room to land?) and the game (camera, seats, effects).
## The origin is on the ground between the landing gear, the nose points to -Z.

const SPEC := {
	"ship_wren": {"half": 4.7, "long": 5.2, "high": 3.3, "eye": Vector3(0, 2.02, -1.15), "cam": 13.5, "class": "Interceptor"},
	"ship_heron": {"half": 6.6, "long": 7.2, "high": 4.9, "eye": Vector3(0, 2.6, -3.1), "cam": 19.0, "class": "Explorer"},
	"ship_pelican": {"half": 7.6, "long": 9.6, "high": 6.4, "eye": Vector3(0, 3.75, -4.3), "cam": 25.0, "class": "Hauler"},
	"taxi_cab": {"half": 4.4, "long": 6.0, "high": 4.3, "eye": Vector3(0, 2.3, -2.7), "cam": 16.0, "class": "Taxi"},
	"taxi_liner": {"half": 5.6, "long": 8.6, "high": 5.2, "eye": Vector3(0, 2.8, -5.0), "cam": 22.0, "class": "Taxi"},
	"post_courier": {"half": 4.2, "long": 6.0, "high": 4.3, "eye": Vector3(0, 2.3, -2.7), "cam": 16.0, "class": "Courier"},
	"post_freighter": {"half": 5.6, "long": 8.6, "high": 5.2, "eye": Vector3(0, 2.8, -5.0), "cam": 22.0, "class": "Freighter"},
	"medic_ambulance": {"half": 4.4, "long": 6.0, "high": 4.3, "eye": Vector3(0, 2.3, -2.7), "cam": 16.0, "class": "Ambulance"},
	"repair_tug": {"half": 4.4, "long": 6.0, "high": 4.8, "eye": Vector3(0, 2.3, -2.7), "cam": 17.0, "class": "Tug"},
	"survey_scout": {"half": 4.8, "long": 6.0, "high": 4.6, "eye": Vector3(0, 2.3, -2.7), "cam": 16.0, "class": "Scout"},
	"rover": {"half": 1.75, "long": 2.7, "high": 3.4, "eye": Vector3(0, 2.02, -0.55), "cam": 8.5, "class": "Rover"},
	"hovercraft": {"half": 1.6, "long": 2.6, "high": 2.1, "eye": Vector3(0, 1.5, -0.35), "cam": 8.0, "class": "Hovercraft"},
	"otter": {"half": 1.9, "long": 3.7, "high": 3.0, "eye": Vector3(0, 1.62, -1.75), "cam": 9.5, "class": "Submarine"},
	"gull": {"half": 1.4, "long": 4.0, "high": 2.5, "eye": Vector3(0, 1.86, 0.3), "cam": 10.5, "class": "Boat"},
}

static func spec(item: String) -> Dictionary: return SPEC.get(item, SPEC.ship_wren)
static func is_ship(item: String) -> bool: return Data.item(item).get("vehicle", {}).get("kind", "") == "ship"
## Radius of the circle that holds the craft whichever way it faces.
static func radius(item: String) -> float:
	var s := spec(item)
	return maxf(s.half, s.long) + 0.6

# ------------------------------------------------------------------ room for a craft
## First free height at a column: on top of the highest solid block, or on the water. -1 when it isn't loaded.
## from: the height of the craft. Only on worlds of floating islands it matters: there it is the ground below that, or just above.
static func floor_at(w: GlobeWorld, pl: Dictionary, x: int, z: int, from := 999.0) -> float:
	var isles: bool = pl.get("floating", false)
	var t := w.floor_y(x, int(from) + 12, z) if isles and from < 240.0 else w.top_y(x, z)
	if t < 0 or t == 0 and pl.get("kind", "") == "belt": return -1.0 # nothing below, between the rocks of a belt
	if not isles and not pl.get("liquid"): return t + 1.0
	if t < 254 and Data.watery(w.get_block(x, t + 1, z)): # a sea, or a lake in the hills
		var y := maxi(t + 1, 0 if isles else int(Space.SEA))
		while y < 254 and Data.watery(w.get_block(x, y + 1, z)): y += 1
		return y + 0.9
	return t + 1.0 if isles else maxf(t + 1.0, Space.SEA + 0.9)

## True when nothing solid touches the hull standing at a point, between two heights above its feet.
static func clear(w: GlobeWorld, x: float, y: float, z: float, yaw: float, item: String, lo: float, hi: float) -> bool:
	var s := spec(item)
	var turn := Basis(Vector3.UP, yaw)
	var ox := int(floor(x))
	var oz := int(floor(z))
	var a: float = -s.long
	var most := pow(radius(item) - 0.6, 2.0)
	while a <= s.long:
		var r: float = -s.half - 0.8
		while r <= s.half - 0.8:
			r += 0.8
			if r * r + a * a > most: continue # no hull reaches the corners of its box
			var d := turn * Vector3(r, 0, a)
			if w.overlaps(ox, oz, Vector3(x - ox + d.x, y + lo, z - oz + d.z), 0.45, hi - lo): return false
		a += 0.8
	return true

## Open sky above a craft on the ground, so it can go straight up.
static func open_above(w: GlobeWorld, pos: Array, yaw: float, item: String) -> bool:
	return clear(w, pos[0], pos[1], pos[2], yaw, item, 1.4, 256.0 - pos[1]) if pos[1] < 254 else true

## Level ground near a point where a craft fits whichever way it faces. Avoids buildings, water when there is land,
## crash sites and the circles in taken ([x, z, radius]). A landing platform somebody built counts as ground
## when it is about as high as `level`. Returns [x, y, z], or [] when there is none.
static func find_spot(w: GlobeWorld, pl: Dictionary, x: float, z: float, item: String, rmin: float, rmax: float, first := 0.0, taken := [], level := -99.0, from := 999.0) -> Array:
	var r := radius(item)
	var near := []
	for q in taken: if Vector2(Space.wrap_dx(pl, q[0] - x), q[1] - z).length() < rmax + r + q[2]: near.append(q)
	var s: PackedInt32Array = Data.sites.get(pl.id, PackedInt32Array())
	for i in range(0, s.size(), 2):
		if absf(Space.wrap_dx(pl, s[i] - x)) < 80 and absf(s[i + 1] - z) < 80: near.append([s[i], s[i + 1], 4.0])
	var tries := []
	var d := rmin
	while d <= rmax:
		var n := maxi(1, int(ceil(TAU * d / 5.0)))
		for i in n:
			var a := first + TAU * float((i + 1) / 2) / n * (1.0 if i % 2 else -1.0)
			tries.append(Vector2(x + sin(a) * -d, z + cos(a) * -d))
		d += 3.0
	for step in [[1.0, false], [2.0, false], [1.0, true]]: # how uneven, water allowed
		for t: Vector2 in tries:
			var y := _spot(w, pl, floorf(t.x) + 0.5, floorf(t.y) + 0.5, r, step[0], step[1], near, level, from)
			if y > 0: return [fposmod(floorf(t.x) + 0.5, pl.width), y, floorf(t.y) + 0.5]
	return []

static func _tree(id: int) -> bool:
	return id > 0 and (Data.blocks[id].id.ends_with("_leaves") or Data.blocks[id].id.ends_with("_log"))

static func _spot(w: GlobeWorld, pl: Dictionary, x: float, z: float, r: float, uneven: float, wet: bool, near: Array, level: float, from: float) -> float:
	if z < r + 2 or z > pl.depth - r - 2: return -1.0
	for q in near: if Vector2(Space.wrap_dx(pl, q[0] - x), q[1] - z).length() < r + q[2]: return -1.0
	var lo := 1e9
	var hi := -1.0
	var n := int(ceil(r + 0.5))
	for ring in [[Vector2i.ZERO, Vector2i(n - 1, 0), Vector2i(1 - n, 0), Vector2i(0, n - 1), Vector2i(0, 1 - n)], null]: # a few points first, most places fail there
		for i in (ring.size() if ring else (n * 2 + 1) * (n * 2 + 1)):
			var o: Vector2i = ring[i] if ring else Vector2i(i % (n * 2 + 1) - n, i / (n * 2 + 1) - n)
			if Vector2(maxf(absf(o.x) - 0.5, 0), maxf(absf(o.y) - 0.5, 0)).length() > r: continue # every block the circle touches
			var cx := int(floor(x)) + o.x
			var cz := int(floor(z)) + o.y
			var h := floor_at(w, pl, cx, cz, from)
			if h < 0 or Space.sunk(pl, h) != Space.sunk(pl, from): return -1.0 # never through the clouds
			if Space.sunk(pl, h) and w.top_y(cx, cz) > 78: return -1.0 # and never under an island, it could not go straight up again
			if pl.kind != "belt" and h > w.height_at(cx, cz, from) + 3.0 and (h > Space.SEA + 1 or pl.get("floating", false)) and (absf(h - level) > 3.0 or _tree(w.get_block(cx, int(h) - 1, cz))): return -1.0 # a roof or a tree
			if not wet and (pl.get("liquid") and h < Space.SEA + 0.95 or h - floorf(h) > 0.5): return -1.0
			lo = minf(lo, h)
			hi = maxf(hi, h)
			if hi - lo > uneven: return -1.0
	return hi
