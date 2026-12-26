class_name Fighters
extends RefCounted
## Creatures with a person's body (hostile aliens, gladiators) fight with the same weapons, moves, shields and shots as
## players, by the same rules. Whoever steers them only says what they do; this does it: s.part("combat").npc.
## The creature carries "held" (a weapon) and "off" (a shield or "") in its dictionary. Every call returns how many
## seconds it is busy with it, or 0 when it could not begin. Nothing runs here for creatures that don't fight.

const MIGHT := 0.6 ## of a player's damage. "power" of the creature comes on top
const MISS := Vector2(4.5, 0.5) ## degrees a shot goes astray, with skill 0 and skill 1

var s
var c ## server/part_combat.gd
var due: Array = [] ## blows, arrows and throws on their way: [when, b, id, how many it had begun, Callable]

func _init(server, combat) -> void:
	s = server
	c = combat

func one(b: int, id: int) -> Dictionary: return s.beasts.get(b, {}).get(id, {})
func duel(a: Dictionary) -> Dictionary:
	if not a.has("duel"): a.duel = {"busy": 0.0, "up": 0.0, "down": -9.0, "fresh": true, "wind": Arms.WIND, "calc": s.time, "spent": -9.0, "row": 0, "begun": 0, "shot": -9.0, "left": -1, "of": "", "aim": 0.0, "dodge": 0.0, "draw": false, "n": randi() % 1000}
	return a.duel
func held(a: Dictionary) -> Dictionary: return Data.item(a.held) if a.get("held", "") else {}
func off(a: Dictionary) -> Dictionary: return Data.item(a.off) if a.get("off", "") else {}
func busy(a: Dictionary) -> float: return maxf(0.0, duel(a).busy - s.time)
func _can(a: Dictionary) -> bool: return not a.is_empty() and a.hp > 0.0 and a.get("stun", 0.0) <= 0.0 and busy(a) <= 0.0

## How far away a weapon is good for: x the closest, y the farthest, in blocks between the two.
static func span(it: Dictionary) -> Vector2:
	if Arms.bow(it): return Vector2(6, 34)
	if Arms.shoots(it): return {"rifle": Vector2(14, 55), "cannon": Vector2(7, 24)}.get(it.arm, Vector2(4, 22))
	if it.get("arm", "") == "bomb": return Vector2(7, 18)
	if it.get("arm", "") == "throw": return Vector2(4, 16)
	return Vector2(0, Arms.reach(it) - 0.4)

func _eye(a: Dictionary) -> Array: return [a.x, a.y + Creatures.tall(Data.animals[a.kind]) * 0.88, a.z]
func _begin(b: int, id: int, a: Dictionary, sec: float) -> Dictionary:
	var f := duel(a)
	f.busy = s.time + sec
	f.begun += 1
	f.draw = false
	if f.up > 0: _lower(a)
	return f
func _show(b: int, id: int, a: Dictionary, move: int) -> void: c.near(b, [a.x, a.y, a.z], 64.0, "beast_move", [id, move, a.get("held", ""), bits(a)])
func _later(sec: float, b: int, id: int, a: Dictionary, what: Callable) -> void: due.append([s.time + sec, b, id, duel(a).begun, what])

# ------------------------------------------------------------------ blows
## A blow with the weapon in its hand, the way it looks (a.yaw). move: 0 goes on with the row of three; LUNGE, SLAM and
## SWEEP of Arms cost strength like a player's, and so does HEAVY, which it draws back first for all to see.
func strike(b: int, id: int, move := 0) -> float:
	var a := one(b, id)
	if not _can(a): return 0.0
	var it := held(a)
	if not Arms.melee(it): it = {}
	var f := duel(a)
	if move in [Arms.LUNGE, Arms.SLAM, Arms.SWEEP]:
		if not _spend(a, float(Arms.MOVES[move].cost)): move = 0
	elif move == Arms.HEAVY and Arms.heavy(it) and _spend(a, float(Arms.heavy(it).cost)): return _heavy(b, id, a, it)
	else: move = 0
	if move == 0:
		f.row = f.row % 3 + 1 if s.time - f.busy < Arms.CHAIN else 1
		move = f.row
	var wind: float = float(Arms.style(it).wind) + 0.22 # a little longer than a player's, so there is something to answer
	var all := maxf(1.0 / Game.pace(it), wind + 0.3) + 0.25
	_begin(b, id, a, all)
	_show(b, id, a, move)
	_later(wind, b, id, a, _land.bind(it, move))
	return all

