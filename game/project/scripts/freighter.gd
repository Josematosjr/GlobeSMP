class_name Freighter
extends RefCounted
## The ship of the game Stowaway: its rooms, the places for jobs, the ducts, and how one walks through it. Client and
## server both use it. The server builds it with Stage; floors are at 0, people stand on 1.

const TALL := 4
## name, west, north, east, south (floor inside), wall, floor, lamp. The bow points north, to -z.
const ROOMS := [
	["Bridge", -8, -37, 8, -28, "navy_panel", "station_tile_dark", "azure_lamp"],
	["Comms", -21, -28, -11, -19, "station_violet", "station_tile_dark", "azure_lamp"],
	["Medbay", 11, -28, 21, -19, "white_steel", "station_tile", "station_light"],
	["Mess", -11, -13, 11, 3, "station_wall", "station_tile", "station_light"],
	["Greenhouse", -26, -13, -15, 1, "station_hull", "station_moss", "station_light"],
	["Galley", 15, -13, 26, 1, "station_wood", "checker_tiles", "amber_lamp"],
	["Engine room", -26, 10, -11, 24, "corrugated_metal", "metal_grate", "amber_lamp"],
	["Coolant room", 11, 10, 26, 24, "station_blue", "station_grate", "azure_lamp"],
	["Cargo hold", -8, 13, 8, 34, "rusty_steel", "metal_panel", "amber_lamp"]]
const HALLS := [ ## the same without a name of their own
	[-1, -27, 1, -14], [-10, -25, -2, -23], [2, -25, 10, -23], ## bow
	[-14, -7, -12, -5], [12, -7, 14, -5], ## out of the mess
	[-21, -18, -19, -14], [19, -18, 21, -14], [-21, 2, -19, 9], [19, 2, 21, 9], ## along the sides
	[-1, 4, 1, 12], [-10, 17, -9, 19], [9, 17, 10, 19]] ## stern
const HALL_LOOK := ["station_hull_mid", "station_floor", "station_light"]

## Where the jobs are done: room, what it says, which small game, the console's place, the side it faces (0 north, 1 east, 2 south, 3 west).
const JOBS := [
	["Bridge", "Plot the course", "code", -4, -37, 2], ["Bridge", "Tune the beacon", "gauge", 5, -37, 2],
	["Comms", "Patch the relay", "cables", -21, -25, 1], ["Comms", "Log the messages", "code", -15, -28, 2],
	["Medbay", "Check the scanner", "gauge", 21, -24, 3], ["Medbay", "Sort the medicine", "sort", 15, -28, 2],
	["Greenhouse", "Water the beds", "gauge", -26, -9, 1], ["Greenhouse", "Reset the grow lights", "code", -26, -2, 1],
	["Galley", "Fix the heater", "cables", 26, -9, 3], ["Galley", "Stock the shelves", "sort", 26, -2, 3],
	["Engine room", "Balance the thrusters", "gauge", -22, 24, 0], ["Engine room", "Rewire the pump", "cables", -26, 14, 1],
	["Coolant room", "Vent the pressure", "gauge", 22, 24, 0], ["Coolant room", "Swap the filters", "sort", 26, 14, 3],
	["Cargo hold", "Sort the cargo", "sort", -8, 30, 1], ["Cargo hold", "Scan the crates", "code", 8, 27, 3]]
## Things that break: which trouble, where, facing.
const PANELS := [["lights", "Engine room", -15, 24, 0], ["leak", "Coolant room", 15, 24, 0], ["leak", "Medbay", 19, -28, 2]]
const BELL := Vector3(0, 1, -5)
## Openings of the ducts, and where each one leads.
const DUCTS := [[-6, -30, [1, 2]], [-13, -21, [0, 3]], [13, -21, [0, 4]], [-17, -1, [1, 5]], [17, -1, [2, 6]], [-13, 12, [3, 7]], [13, 12, [4, 7]], [-6, 15, [5, 6]]]

static var _floor := {} ## Vector2i -> number of the room, or -1 in a hall
static var _full := {} ## Vector2i -> true: something stands there
static var _grid: AStarGrid2D

