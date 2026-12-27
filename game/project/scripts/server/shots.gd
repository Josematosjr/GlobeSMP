class_name Shots
extends RefCounted
## Everything that flies and can hit something: arrows, bolts, thrown weapons, grenades, what creatures spit, turrets
## and ship blasters. A shot is one message when it starts and one when it ends; both sides work out the way between
## with Arms.at(). What each kind does: data/combat.json. Also bursts and clouds of smoke.

var s ## the server
var c ## part_combat.gd
var air := {} ## number -> shot
var smoke: Array = [] ## [{"b", "pos": [x, y, z], "r", "until"}]
var next := 1
var acc := 0.0
var beat := 0
var askers: Array = [] ## parts that have things in the way of shots, such as ships

func start() -> void: askers = s.having("in_way")

## Lets something fly. from: [x, y, z] in the world, v: blocks a second, what: its kind, by: who, see CONTRACTS.md.
## more: "hit" (damage instead of the kind's own), "n" (the player's count, so their game knows its own shot), "item".
## Returns its number, or 0 when too much is in the air.
func shoot(b: int, from: Array, v: Vector3, what: String, by := {}, more := {}) -> int:
	var k := Arms.shot(what)
	if k.is_empty() or v.length() < 0.1 or air.size() >= Arms.MOST: return 0
	if air.size() >= Arms.MOST_NEAR:
		var near := 0
		for o in air.values(): if o.b == b and absf(o.from[2] - from[2]) < 60 and gap(b, o.from, from).length() < 60: near += 1
		if near >= Arms.MOST_NEAR: return 0
	var o := [floorf(from[0]), 0.0 if b >= 0 else floorf(from[1]), floorf(from[2])]
	var sh := {"id": next, "b": b, "kind": what, "k": k, "by": by, "from": from, "o": o, "p0": Vector3(from[0] - o[0], from[1] - o[1], from[2] - o[2]), "v": v, "g": Arms.pull(k, b), "t": 0.0, "all": 0.0,
		"hit": float(more.get("hit", by.get("hit", k.get("hit", 0)))), "item": more.get("item", k.get("item", "")), "near": [], "look": 0, "stop": INF, "wall": {}, "seen": [], "slow": float(more.get("slow", 0.0))}
	if more.has("free"): sh.free = true
	next += 1
	_aim(sh)
	if b >= 0: sh.seen = s.nearby.peers(b, from, Arms.SEEN)
	else: for p in s.players.values(): if p.ready and p.b == b and gap(b, p.pos, from).length() < 4000.0: sh.seen.append(p.peer)
	air[sh.id] = sh
	var who: Dictionary = s.by_id.get(by.get("player", ""), {})
	_tell(sh, "shot", [sh.id, what, b, from, v, who.get("peer", 0), more.get("n", 0)] + ([more.drift] if more.has("drift") else []))
	return sh.id

## Something that flies straight can only meet one wall, so it is looked for once.
func _aim(sh: Dictionary) -> void:
	sh.stop = INF
	sh.wall = {}
	if sh.g != 0.0 or sh.b < 0: return
	var speed: float = sh.v.length()
	var hit := Arms.wall(s.world(sh.b), int(sh.o[0]), int(sh.o[2]), sh.p0, sh.v / speed, speed * (float(sh.k.life) - sh.all))
	if hit:
		sh.stop = sh.t + hit.dist / speed
		sh.wall = hit

func gap(b: int, a: Array, z: Array) -> Vector3: # from a to z, the short way round
	return Vector3(Space.wrap_dx(Data.planets[b], z[0] - a[0]) if b >= 0 else z[0] - a[0], z[1] - a[1], z[2] - a[2])
func place(sh: Dictionary, p: Vector3) -> Array:
	return [fposmod(sh.o[0] + p.x, Data.planets[sh.b].width) if sh.b >= 0 and not Space.flat(Data.planets[sh.b]) else sh.o[0] + p.x, sh.o[1] + p.y, sh.o[2] + p.z]
func _tell(sh: Dictionary, kind: String, d: Array) -> void:
	s.send_to(sh.seen, kind, d)

func frame(dt: float) -> void:
	if smoke and smoke[0].until < s.time: smoke.pop_front()
	if air.is_empty():
		acc = 0.0
		return
	acc = minf(acc + dt, 0.5)
	for i in 2: # what is left after a long frame is caught up with in the next ones, or they would be long too
		if acc < Arms.TICK: break
		acc -= Arms.TICK
		beat += 1
		for id in air.keys(): if air.has(id): _fly(air[id])

