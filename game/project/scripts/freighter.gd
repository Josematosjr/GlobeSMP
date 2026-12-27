class_name Freighter
extends RefCounted
## The ship of the game Stowaway, the freighter Halcyon: its rooms with curved walls, the places for jobs, what stands
## in the way, the ducts and doors, and how one walks through it. Client and server both use it. The server builds floor,
## hull and unseen walls with Stage; everything curved, all furniture and lights are drawn by client/freighter_look.gd
## from the same numbers. Floors are at 0, people stand on 1. The bow points north, to -z.

## name, middle x and z, half width, half length, roundness (2 an ellipse, 4 a box with round corners), height inside, floor, lamp
const ROOMS := [
	["Bridge", 0.5, -28.5, 10.0, 8.0, 2.5, 6, "station_tile_dark", "azure_lamp"],
	["Comms", -13.5, -16.5, 5.0, 4.5, 3.0, 4, "station_tile_dark", "azure_lamp"],
	["Medbay", 14.5, -16.5, 5.0, 4.5, 3.0, 4, "station_tile", "station_light"],
	["Mess", 0.5, -4.5, 7.5, 6.5, 2.6, 5, "station_wood", "amber_lamp"],
	["Quarters", -18.5, -3.5, 5.5, 5.5, 3.0, 4, "station_wood", "amber_lamp"],
	["Greenhouse", 19.5, -3.5, 5.5, 6.0, 2.4, 5, "station_moss", "station_light"],
	["Engine room", 0.5, 19.5, 7.5, 8.0, 2.3, 6, "station_grate", "amber_lamp"],
	["Coolant room", -17.5, 14.5, 6.5, 6.5, 3.0, 5, "station_grate", "azure_lamp"],
	["Cargo hold", 18.5, 14.5, 7.0, 7.0, 3.6, 5, "station_floor", "amber_lamp"],
	["Airlock", 8.5, 6.5, 3.0, 3.0, 3.0, 3, "station_grate", "station_light"],
	["Brig", -7.5, 6.5, 3.0, 3.0, 3.0, 3, "station_grate", "station_light"]]
## Corridors, three wide: west, north, east, south, in blocks. They reach into the rooms they join.
const HALLS := [
	[-1, -23, 1, -10], [-11, -18, -2, -16], [2, -18, 11, -16], ## bow
	[-18, -14, -16, -7], [16, -14, 18, -7], [-15, -5, -6, -3], [6, -5, 15, -3],
	[-20, 1, -18, 9], [18, 1, 20, 9], [-1, 1, 1, 13], [-12, 17, -6, 19], [6, 17, 12, 19], ## stern
	[2, 5, 6, 7], [-6, 5, -2, 7]]
const HALL_TALL := 3
const HALL_FLOOR := "station_tile_dark"
## Where one sees out: room, from and to in degrees, clockwise from the bow.
const WINDOWS := [[0, -84, 84], [1, 262, 300], [2, 60, 98], [4, 255, 285], [5, 30, 150], [6, 158, 202], [8, 70, 110], [9, 60, 120]]

## Where the jobs are done: room, what it says, which small game, the console's place, the side it faces (0 north, 1 east,
## 2 south, 3 west). "carry" has a fourth part: what is fetched, and where from.
const JOBS := [
	["Bridge", "Plot the course", "route", -4, -33, 2], ["Bridge", "Tune the beacon", "gauge", 4, -33, 2],
	["Comms", "Patch the relay", "cables", -18, -17, 1], ["Comms", "Log the messages", "code", -14, -20, 2],
	["Medbay", "Check the scanner", "gauge", 18, -17, 3], ["Medbay", "Sort the medicine", "sort", 14, -20, 2],
	["Greenhouse", "Reset the grow lights", "code", 23, -4, 3], ["Greenhouse", "Bring water to the beds", "carry", 22, -1, 3, ["water", -3, 0, 0]],
	["Quarters", "Fix the heater", "cables", -23, -4, 1], ["Quarters", "Bring soup to the night shift", "carry", -20, -8, 2, ["soup", 4, 0, 0]],
	["Engine room", "Balance the thrusters", "gauge", 0, 25, 0], ["Engine room", "Bring a fuel cell", "carry", 5, 23, 3, ["cell", 14, 10, 2]],
	["Coolant room", "Vent the pressure", "gauge", -23, 14, 1], ["Coolant room", "Swap the coolant filter", "carry", -17, 19, 0, ["filter", 22, 19, 0]],
	["Cargo hold", "Sort the cargo", "sort", 24, 14, 3], ["Cargo hold", "Scan the crates", "code", 18, 20, 0],
	["Airlock", "Test the seals", "gauge", 9, 8, 0]]