func _heavy(b: int, id: int, a: Dictionary, it: Dictionary) -> float:
	var back := float(Arms.heavy(it).draw) + 0.3
	var wind := float(Arms.style(it).wind)
	var f := _begin(b, id, a, back + wind + 0.7)
	f.row = 0
	f.draw = true
	_show(b, id, a, 0)
	_later(back, b, id, a, func(b_, id_, a_):
		duel(a_).draw = false
		_show(b_, id_, a_, Arms.HEAVY)
		_later(wind, b_, id_, a_, _land.bind(it, Arms.HEAVY)))
	return back + wind + 0.7

func _land(b: int, id: int, a: Dictionary, it: Dictionary, move: int) -> void:
	var st := Arms.style(it)
	var m: Dictionary = Arms.move(it, move)
	var reach := Arms.reach(it, move)
	var ox := int(floor(a.x)); var oz := int(floor(a.z))
	var from := _eye(a)
	var eye := Vector3(from[0] - ox, from[1], from[2] - oz)
	var dir := Vector2(sin(a.yaw), cos(a.yaw))
	var by := {"beast": id, "name": Data.animals[a.kind].name}
	var hits := []
	for e in c.around(b, [a.x, a.y, a.z], reach + 1.5, by):
		var at: Vector3 = Vector3(a.x - ox, a.y, a.z - oz) + c.shots.gap(b, [a.x, a.y, a.z], c.where(e))
		var way := eye.clamp(at - Vector3(e.size.x, 0, e.size.x), at + Vector3(e.size.x, e.size.y, e.size.x)) - eye
		var mid := at + Vector3(0, e.size.y * 0.55, 0) - eye
		if m.has("round"):
			if Vector2(way.x, way.z).length() > float(m.round) or absf(at.y - a.y) > 2.0: continue
		elif way.length() > reach + 0.2 or Vector2(mid.x, mid.z).length() > 0.4 and absf(rad_to_deg(dir.angle_to(Vector2(mid.x, mid.z)))) > float(m.get("arc", st.arc)): continue
		if mid.length() > 0.6 and Arms.wall(s.world(b), ox, oz, eye, mid.normalized(), mid.length() - e.size.x): continue
		hits.append([way.length(), e, mid])
	hits.sort_custom(func(x, y): return x[0] < y[0])
	for i in mini(hits.size(), 5):
		if i > 0 and st.share <= 0 and not m.has("round"): break
		var n: float = float(it.get("damage", 1.5)) * float(m.hit) * might(a) * (1.0 if i == 0 else maxf(st.share, 0.5 if m.has("round") else 0.0))
		var push := Vector3(hits[i][2].x, 0, hits[i][2].z).normalized() * (2.0 + 1.6 * float(it.get("breaks", 1.0))) * float(m.get("push", 1.0))
		var how: String = c.strike(b, hits[i][1], n, "animal", by, {"way": "melee", "what": it.get("id", ""), "pos": [a.x, a.y, a.z], "push": push + Vector3(0, 2.0, 0), "breaks": float(it.get("breaks", 1.0)) * float(m.get("breaks", 1.0)), "stun": float(m.get("stun", 0.0)), "slow": float(m.get("slow", 0.0))})
		if how == "hit" and Data.animals[a.kind].has("touch"): c.afflict(b, hits[i][1].p if hits[i][1].has("p") else hits[i][1].get("id", 0), Data.animals[a.kind].touch[0], float(Data.animals[a.kind].touch[1]), by)
		if how == "parried": return daze(b, id, a, 1.5)
func might(a: Dictionary) -> float: return MIGHT * float(a.get("power", 1.0))

## Thrown back: it stands open for a moment.
func daze(b: int, id: int, a: Dictionary, sec: float) -> void:
	var f := duel(a)
	f.busy = s.time + sec
	f.begun += 1
	f.draw = false
	f.row = 0
	if f.up > 0: _lower(a)
	c.harm(b, id, 0.0, {}, {"stun": sec})
	_show(b, id, a, Arms.BROKEN)