func _fly(sh: Dictionary) -> void:
	var a := Arms.at(sh.p0, sh.v, sh.g, sh.t)
	var z := Arms.at(sh.p0, sh.v, sh.g, sh.t + Arms.TICK)
	var way := z - a
	var far := way.length()
	if far < 1e-4: # it lies there, and only its fuse burns on
		sh.all += Arms.TICK
		if sh.all >= float(sh.k.get("fuse", 0)): _end(sh, a, 0)
		return
	var dir := way / far
	var wall := {}
	if sh.g != 0.0: wall = Arms.wall(s.world(sh.b), int(sh.o[0]), int(sh.o[2]), a, dir, far) if a.y < 300 else {}
	elif sh.stop <= sh.t + Arms.TICK:
		wall = sh.wall
		wall.dist = maxf(0.0, (sh.stop - sh.t) * sh.v.length())
	if wall: far = wall.dist
	# who is in the way
	if sh.look <= beat:
		sh.look = beat + 4
		if sh.b < 0: sh.near = []
		elif sh.k.has("fuse"): sh.near = c.around(sh.b, place(sh, a), sh.v.length() * Arms.TICK * 5.0 + 4.0, sh.by, false, false) # it may turn round
		else: sh.near = c.ahead(sh.b, place(sh, a), dir, sh.v.length() * Arms.TICK * 4.0, sh.by) # only until it looks again
	var best := far
	var found := {}
	for e in sh.near:
		if not c.there(e, sh.b): continue
		var at := gap(sh.b, sh.o, c.where(e)) # its feet
		var size: Vector3 = e.size
		var r: float = float(sh.k.r) + 0.06
		var d := Arms.box(a, dir, best, at - Vector3(size.x + r, r, size.x + r), at + Vector3(size.x + r, size.y + r, size.x + r))
		if d >= 0 and (d < best or found.is_empty()):
			if e.has("p") and not c.may(sh.by, e.p): continue # flies past friends
			best = d
			found = {"e": e}
	for q in askers:
		var d: Dictionary = q.in_way(sh.b, place(sh, a), dir, best, sh)
		if d and d.dist <= best:
			best = d.dist
			found = {"part": q, "what": d.what}
	if found.has("e") and not sh.k.has("fuse"): return _meet(sh, found.e, a + dir * best, dir)
	if found.has("part"):
		found.part.shot_hit(found.what, sh, place(sh, a + dir * best))
		return _end(sh, a + dir * best, 2, -dir)
	if wall or found:
		var stop := a + dir * best
		if sh.k.has("fuse"): # it jumps, and goes on from there
			var n: Vector3 = wall.normal if wall and found.is_empty() else -dir
			var v_: Vector3 = sh.v - Vector3(0, sh.g * sh.t, 0)
			sh.p0 = stop + n * 0.05
			sh.v = Arms.bounce(v_, n) if found.is_empty() else v_ * -0.15
			if sh.v.length() < 2.2 and n.y > 0.5:
				sh.v = Vector3.ZERO
				sh.g = 0.0
			elif sh.v.length() < 0.6: sh.v = Vector3.ZERO # caught at a wall: straight down
			sh.all += sh.t + Arms.TICK # also when it is stuck in a corner, or the fuse would never end
			sh.t = 0.0
			_tell(sh, "shot_turn", [sh.id, place(sh, sh.p0), sh.v])
		else: return _end(sh, stop, 1, wall.normal)
	else: sh.t += Arms.TICK
	if sh.all + sh.t >= float(sh.k.get("fuse", sh.k.life)): _end(sh, z if not wall else sh.p0, 0)