## Things that break: which trouble, room, place, facing.
const PANELS := [["lights", "Engine room", -5, 23, 1], ["leak", "Coolant room", -21, 19, 0], ["leak", "Medbay", 18, -14, 3],
	["course", "Bridge", -8, -27, 1], ["course", "Bridge", 8, -27, 3], ["comms", "Comms", -10, -14, 3]]
const TABLE := Vector3(0.5, 1, -26.5) ## the round table on the bridge, with the ship as a hologram: here all meet
const BELL := TABLE
const CELL := Vector3(-7.5, 1, 6.5) ## where somebody in the Brig stands
const LOG := [-11, -20, 2] ## the console in Comms that knows which doors opened
## Openings of the ducts, and where each one leads.
const DUCTS := [[-7, -24, [1, 2]], [-16, -20, [0, 3]], [17, -20, [0, 4]], [-16, 0, [1, 5]], [16, 0, [2, 6]], [-14, 18, [3, 7]], [14, 18, [4, 7]], [-4, 14, [5, 6]]]
## What stands in the way: kind, place of its north-west block, blocks wide and long, height, and which way its front looks.
const THINGS := [
	["nav", -1, -28, 3, 3, 1, 0], ["captain", 0, -31, 1, 1, 1, 2], ["pilot", -4, -32, 1, 1, 0, 2], ["pilot", 4, -32, 1, 1, 0, 2],
	["rack", -17, -19, 1, 1, 3, 1], ["rack", -10, -19, 1, 1, 3, 3], ["dish", -14, -14, 1, 1, 2, 0],
	["pod", 11, -20, 1, 2, 2, 1], ["bed", 13, -14, 2, 1, 1, 0], ["shelf", 16, -20, 1, 1, 3, 2],
	["stove", -5, -9, 1, 1, 1, 2], ["counter", -4, -10, 2, 1, 1, 2], ["fridge", 3, -10, 1, 1, 2, 2], ["counter", 4, -10, 1, 1, 1, 2], ["dinner", -4, -4, 2, 2, 1, 0], ["dinner", 4, -5, 2, 2, 1, 0], ["dinner", 0, -6, 2, 2, 1, 0],
	["bunk", -22, -7, 1, 2, 3, 1], ["bunk", -22, -1, 1, 2, 3, 1], ["locker", -15, -7, 1, 1, 3, 3], ["sofa", -20, -1, 1, 1, 1, 0],
	["bed_soil", 19, -6, 1, 5, 1, 0], ["bed_soil", 21, -7, 1, 4, 1, 0], ["tree", 17, 0, 1, 1, 4, 0],
	["reactor", -2, 17, 5, 5, 5, 0],
	["tank", -21, 11, 2, 2, 4, 0], ["tank", -16, 13, 2, 2, 4, 0], ["tank", -21, 16, 2, 2, 4, 0], ["pump", -13, 11, 1, 2, 2, 3],
	["crates", 14, 13, 2, 2, 2, 0], ["crates", 20, 11, 2, 1, 3, 0], ["crates", 17, 16, 2, 2, 1, 0], ["crates", 21, 16, 1, 2, 2, 0], ["crates", 13, 11, 1, 1, 1, 0],
	["suits", 7, 8, 1, 1, 2, 0], ["cot", -10, 6, 1, 2, 1, 1]]

static var _floor := {} ## Vector2i -> number of the room, or -1 in a hall
static var _edge := {} ## Vector2i -> true: cut by a curved wall, nobody can stand there
static var _full := {} ## Vector2i -> true: something stands there
static var _grid: AStarGrid2D

# ------------------------------------------------------------------ the shape of the rooms
## The curved wall of a room at an angle (0 the bow, clockwise), `inset` blocks further inside.
static func rim(i: int, a: float, inset := 0.0) -> Vector2:
	var r: Array = ROOMS[i]
	var p: float = 2.0 / r[5]
	return Vector2(r[1] + (r[3] - inset) * signf(sin(a)) * pow(absf(sin(a)), p), r[2] - (r[4] - inset) * signf(cos(a)) * pow(absf(cos(a)), p))
