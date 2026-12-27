class_name FortGround
extends RefCounted
## The ground of a siege: a round piece of land around a war banner, read block by block, looked over for a way in, and
## put on a stage as an island in space. The real land is only read. Works in small steps, so nobody notices.
## Places are those of the stage: the banner stands in (0, 1, 0). Numbers: fort.gd.

const R := Fort.R
const UP := Fort.UP
const DOWN := Fort.DOWN
const W := R * 2 + 1
const H := UP + DOWN + 1
const LAYER := W * W
const FREE := 0
const SOLID := 1
const WET := 2
const LADDER := 3
const FENCE := 4
const SIDES := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]

static var _kind := PackedByteArray() ## block -> one of the above
static var _full := PackedByteArray() ## block -> 1: nobody sees through it
static var _open := PackedInt32Array() ## block -> how it stands in a siege: doors and barriers are open

var ids := PackedInt32Array()
var kind := PackedByteArray()
var far := PackedInt32Array() ## steps to the banner, -1: nobody can walk there from the outside
var next := PackedInt32Array() ## the next cell on the way to the banner
var way: Array[Vector3i] = [] ## from the landing to the banner
var landing := Vector3i.ZERO ## where the attackers come ashore
var out := Vector2i.ZERO ## from there to the outside, along one axis
var made := {} ## cell -> block: what was dug or bridged because there was no way in
var gap := {} ## cell -> block (0: gone): what the guns of the attackers break down later
var gap_at := Vector3i.ZERO
var source: Callable ## (x, y, z) -> block, as the land has it
var world: GlobeWorld ## or straight from here, which is faster
var at := Vector3i.ZERO ## of the banner in it
var may: Callable ## (x, z) of the world -> may this piece of land be shown?
var phase := 0
var _try := 0 ## directions looked at for the guns
var _best := 0.0
var _hit := false ## they have fired
var _i := 0
var _row := -R ## of the island, while it is put up
var _queue := PackedInt32Array()
var _allowed := {}
var _top := PackedInt32Array() ## of each column: the highest cell with anything in it, or -99

func _init() -> void:
	_words()
	ids.resize(LAYER * H)
	kind.resize(LAYER * H)
	far.resize(LAYER * H)
	far.fill(-1)
	next.resize(LAYER * H)
	next.fill(-1)
	_top.resize(LAYER)
	_top.fill(-99)

static func _words() -> void:
	if not _kind.is_empty(): return
	for b in Data.blocks:
		var k := FREE
		if b.shape == "liquid": k = WET
		elif b.get("climb", false): k = LADDER
		elif b.get("solid", true) and b.shape != "air" and not b.get("pass", false): k = FENCE if b.get("tall", false) else SOLID
		var to: int = b.num
		if b.get("of", "") != "" and b.get("lit", 1) == 0 and (b.get("use", "") == "door" or b.of in ["energy_barrier", "auto_turret"]):
			to = Data.turned(Data.bid(b.of), b.get("turn", 0), Pieces.state(b.get("cell", 0), 1, b.get("flipped", 0)))
			if b.of == "energy_barrier": k = FREE
		_kind.append(k)
		_full.append(int(b.shape == "cube" and b.get("solid", true) and not b.get("transparent", false) and b.get("pattern", "") != "leaves"))
		_open.append(to)

static func cell(x: int, y: int, z: int) -> int: return (y + DOWN) * LAYER + (z + R) * W + x + R
static func place(i: int) -> Vector3i: return Vector3i(i % W - R, i / LAYER - DOWN, i / W % W - R)
static func within(x: int, z: int) -> bool: return x * x + z * z <= R * R
func inside(x: int, y: int, z: int) -> bool: return y >= -DOWN and y <= UP and within(x, z)
func block(x: int, y: int, z: int) -> int: return ids[cell(x, y, z)] if inside(x, y, z) else 0
func set_block(x: int, y: int, z: int, id: int) -> void:
	if not inside(x, y, z): return
	var i := cell(x, y, z)
	ids[i] = id
	kind[i] = _kind[id]

# ------------------------------------------------------------------ in steps
## Goes on for about so many microseconds. True when everything is known.
func work(budget: int) -> bool:
	var end := Time.get_ticks_usec() + budget
	while phase < 3 and Time.get_ticks_usec() < end:
		match phase:
			0: if _read(): _begin()
			1: if _walk(end): phase = 2
			2:
				if out == Vector2i.ZERO: _plan() # which may look over it once more; later see open()
				elif _try < 24 and made.is_empty() and not _hit: _aim()
				else: phase = 3
	return phase >= 3

