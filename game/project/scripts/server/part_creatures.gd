extends ServerPart
## Everything alive that is not a person: where animals and enemies appear, what they do, what hurts them and what they leave.
## Other parts use harm(), near(), ray(), spawn() and remove(); CONTRACTS.md, "Creatures", has the rules. They live in
## s.beasts[planet][id] and are never saved. Nothing here changes a block: no creature can damage what somebody built.

const LAZY := 45.0 ## farther than this from everybody they think only every third step
const FAR := 72.0 ## and from here on only every sixth
const GONE := 110.0
const MOST := {"herd": 12, "night": 4, "day": 2, "cave": 4, "sea": 4, "deep": 1, "raid": 3} ## around one player, within AREA blocks
const EVERY := {"night": 7.0, "day": 40.0, "cave": 9.0, "sea": 14.0, "deep": 240.0, "raid": 150.0} ## seconds between two that appear, on average
const AREA := 70.0
const CROWD := 24 ## in a square of 128 blocks
const TOTAL := 400 ## on one world, whatever happens
const GRACE := {"arrived": 15.0, "moved": 6.0, "fell": 25.0} ## seconds in which nothing hunts a player

var mode := "normal"
var table := {} ## planet index -> {landscape: {group: [kind numbers]}}
var peace := {} ## peer -> {till: clock, seq: number of teleports, look: when the ground is looked at again, open: may be hunted here}
var clock := 0.0
var busy := {} ## peer -> how many are striking at them right now
var combat: ServerPart = null
var hurt_by := false ## the server's hurt() also wants to know who did it
var pace := {} ## player -> clock before which nothing wild starts another blow: also a group leaves room to breathe
var health := {} ## peer -> their health at the last step
var raid_due := {} ## the same for the next raiders
var deep_due := {} ## player id -> clock when the next huge one may come

func start() -> void:
	for q in s.parts: if q.name == "combat": combat = q
	for m in s.get_method_list(): if m.name == "hurt": hurt_by = m.args.size() > 3
	mode = s.store.things("wilds").get("rules", {}).get("mode", "normal")
	for i in Data.animals.size():
		var k: Dictionary = Data.animals[i]
		if k.group == "herd": continue
		for id in k.get("planets", [k.planet]):
			var b: int = Data.planet_index[id]
			if not table.has(b): table[b] = {}
			for land in k.biomes:
				var t: Dictionary = table[b].get_or_add(land, {})
				t.get_or_add(k.group, []).append(i)

var rules := {"mode": "normal"}
func kinds() -> Dictionary: return {"wilds": {"rules": rules}}

## off, calm, normal or fierce, for the whole server. It is saved.
func set_mode(m: String) -> bool:
	if not Creatures.MODES.has(m): return false
	mode = m
	rules.mode = m
	s.mark("wilds", "rules")
	if m == "off": for b in s.beasts: for id in s.beasts[b].keys(): if _kind(s.beasts[b][id]).group != "herd" and not s.beasts[b][id].kept: _vanish(b, id)
	return true

func joined(p: Dictionary) -> void: _rest(p, GRACE.arrived)
func left(p: Dictionary) -> void:
	peace.erase(p.peer)
	health.erase(p.peer)
func fell(p: Dictionary) -> void: _rest(p, GRACE.fell) ## came back after an accident
func _rest(p: Dictionary, sec: float) -> void: peace[p.peer] = {"till": clock + sec, "seq": p.seq, "look": 0.0, "open": false}

func _kind(a: Dictionary) -> Dictionary: return Data.animals[a.kind]
func _to(pl: Dictionary, a: Dictionary, pos: Array) -> Vector3: return Vector3(Space.wrap_dx(pl, pos[0] - a.x), pos[1] - a.y, pos[2] - a.z)

# ------------------------------------------------------------------ for other parts
## Puts a creature into the world for an arena, a trap or a quest. o: target (peer it goes for), only (peers it may hurt at all),
## home ([pos, radius] it never leaves), power and health (factors), loot (false: leaves nothing), held and off (what a person's body carries), gone (Callable(id, by) when it
## dies or vanishes, by {} when nobody did it), guide (Callable(pos) -> where to walk next, [] when it is there: it has somewhere
## to be, and goes for players only within heed blocks or when they hurt it). It stays until remove() or its end, and no land is closed to it. Returns its number.
func spawn(kind: String, b: int, pos: Array, o := {}) -> int:
	var i := Data.animals.find(Data.animal_by_id.get(kind))
	if i < 0 or b < 0: return 0
	s.world(b)
	var k: Dictionary = Data.animals[i]
	var id := _add(b, i, pos[0], pos[1], pos[2])
	var a: Dictionary = s.beasts[b][id]
	a.merge({"kept": true, "only": o.get("only", []), "home": o.get("home", []), "power": float(o.get("power", k.get("power", 1.0))), "loot": o.get("loot", true)}, true)
	a.hp *= float(o.get("health", 1.0))
	a.full = a.hp
	if o.has("gone"): a.gone = o.gone
	if o.has("guide"): a.merge({"guide": o.guide, "trek": clock, "heed": float(o.get("heed", 10.0))})
	if o.has("held") or o.has("off"): arm(a, o.get("held", a.get("held", "")), o.get("off", ""))
	if o.has("target"):
		a.who = o.target
		_mood(b, id, a, "hunt")
	return id

func remove(b: int, id: int) -> void: if s.beasts.get(b, {}).has(id): _vanish(b, id)

## For admins: some of a kind in front of a player, wild like all others.
func summon(p: Dictionary, kind: String, n: int) -> int:
	var i := Data.animals.find(Data.animal_by_id[kind])
	var k: Dictionary = Data.animals[i]
	var w: GlobeWorld = s.world(p.b)
	var out := 0
	for j in n:
		var far := 6.0 + float(k.size[2]) * 0.7 + j / 4
		var yaw: float = p.yaw + (j % 4 - minf(n - 1, 3) * 0.5) * 0.35
		var x := fposmod(p.pos[0] - sin(yaw) * far, float(Data.planets[p.b].width))
		var z: float = p.pos[2] - cos(yaw) * far
		var y: float = p.pos[1]
		if k.habitat == "land" or k.habitat == "shore":
			var f := _floor(w, int(floor(x)), int(floor(y + 0.2)), int(floor(z)), k, 5, 8)
			if f >= 0: y = float(f)
		var id := _add(p.b, i, x, y, z, p.peer)
		s.beasts[p.b][id].yaw = yaw
		out += 1
	return out

func clear(p: Dictionary) -> int:
	var n := 0
	if p.b < 0 or not s.beasts.has(p.b): return 0
	for id in s.beasts[p.b].keys():
		var a: Dictionary = s.beasts[p.b][id]
		if _kind(a).group != "herd" and absf(Space.wrap_dx(Data.planets[p.b], a.x - p.pos[0])) < 100 and absf(a.z - p.pos[2]) < 100:
			_vanish(p.b, id)
			n += 1
	return n