# ------------------------------------------------------------------ shots
## Aims at a place (the chest of somebody) and shoots, or pulls the string first, or fills the weapon when it is empty.
## go: how fast the target moves, blocks a second, to aim ahead of it. skill: 1 is a careful shot, 0 a wild one.
func shoot(b: int, id: int, to: Array, go := Vector3.ZERO, skill := 0.6) -> float:
	var a := one(b, id)
	var it := held(a) if a else {}
	if not _can(a) or not it.has("ammo") or c.ill_with(id, "jam"): return 0.0
	var f := duel(a)
	if Arms.bow(it):
		var sec: float = float(it.draw) + 0.15
		_begin(b, id, a, sec + 0.45)
		f.draw = true
		_show(b, id, a, 0)
		_later(sec, b, id, a, func(b_, id_, a_): duel(a_).draw = false; _loose(b_, id_, a_, it, to, go * 1.0, skill, float(it.get("fast", 1.0)), float(it.damage) / 7.0))
		return sec + 0.45
	if f.of != it.id:
		f.of = it.id
		f.left = int(it.clip)
	if f.left <= 0:
		f.left = int(it.clip)
		_begin(b, id, a, float(it.reload) + 0.3)
		_show(b, id, a, Arms.RELOAD)
		return float(it.reload) + 0.3
	f.left -= 1
	var wait := maxf(1.0 / Game.pace(it), 0.45)
	_begin(b, id, a, wait)
	f.aim = s.time + 2.0
	_loose(b, id, a, it, to, go, skill, 1.0, 1.0)
	return wait

func ammo(a: Dictionary, it: Dictionary) -> String: return a.ammo if a.get("ammo", "") in it.ammo else it.ammo[0]
func _loose(b: int, id: int, a: Dictionary, it: Dictionary, to: Array, go: Vector3, skill: float, fast: float, hard: float) -> void:
	var f := duel(a)
	var what: String = Data.item(ammo(a, it)).shot
	var k := Arms.shot(what)
	var from := _eye(a)
	f.n += 1
	var v := lead(c.shots.gap(b, from, to), go, float(k.speed) * fast, Arms.pull(k, b))
	v = Arms.scatter(v.normalized(), maxf(float(it.get("aimed", 0.0)), lerpf(MISS.x, MISS.y, skill)), f.n) * v.length()
	_show(b, id, a, Arms.SHOOT)
	c.shots.shoot(b, from, v, what, {"beast": id, "name": Data.animals[a.kind].name}, {"hit": float(k.hit) * hard * might(a)})

## Throws something of data/items.combat.json: a knife, a grenade, smoke. The creature's hand shows it for a moment.
func throw(b: int, id: int, to: Array, item: String) -> float:
	var a := one(b, id)
	var it := Data.item(item)
	if not _can(a) or not Arms.throws(it): return 0.0
	_begin(b, id, a, 0.9)
	c.near(b, [a.x, a.y, a.z], 64.0, "beast_move", [id, 0, item, bits(a) | Arms.AIM])
	_later(0.4, b, id, a, func(b_, id_, a_):
		var k := Arms.shot(it.shot)
		var from := _eye(a_)
		duel(a_).n += 1
		var v := lead(c.shots.gap(b_, from, to), Vector3.ZERO, float(k.speed), Arms.pull(k, b_))
		_show(b_, id_, a_, Arms.THROW)
		c.shots.shoot(b_, from, Arms.scatter(v.normalized(), 2.5, duel(a_).n) * v.length(), it.shot, {"beast": id_, "name": Data.animals[a_.kind].name}, {"hit": float(k.get("hit", 0)) * might(a_)}))
	return 0.9

## The speed something needs to meet a place, with its fall and the way the target goes. Too far: as far as it gets.
static func lead(way: Vector3, go: Vector3, speed: float, g: float) -> Vector3:
	var t := way.length() / speed
	for i in 3: t = (way + go * t).length() / speed
	var to := way + go * t
	var flat := Vector2(to.x, to.z).length()
	if g <= 0.0 or flat < 0.5: return to.normalized() * speed
	var q := speed * speed
	var root := q * q - g * (g * flat * flat + 2.0 * to.y * q)
	var rise := atan((q - sqrt(root)) / (g * flat)) if root > 0.0 else PI * 0.25
	return (Vector3(to.x, 0, to.z) / flat * cos(rise) + Vector3(0, sin(rise), 0)) * speed