## One column.
func _read() -> bool:
	if _i >= LAYER: return true
	var x := _i % W - R
	var z := _i / W - R
	_i += 1
	if not within(x, z): return false
	if source.is_valid():
		for y in range(-DOWN, UP + 1): _put(x, y, z, source.call(x, y, z))
		return false
	var wx := at.x + x
	var wz := at.z + z
	var q := Vector2i(wx >> 5, wz >> 5)
	if not _allowed.has(q):
		_allowed[q] = may.call(wx, wz)
		if _allowed[q] and not world.is_loaded(wx, wz): world.ensure(q.x, q.y)
	if not _allowed[q]: return false
	for y in range(-DOWN, UP + 1):
		var wy := at.y - 1 + y
		if wy > 0 and wy < 255: _put(x, y, z, world.get_block(wx, wy, wz))
	return false

func _put(x: int, y: int, z: int, id: int) -> void:
	if id <= 0: return
	var i := cell(x, y, z)
	ids[i] = _open[id]
	kind[i] = _kind[id]
	_top[(z + R) * W + x + R] = y

func _begin() -> void:
	phase = 1
	_i = 0
	if kind[cell(0, 0, 0)] != SOLID: set_block(0, 0, 0, Data.bid("stone"))
	for y in [1, 2, 3]: if kind[cell(0, y, 0)] == SOLID: set_block(0, y, 0, 0) # the banner itself, the siege has its own
	far[cell(0, 1, 0)] = 0
	_queue = PackedInt32Array([cell(0, 1, 0)])

## Can somebody be here: on their feet, on a ladder or swimming?
func stands(i: int) -> bool:
	var k := kind[i]
	if k == SOLID or k == FENCE or i + LAYER >= kind.size() or i < LAYER: return false
	var up := kind[i + LAYER]
	if up == SOLID or up == FENCE: return false
	return k == LADDER or kind[i - LAYER] == SOLID or k == WET and up != WET
func _empty(i: int) -> bool: return i >= kind.size() or kind[i] != SOLID and kind[i] != FENCE

## From the banner outwards, always one step back from where one could have come. The first cell near the edge is where the
## shortest way in begins.
func _walk(end: int) -> bool:
	while _i < _queue.size():
		if _i % 32 == 0 and Time.get_ticks_usec() >= end: return false
		var q := _queue[_i]
		_i += 1
		var p := place(q)
		if landing == Vector3i.ZERO and p.x * p.x + p.z * p.z >= (R - 3) * (R - 3): landing = p
		for s: Vector2i in SIDES:
			if not within(p.x + s.x, p.z + s.y): continue
			var c := q + s.x + s.y * W
			for dy: int in range(-1, 4):
				var o := c + dy * LAYER
				if o < 0 or o >= far.size() or far[o] >= 0 or not stands(o): continue
				if dy < 0 and not _empty(o + 2 * LAYER): continue
				var free := true
				for k in range(1, dy + 1): if not _empty(q + (k + 1) * LAYER): free = false
				if free: _reach(o, q)
		for o in [q - LAYER, q + LAYER]: # up and down a ladder
			if o >= LAYER and o + LAYER < far.size() and far[o] < 0 and (kind[o] == LADDER or kind[q] == LADDER and o > q) and _empty(o) and _empty(o + LAYER): _reach(o, q)
	return true

func _reach(o: int, q: int) -> void:
	far[o] = far[q] + 1
	next[o] = q
	_queue.append(o)

# ------------------------------------------------------------------ the way in
func _plan() -> void:
	if landing == Vector3i.ZERO: # walled in on all sides: the besiegers have found the thinnest place
		var best := {}
		for i in 16:
			var r := road(TAU * i / 16.0)
			if best.is_empty() or r.cost < best.cost: best = r
		made = best.put
		for c in made: set_block(c.x, c.y, c.z, made[c])
		way = best.cells
		way.reverse()
		landing = way[0]
		look_again()
		return
	var i := cell(landing.x, landing.y, landing.z)
	if far[i] >= 0: way.clear()
	else: for k in way.size(): # (the straight one leads there in any case)
		var o := cell(way[k].x, way[k].y, way[k].z)
		far[o] = way.size() - 1 - k
		if k + 1 < way.size(): next[o] = cell(way[k + 1].x, way[k + 1].y, way[k + 1].z)
	while way.is_empty() or i >= 0 and way[-1] != Vector3i(0, 1, 0):
		way.append(place(i))
		i = next[i]
	if kind[cell(landing.x, landing.y, landing.z)] == WET: landing.y += 1
	way[0] = landing
	out = Vector2i(signi(landing.x), 0) if absi(landing.x) >= absi(landing.z) else Vector2i(0, signi(landing.z))

## Where would a hole help most? One direction after the other.
func _aim() -> void:
	var r := breach(TAU * _try / 24.0)
	_try += 1
	if r.gain - r.cost * 0.25 <= _best: return
	_best = r.gain - r.cost * 0.25
	gap = r.put
	gap_at = r.first