## Every creature whose body is within r of a point: [[id, creature]].
func near(b: int, pos: Array, r: float) -> Array:
	var out := []
	if not s.beasts.has(b): return out
	var pl: Dictionary = Data.planets[b]
	var all: Dictionary = s.beasts[b]
	var half: PackedFloat32Array = s.nearby.half
	var z: float = pos[2]
	for id in s.nearby.beasts(b, pos, r): # asked for by every shot, several times a second: the cheap questions first
		var a: Dictionary = all[id]
		var far := r + half[a.kind]
		if absf(z - a.z) >= far: continue
		var x := Space.wrap_dx(pl, pos[0] - a.x)
		if absf(x) >= far: continue
		var y: float = pos[1] - a.y
		if Vector3(x, y - clampf(y, 0.0, s.nearby.tall[a.kind]), z - a.z).length() < far: out.append([id, a])
	return out

## The first creature on a line: {id, dist} or {}. fat: how thick the shot is.
func ray(b: int, from: Array, dir: Vector3, far: float, fat := 0.1) -> Dictionary:
	var out := {}
	if not s.beasts.has(b): return out
	var pl: Dictionary = Data.planets[b]
	dir = dir.normalized()
	for id in s.nearby.beasts(b, [from[0] + dir.x * far * 0.5, from[1], from[2] + dir.z * far * 0.5], far * 0.5 + fat):
		var a: Dictionary = s.beasts[b][id]
		var k := _kind(a)
		var p := -_to(pl, a, from) # its feet, seen from the start of the line
		var r := Creatures.half(k) + fat
		if p.length() > far + r + Creatures.tall(k): continue
		var t := Ents.ray_box(Vector3.ZERO, dir, p + Vector3(-r, -fat, -r), p + Vector3(r, Creatures.tall(k) + fat, r))
		if t >= 0.0 and t < far:
			far = t
			out = {"id": id, "dist": t}
	return out

## The only way to hurt a creature. by: the player who did it, or {}. o: push Vector3 (blocks a second), stun seconds,
## slow [share of its speed that is left, seconds]. Returns the health left, 0 when it is dead or was not there.
func harm(b: int, id: int, dmg: float, by := {}, o := {}) -> float:
	var a: Dictionary = s.beasts.get(b, {}).get(id, {})
	if a.is_empty(): return 0.0
	var k := _kind(a)
	var big := Creatures.huge(k)
	if a.mood == "daze": dmg *= 1.5
	a.hp -= dmg
	if dmg > 0.0: a.hurt = 6.0
	if o.has("push"): a.push = (o.push as Vector3) * (0.0 if big else clampf(1.6 / maxf(0.8, Creatures.half(k) * Creatures.tall(k)), 0.15, 1.2))
	if o.has("stun") and a.stun_after < clock:
		a.stun = float(o.stun) * (0.35 if big else 1.0)
		a.stun_after = clock + a.stun + 4.0 # nobody is held still for good
		if a.mood == "wind": _mood(b, id, a, "rest", 0.5)
	if o.has("slow"): a.slow = [float(o.slow[0]), clock + float(o.slow[1])]
	if by:
		a.by[by.id] = a.by.get(by.id, 0.0) + dmg
		if not k.flees: _anger(b, id, a, by)
	if a.hp > 0.0:
		if big: _bar(b, id, a)
		return a.hp
	_dies(b, id, a, by)
	return 0.0

func _anger(b: int, id: int, a: Dictionary, p: Dictionary) -> void:
	a.angry = clock + 25.0
	a.who = p.peer
	a.sulk = 0.0
	if a.mood in ["roam", "warn", "leave"]: _mood(b, id, a, "hunt")
	var k := _kind(a)
	if not k.has("pack"): return
	for q in near(b, [a.x, a.y, a.z], 16.0): # its own kind helps
		if q[0] != id and q[1].kind == a.kind and q[1].mood == "roam":
			q[1].angry = a.angry
			q[1].who = p.peer
			_mood(b, q[0], q[1], "hunt")

func _dies(b: int, id: int, a: Dictionary, by: Dictionary) -> void:
	var k := _kind(a)
	s.beasts[b].erase(id)
	_tell(b, a, "poof", [a.x, a.y, a.z])
	if Creatures.huge(k): _tell(b, a, "boss", [id, a.kind, 0.0, a.full])
	var heirs := [by] if by else []
	if k.get("share", Creatures.huge(k)): # everybody who did their part gets loot of their own
		for q in s.players.values(): if q.ready and q != by and a.by.get(q.id, 0.0) >= a.full * 0.05: heirs.append(q)
	for p in heirs:
		if a.loot: for d in k.drops: if randf() <= float(d.get("chance", 1)): s.give(p, d.item, int(d.count) if not d.has("most") else randi_range(int(d.count), int(d.most)))
		if not k.get("post", false): s.did(p, "slay", k.get("kin", k.id))
	if a.has("gone"): a.gone.call(id, by)

func _vanish(b: int, id: int) -> void:
	var a: Dictionary = s.beasts[b][id]
	s.beasts[b].erase(id)
	_tell(b, a, "beast_gone", [id])
	if a.has("gone"): a.gone.call(id, {})

func _tell(b: int, a: Dictionary, kind: String, d: Variant) -> void:
	var to := []
	for p in s.nearby.people(b, [a.x, a.y, a.z], 90.0): if absf(Space.wrap_dx(Data.planets[b], p.pos[0] - a.x)) < 90 and absf(p.pos[2] - a.z) < 90: to.append(p.peer)
	s.send_to(to, kind, d)
func _bar(b: int, id: int, a: Dictionary) -> void: _tell(b, a, "boss", [id, a.kind, a.hp, a.full])

# ------------------------------------------------------------------ whom they may go for
const BOAT := 1.6 ## from the middle of a boat to its side, more or less
## Nobody is hunted while they learn, sit in a craft, have just arrived or stand on safe ground. A boat on the water is no safe place, see part_space.gd.
func _fair(p: Dictionary) -> bool:
	if not p.ready or not p.started or p.mode == "creative" or p.tut >= 0 or p.b < 0 or p.veh != "" and not s.part("space").afloat(p): return false
	var q: Dictionary = peace.get_or_add(p.peer, {"till": 0.0, "seq": p.seq, "look": 0.0, "open": false})
	if q.seq != p.seq: # was put somewhere else
		q.seq = p.seq
		q.look = 0.0
		q.till = maxf(q.till, clock + GRACE.moved)
	if clock < q.till: return false
	if clock >= q.look: # the ground is looked at twice a second
		q.look = clock + 0.5
		q.open = _open(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])))
	return q.open

func _open(b: int, x: int, z: int) -> bool: return Creatures.wild(b, x, z) and not s.nations.claimed(b, x, z)

func _wet(p: Dictionary) -> bool: return p.veh != "" or Data.watery(s.world(p.b).get_block(int(floor(p.pos[0])), int(floor(p.pos[1] + 0.4)), int(floor(p.pos[2]))))

func _prey(a: Dictionary, k: Dictionary, p: Dictionary) -> bool:
	if a.only: return p.peer in a.only and p.ready and p.b >= 0
	if not _fair(p) or mode == "off": return false
	return _wet(p) if k.habitat == "water" else true