static func inside(i: int, x: float, z: float, inset := 0.0) -> bool:
	var r: Array = ROOMS[i]
	return pow(absf(x - r[1]) / (r[3] - inset), r[5]) + pow(absf(z - r[2]) / (r[4] - inset), r[5]) <= 1.0
static func in_hall(x: float, z: float, more := 0.0) -> int:
	for i in HALLS.size(): if x > HALLS[i][0] - more and x < HALLS[i][2] + 1 + more and z > HALLS[i][1] - more and z < HALLS[i][3] + 1 + more: return i
	return -1
static func room_of(x: float, z: float) -> int:
	for i in ROOMS.size(): if inside(i, x, z): return i
	return -1

static func plan() -> Dictionary:
	if _floor.is_empty():
		for i in ROOMS.size():
			var r: Array = ROOMS[i]
			for x in range(floori(r[1] - r[3]), ceili(r[1] + r[3])): for z in range(floori(r[2] - r[4]), ceili(r[2] + r[4])):
				var n := 0
				for q in [[0, 0], [1, 0], [0, 1], [1, 1]]: if inside(i, x + q[0], z + q[1], 0.12): n += 1
				if n == 4: _floor[Vector2i(x, z)] = i
				elif n > 0 or inside(i, x + 0.5, z + 0.5) or inside(i, x + 0.5, z) or inside(i, x + 0.5, z + 1) or inside(i, x, z + 0.5) or inside(i, x + 1, z + 0.5): _edge[Vector2i(x, z)] = i
		for h in HALLS: for x in range(h[0], h[2] + 1): for z in range(h[1], h[3] + 1):
			var k := Vector2i(x, z)
			_edge.erase(k)
			if not _floor.has(k): _floor[k] = -1
	return _floor
static func room(p: Vector3) -> int: return plan().get(Vector2i(floori(p.x), floori(p.z)), -2)
static func room_name(p: Vector3) -> String:
	var i := room(p)
	return ROOMS[i][0] if i >= 0 else ("Corridor" if i == -1 else "Outside")
static func named(n: String) -> int:
	for i in ROOMS.size(): if ROOMS[i][0] == n: return i
	return -1

## Where corridors meet rooms: [{room, hall, at: middle on the floor, dir: into the room, cells: the blocks a shut door fills}].
static var _doors: Array = []
static func doors() -> Array:
	if _doors.is_empty(): for h in HALLS.size():
		var r: Array = HALLS[h]
		var long: bool = r[3] - r[1] > r[2] - r[0]
		for back in [false, true]:
			var last := -1
			for t in (r[3] - r[1] if long else r[2] - r[0]) * 4 + 4: # from one end inwards: the last spot inside the room it starts in
				var u: float = (r[3] + 1 - t * 0.25 if back else r[1] + t * 0.25) if long else (r[2] + 1 - t * 0.25 if back else r[0] + t * 0.25)
				var p := Vector2(r[0] + 1.5, u) if long else Vector2(u, r[1] + 1.5)
				var i := room_of(p.x, p.y)
				if i < 0:
					if last >= 0:
						var dir := (Vector2(0, 1) if long else Vector2(1, 0)) * (1.0 if back else -1.0)
						var c := Vector2i(floori(p.x - dir.x * 0.4), floori(p.y - dir.y * 0.4))
						_doors.append({"room": last, "hall": h, "at": Vector3(p.x, 1, p.y), "dir": dir, "cells": [-1, 0, 1].map(func(k): return c + (Vector2i(k, 0) if long else Vector2i(0, k)))})
					break
				last = i
	return _doors

## In front of a console: where somebody stands to use it.
static func before(x: int, z: int, face: int) -> Vector3: return Vector3(x + 0.5, 1, z + 0.5) + [Vector3(0, 0, -1.2), Vector3(1.2, 0, 0), Vector3(0, 0, 1.2), Vector3(-1.2, 0, 0)][face]
static func job_at(k: int) -> Vector3: return before(JOBS[k][3], JOBS[k][4], JOBS[k][5])
static func from_at(k: int) -> Vector3: return before(JOBS[k][6][1], JOBS[k][6][2], JOBS[k][6][3]) ## where the thing to carry lies
static func panel_at(k: int) -> Vector3: return before(PANELS[k][2], PANELS[k][3], PANELS[k][4])
static func duct_at(k: int) -> Vector3: return Vector3(DUCTS[k][0] + 0.5, 1, DUCTS[k][1] + 0.5)
static func log_at() -> Vector3: return before(LOG[0], LOG[1], LOG[2])
## Places around the table on the bridge. Everybody looks to the middle.
static func seat(i: int, many: int) -> Vector3:
	var a := TAU * i / many
	return TABLE + Vector3(sin(a) * 3.6, 0, cos(a) * 3.1)