## Straight from the banner to the edge, two wide: through what is in the way, on planks where there is nothing.
## {cells, put: {cell: block}, cost: blocks to break, built: planks, first: the outermost block that goes}
func road(a: float) -> Dictionary:
	var plank := Data.bid("spruce_planks")
	var o := {"cells": [Vector3i(0, 1, 0)] as Array[Vector3i], "put": {}, "cost": 0, "built": 0, "first": Vector3i.ZERO}
	var x := 0
	var z := 0
	var y := 1
	var go := Vector2(sin(a), cos(a))
	var side := Vector2i(0, 1) if absf(go.x) > absf(go.y) else Vector2i(1, 0)
	var done := Vector2.ZERO
	while x * x + z * z < (R - 3) * (R - 3):
		var in_ := Vector2i(x, z)
		if absf(go.x) * (done.y + 0.5) >= absf(go.y) * (done.x + 0.5):
			x += signi(int(signf(go.x)))
			done.x += 1
		else:
			z += signi(int(signf(go.y)))
			done.y += 1
		var had := -99
		for t: int in [y, y - 1, y + 1, y + 2, y + 3]: # outwards; whoever comes in climbs one at most and may drop three
			if t <= -DOWN or t >= UP - 2 or not stands(cell(x, t, z)): continue
			var free := t >= y or _empty(cell(x, y + 1, z))
			for k in range(y + 2, t + 2): if not _empty(cell(in_.x, k, in_.y)) and o.put.get(Vector3i(in_.x, k, in_.y), 1) != 0: free = false
			if not free: continue
			had = t
			break
		if had > -99:
			y = had
			o.cells.append(Vector3i(x, y, z))
			continue
		var deep := 0
		for t in range(y, mini(UP, y + 12)): deep += int(not _empty(cell(x, t, z)))
		if _empty(cell(x, y, z)) and _empty(cell(x, y - 1, z)) and y > 2 - DOWN: y -= 1 # nothing under it: down, step by step
		elif deep > 5 and y < UP - 3: y += 1
		for q in [Vector2i(x, z), Vector2i(x, z) + side]:
			if not within(q.x, q.y): continue
			for t in range(y, mini(UP, y + 3)):
				if _empty(cell(q.x, t, q.y)): continue
				o.put[Vector3i(q.x, t, q.y)] = 0
				o.cost += 1
				o.first = Vector3i(q.x, t, q.y)
			if kind[cell(q.x, y - 1, q.y)] != SOLID:
				o.put[Vector3i(q.x, y - 1, q.y)] = plank
				o.built += 1
		o.cells.append(Vector3i(x, y, z))
	return o

## From the edge straight to the middle, until there is a hole in something that saves many steps.
## {put: {cell: block, 0 for gone}, cost: blocks that go, gain: steps saved (0: nothing to be had here), first: where it is}
func breach(a: float) -> Dictionary:
	var o := {"put": {}, "cost": 0, "gain": 0, "first": Vector3i.ZERO}
	var rubble := Data.bid("cobblestone")
	var go := Vector2(sin(a), cos(a))
	var side := Vector2i(0, 1) if absf(go.x) > absf(go.y) else Vector2i(1, 0)
	var y := -99
	var was := 0
	for n in R - 9: # rings from the outside
		var x := roundi(go.x * (R - 4 - n))
		var z := roundi(go.y * (R - 4 - n))
		if y == -99:
			y = floor_at(x, landing.y, z)
			if y == -99 or far[cell(x, y, z)] < 0: return o
			was = far[cell(x, y, z)]
			continue
		var on := -99
		for t: int in [y, y + 1, y - 1, y - 2, y - 3]: if t > -DOWN and stands(cell(x, t, z)) and far[cell(x, t, z)] >= 0:
			on = t
			break
		if on > -99:
			y = on
			var now := far[cell(x, y, z)]
			if o.cost and was - now >= 8:
				o.gain = was - now
				return o
			if not o.cost: was = now
			continue
		for q: Vector2i in [Vector2i(x, z), Vector2i(x, z) + side, Vector2i(x, z) - side]:
			for t in range(y, mini(UP, y + 4 - absi(q.x - x) - absi(q.y - z))):
				if _empty(cell(q.x, t, q.y)): continue
				if not o.cost: o.first = Vector3i(q.x, t + 1, q.y)
				o.put[Vector3i(q.x, t, q.y)] = 0
				o.cost += 1
			if kind[cell(q.x, y - 1, q.y)] != SOLID: o.put[Vector3i(q.x, y - 1, q.y)] = rubble
		if o.cost > 80: break
	return o

