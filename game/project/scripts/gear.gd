class_name Gear
## What is worn on the back and big tools: rules used by both sides, so the player sees what the server allows.
## Fields of an item:
##   area   which blocks a tool takes at once: "face" 3 by 3 on the side that is hit, "tunnel" a passage one wide and two
##          high, "trunk" a whole natural trunk at that height
##   tools  more kinds of blocks a tool is made for, besides its "tool"
##   tank   {cell: how much it fills}. Its wear counts down like that of any tool, but empty it stays and takes the next
##          cell from the bag. One unit is a block for tools and a tenth of a second for the jetpack
##   gear   "chute", "glider" or "jet": what it does on the back, opened with Space in the air

# ------------------------------------------------------------------ tools
const TOGETHER := 0.45 ## breaking several blocks at once takes this share of the time they take one by one
const SIDES := [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD]
const UPWARD := 6 ## added to the side: the passage goes on above the block that is hit, not below

## Is this item made for blocks that want this tool?
static func fits(item: Dictionary, tool_: Variant) -> bool:
	return tool_ != null and (item.get("tool", "") == tool_ or tool_ in item.get("tools", []))

## What a slot does as a tool. With an empty tank it is no better than a bare hand.
static func working(s: Variant) -> Dictionary:
	if s == null: return {}
	var it: Dictionary = Data.item(s[0])
	return {} if it.has("tank") and int(s[2]) <= 0 else it

static func side_of(n: Vector3) -> int: return maxi(0, SIDES.find(Vector3i(n.round())))

## Every spot this blow could reach, the one that is hit first.
static func reach(at: Vector3i, side: int, item: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i] = [at]
	var n: Vector3i = SIDES[clampi(side, 0, UPWARD * 2 - 1) % UPWARD]
	match item.get("area", ""):
		"face":
			var u := Vector3i.UP if n.y == 0 else Vector3i.RIGHT
			var v := Vector3i.BACK if n.x != 0 or n.y != 0 else Vector3i.RIGHT
			for i in range(-1, 2): for j in range(-1, 2): if i or j: out.append(at + u * i + v * j)
		"tunnel": out.append(at - n if n.y != 0 else at + (Vector3i.UP if side >= UPWARD else Vector3i.DOWN))
		"trunk": for r in [1, 2, 3, 4]: for i in range(-r, r + 1): for j in range(-r, r + 1): if maxi(absi(i), absi(j)) == r: out.append(at + Vector3i(i, 0, j))
	return out

## The blocks that one blow takes: at first, then those around it that this tool is made for. Never chests, furnaces,
## doors or anything else that isn't a plain block; whether the player may take each of them is for the caller to ask.
static func cells(w: GlobeWorld, at: Vector3i, side: int, item: Dictionary) -> Array[Vector3i]:
	var out: Array[Vector3i] = [at]
	if side < 0 or not item.has("area"): return out
	var id := w.get_block(at.x, at.y, at.z)
	if id <= 0 or not _plain(Data.blocks[id], item): return out
	var trunk: bool = item.area == "trunk"
	if trunk and not (Farm.is_log(Data.blocks[id]) and w.natural(at.x, at.y, at.z)): return out
	var all := reach(at, side, item)
	for i in range(1, all.size()):
		var c := all[i]
		var o := w.get_block(c.x, c.y, c.z)
		if o <= 0: continue
		if trunk: # only wood that hangs together with the wood that is cut, nearer rings come first
			if Data.base(o) == Data.base(id) and w.natural(c.x, c.y, c.z) and out.any(func(q): return absi(q.x - c.x) <= 1 and absi(q.z - c.z) <= 1): out.append(c)
		elif _plain(Data.blocks[o], item): out.append(c)
	return out

static func _plain(b: Dictionary, item: Dictionary) -> bool:
	return b.get("shape") == "cube" and not b.has("use") and float(b.get("hardness", 1)) > 0 and not b.get("admin", false) and fits(item, b.get("tool")) and Game.can_drop(b, item)

## Seconds one blow at all these blocks takes.
static func cells_time(w: GlobeWorld, list: Array[Vector3i], item: Dictionary, creative := false) -> float:
	var first := Game.break_time(Data.blocks[maxi(0, w.get_block(list[0].x, list[0].y, list[0].z))], item, creative)
	if list.size() == 1 or first == INF: return first
	var all := 0.0
	for c in list: all += Game.break_time(Data.blocks[maxi(0, w.get_block(c.x, c.y, c.z))], item, creative)
	return maxf(first, all * TOGETHER)

## An empty tank takes the next cell out of the bag. True: it did.
static func refill(inv: Array, i: int) -> bool:
	var s = inv[i]
	if s == null or int(s[2]) > 0: return false
	var it: Dictionary = Data.item(s[0])
	for cell in it.get("tank", {}): if Game.count_of(inv, cell) > 0:
		Game.take_from(inv, cell, 1)
		s[2] = mini(int(it.tank[cell]), int(it.durability))
		return true
	return false

# ------------------------------------------------------------------ in the air
const AIR_SPEED := 30.0 ## blocks per second over the ground that the server believes of somebody under a glider
const PULL := 13.0 ## how strongly a glider that points down gets faster
const DRAG := 0.007
const SINK := 0.9 ## blocks per second a glider always loses
const STALL := 7.0 ## slower than this it drops
const TURN := 2.4 ## radians per second it can turn
const FALL_OPEN := 4.2 ## blocks per second down under a parachute
const LAND := 2.4 ## and just above the ground
const CLIMB := 8.5 ## blocks per second up with a jetpack
const CEILING := Vector2(44, 60) ## blocks above the ground between which a jetpack loses its push
const CHUTE_SPEED := 5.0
const BURN := 10.0 ## units of a jetpack's tank a second

