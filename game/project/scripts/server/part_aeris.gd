extends ServerPart
## Storms that do something, on every world with weather: stormglass under the open sky draws the lightning and is charged by
## it. Below the clouds of Aeris it also strikes near people, after a warning that is long enough to step aside.

const DRAW := 40 ## blocks: stormglass this near takes the lightning
const EVERY := [9.0, 20.0] ## seconds between two bolts around one player in a storm
const WARN := 1.7
const WIDE := 3.4 ## blocks
const HIT := 7.0

var _glass := PackedByteArray()
var _empty := -1
var _full := -1
var _next := {} ## peer -> time of the next bolt
var _coming := [] ## [time, body, x, y, z]

func start() -> void:
	_empty = Data.block_id.get("stormglass", -1)
	_full = Data.block_id.get("stormglass_charged", -1)
	_glass.resize(Data.blocks.size())
	if _empty >= 0: _glass[_empty] = 1

func left(p: Dictionary) -> void: _next.erase(p.peer)

func storm(p: Dictionary) -> float:
	var pl: Dictionary = Data.planets[p.b]
	if pl.kind == "station" or not pl.breathable or p.pos[1] > 300.0: return 0.0
	var w: GlobeWorld = s.world(p.b)
	return Weather.at(pl, Data.biome_info(pl.id, w.biome_at(int(floor(p.pos[0])), int(floor(p.pos[2])), p.pos[1])).get("id", ""), p.pos[0], p.pos[1], p.pos[2], s.time, s.sky).storm

func step(_dt: float) -> void:
	while not _coming.is_empty() and _coming[0][0] <= s.time: _land(_coming.pop_front())

func slow(_dt: float) -> void:
	if _empty < 0: return
	for p in s.players.values():
		if not p.ready or not p.started or p.b < 0 or s.time < _next.get(p.peer, 0.0): continue
		_next[p.peer] = s.time + 2.0
		if storm(p) < 0.5: continue
		_next[p.peer] = s.time + randf_range(EVERY[0], EVERY[1])
		if not draw(p): _threaten(p)

## Lightning goes into stormglass near this player. False when there is none that the sky can see.
func draw(p: Dictionary) -> bool:
	var w: GlobeWorld = s.world(p.b)
	var l: PackedInt32Array = w.spots(int(floor(p.pos[0])), int(floor(p.pos[1])), int(floor(p.pos[2])), DRAW, 48, _glass, 0)
	var open := []
	for i in range(0, l.size(), 5): if l[i + 1] == _empty and w.sky_open(l[i + 2], l[i + 3] + 1, l[i + 4]): open.append([l[i + 2], l[i + 3], l[i + 4]])
	if open.is_empty(): return false
	var at: Array = open.pick_random()
	bolt(p.b, [at[0] + 0.5, at[1] + 1.0, at[2] + 0.5])
	var n := 0
	for i in range(0, l.size(), 5): # what stands together is charged together
		if l[i + 1] != _empty or n >= 6 or absi(l[i + 2] - at[0]) + absi(l[i + 3] - at[1]) + absi(l[i + 4] - at[2]) > 4: continue
		s.set_block(p.b, l[i + 2], l[i + 3], l[i + 4], _full)
		n += 1
	s.did(p, "charge", "stormglass", n)
	return true

func _threaten(p: Dictionary) -> void:
	if not Space.sunk(Data.planets[p.b], p.pos[1]) or p.veh != "" or p.mode == "creative" or p.tut >= 0: return
	var x: float = p.pos[0] + randf_range(-1.5, 1.5)
	var z: float = p.pos[2] + randf_range(-1.5, 1.5)
	var w: GlobeWorld = s.world(p.b)
	if s.nations.claimed(p.b, int(floor(x)), int(floor(z))) or not w.sky_open(int(floor(x)), int(floor(p.pos[1] + 1.0)), int(floor(z))): return
	var y: float = s.ground(p.b, x, z, p.pos[1] + 2.0)
	_coming.append([s.time + WARN, p.b, x, y, z])
	s.part("combat").near(p.b, [x, y, z], 60.0, "aeris_aim", [p.b, x, y, z, WARN])

func _land(c: Array) -> void:
	var at := [c[2], c[3], c[4]]
	bolt(c[1], at)
	for e in s.part("combat").around(c[1], at, WIDE, {}, true):
		if e.has("p"): s.hurt(e.p, HIT, "lightning")
		else: s.part("creatures").harm(c[1], e.beast, HIT * 1.5)

## Everybody in sight sees it.
func bolt(b: int, at: Array) -> void: s.part("combat").near(b, at, 600.0, "aeris_bolt", [b, at[0], at[1], at[2]])