# ------------------------------------------------------------------ walking
static func grid() -> AStarGrid2D:
	if _grid == null:
		plan()
		_fill()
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
## no: blocks one can't pass now, those of locked doors. Then the way ends where one has to wait.
static func way(from: Vector3, to: Vector3, no := []) -> PackedVector3Array:
	var a := spot(from)
	var b := spot(to)
	for k in no: grid().set_point_solid(k)
	var ids := grid().get_id_path(a, b, not no.is_empty())
	for k in no: grid().set_point_solid(k, false)
	var out := PackedVector3Array([from])
	for i in range(1, ids.size() - 1):
		if ids[i] - ids[i - 1] != ids[i + 1] - ids[i]: out.append(Vector3(ids[i].x + 0.5, 1, ids[i].y + 0.5))
	if ids: out.append(to if ids[-1] == b else Vector3(ids[-1].x + 0.5, 1, ids[-1].y + 0.5))
	return out

## Where one can stand around in a room, and where to look: [place, angle].
static func pause(i: int, n: int) -> Array:
	var l := THINGS.filter(func(t): return t[0] in ["dinner", "bed_soil", "crates", "sofa", "tank", "pump", "bunk", "nav", "suits", "pod", "dish"] and room_of(t[1] + 0.5, t[2] + 0.5) == i)
	if l.is_empty(): return [before(JOBS[0][3], JOBS[0][4], JOBS[0][5]), 0.0]
	var t: Array = l[n % l.size()]
	var mid := Vector3(t[1] + t[3] / 2.0, 1, t[2] + t[4] / 2.0)
	var a := TAU * ((n / 16) % 8) / 8.0
	var k := spot(mid + Vector3(sin(a) * (t[3] / 2.0 + 0.8), 0, cos(a) * (t[4] / 2.0 + 0.8)))
	var at := Vector3(k.x + 0.5, 1, k.y + 0.5)
	return [at, atan2(-(mid.x - at.x), -(mid.z - at.z))]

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

## Where a camera stands to see somebody whole: [first place, second place], with nothing in between.
static func stand(at: Vector3) -> Array:
	var g := grid()
	var free := func(p: Vector3) -> bool:
		var k := Vector2i(floori(p.x), floori(p.z))
		return g.is_in_boundsv(k) and not g.is_point_solid(k)
	for far in [3.8, 3.2, 2.7, 2.2]:
		var good := []
		for k in 24:
			var to := Vector3(sin(TAU * k / 24.0), 0, cos(TAU * k / 24.0))
			if range(3, ceili(far / 0.25) + 2).all(func(n): return free.call(at + to * n * 0.25)): good.append(k)
		if good:
			var most := [0, 0] # the middle of the widest free side
			for k in good:
				var n := 1
				while n < 24 and good.has((k + n) % 24): n += 1
				if n > most[1]: most = [k, n]
			var mid: int = most[0] + most[1] / 2
			return ([mid - 1, mid + 1] if most[1] > 2 else [mid, mid]).map(func(k): return at + Vector3(sin(TAU * k / 24.0), 0, cos(TAU * k / 24.0)) * far)
	return [at + Vector3(0.9, 0, 0.9), at + Vector3(0.9, 0, 0.9)]

# ------------------------------------------------------------------ building
static func lamps() -> Array: ## [x, y, z, block], hidden above the ceilings
	var out := []
	for i in ROOMS.size():
		var r: Array = ROOMS[i]
		for x in range(floori(r[1] - r[3]) + 2, floori(r[1] + r[3]) - 1, 4): for z in range(floori(r[2] - r[4]) + 2, floori(r[2] + r[4]) - 1, 4):
			if plan().get(Vector2i(x, z), -9) == i: out.append([x, r[6] + 1, z, r[8]])
	for h in HALLS:
		var long: bool = h[3] - h[1] > h[2] - h[0]
		for t in range(2, maxi(h[3] - h[1], h[2] - h[0]) + 1, 4):
			var x: int = h[0] + 1 if long else h[0] + t
			var z: int = h[1] + t if long else h[1] + 1
			if plan().get(Vector2i(x, z), -9) == -1 and not range(ROOMS.size()).any(func(r): return inside(r, x + 0.5, z + 0.5, -1.5)): out.append([x, HALL_TALL + 2, z, "station_light"])
	return out