# ------------------------------------------------------------------ shield, dodge, strength
func guard(b: int, id: int, on: bool) -> bool:
	var a := one(b, id)
	if a.is_empty(): return false
	var f := duel(a)
	if on == (f.up > 0.0): return on
	if on:
		if not _can(a) or c.ill_with(id, "jam") or Arms.guard(held(a), off(a)).is_empty(): return false
		_wind(a)
		f.fresh = s.time - f.down > Arms.PARRY_AGAIN
		f.up = s.time
	else: _lower(a)
	_show(b, id, a, 0)
	return on
func _lower(a: Dictionary) -> void:
	_wind(a)
	duel(a).up = 0.0
	duel(a).down = s.time

## A quick step: nothing hits it for a moment. Whoever steers it moves it, at Arms.DODGE_SPEED.
func dodge(b: int, id: int) -> float:
	var a := one(b, id)
	if not _can(a) or not _spend(a, Arms.DODGE_COST): return 0.0
	_begin(b, id, a, Arms.DODGE_TIME + 0.1).dodge = s.time + Arms.DODGE_TIME
	_show(b, id, a, Arms.DODGE)
	return Arms.DODGE_TIME + 0.1

func _wind(a: Dictionary) -> float:
	var f := duel(a)
	var from: float = f.calc if f.up > 0 else maxf(f.calc, f.spent + Arms.REST)
	if s.time > from: f.wind = Arms.wind_after(f.wind, s.time - from, f.up > 0)
	f.calc = s.time
	return f.wind
func _spend(a: Dictionary, n: float) -> bool:
	if _wind(a) < n: return false
	a.duel.wind -= n
	a.duel.spent = s.time
	return true

## Asked before a creature is harmed: [what is left of the damage, what happened]. The same rules as for a player.
func guarded(b: int, id: int, a: Dictionary, n: float, by: Dictionary) -> Array:
	if not a.has("duel") or not by.has("way"): return [n, "hit"]
	var f := duel(a)
	if f.dodge > s.time and by.way != "blast": return [0.0, "dodged"]
	if f.up <= 0 or not by.has("pos"): return [n, "hit"]
	var g := Arms.guard(held(a), off(a))
	if g.is_empty() or (not g.shield and by.way != "melee"): return [n, "hit"]
	var from: Vector3 = c.shots.gap(b, [a.x, a.y, a.z], c._list(by.pos))
	if Vector2(from.x, from.z).normalized().dot(Vector2(sin(a.yaw), cos(a.yaw))) < Arms.FRONT: return [n, "hit"]
	var cost: float = n * float(by.get("breaks", 1.0)) * Arms.WIND / g.holds
	if cost > _wind(a):
		f.wind = 0.0
		f.spent = s.time
		daze(b, id, a, Arms.BROKEN_FOR)
		_clash(b, id, a, "broken", by)
		return [n * (1.0 - g.block * 0.5), "broken"]
	_spend(a, cost)
	_clash(b, id, a, "blocked", by)
	return [n * (1.0 - g.block), "blocked"]
func _clash(b: int, id: int, a: Dictionary, how: String, by: Dictionary) -> void: c.near(b, [a.x, a.y, a.z], 48.0, "clash", [-id, how, c._list(by.pos) if by.has("pos") else []])

## What others see of it, the same bits as a player's.
func bits(a: Dictionary) -> int:
	var f := duel(a)
	return (Arms.GUARD if f.up > 0 else 0) | (Arms.AIM if f.draw or f.aim > s.time else 0) | Arms.READY | (Arms.STUNNED if a.get("stun", 0.0) > 0.0 else 0)

func frame() -> void:
	if due.is_empty(): return
	var now := due.filter(func(w): return w[0] <= s.time)
	if now.is_empty(): return
	due = due.filter(func(w): return w[0] > s.time)
	for w in now:
		var a := one(w[1], w[2])
		if a.is_empty() or a.hp <= 0.0 or a.get("stun", 0.0) > 0.0 or duel(a).begun != w[3]: continue # gone, stunned or thrown off
		w[4].call(w[1], w[2], a)