## Can it see this player? Walls and smoke hide people, sneaking makes it look less far.
func _sees(b: int, a: Dictionary, k: Dictionary, p: Dictionary, d: Vector3) -> bool:
	var far := float(k.get("sight", 16.0)) * (0.5 if p.anim == 5 and a.mood != "hunt" else 1.0)
	if d.length() > far or p.get("slipped", 0.0) > s.time: return false
	if not _clear(b, a, k, p, d): return false
	return combat == null or not combat.has_method("hidden") or not combat.hidden(b, [a.x, a.y + Creatures.tall(k) * 0.8, a.z], [p.pos[0], p.pos[1] + 1.4, p.pos[2]])

## No wall between it and the player. Nothing bites through one.
func _clear(b: int, a: Dictionary, k: Dictionary, p: Dictionary, d: Vector3) -> bool:
	var from := Vector3(a.x - floorf(a.x), a.y + Creatures.tall(k) * 0.8, a.z - floorf(a.z))
	var to := Vector3(from.x + d.x, p.pos[1] + 1.4, from.z + d.z)
	return s.world(b).raycast(int(floor(a.x)), int(floor(a.z)), from, to - from, maxf(0.0, from.distance_to(to) - 0.3), false).is_empty()

## May this creature hurt this player right now? For whoever else deals its blows (the combat part).
func may(a: Dictionary, p: Dictionary) -> bool: return _prey(a, _kind(a), p)

## How hard it hits, on top of what its attack says: the server's mode, its own strength, how wild the world is.
func force(a: Dictionary) -> float: return a.power * (1.0 if a.kept else Creatures.MODES[mode][1])

# ------------------------------------------------------------------ every step
const BUNCH := 40 ## creatures that think in one go, and players that are looked after in one
## A step of everything alive on this world, in pieces that the server does one after the other (server.gd, _work).
func herd_jobs(b: int, dt: float) -> Array:
	var set_: Dictionary = s.beasts[b]
	var here: Array = s.players.values().filter(func(p): return p.ready and p.started and p.b == b and p.pos[1] < 400)
	if here.is_empty():
		for id in set_.keys(): if not set_[id].kept: set_.erase(id)
		if set_.is_empty(): return []
	var out := []
	var ids := set_.keys()
	for i in range(0, ids.size(), BUNCH): out.append(_live.bind(b, ids.slice(i, i + BUNCH), here, dt))
	for i in range(0, here.size(), BUNCH): out.append(_around.bind(b, here.slice(i, i + BUNCH), dt))
	return out
func herd(b: int, dt: float) -> void: for f in herd_jobs(b, dt): f.call() ## all of it at once

func _live(b: int, ids: Array, here: Array, dt: float) -> void:
	var pl: Dictionary = Data.planets[b]
	var w: GlobeWorld = s.worlds[b]
	var set_: Dictionary = s.beasts[b]
	if w == null: return
	here = here.filter(func(p): return p.ready and p.b == b)
	var by := {}
	var eyes := PackedFloat64Array()
	for p in here:
		by[p.peer] = p
		eyes.append(p.pos[0])
		eyes.append(p.pos[2])
	for id in ids:
		if not set_.has(id): continue
		var a: Dictionary = set_[id]
		a.wait += dt
		if a.dist > LAZY and (s.ticks + id) % (3 if a.dist < FAR else 6): continue
		var t: float = a.wait
		a.wait = 0.0
		a.still = true
		var p = by.get(a.who)
		var nd := 1e9
		if p != null: nd = Vector2(Space.wrap_dx(pl, p.pos[0] - a.x), p.pos[2] - a.z).length()
		if nd > 90 or (a.mood in ["roam", "leave"] and (s.ticks + id) % 6 == 0): # who is closest is looked up about once a second
			var n := GlobeWorld.closest(eyes, a.x, a.z, 0.0 if Space.flat(pl) else float(pl.width))
			if n >= 0:
				p = here[n]
				nd = Vector2(Space.wrap_dx(pl, p.pos[0] - a.x), p.pos[2] - a.z).length()
				a.who = p.peer
		a.dist = nd
		if (nd > GONE and not a.kept) or not w.is_loaded(int(floor(a.x)), int(floor(a.z))):
			if a.kept: continue
			set_.erase(id)
			continue
		a.hurt = maxf(0.0, a.hurt - t)
		if a.stun > 0.0:
			a.stun -= t
			_shoved(a, _kind(a), w, t)
			continue
		_think(b, id, a, p, t, w, pl)

func _around(b: int, here: Array, dt: float) -> void:
	var w: GlobeWorld = s.worlds[b]
	if w == null: return
	for p in here:
		if not p.ready or p.b != b: continue
		_wildlife(b, p, dt, w, Data.planets[b], s.beasts[b])
		_threats(b, p, dt, w, Data.planets[b], s.beasts[b])

func step(dt: float) -> void:
	clock += dt
	busy.clear()
	for p in s.players.values(): # whoever lost health, by whatever, has a moment before the next blow begins
		var was: float = health.get(p.peer, 0.0)
		if p.hp < was: pace[p.peer] = maxf(pace.get(p.peer, 0.0), clock + 1.0)
		health[p.peer] = p.hp
	for b in s.beasts: for a in s.beasts[b].values(): if a.mood in ["wind", "go"] or a.get("act", 0.0) > clock: busy[a.who] = busy.get(a.who, 0) + 1

func _mood(b: int, id: int, a: Dictionary, m: String, sec := 0.0) -> void:
	if m == "leave" and a.has("guide"): m = "roam" # it goes on where it wanted to go
	if a.mood == m and sec == 0.0: return
	var told: bool = m != a.mood and (m in ["warn", "hunt", "daze", "leave"]) and not (m == "hunt" and a.mood == "rest")
	a.mood = m
	a.t = sec
	a.since = clock
	if told: _tell(b, a, "beast_mood", [id, m, a.who])
	if m == "hunt" and Creatures.huge(_kind(a)): _bar(b, id, a)