## Only floors and roofs are blocks one could see. What stops people is unseen, the walls are drawn by freighter_look.gd.
static func build(st: Stage) -> void:
	var f := plan()
	var dark := Data.bid("station_hull_dark")
	var none := Data.bid("station_barrier")
	var all := f.duplicate()
	all.merge(_edge)
	for k: Vector2i in all:
		var i: int = all[k]
		var tall: int = ROOMS[i][6] if i >= 0 else HALL_TALL + 1
		if i < 0: for r in ROOMS.size(): for q in [[0, 0], [1, 0], [0, 1], [1, 1]]: if inside(r, k.x + q[0], k.y + q[1], -0.4): tall = maxi(tall, ROOMS[r][6]) # a corridor's roof doesn't hang into a room
		st.put(k.x, 0, k.y, Data.bid(ROOMS[i][7] if i >= 0 else HALL_FLOOR))
		st.put(k.x, -1, k.y, dark)
		st.put(k.x, tall + 1, k.y, dark)
		for y in range(4, 6) if f.has(k) else range(1, 6): st.put(k.x, y, k.y, none)
	for k: Vector2i in all: for dx in [-1, 0, 1]: for dz in [-1, 0, 1]:
		var q := k + Vector2i(dx, dz)
		if not all.has(q): for y in range(0, 6): st.put(q.x, y, q.y, none)
	for l in lamps(): st.put(l[0], l[1], l[2], Data.bid(l[3]))
	_fill()
	for k in _full: for y in range(1, _full[k] + 1): st.put(k.x, y, k.y, none)

## Everything that stands in the way: block -> how high.
static func _fill() -> void:
	if _full: return
	for j in JOBS:
		_full[Vector2i(j[3], j[4])] = 1
		if j.size() > 6: _full[Vector2i(j[6][1], j[6][2])] = 1
	for p in PANELS: _full[Vector2i(p[2], p[3])] = 2
	_full[Vector2i(LOG[0], LOG[1])] = 1
	for t in THINGS: for x in t[3]: for z in t[4]:
		if t[5] == 0: continue # one can sit there
		if t[0] == "reactor" and x in [0, 4] and z in [0, 4]: continue
		_full[Vector2i(t[1] + x, t[2] + z)] = mini(3, t[5])

## Whether everything can be reached, for the test.
static func faults() -> Array:
	var bad := []
	var from := seat(0, 8)
	var goals := {"log": log_at()}
	for k in JOBS.size():
		goals[JOBS[k][1]] = job_at(k)
		if JOBS[k].size() > 6: goals[JOBS[k][1] + " from"] = from_at(k)
	for k in PANELS.size(): goals["panel %d" % k] = panel_at(k)
	for k in DUCTS.size(): goals["duct %d" % k] = duct_at(k)
	for n in [4, 7, 10]: for i in n: goals["seat %d of %d" % [i, n]] = seat(i, n)
	for g in goals:
		var p: Vector3 = goals[g]
		if way(from, p).size() < 2 and p != from or Vector2i(floori(p.x), floori(p.z)) != spot(p): bad.append(g)
	for t in THINGS: for x in t[3]: for z in t[4]: if not plan().has(Vector2i(t[1] + x, t[2] + z)): bad.append("%s %d %d is in a wall" % [t[0], t[1] + x, t[2] + z])
	for k in PANELS.size(): if ROOMS[room(panel_at(k))][0] != PANELS[k][1]: bad.append("panel %d is in another room" % k)
	for k in JOBS.size():
		if room(job_at(k)) != named(JOBS[k][0]): bad.append("%s is in another room" % JOBS[k][1])
		if not plan().has(Vector2i(JOBS[k][3], JOBS[k][4])): bad.append("%s is in a wall" % JOBS[k][1])
	for i in ROOMS.size(): for n in [7, 8]: if Data.bid(ROOMS[i][n]) <= 0: bad.append(ROOMS[i][n])
	return bad