static func plan() -> Dictionary:
	if _floor.is_empty():
		for h in HALLS: for x in range(h[0], h[2] + 1): for z in range(h[1], h[3] + 1): _floor[Vector2i(x, z)] = -1
		for i in ROOMS.size(): for x in range(ROOMS[i][1], ROOMS[i][3] + 1): for z in range(ROOMS[i][2], ROOMS[i][4] + 1): _floor[Vector2i(x, z)] = i
	return _floor
static func room(p: Vector3) -> int: return plan().get(Vector2i(floori(p.x), floori(p.z)), -2)
static func room_name(p: Vector3) -> String:
	var i := room(p)
	return ROOMS[i][0] if i >= 0 else ("Corridor" if i == -1 else "Outside")
static func named(n: String) -> int:
	for i in ROOMS.size(): if ROOMS[i][0] == n: return i
	return -1
## In front of a console: where somebody stands to use it.
static func before(x: int, z: int, face: int) -> Vector3: return Vector3(x + 0.5, 1, z + 0.5) + [Vector3(0, 0, -1.2), Vector3(1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(-1.2, 0, 0)][face]
static func job_at(k: int) -> Vector3: return before(JOBS[k][3], JOBS[k][4], JOBS[k][5])
static func panel_at(k: int) -> Vector3: return before(PANELS[k][2], PANELS[k][3], PANELS[k][4])
static func duct_at(k: int) -> Vector3: return Vector3(DUCTS[k][0] + 0.5, 1, DUCTS[k][1] + 0.5)
## Places around the table in the mess. Everybody looks to the middle.
static func seat(i: int, many: int) -> Vector3:
	var a := TAU * i / many
	return Vector3(0.5 + sin(a) * 6.2, 1, -4.5 + cos(a) * 4.6)

# ------------------------------------------------------------------ walking
static func grid() -> AStarGrid2D:
	if _grid == null:
		if _full.is_empty(): build(Stage.new())
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(-30, -42, 61, 84)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		for x in range(-30, 31): for z in range(-42, 42):
			var k := Vector2i(x, z)
			_grid.set_point_solid(k, not plan().has(k) or _full.has(k))
	return _grid

static func spot(p: Vector3) -> Vector2i: ## the closest spot where somebody can stand
	var k := Vector2i(floori(p.x), floori(p.z))
	for r in 4: for dx in range(-r, r + 1): for dz in range(-r, r + 1):
		var q := k + Vector2i(dx, dz)
		if maxi(absi(dx), absi(dz)) == r and grid().is_in_boundsv(q) and not grid().is_point_solid(q): return q
	return k

## The way from one place to another, only its corners.
static func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var ids := grid().get_id_path(spot(from), spot(to))
	var out := PackedVector3Array([from])
	for i in range(1, ids.size() - 1):
		if ids[i] - ids[i - 1] != ids[i + 1] - ids[i]: out.append(Vector3(ids[i].x + 0.5, 1, ids[i].y + 0.5))
	if ids: out.append(to)
	return out

## Where somebody is who set out on this way `t` seconds ago: [place, direction].
static func along(path: PackedVector3Array, t: float, speed: float) -> Array:
	var d := maxf(0.0, t) * speed
	for i in range(1, path.size()):
		var l := path[i - 1].distance_to(path[i])
		if d < l: return [path[i - 1].lerp(path[i], d / l), (path[i] - path[i - 1]) / l]
		d -= l
	return [path[-1], Vector3.ZERO]
static func length(path: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, path.size()): l += path[i - 1].distance_to(path[i])
	return l

## Is there a wall between the two?
static func sees(a: Vector3, b: Vector3) -> bool:
	var n := int(ceil(a.distance_to(b) / 0.4))
	for i in range(1, n): if not plan().has(Vector2i(floori(lerpf(a.x, b.x, float(i) / n)), floori(lerpf(a.z, b.z, float(i) / n)))): return false
	return true

# ------------------------------------------------------------------ building
static func lamps() -> Array: ## [x, z, block]
	var out := []
	for i in ROOMS.size():
		var r: Array = ROOMS[i]
		for x in range(r[1] + 2, r[3] - 1, 5): for z in range(r[2] + 2, r[4] - 1, 5): out.append([x, z, r[7]])
	for h in HALLS:
		var long: bool = h[3] - h[1] > h[2] - h[0]
		for t in range(1, maxi(h[3] - h[1], h[2] - h[0]) + 1, 5): out.append([(h[0] + h[2]) / 2 if long else h[0] + t, h[1] + t if long else (h[1] + h[3]) / 2, HALL_LOOK[2]])
	return out

static func build(st: Stage) -> void:
	var f := plan()
	var id := func(n: String) -> int: return Data.bid(n)
	var hull: int = id.call("station_hull")
	var dark: int = id.call("station_hull_dark")
	var trim: int = id.call("station_trim")
	for k: Vector2i in f:
		var r: Array = ROOMS[f[k]] if f[k] >= 0 else []
		var under: int = id.call(r[6] if r else HALL_LOOK[1])
		if f[k] < 0 and (k.x + k.y) % 4 == 0: under = id.call("station_grate")
		st.put(k.x, 0, k.y, under)
		st.put(k.x, -1, k.y, hull)
		st.put(k.x, TALL + 1, k.y, dark)
		st.put(k.x, TALL + 2, k.y, hull)
		# walls grow around whatever has a floor
		for dx in [-1, 0, 1]: for dz in [-1, 0, 1]:
			var q := k + Vector2i(dx, dz)
			if f.has(q): continue
			var wall: int = id.call(r[5] if r else HALL_LOOK[0])
			if f[k] < 0 and st.block(q.x, 2, q.y) > 0: continue # a room's own wall counts more than a hall's
			for y in range(0, TALL + 2): st.put(q.x, y, q.y, wall if y in [2, 3] else (trim if y == 1 else dark))
	# windows where only space is behind the wall
	var glass: int = id.call("station_window")
	for w in [["z", -38, -6, 6], ["x", -9, -35, -31], ["x", 9, -35, -31], ["x", -27, -7, -4], ["x", 27, -7, -4], ["x", -22, -23, -21], ["x", 22, -22, -20], ["z", 35, -4, 4], ["x", -27, 17, 21], ["x", 27, 17, 21]]:
		for t in range(w[2], w[3] + 1): for y in [2, 3]: st.put(w[1] if w[0] == "x" else t, y, w[1] if w[0] == "z" else t, glass)
	_outside(st, hull, dark)
	for l in lamps(): st.put(l[0], TALL + 1, l[1], id.call(l[2]))
	_furnish(st)

## The hull seen through the windows and from the station: a bow, fins and engines.
static func _outside(st: Stage, hull: int, dark: int) -> void:
	for i in 4: st.fill(Vector3i(-7 + i * 2, -1 - i % 2, -39 - i), Vector3i(7 - i * 2, 0, -39 - i), hull)
	for sx in [-1, 1]:
		for e in 3: st.fill(Vector3i(sx * 18 - 2 + e % 2, 0 + e, 26 + e * 2), Vector3i(sx * 18 + 2 - e % 2, 4 - e % 2, 27 + e * 2), [hull, dark, Data.bid("azure_lamp")][e])
		for z in range(4, 9): st.fill(Vector3i(sx * 24 - (z - 4), 1, z), Vector3i(sx * 24 + (z - 4), 1, z), dark)

static func _furnish(st: Stage) -> void:
	_full = {}
	var put := func(x: int, z: int, n: String, h := 1) -> void:
		for y in range(1, h + 1): st.put(x, y, z, Data.bid(n))
		_full[Vector2i(x, z)] = true
	var piece := func(x: int, z: int, n: String, turn := 0, y := 1) -> void:
		for p in st.piece(x, y, z, n, turn): _full[Vector2i(p.x, p.z)] = true
	for j in JOBS: put.call(j[3], j[4], "station_trim")
	for p in PANELS: put.call(p[2], p[3], "station_trim")
	# mess: one long table with the bell in its middle, a kitchen along the south wall
	for x in range(-3, 4): for z in range(-6, -3): put.call(x, z, "white_steel" if absi(x) == 3 or z != -5 else "navy_panel")
	for x in [-11, 11]: for z in [-13, 3]: piece.call(x, z, "tall_plant")
	for e in [[-9, "fridge"], [-8, "stove"], [-7, "kitchen_sink"], [-6, "white_steel"], [7, "bookshelf"], [8, "bookshelf"]]:
		if e[1] in ["white_steel", "bookshelf"]: put.call(e[0], 3, e[1], 2 if e[1] == "bookshelf" else 1)
		else: piece.call(e[0], 3, e[1], 2)
	for z in [-11, 0]: for x in [-11, 11]: piece.call(x, z, "bench", 1 if x < 0 else 3)
	# bridge: the captain's row
	for x in [-1, 0, 1]: put.call(x, -34, "navy_panel")
	for x in [-6, 6]: put.call(x, -34, "station_glow_window")
	piece.call(-8, -29, "tall_plant")
	piece.call(8, -29, "locker", 3)
	# comms: towers that blink
	for z in [-22, -20]: put.call(-12, z, "station_glow_window", 3)
	piece.call(-18, -19, "desk", 2)
	piece.call(-21, -20, "bookshelf")
	# medbay: beds along the east, lockers
	for z in [-20, -22]: piece.call(20, z, "white_bed", 1)
	for x in [12, 13]: piece.call(x, -28, "suit_locker", 0)
	piece.call(11, -20, "potted_plant", 0)
	# greenhouse: beds of soil with all kinds of flowers
	var grow := ["poppy", "tulip", "daisy", "big_fern", "orchid", "sunflower", "bulb_flower", "fern", "wildflower"]
	for b in [[-23, -11, 5], [-20, -11, 5], [-17, -11, 5], [-23, -4, 4], [-20, -4, 4]]: for i in b[2]:
		put.call(b[0], b[1] + i, "station_soil")
		st.put(b[0], 2, b[1] + i, Data.bid(grow[(i * 2 + b[0] + 30) % grow.size()]))
	for z in [-13, 1]: piece.call(-26, z, "tall_plant")
	# galley: counters in the middle, stores along the walls
	for e in [[-10, "white_steel"], [-9, "stove"], [-8, "stove"], [-6, "kitchen_sink"], [-5, "white_steel"], [-4, "white_steel"]]:
		if e[1] == "white_steel": put.call(20, e[0], e[1])
		else: piece.call(20, e[0], e[1], 3)
	for x in range(17, 21): put.call(x, -13, "barrel" if x % 2 else "crate", 2)
	for x in [22, 23]: piece.call(x, -13, "fridge", 0)
	for x in [17, 23]: piece.call(x, 0, "round_table")
	# engine: two big drives
	for x in [-22, -17]: for z in range(15, 20): for dx in 2: put.call(x + dx, z, "steel_block" if z in [15, 19] else "ember_glass", 3)
	# coolant: tanks
	for x in [15, 20]: for z in [14, 18]: for dx in 2: for dz in 2: put.call(x + dx, z + dz, "cyan_glass", 3)
	# cargo: stacks with ways between them
	for c in [[-6, 21, 2], [-5, 21, 3], [-5, 22, 1], [4, 21, 2], [5, 21, 2], [5, 22, 1], [-2, 25, 2], [-1, 25, 1], [-2, 26, 1], [3, 28, 3], [4, 28, 2], [-5, 30, 1], [-4, 31, 2], [2, 32, 1], [5, 32, 3], [6, 32, 1], [3, 15, 2], [4, 15, 1]]: put.call(c[0], c[1], "crate" if (c[0] + c[1]) % 3 else "steel_block", c[2])

## Whether everything can be reached, for the test.
static func faults() -> Array:
	var bad := []
	var from := Vector3(0.5, 1, 1.5)
	var goals := {}
	for k in JOBS.size(): goals[JOBS[k][1]] = job_at(k)
	for k in PANELS.size(): goals["panel %d" % k] = panel_at(k)
	for k in DUCTS.size(): goals["duct %d" % k] = duct_at(k)
	for i in 10: goals["seat %d" % i] = seat(i, 10)
	for g in goals:
		var p: Vector3 = goals[g]
		if way(from, p).size() < 2 or Vector2i(floori(p.x), floori(p.z)) != spot(p): bad.append(g)
	for i in ROOMS.size(): for n in [5, 6, 7]: if Data.bid(ROOMS[i][n]) <= 0: bad.append(ROOMS[i][n])
	return bad