## Cells one can walk to, so many steps from the banner: where defenders come back and guards stand.
func around(least: int, most: int) -> Array[Vector3i]:
	var l: Array[Vector3i] = []
	for i in _queue: if far[i] >= least and far[i] <= most and kind[i] == FREE and kind[i - LAYER] == SOLID: l.append(place(i))
	if l.is_empty(): for c in way: if c.length() < most: l.append(c)
	return l

## The floor in this column that is closest to y, or -99.
func floor_at(x: int, y: int, z: int) -> int:
	for t in H: for q in [y + t, y - t]: if inside(x, q, z) and q < UP and stands(cell(x, q, z)): return q
	return -99

## The guns have hit: the wall opens. work() then finds the new ways. Returns what changes on the stage: [[x, y, z, block]].
func open() -> Array:
	var l := []
	_hit = true
	for c: Vector3i in gap: set_block(c.x, c.y, c.z, gap[c])
	var told := {}
	for c: Vector3i in gap: for n in [Vector3i.ZERO, Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]: # what was hidden in the wall is seen now
		var q: Vector3i = c + n
		if told.has(q) or not inside(q.x, q.y, q.z): continue
		told[q] = true
		l.append([q.x, q.y, q.z, block(q.x, q.y, q.z)])
	look_again()
	return l

## The land has changed: which ways lead to the banner now?
func look_again() -> void:
	far.fill(-1)
	next.fill(-1)
	_begin()

## For one that walks by itself: the next place on its way to the banner, [] when it is within `close` steps of it or lost.
func ahead(p: Vector3, close: int) -> Array:
	var x := floori(p.x)
	var z := floori(p.z)
	var y := floori(p.y + 0.2)
	for t: int in [y, y - 1, y + 1, y - 2, y + 2]:
		if not inside(x, t, z): continue
		var i := cell(x, t, z)
		if far[i] < 0: continue
		if far[i] <= close or next[i] < 0: return []
		var q := place(next[i])
		return [q.x + 0.5, float(q.y), q.z + 0.5]
	var on := Vector2(p.x - 0.5, p.z - 0.5)
	if on.length() < R - 5: return []
	var side := on.x if out.x == 0 else on.y # on the gangway or the deck: first to its middle, then along
	var mid := float(landing.x if out.x == 0 else landing.z)
	var to := Vector2(landing.x, landing.z) if absf(side - mid) < 0.4 else (Vector2(mid, on.y) if out.x == 0 else Vector2(on.x, mid))
	return [to.x + 0.5, float(landing.y), to.y + 0.5]

func top(x: int, z: int) -> int: return maxi(-DOWN, _top[(z + R) * W + x + R]) if within(x, z) else -DOWN ## the highest block of a column

# ------------------------------------------------------------------ the island
## Only what can be seen goes onto the stage, on a root of rock that thins out below.
func build(st: Stage) -> void: while not raise(st, 1000000): pass
## The same bit by bit, about so many microseconds at a time. True when it stands.
func raise(st: Stage, budget: int) -> bool:
	var end := Time.get_ticks_usec() + budget
	while _row <= R and Time.get_ticks_usec() < end:
		_rise(st, _row)
		_row += 1
	return _row > R

func _rise(st: Stage, z: int) -> void:
	var stone := Data.bid("stone")
	var near := [1, -1, W, -W, LAYER, -LAYER]
	for x in range(-R, R + 1):
		if not within(x, z): continue
		var top := _top[(z + R) * W + x + R]
		if top < -DOWN: continue
		var r2 := x * x + z * z
		var rim := r2 > (R - 1) * (R - 1) - R
		for y in range(-DOWN, top + 1):
			var i := cell(x, y, z)
			var id := ids[i]
			if id == 0: continue
			if rim and kind[i] == WET: id = stone # keeps the water in
			var seen := rim or y == UP
			if not seen: for n in near: if i + n < 0 or i + n < LAYER and n == -LAYER or i + n >= ids.size() or not _full[ids[i + n]]:
				seen = n != -LAYER or y > -DOWN
				if seen: break
			if seen: st.put(x, y, z, id)
		var deep := _deep(x, z)
		var below := ids[cell(x, -DOWN, z)]
		if below == 0 or not _full[below]: below = stone
		for y in range(1, deep + 1):
			if y < deep and y > 1 and not SIDES.any(func(s): return _deep(x + s.x, z + s.y) < y): continue
			st.put(x, -DOWN - y, z, below if hash(Vector3i(x, y, z)) % 5 else stone)
	for c in made: if c.z == z: st.put(c.x, c.y, c.z, made[c])

static func _deep(x: int, z: int) -> int:
	var k := 1.0 - sqrt(x * x + z * z) / R
	return 0 if k < 0.0 else 1 + int(17.0 * pow(k, 0.75) + (hash(Vector2i(x >> 1, z >> 1)) % 5) * minf(1.0, k * 3.0))