func _think(b: int, id: int, a: Dictionary, p: Variant, dt: float, w: GlobeWorld, pl: Dictionary) -> void:
	var k := _kind(a)
	var temper: String = k.temper
	if k.get("post", false): return _posted(a, dt)
	_shoved(a, k, w, dt)
	if k.get("fades", false) and not a.kept and a.mood != "go" and Creatures.dark(pl, a.x, s.time) == false and w.sky_open(int(floor(a.x)), int(a.y + 1.0), int(floor(a.z))):
		a.fade = a.get("fade", randf_range(1.0, 9.0)) - dt # the sun takes them, one after the other
		if a.fade < 0.0:
			_vanish(b, id)
			return
	var d := _to(pl, a, p.pos) if p != null else Vector3(1e6, 0, 0)
	match a.mood:
		"roam", "leave":
			a.t -= dt
			var speed := float(k.speed) * 0.5
			if a.t <= 0.0:
				a.t = randf_range(1.5, 5.0)
				a.go = randf() < 0.6 or k.habitat == "water"
				a.yaw = randf() * TAU
			if a.mood == "leave":
				a.go = true
				speed = float(k.run)
				if p != null: a.yaw = lerp_angle(a.yaw, atan2(-d.x, -d.z), 0.5)
				if clock - a.since > 6.0:
					if a.dist > 26.0 and temper == "hunter" and not a.kept: _vanish(b, id)
					else: _mood(b, id, a, "roam")
					return
			elif temper == "shy":
				if p != null and (a.dist < 5.0 or a.hurt > 0.0) and p.mode != "creative":
					a.yaw = atan2(-d.x, -d.z)
					a.go = true
					a.t = 1.0
					speed = k.run
			elif p != null and clock > a.sulk and (temper != "calm" or a.angry > clock) and (s.ticks + id) % 3 == 0 and _prey(a, k, p):
				var close := float(k.get("space", 6.0))
				if a.angry > clock or temper == "hunter" and d.length() < a.get("heed", 1e6) and _sees(b, a, k, p, d): _mood(b, id, a, "hunt")
				elif temper == "proud" and d.length() < close and _sees(b, a, k, p, d): _mood(b, id, a, "warn")
			if a.has("guide") and a.mood == "roam": return _led(a, k, w, pl, dt)
			if a.home and a.mood == "roam": # stays around its home
				var h := _to(pl, a, a.home[0])
				if Vector2(h.x, h.z).length() > float(a.home[1]) * 0.7: a.yaw = atan2(h.x, h.z)
			if a.go and not _move(a, k, w, a.yaw, speed, dt, d.y if a.mood == "hunt" else randf_range(-0.4, 0.4) * speed): a.t = 0.0
		"warn": # shows its teeth: whoever leaves now is left alone
			a.yaw = lerp_angle(a.yaw, atan2(d.x, d.z), 0.6)
			a.still = false
			if p == null or not _prey(a, k, p) or d.length() > float(k.get("space", 6.0)) + 3.0: _mood(b, id, a, "roam")
			elif clock - a.since > float(k.get("patience", 2.2)) or d.length() < 2.2: _mood(b, id, a, "hunt")
		"hunt": _hunt(b, id, a, k, p, d, dt, w, pl)
		"wind":
			a.t -= dt
			a.still = false
			if p != null and a.t > 0.15: a.yaw = lerp_angle(a.yaw, atan2(d.x, d.z), 0.55 if not Creatures.huge(k) else 0.25) # the last moment is there to dodge
			if a.t <= 0.0: _strike(b, id, a, k, p, d, w)
		"go": _going(b, id, a, k, dt, w, pl)
		"rest", "daze":
			a.t -= dt
			if a.mood == "rest" and p != null and k.habitat != "water" and d.length() < 4.0 and not Creatures.huge(k): _move(a, k, w, atan2(-d.x, -d.z), float(k.speed) * 0.45, dt, 0.0, true)
			elif a.mood == "rest" and k.habitat == "water": _move(a, k, w, a.yaw + dt * 0.8, float(k.speed), dt, 0.0)
			if a.t <= 0.0: _mood(b, id, a, "hunt")

## One that wants to get somewhere (spawn's "guide"): a function that says for its place where to walk next, [] when it is there.
func _led(a: Dictionary, k: Dictionary, w: GlobeWorld, pl: Dictionary, dt: float) -> void:
	var to: Array = a.guide.call([a.x, a.y, a.z])
	if to.is_empty():
		a.trek = clock
		return
	var h := _to(pl, a, to)
	var from := Vector3(a.x, a.y, a.z)
	if Vector2(h.x, h.z).length() > 0.05: _move(a, k, w, atan2(h.x, h.z), minf(float(k.run), Vector2(h.x, h.z).length() / dt), dt, h.y)
	if from.distance_squared_to(Vector3(a.x, a.y, a.z)) > 0.01: a.trek = clock
	elif clock - a.get("trek", clock) > 1.0: # a ladder, water, somebody's furniture: over it, it is one block
		a.x = to[0]; a.y = to[1]; a.z = to[2]
		a.trek = clock

## Targets of a training ground ("post" in the data) stay where they were put. rail: slides to and fro, gaze: "you" or "round".
func _posted(a: Dictionary, dt: float) -> void:
	if a.has("rail"):
		a.x = a.rail.x + sin((s.time - a.rail.from) * TAU / a.rail.beat) * a.rail.wide
		a.still = false
	match a.get("gaze", ""):
		"round": a.yaw = wrapf(a.yaw + dt * 0.8, -PI, PI)
		"you":
			var p: Dictionary = s.players.get(a.only[0], {}) if a.only else {}
			if p: a.yaw = rotate_toward(a.yaw, atan2(p.pos[0] - a.x, p.pos[2] - a.z), dt * 1.3)
		_: return
	a.still = false
## One of them that shoots, with a warning before it: its first attack says how.
func fire_at(b: int, id: int, p: Dictionary, wind: float) -> void:
	var a: Dictionary = s.beasts.get(b, {}).get(id, {})
	if a.is_empty(): return
	var k := _kind(a)
	a.yaw = atan2(p.pos[0] - a.x, p.pos[2] - a.z)
	_tell(b, a, "beast_does", [id, 0, wind])
	combat.npc.later(wind, b, id, a, func(_b, _id, _a): if p.ready and p.b == b: _spit(b, id, a, k, p, k.attacks[0]))