func _meet(sh: Dictionary, e: Dictionary, at: Vector3, dir: Vector3) -> void:
	var here := place(sh, at)
	var n: float = sh.hit * Arms.faded(sh.k, gap(sh.b, sh.from, here).length())
	var head: bool = sh.k.get("head", false) and e.has("p") and here[1] - e.p.pos[1] > 1.42
	if head: n *= 1.35
	var how: String = c.strike(sh.b, e, n, "shot", sh.by, {"way": "shot", "what": sh.kind, "pos": place(sh, at - dir * 2.0), "push": dir * float(sh.k.get("push", 0)), "breaks": float(sh.k.get("breaks", 1)), "does": sh.k.get("does", []), "head": head, "slow": sh.slow})
	if how == "parried" and e.has("p") and not sh.has("back"): # back to where it came from, and now it is theirs
		sh.back = true
		sh.p0 = at - dir * 0.3
		sh.v = Vector3(-dir.x, maxf(-dir.y, 0.05), -dir.z).normalized() * sh.v.length()
		sh.by = {"player": e.p.id}
		sh.all += sh.t
		sh.t = 0.0
		sh.near = []
		sh.look = 0
		_aim(sh)
		return _tell(sh, "shot_turn", [sh.id, place(sh, sh.p0), sh.v])
	_end(sh, at, 2 if how in ["hit", "broken"] else 3, -dir)

## how: 0 it was over, 1 a block, 2 somebody, 3 somebody's shield
func _end(sh: Dictionary, at: Vector3, how: int, normal := Vector3.UP) -> void:
	air.erase(sh.id)
	var here := place(sh, at)
	_tell(sh, "shot_end", [sh.id, here, how, normal])
	if sh.k.has("burst"): boom(sh.b, place(sh, at + normal * 0.15), float(sh.k.burst[0]), float(sh.k.burst[1]) * (Fighters.MIGHT if sh.by.has("beast") else 1.0), sh.k.burst[2], sh.by)
	if how > 0 and sh.b >= 0 and sh.k.has("stays") and sh.by.has("player") and not sh.has("free") and randf() < float(sh.k.stays):
		var d := at + normal * 0.3
		s.part("drops").lay(sh.b, Vector3i(int(floor(sh.o[0] + d.x)), int(floor(d.y)), int(floor(sh.o[2] + d.z))), sh.item, 1)

## A burst. what: "fire" and "plasma" hurt, "pulse" also stops blasters, shields and turrets, "smoke" hides.
## Blocks stay whole. Whoever set it off gets half of it.
func boom(b: int, pos: Array, r: float, hit: float, what: String, by := {}) -> void:
	if what == "smoke":
		smoke.append({"b": b, "pos": pos, "r": r, "until": s.time + SMOKE})
		smoke.sort_custom(func(x, y): return x.until < y.until)
	s.send_to(s.nearby.peers(b, pos, Arms.SEEN) if b >= 0 else s.players.values().filter(func(p): return p.b == b and gap(b, p.pos, pos).length() < Arms.SEEN).map(func(p): return p.peer), "boom", [b, pos, r, what, SMOKE if what == "smoke" else 0.0])
	for q in s.parts: q.boom(b, pos, r, what, by)
	if what == "smoke" or b < 0: return
	var w: GlobeWorld = s.world(b)
	var o := Vector3i(int(floor(pos[0])), 0, int(floor(pos[2])))
	var from := Vector3(pos[0] - o.x, pos[1], pos[2] - o.z)
	for e in c.around(b, pos, r + 2.0, by, true):
		var to: Vector3 = from + gap(b, pos, c.where(e)) + Vector3(0, e.size.y * 0.55, 0)
		var way := to - from
		var d := maxf(0.0, way.length() - e.size.x)
		if d >= r: continue
		if way.length() > 0.5 and Arms.wall(w, o.x, o.z, from, way.normalized(), way.length() - 0.3): continue
		var k := Arms.burst(d, r)
		var own: bool = e.has("p") and by.get("player", "") == e.p.id
		var push := (way.normalized() + Vector3(0, 0.45, 0)) * 9.0 * k
		if hit > 0: c.strike(b, e, hit * k * (0.5 if own else 1.0), "blast", by, {"way": "blast", "what": what, "pos": pos, "push": push, "breaks": 1.6})
		if what == "pulse": c.afflict(b, e.p if e.has("p") else e.beast, "jam", 5.0, by)
const SMOKE := 12.0

## Is there smoke between these two? Creatures and turrets can't aim through it.
func hidden(b: int, from: Array, to: Array) -> bool:
	for m in smoke:
		if m.b != b or m.until < s.time: continue
		var way := gap(b, from, to)
		var mid := gap(b, from, m.pos)
		var t := clampf(mid.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		if (way * t - mid).length() < m.r * 0.85: return true
	return false
