class_name Places
## Ruins, towns, landmarks and wonders: which ground is protected, and what may happen there. Shared by client and
## server, so the screen says the same as the server. The records come from Data.places (see toolchain/PLACES.md).
## Every rule about land that can't be claimed is in no_claim(). A new claiming system only has to ask that.

const CELL := 512
const WONDER := 64 ## natural wonders can be huge regions: only their heart is protected
const HANDY := ["torch"] ## may be put up in a protected place, and taken away again

static var cells := {} ## body -> {cell: [places]}

static func protects(p: Dictionary) -> int:
	if p.has("protect"): return int(p.protect)
	return int(p.r) if p.has("pieces") else mini(int(p.r), WONDER) # only built places have pieces

## After Data.places_off or Data.places changed.
static func refresh() -> void: cells.clear()

static func _cells(b: int) -> Dictionary:
	if cells.has(b): return cells[b]
	var pl: Dictionary = Data.planets[b]
	var out := {}
	var nc: int = maxi(1, pl.width / CELL)
	var all: Array = Data.places.get(pl.id, [])
	# built places first: a town at the foot of a famous mountain is the town's ground
	for p in all.filter(func(q): return q.has("pieces")) + all.filter(func(q): return not q.has("pieces")):
		var r := protects(p)
		if r <= 0 or Data.places_off.has(p.id): continue
		for cz in range(floori(float(p.z - r) / CELL), floori(float(p.z + r) / CELL) + 1):
			for cx in range(floori(float(p.x - r) / CELL), floori(float(p.x + r) / CELL) + 1):
				var k := Vector2i(posmod(cx, nc), cz)
				if not out.has(k): out[k] = []
				if p not in out[k]: out[k].append(p)
	cells[b] = out
	return out

## The first protected place that touches this rectangle of blocks (at most one cell large), or {}.
static func touching(b: int, x: int, z: int, w := 1, d := 1) -> Dictionary:
	if b < 0: return {}
	var pl: Dictionary = Data.planets[b]
	if pl.kind == "station": return {}
	var all := _cells(b)
	if all.is_empty(): return {}
	var nc: int = maxi(1, pl.width / CELL)
	for cz in range(floori(float(z) / CELL), floori(float(z + d - 1) / CELL) + 1):
		for cx in range(floori(float(x) / CELL), floori(float(x + w - 1) / CELL) + 1):
			for p in all.get(Vector2i(posmod(cx, nc), cz), []):
				var dx := Space.wrap_dx(pl, float(x - p.x)) # from the centre to the near edge of the rectangle
				var nx := 0.0 if dx <= 0 and dx + w - 1 >= 0 else minf(absf(dx), absf(dx + w - 1))
				var dz := float(z - p.z)
				var nz := 0.0 if dz <= 0 and dz + d - 1 >= 0 else minf(absf(dz), absf(dz + d - 1))
				var r := protects(p)
				if nx * nx + nz * nz <= r * r: return p
	return {}

static func at(b: int, x: int, z: int) -> Dictionary: return touching(b, x, z)

## Where in Data.sites the crash site within r blocks of this spot is, or -1.
static func nearest_site(b: int, x: int, z: int, r: int) -> int:
	var pl: Dictionary = Data.planets[b]
	var s: PackedInt32Array = Data.sites.get(pl.id, PackedInt32Array())
	for i in range(0, s.size(), 2):
		if absi(z - s[i + 1]) <= r and Vector2(Space.wrap_dx(pl, x - s[i]), z - s[i + 1]).length() <= r: return i
	return -1
static func near_site(b: int, x: int, z: int, r: int) -> bool: return nearest_site(b, x, z, r) >= 0

const POCKET := 8000 ## a hole or closed cave has at most this many blocks of floor; the largest found so far has 3379

## In a hole or closed cave of a place where nobody may dig: the way out is offered here.
static func stuck(w: GlobeWorld, b: int, pos: Array) -> bool:
	return not at(b, int(floor(pos[0])), int(floor(pos[2]))).is_empty() and w.pocket(pos[0], pos[1], pos[2], POCKET) > 0

## Why the plot around this spot can never belong to anyone, or "" when it can.
static func no_claim(b: int, x: int, z: int) -> String:
	if Data.planets[b].kind == "station": return "%s belongs to everyone." % Data.planets[b].name
	var far := int(Data.rules.no_claim_distance_from_crash_site)
	if near_site(b, x, z, far): return "Too close to a crash site. Land can be claimed from %d blocks away." % far
	var size := int(Data.rules.claim_size)
	var p := touching(b, floori(float(x) / size) * size, floori(float(z) / size) * size, size, size)
	return "" if p.is_empty() else "%s belongs to everyone. Claim land beside it." % p.name

## The block id a player or admin put here, or -1 while the spot is as the land was made.
static func placed(w: GlobeWorld, x: int, y: int, z: int) -> int:
	var e := w.get_edits(x >> 5, z >> 5, false)
	var i := (x & 31) + (z & 31) * 32 + y * 1024
	for k in range(0, e.size(), 2): if e[k] == i: return e[k + 1]
	return -1

## May a visitor break this block of a protected place? Only the torches visitors brought.
static func may_take(w: GlobeWorld, x: int, y: int, z: int) -> bool:
	return Data.blocks[maxi(0, w.get_block(x, y, z))].id in HANDY and placed(w, x, y, z) >= 0