## After somebody: gets close, waits for its turn, picks an attack that fits the distance.
func _hunt(b: int, id: int, a: Dictionary, k: Dictionary, p: Variant, d: Vector3, dt: float, w: GlobeWorld, pl: Dictionary) -> void:
	var far: float = a.heed * 1.8 if a.has("heed") else maxf(float(k.get("sight", 16.0)) * 1.6, 24.0)
	if p == null or d.length() > far or not _prey(a, k, p):
		a.sulk = clock + 5.0
		_mood(b, id, a, "roam" if d.length() > 30.0 else "leave")
		return
	if (s.ticks + id) % 5 == 0: # lost from sight for a while: gives up
		if _sees(b, a, k, p, d): a.seen = clock
		elif clock - a.seen > 6.0 and a.angry < clock:
			a.sulk = clock + 8.0
			_mood(b, id, a, "roam")
			return
	var flat := Vector2(d.x, d.z).length()
	var gap := maxf(0.0, flat - float(k.size[2]) * 0.5 - (BOAT if p.veh != "" else 0.3)) # from its nose to the player
	var high := d.y if k.habitat != "land" else absf(d.y)
	var yaw := atan2(d.x, d.z)
	if a.has("held") and combat and combat.get("npc"): # a person's body: fights like one
		if clock - a.since < 40.0 or a.kept or a.angry > clock: return FighterBrain.fight(self, b, id, a, k, p, d, gap, dt, w, pl)
	if clock > a.ready_ and (a.kept or clock > pace.get(p.peer, 0.0)) and (busy.get(p.peer, 0) < Creatures.TOGETHER or Creatures.huge(k)):
		var fit := []
		for i in k.attacks.size():
			var m: Dictionary = k.attacks[i]
			if m.do == "spit" and (combat == null or not combat.has_method("shoot")): continue
			if gap >= m.range[0] and gap <= m.range[1] and (absf(high) < 2.5 + float(m.range[1]) * 0.4 or k.habitat != "land") and absf(angle_difference(a.yaw, yaw)) < 0.9: fit.append(i)
		if fit and not _clear(b, a, k, p, d): fit.clear()
		if fit:
			a.move = fit.pick_random()
			var m: Dictionary = k.attacks[a.move]
			a.stuck = 0.0
			busy[p.peer] = busy.get(p.peer, 0) + 1
			pace[p.peer] = maxf(pace.get(p.peer, 0.0), clock + 0.35)
			_tell(b, a, "beast_does", [id, a.move, float(m.wind)])
			_mood(b, id, a, "wind", maxf(0.05, float(m.wind)))
			return
	var speed := float(k.run) * (1.6 if p.veh != "" else 1.0) # a boat is fast, so they are too
	var turn_wait: bool = busy.get(p.peer, 0) >= Creatures.TOGETHER and not Creatures.huge(k)
	var ring := float(k.get("ring", 0.0)) # some like to keep away from their prey
	if turn_wait or clock <= a.ready_: ring = maxf(ring, 4.5)
	if ring > 0.0 and gap < ring + 1.5:
		var side := 1.0 if id % 2 else -1.0
		_toward(a, k, w, yaw + side * (1.35 if gap > ring else 2.1), speed * 0.55, dt, d.y)
		a.yaw = yaw
		a.stuck = 0.0
		return
	if gap < 0.25 and absf(high) < 1.5:
		a.yaw = lerp_angle(a.yaw, yaw, 0.6)
		return
	if _toward(a, k, w, yaw, speed, dt, d.y): a.stuck = maxf(0.0, a.stuck - dt)
	else: a.stuck += dt
	if a.stuck > 5.0 or clock - a.since > 40.0: # out of reach: it won't stand there as a target
		a.stuck = 0.0
		a.angry = 0.0
		a.sulk = clock + 10.0
		_mood(b, id, a, "leave")

## Straight ahead, or around what is in the way.
func _toward(a: Dictionary, k: Dictionary, w: GlobeWorld, yaw: float, speed: float, dt: float, dy: float) -> bool:
	if clock > a.bend_until: a.bend = 0.0
	if _move(a, k, w, yaw + a.bend, speed, dt, dy): return true
	for o in [0.7, -0.7, 1.4, -1.4, 2.2, -2.2]:
		if _move(a, k, w, yaw + o, speed, dt, dy):
			a.bend = o
			a.bend_until = clock + 0.8
			return true
	return false

func _strike(b: int, id: int, a: Dictionary, k: Dictionary, p: Variant, d: Vector3, w: GlobeWorld) -> void:
	var m: Dictionary = k.attacks[a.move]
	a.ready_ = clock + float(m.rest) + randf_range(0.0, 0.6)
	if p == null:
		_mood(b, id, a, "rest", 0.5)
		return
	match m.do:
		"lunge":
			var ahead := Vector3(d.x, 0, d.z).normalized() * 0.6
			var to := [a.x + d.x + ahead.x, p.pos[1], a.z + d.z + ahead.z]
			if k.habitat != "water":
				var y := _floor(w, int(floor(to[0])), int(floor(p.pos[1] + 0.2)), int(floor(to[2])), k, 1, 6)
				if y < 0: to = [a.x + d.x, float(p.pos[1]), a.z + d.z]; y = _floor(w, int(floor(to[0])), int(floor(p.pos[1] + 0.2)), int(floor(to[2])), k, 1, 6)
				if y < 0:
					_mood(b, id, a, "rest", 0.4)
					return
				to[1] = float(y)
			else: to[1] = clampf(p.pos[1] - Creatures.tall(k) * 0.4, 2.0, Space.SEA - 0.2)
			var sec := clampf(d.length() / float(m.fast), 0.25, 0.9)
			a.path = {"from": [a.x, a.y, a.z], "to": to, "t": 0.0, "sec": sec, "high": float(m.high) if k.habitat != "water" else 0.0, "hit": {}}
			a.yaw = atan2(d.x, d.z)
			_tell(b, a, "beast_goes", [id, a.path.from, to, sec, a.path.high, a.move])
			_mood(b, id, a, "go", sec)
			return
		"charge":
			a.path = {"t": 0.0, "sec": float(m.long), "hit": {}}
			_tell(b, a, "beast_goes", [id, [], [], float(m.long), 0.0, a.move])
			_mood(b, id, a, "go", float(m.long))
			return
		"spit": _spit(b, id, a, k, p, m)
		_: _land(b, id, a, k, m)
	_mood(b, id, a, "rest", float(m.rest))

func _spit(b: int, id: int, a: Dictionary, k: Dictionary, p: Dictionary, m: Dictionary) -> void:
	var mouth := [a.x + sin(a.yaw) * float(k.size[2]) * 0.5, a.y + Creatures.tall(k) * 0.75, a.z + cos(a.yaw) * float(k.size[2]) * 0.5]
	var aim := Vector3(Space.wrap_dx(Data.planets[b], p.pos[0] - mouth[0]), p.pos[1] + 1.0 - mouth[1], p.pos[2] - mouth[2])
	combat.shoot(b, mouth, aim.normalized() * float(m.fast), m.get("shot", "gloom_orb"), {"beast": id, "hit": float(m.hit) * force(a)})

## Whoever the attack reaches now is hurt.
func _land(b: int, id: int, a: Dictionary, k: Dictionary, m: Dictionary) -> void:
	var pl: Dictionary = Data.planets[b]
	var ahead := Vector3(sin(a.yaw), 0, cos(a.yaw))
	var nose := float(k.size[2]) * 0.5
	_tell(b, a, "beast_lands", [id, a.move])
	for p in s.nearby.people(b, [a.x, a.y, a.z], nose + float(m.range[1]) + float(m.around) + 6.0):
		if p.b != b or not _prey(a, k, p): continue
		var d := _to(pl, a, p.pos)
		if d.length() > nose + float(m.range[1]) + float(m.around) + 6.0: continue
		var low := d.y > Creatures.tall(k) + 0.8 or d.y < -2.2
		if p.veh != "": d -= Vector3(d.x, 0, d.z).limit_length(BOAT) # its side is closer than the people in it
		var flat := Vector2(d.x, d.z).length()
		var hit := false
		match m.do:
			"slam": hit = flat < nose + float(m.around) and d.y < 0.55 and d.y > -2.5
			"sweep", "touch": hit = flat < maxf(nose, Creatures.half(k)) + float(m.around) and not low
			_: # in front of it: a box from its middle to the end of its reach
				var on := d.dot(ahead)
				hit = on > -0.4 and on < nose + float(m.range[1]) + 0.9 and absf(d.x * ahead.z - d.z * ahead.x) < float(k.size[0]) * 0.5 + float(m.around) and not low
		if hit and _clear(b, a, k, p, d):
			_wound(b, id, a, k, m, p)