static func kind_of(s: Variant) -> String: return "" if s == null else str(Data.item(s[0]).get("gear", ""))

## Can this be opened here, with what is left in it?
static func ready(s: Variant, planet: Dictionary) -> bool:
	var k := kind_of(s)
	if k == "" or planet.is_empty() or planet.kind == "station": return false
	if k == "jet": return int(s[2]) > 0
	return planet.breathable

## The way a glider flies on: towards the eyes, faster downhill and slower uphill. It never wins height for good: what
## it has in speed and height together only gets less, whatever the player does.
static func glide(wing: Vector3, yaw: float, pitch: float, g: float, dt: float) -> Vector3:
	var v := wing.length()
	var aim := clampf(pitch, -1.25, 0.85) - 0.1
	aim = minf(aim, lerpf(-0.6, 0.75, clampf((v - 4.0) / 7.0, 0.0, 1.0))) # too slow to climb: the nose drops
	var want := Vector3(-sin(yaw) * cos(aim), sin(aim), -cos(yaw) * cos(aim))
	var dir := wing / v if v > 0.5 else want
	var off := dir.angle_to(want)
	if off > 0.001: dir = dir.slerp(want, minf(1.0, TURN * dt / off)).normalized()
	v += (-PULL * g * dir.y - DRAG * v * v * (1.0 + pow(v / 24.0, 2.0))) * dt
	return dir * maxf(v, 1.0)

## How fast it goes down on top of that.
static func sink(wing: Vector3, g: float) -> float: return (SINK + maxf(0.0, STALL - wing.length()) * 1.6) * sqrt(g)

# ------------------------------------------------------------------ free fall
## Is there air that holds somebody?
static func airy(planet: Dictionary) -> bool: return not planet.is_empty() and planet.kind != "station" and planet.breathable

const FREE_FROM := 14.0 ## falling faster than this, with air below, is free fall
const FREE_ROOM := 10.0 ## and this many blocks of it
const SPREAD := 36.0 ## blocks per second down with the arms wide
const DIVE := 58.0 ## head first
const BRAKE := 27.0 ## making oneself as wide as possible
const DRIFT := 10.0 ## blocks per second sideways at most
const GRIP := 1.3 ## seconds until the arms know what to do with the wind

## How far somebody dives: 0 lies on the air, 1 head first. ahead: how much they push forward.
static func diving(pitch: float, ahead: float) -> float: return smoothstep(0.5, 1.2, -pitch) * clampf(ahead, 0.0, 1.0)

## The way somebody falls on: the air holds them more or less, depending on how they lie on it, and lets them drift.
## steer: where they want to go, over the ground, up to 1 long. grip: 0 to 1, how much control they have.
static func fall(v: Vector3, steer: Vector3, dive: float, wide: bool, grip: float, gravity: float, dt: float) -> Vector3:
	var top := lerpf(BRAKE if wide else SPREAD, DIVE, dive) * sqrt(gravity / 27.0)
	var down := maxf(0.0, -v.y)
	down += gravity * (1.0 - pow(down / top, 2.0)) * dt if down < top else -minf(down - top, (down - top) * 1.6 * dt)
	var flat := Vector3(v.x, 0, v.z).lerp(steer * DRIFT * (1.0 - 0.45 * dive), 1.0 - exp(-(0.4 + 1.8 * grip) * dt))
	return Vector3(flat.x, v.y + gravity * -dt if v.y > 0 else -down, flat.z)

# ------------------------------------------------------------------ jetpack
const KICK := 5.5 ## blocks per second that pressing the button gives at once
const KICK_HEAT := 0.16
const HEATS := 2.6 ## seconds of full push until it is too hot
const COOLS := 2.2 ## seconds until it is cold again
const AGAIN := 0.35 ## too hot, it only hovers until it has cooled down to this
const HOVER := -2.5 ## blocks per second a hot jetpack still sinks

## The heat of a jetpack a moment later: [heat, still too hot].
static func heat(now: float, hot: bool, on: bool, dt: float) -> Array:
	now = clampf(now + (dt / HEATS if on and not hot else -dt / COOLS), 0.0, 1.0)
	return [now, now > AGAIN if hot else now >= 1.0]

# ------------------------------------------------------------------ rising air
const LIFT := 3.6 ## blocks per second in the middle of a column of warm air
const WARM := Vector2(17, 62) ## how wide it is and how high above the ground it reaches
const WARM_ON := ["earth", "oruna"] ## other worlds bring winds of their own
const EVERY := 192 ## one in every square of this size, on land

## The middle of the rising air in this square of the map, the same for everybody: over the ground (x, z).
static func warm_spot(b: int, sx: int, sz: int) -> Vector2:
	var h := hash(Vector3i(b, sx, sz))
	return Vector2(sx * EVERY + 24 + (h & 0xffff) % (EVERY - 48), sz * EVERY + 24 + ((h >> 16) & 0xffff) % (EVERY - 48))

## How strongly the air rises, off blocks beside the middle of a column and up blocks over its foot.
static func rising(off: float, up: float) -> float:
	return LIFT * (1.0 - smoothstep(WARM.x * 0.45, WARM.x, off)) * smoothstep(-2.0, 6.0, up) * (1.0 - smoothstep(WARM.y * 0.7, WARM.y, up))

# ------------------------------------------------------------------ grappling hook
const ROPE := 28.0 ## blocks it reaches
const PULL_UP := 13.0 ## blocks per second it pulls
const FLIES := 70.0 ## blocks per second the hook itself flies

## Can a hook hold on to this block?
static func holds(id: int) -> bool: return id > 0 and Data.fills(id) and bool(Data.blocks[id].get("solid", true)) and Data.blocks[id].get("shape", "cube") != "cross"