func _wound(b: int, id: int, a: Dictionary, k: Dictionary, m: Dictionary, p: Dictionary) -> void:
	var n: float = float(m.hit) * force(a)
	var hp: float = p.hp
	var out = "hit"
	if hurt_by: out = s.callv("hurt", [p, n, "animal", {"beast": id, "name": k.name, "pos": [a.x, a.y + Creatures.tall(k) * 0.5, a.z], "push": float(m.push), "way": "touch" if m.do == "touch" else ("blast" if m.do == "slam" else "melee")}])
	else: s.hurt(p, n, "animal")
	pace[p.peer] = clock + 1.0
	if p.hp > hp: fell(p) # they went down and woke up in bed
	if out == "parried":
		a.stun = 0.0
		_mood(b, id, a, "daze", 2.0)
	elif out == "hit" and m.has("effect") and combat and combat.has_method("afflict"): combat.afflict(b, p, m.effect[0], float(m.effect[1]), {"beast": id})

## In the middle of a jump or a charge.
func _going(b: int, id: int, a: Dictionary, k: Dictionary, dt: float, w: GlobeWorld, pl: Dictionary) -> void:
	var m: Dictionary = k.attacks[a.move]
	var q: Dictionary = a.path
	a.still = false
	if m.do == "charge":
		var n := ceili(float(m.fast) * dt / 0.8)
		for i in n:
			var free := _move(a, k, w, a.yaw, float(m.fast), dt / n, 0.0)
			_land_quiet(b, id, a, k, m)
			if a.mood != "go": return
			if not free:
				_mood(b, id, a, "daze", 2.4) # ran into something
				return
		q.t += dt
		if q.t >= q.sec: _mood(b, id, a, "rest", float(m.rest))
		return
	var n := maxi(1, ceili(dt / 0.1))
	for i in n:
		q.t += dt / n
		var u := clampf(q.t / q.sec, 0.0, 1.0)
		var dx := Space.wrap_dx(pl, q.to[0] - q.from[0])
		a.x = fposmod(q.from[0] + dx * u, float(pl.width))
		a.z = q.from[2] + (q.to[2] - q.from[2]) * u
		a.y = lerpf(q.from[1], q.to[1], u) + q.high * 4.0 * u * (1.0 - u)
		if u > 0.35: _land_quiet(b, id, a, k, m)
		if a.mood != "go": return
	if q.t >= q.sec:
		_tell(b, a, "beast_lands", [id, a.move])
		_mood(b, id, a, "rest", float(m.rest))

func _land_quiet(b: int, id: int, a: Dictionary, k: Dictionary, m: Dictionary) -> void:
	var ahead := Vector3(sin(a.yaw), 0, cos(a.yaw))
	var pl: Dictionary = Data.planets[b]
	for p in s.nearby.people(b, [a.x, a.y, a.z], maxf(float(k.size[0]), float(k.size[2])) + float(m.around) + 2.0):
		if p.b != b or a.path.hit.has(p.peer) or not _prey(a, k, p): continue
		var d := _to(pl, a, p.pos)
		var on := d.dot(ahead)
		if on > -0.8 and on < float(k.size[2]) * 0.5 + 0.8 and absf(d.x * ahead.z - d.z * ahead.x) < float(k.size[0]) * 0.5 + float(m.around) and d.y < Creatures.tall(k) + 0.4 and d.y > -1.9 and _clear(b, a, k, p, d):
			a.path.hit[p.peer] = true
			_wound(b, id, a, k, m, p)

# ------------------------------------------------------------------ moving
func _shoved(a: Dictionary, k: Dictionary, w: GlobeWorld, dt: float) -> void:
	if a.push.length_squared() < 0.2: return
	var yaw: float = a.yaw
	var v: Vector3 = a.push
	_move(a, k, w, atan2(v.x, v.z), Vector2(v.x, v.z).length(), minf(dt, 0.25), 0.0, true)
	a.yaw = yaw
	a.push = v * exp(-7.0 * dt)

## One stretch of its way. False: something is there. keep: goes that way without turning.
func _move(a: Dictionary, k: Dictionary, w: GlobeWorld, yaw: float, speed: float, dt: float, dy: float, keep := false) -> bool:
	if a.slow and clock < a.slow[1]: speed *= a.slow[0]
	a.still = false
	if k.habitat == "water": return _swim(a, k, w, yaw, speed, dt, dy)
	if not keep: a.yaw = yaw
	var way := speed * dt
	var n := maxi(1, ceili(way / 0.7))
	for i in n:
		var nx: float = a.x + sin(yaw) * way / n
		var nz: float = a.z + cos(yaw) * way / n
		var ix := int(floor(nx))
		var iz := int(floor(nz))
		if not _may_enter(a, ix, iz): return i > 0
		if k.habitat == "air":
			a.x = nx; a.z = nz
			var land := w.height_at(ix, iz, a.y)
			var over := land + 9.0 + sin(s.time + a.x) * 2.0
			if a.mood in ["hunt", "rest", "wind"]: over = maxf(a.y + dy + 4.5, land + 1.5)
			if Space.sunk(Data.planets[a.b], a.y): over = minf(over, maxf(66.0, land + 1.5)) # stays below the clouds
			a.y = lerpf(a.y, over, minf(1.0, dt / n * (1.0 if a.mood == "roam" else 2.5)))
			continue
		var y := _floor(w, ix, int(floor(a.y + 0.2)), iz, k, int(k.get("climb", 1)), 3)
		if y < 0 and k.habitat == "shore" and Data.watery(w.get_block(ix, int(Space.SEA) - 1, iz)): # swims as low as it can
			a.x = nx; a.z = nz
			a.y = Space.SEA - Creatures.tall(k) * 0.62
			continue
		if y < 0: return i > 0
		if float(k.size[0]) > 1.5 and k.temper != "shy": # a wide one doesn't fit through a door
			var r := float(k.size[0]) * 0.4
			for side in [-r, r]:
				var h := w.get_block(int(floor(nx + cos(yaw) * side)), y + 1, int(floor(nz - sin(yaw) * side)))
				if h > 0 and Data.blocks[h].solid: return i > 0
		a.x = nx; a.y = float(y); a.z = nz
	return true

## Hunters stay off claimed land, out of towns and away from crash sites, and everything stays near its home.
func _may_enter(a: Dictionary, x: int, z: int) -> bool:
	if a.home and Vector2(Space.wrap_dx(Data.planets[a.b], x + 0.5 - a.home[0][0]), z + 0.5 - a.home[0][2]).length() > float(a.home[1]): return false
	if a.kept or _kind(a).temper in ["shy", "calm"]: return true
	var c := Vector2i(x >> 3, z >> 3)
	if c != a.cell:
		if not _open(a.b, x, z): return not a.open_ # one that is inside already may walk out
		a.cell = c
		a.open_ = true
	return true

## The height of the free floor near y in this column, or -1.
func _floor(w: GlobeWorld, x: int, y: int, z: int, k: Dictionary, up := 1, down := 3) -> int:
	var tall: bool = Creatures.tall(k) > 1.2 and k.temper != "shy"
	for t in range(y + up, y - down - 1, -1):
		var g := w.get_block(x, t - 1, z)
		if g <= 0 or not Data.blocks[g].solid or Data.blocks[g].get("tall", false): continue
		var h := w.get_block(x, t, z)
		if h < 0 or Data.blocks[h].solid or Data.blocks[h].shape == "liquid": continue
		if tall:
			var o := w.get_block(x, t + 1, z)
			if o > 0 and Data.blocks[o].solid: continue
		return t
	return -1

func _swim(a: Dictionary, k: Dictionary, w: GlobeWorld, yaw: float, speed: float, dt: float, dy: float) -> bool:
	var long := float(k.size[2])
	a.yaw = rotate_toward(a.yaw, yaw, float(k.get("turn", 9.0 if long < 3.0 else 1.6)) * dt)
	var way := speed * dt
	var n := maxi(1, ceili(way / 0.9))
	for i in n:
		var nx: float = a.x + sin(a.yaw) * way / n
		var nz: float = a.z + cos(a.yaw) * way / n
		var ny: float = clampf(a.y + clampf(dy, -speed * 0.6, speed * 0.6) * dt / n, 2.0, Space.SEA - maxf(0.5, Creatures.tall(k) * 0.8))
		var ahead := maxf(0.0, long * 0.5 - 0.5) if long > 3.0 else 0.0
		if not _may_enter(a, int(floor(nx)), int(floor(nz))) or not _water(w, nx + sin(a.yaw) * ahead, ny, nz + cos(a.yaw) * ahead, Creatures.tall(k)) or not _water(w, nx, ny, nz, Creatures.tall(k)):
			if long > 3.0 and _water(w, a.x, a.y + 0.6 * dt * speed, a.z, Creatures.tall(k)): a.y = minf(a.y + 0.6 * dt * speed, Space.SEA - Creatures.tall(k) * 0.8) # over what is in the way
			return i > 0
		a.x = nx; a.y = ny; a.z = nz
	return true

func _water(w: GlobeWorld, x: float, y: float, z: float, tall: float) -> bool:
	return Data.watery(w.get_block(int(floor(x)), int(floor(y)), int(floor(z)))) and Data.watery(w.get_block(int(floor(x)), int(floor(minf(y + tall, Space.SEA - 0.5))), int(floor(z))))

# ------------------------------------------------------------------ where they come from
func _add(b: int, kind: int, x: float, y: float, z: float, peer := 0) -> int:
	s.next_id += 1
	var hp := float(Data.animals[kind].health)
	s.beasts[b][s.next_id] = {"kind": kind, "b": b, "x": x, "y": y, "z": z, "yaw": randf() * TAU, "t": 0.0, "go": false, "hp": hp, "full": hp, "hurt": 0.0, "angry": 0.0, "who": peer, "dist": 0.0, "wait": 0.0, "still": false,
		"mood": "roam", "since": clock, "sulk": 0.0, "ready_": 0.0, "seen": clock, "stuck": 0.0, "bend": 0.0, "bend_until": 0.0, "move": 0, "path": {}, "push": Vector3.ZERO, "stun": 0.0, "stun_after": 0.0, "slow": [], "by": {},
		"kept": false, "only": [], "home": [], "power": 1.0, "loot": true, "cell": Vector2i(-1, -1), "open_": false}
	var k: Dictionary = Data.animals[kind]
	if k.has("arms"):
		s.beasts[b][s.next_id].power = Creatures.MODES[mode][1] * float(k.get("power", 1.0))
		if k.has("ammo"): s.beasts[b][s.next_id].ammo = k.ammo
		arm(s.beasts[b][s.next_id], _have(k.arms).pick_random(), _have(k.get("offs", [""])).pick_random())
	return s.next_id

## Gives one with a person's body something to hold: an item for the hand and a shield or "" for the other. The screen hears
## of it with its place (report.gd, put_arms): held, off, what it is doing (like a player's state) and pitch.
func arm(a: Dictionary, held: String, off := "") -> void: a.merge({"held": held, "off": "" if off and Arms.two_hands(Data.item(held)) else off, "pitch": 0.0, "main": held}, true)
func _have(l: Array) -> Array:
	var out := l.filter(func(i): return i == "" or not Data.item(i).is_empty())
	return out if out else [""]

## Creatures in the square of 128 blocks around a point. A huge one counts as four. LIMITS.md: at most 24.
func _room(set_: Dictionary, pl: Dictionary, x: float, z: float) -> int:
	var n := CROWD
	for id in s.nearby.beasts(Data.planet_index[pl.id], [x, 0.0, z], 64.0):
		var a: Dictionary = set_[id]
		if absf(a.z - z) < 64 and absf(Space.wrap_dx(pl, a.x - x)) < 64: n -= 4 if Creatures.huge(_kind(a)) else 1
	return n

func _count(set_: Dictionary, pl: Dictionary, p: Dictionary, g: String) -> int:
	var n := 0
	var x: float = p.pos[0]
	var z: float = p.pos[2]
	for id in s.nearby.beasts(p.b, p.pos, AREA):
		var a: Dictionary = set_[id]
		if absf(a.z - z) < AREA and not a.kept and Data.animals[a.kind].group == g and absf(Space.wrap_dx(pl, a.x - x)) < AREA: n += 1
	return n

## Peaceful animals of the landscape around a player.
func _wildlife(b: int, p: Dictionary, dt: float, w: GlobeWorld, pl: Dictionary, set_: Dictionary) -> void:
	if randf() > dt * 0.9 or _count(set_, pl, p, "herd") >= MOST.herd: return
	var ang := randf() * TAU
	var r := randf_range(24, 56)
	var x: float = fposmod(p.pos[0] + cos(ang) * r, pl.width)
	var z: float = p.pos[2] + sin(ang) * r
	var ix := int(floor(x))
	var iz := int(floor(z))
	if not w.is_loaded(ix, iz) or set_.size() >= TOTAL or _room(set_, pl, x, z) < 3: return
	var kinds := []
	for n in Data.biome_info(pl.id, w.biome_at(ix, iz, p.pos[1])).get("animals", []): if Data.animal_by_id.has(n) and Data.animal_by_id[n].group == "herd": kinds.append(Data.animal_by_id[n])
	if kinds.is_empty(): return
	var k: Dictionary = kinds.pick_random()
	var top := w.top_at(ix, iz, p.pos[1])
	var y := top + 1.0
	var wet: bool = Data.blocks[maxi(0, w.get_block(ix, top + 1, iz))].shape == "liquid"
	if (k.habitat == "water") != wet: return
	if wet:
		if Space.SEA - top < float(k.size[1]) + 2: return
		y = randf_range(top + 1.5, Space.SEA - float(k.size[1]))
	if k.habitat == "land" and Data.blocks[w.get_block(ix, top, iz)].get("pattern") == "leaves": return
	for i in (1 if wet or k.priority > 1 else randi_range(1, 3)): _add(b, Data.animals.find(k), x + i * 0.8, y, z, p.peer)

## What the place and the hour hold for this player: one group, or "".
func _danger(w: GlobeWorld, pl: Dictionary, p: Dictionary) -> String:
	var x := int(floor(p.pos[0]))
	var z := int(floor(p.pos[2]))
	if pl.get("liquid") and _wet(p) and w.height(x, z) < Space.SEA - 5: return "sea"
	if p.pos[1] < w.height_at(x, z, p.pos[1]) - 6 and not w.sky_open(x, int(p.pos[1]) + 2, z): return "cave"
	return "night" if Creatures.dark(pl, p.pos[0], s.time) or Space.sunk(pl, p.pos[1]) else "day"

func _threats(b: int, p: Dictionary, dt: float, w: GlobeWorld, pl: Dictionary, set_: Dictionary) -> void:
	if not table.has(b) or Creatures.MODES[mode][0] <= 0.0 or not _fair(p) or set_.size() > TOTAL: return
	var g := _danger(w, pl, p)
	var ease_ := clampf(0.35 + p.played / 3600.0, 0.35, 1.0) # the first hour is gentle
	var many: float = Creatures.MODES[mode][0] * ease_ * (1.5 if Space.sunk(pl, p.pos[1]) else 1.0) # under a sea of clouds is the worst place there is
	if g == "sea" and p.hp > 12 and w.height(int(floor(p.pos[0])), int(floor(p.pos[2]))) < Space.SEA - 22 and randf() < dt * many / EVERY.deep and clock > deep_due.get(p.id, 0.0): _appear(b, p, "deep", w, pl, set_, 1.0)
	if randf() < dt * many / EVERY[g]: _appear(b, p, g, w, pl, set_, many)
	var wild := Creatures.danger(pl, p.pos[1])
	if g in ["night", "day"] and p.hp > 10 and p.played > 900.0 and clock > raid_due.get(p.id, 0.0) and randf() < dt * many * wild[0] / EVERY.raid: _appear(b, p, "raid", w, pl, set_, 1.0)

func _appear(b: int, p: Dictionary, g: String, w: GlobeWorld, pl: Dictionary, set_: Dictionary, many: float) -> void:
	if _room(set_, pl, p.pos[0], p.pos[2]) < 4: return
	if _count(set_, pl, p, g) >= maxi(1, int(round(MOST[g] * many))): return
	for i in 8:
		var r: float = {"cave": randf_range(12, 28), "sea": randf_range(18, 34), "deep": randf_range(38, 56), "raid": randf_range(34, 46)}.get(g, randf_range(26, 44))
		var ang := randf() * TAU
		if p.veh != "" and s.part("space").track.has(p.veh): # ahead of a boat under way, or nobody at the wheel ever meets anything
			var v: Vector3 = s.part("space").track[p.veh].v
			if v.length() > 3.0: ang = atan2(v.z, v.x) + randf_range(-0.7, 0.7)
		var x := fposmod(p.pos[0] + cos(ang) * r, pl.width)
		var z: float = p.pos[2] + sin(ang) * r
		if put(b, g, x, p.pos[1], z, w, pl, p): return

## Puts one of a group on this column if something of it lives here and the spot is right.
func put(b: int, g: String, x: float, py: float, z: float, w: GlobeWorld, pl: Dictionary, p: Dictionary) -> bool:
	var ix := int(floor(x))
	var iz := int(floor(z))
	if z < 2 or z > pl.depth - 2 or not w.is_loaded(ix, iz) or not _open(b, ix, iz): return false
	for q in s.nearby.people(b, [x, 0.0, z], 18.0): if q.b == b and q != p and Vector2(Space.wrap_dx(pl, q.pos[0] - x), q.pos[2] - z).length() < 18: return false
	var land: String = Data.biome_info(pl.id, w.biome_at(ix, iz, p.pos[1])).get("id", "")
	var kinds: Array = table[b].get(land, {}).get(g, []) + table[b].get("*", {}).get(g, [])
	if kinds.is_empty(): return false
	var sum := 0.0
	for i in kinds: sum += float(Data.animals[i].get("weight", 1.0))
	var pick := randf() * sum
	var kind: int = kinds[-1]
	for i in kinds:
		pick -= float(Data.animals[i].get("weight", 1.0))
		if pick <= 0.0:
			kind = i
			break
	var k: Dictionary = Data.animals[kind]
	var y := -1.0
	if k.habitat == "water":
		var low := w.top_at(ix, iz, p.pos[1]) + 1.5
		var room := Creatures.tall(k) + (6.0 if Creatures.huge(k) else 2.0)
		if Space.SEA - low < room or not Data.watery(w.get_block(ix, int(Space.SEA) - 1, iz)): return false
		y = clampf(py - (12.0 if g == "deep" else 0.0) + randf_range(-4, 4), low, Space.SEA - room + 1.0)
		if Creatures.huge(k): # needs open sea on all sides
			var r := float(k.size[2]) * 0.6
			for o in [[r, 0.0], [-r, 0.0], [0.0, r], [0.0, -r]]: if not _water(w, x + o[0], y, z + o[1], Creatures.tall(k)): return false
	elif g == "cave":
		for t in range(int(py) + 7, int(py) - 9, -1):
			if t > 4 and _floor(w, ix, t, iz, k, 0, 0) == t and not w.sky_open(ix, t + 1, iz):
				y = float(t)
				break
		if y < 0.0: return false
	else:
		var top := w.top_at(ix, iz, p.pos[1])
		if k.habitat == "shore":
			if top + 1 < Space.SEA - 3: return false # too deep. Marshes high above the sea are fine
			y = maxf(top + 1.0, Space.SEA - Creatures.tall(k) * 0.62)
		else:
			if Data.blocks[maxi(0, w.get_block(ix, top + 1, iz))].shape == "liquid" or Data.blocks[w.get_block(ix, top, iz)].get("pattern") == "leaves": return false
			y = top + (1.0 if k.habitat != "air" else 9.0)
			if y > py + 28.0: return false # not on top of a spire far above
	if g in ["night", "cave"] and w.light_near(ix, int(y), iz).y > 0.3: return false # lamps and torches keep them away
	var pack: Array = k.get("pack", [1, 1])
	if g == "raid": pack = Creatures.danger(pl, py)[1]
	var n := 0
	for i in randi_range(int(pack[0]), int(pack[1])):
		var ox: float = x + [0.0, 1.5, -1.5, 0.5, -0.5, 2.4][i % 6]
		var oz: float = z + [0.0, 0.8, 0.8, -1.6, 2.0, 1.8][i % 6]
		var oy := y
		if i > 0 and k.has("kin"): kind = kinds.filter(func(o): return Data.animals[o].get("kin") == k.kin).pick_random() # all sorts of the same people
		if k.habitat == "land":
			oy = float(_floor(w, int(floor(ox)), int(y), int(floor(oz)), k, 2, 3))
			if oy < 0.0: continue
		_add(b, kind, fposmod(ox, pl.width), oy, oz, p.peer)
		n += 1
	if n and g == "deep": deep_due[p.id] = clock + 600.0
	if n and g == "raid": for q in s.players.values(): if q.b == b and absf(Space.wrap_dx(pl, q.pos[0] - x)) < 100 and absf(q.pos[2] - z) < 100: raid_due[q.id] = clock + 300.0
	return n > 0
