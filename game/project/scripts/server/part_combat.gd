extends ServerPart
## Fighting. The only place where players and creatures hurt each other: blows, shots (shots.gd), shields, effects such
## as fire and stun, ammunition. Rules both sides share: scripts/arms.gd. What others may call: CONTRACTS.md section 7.
## A game says what it wants to do, this decides what happens.

const BACK := 0.5 ## seconds a message may be late
const FIGHT := 10.0 ## seconds after a blow in which somebody is still in a fight
const LOCK := 30.0 ## and in which fighting between players can't be switched off
const AMONG := 0.7 ## players hurt each other less than they hurt creatures, so a fight is more than three blows
const SAFE := 5.0 ## seconds without harm from others after waking up

var shots := Shots.new()
var ill := {} ## "p" + player id or "b" + animal -> {"b", "of": player or animal number, "fx": {effect: {"until", "by", "next"}}}
var blows: Array = [] ## swings on their way: they land a moment after the click
var deciders: Array = [] ## parts with an opinion on who may hurt whom
var told := {} ## player id -> whom they may hurt, as their game knows it

func start() -> void:
	deciders = s.having("versus")
	shots.s = s
	shots.c = self
	shots.start()

func fresh() -> Dictionary: return {"pvp": false, "mag": {}, "over": {}, "arrow": "arrow"}
func acts() -> Dictionary: return {"combat_hit": 5, "combat_guard": 1, "combat_aim": 1, "combat_draw": 1, "combat_shoot": 3, "combat_throw": 4, "combat_reload": 1, "combat_dodge": 0, "combat_pvp": 1}
func joined(p: Dictionary) -> void:
	p.erase("fight")
	tell_mine(p)
func left(p: Dictionary) -> void:
	ill.erase("p" + p.id)
	told.erase(p.id)

## What only matters while they are here. Times are in seconds of s.time.
func state(p: Dictionary) -> Dictionary:
	if not p.has("fight"): p.fight = {"wind": Arms.WIND, "calc": s.time, "spent": -9.0, "up": 0.0, "down": -9.0, "aim": false, "draw": 0.0, "load": 0.0, "loads": "", "row": 0, "with": "", "dodge": -9.0, "n": 0, "shot": -9.0,
		"last": {}, "last_at": -99.0, "gave": -99.0, "safe": 0.0, "rest": 0.0, "bits": 0}
	return p.fight
func held(p: Dictionary) -> Dictionary: return Data.item(p.inv[p.slot][0]) if p.inv[p.slot] else {}
func off(_p: Dictionary) -> Dictionary: return {}
func fighting(p: Dictionary) -> bool: return p.has("fight") and s.time - maxf(p.fight.last_at, p.fight.gave) < FIGHT
func tell_mine(p: Dictionary) -> void: s.send(p, "combat", mine(p))

func act(p: Dictionary, kind: String, a: Array) -> void:
	for i in a.size(): if kind != "combat_reload" and not (a[i] is int or a[i] is float or a[i] is bool): return
	var f := state(p)
	match kind:
		"combat_pvp":
			if not bool(a[0]) and mine(p).pvp and s.time - maxf(f.gave, f.last_at) < LOCK: s.tell(p, "You are in a fight. Try again when it has been quiet for half a minute.", "#ffd27a")
			else:
				mine(p).pvp = bool(a[0])
				p.dirty = true
			return tell_mine(p)
	if p.b < 0 or p.veh != "": return
	match kind:
		"combat_hit": swing(p, int(a[0]), int(a[1]), int(a[4]))
		"combat_guard": _guard(p, bool(a[0]))
		"combat_dodge": if can(p) and s.time - f.dodge > Arms.DODGE_GAP and spend(p, Arms.DODGE_COST):
			f.dodge = s.time + Arms.DODGE_TIME
			f.up = 0.0

func can(p: Dictionary) -> bool: return not has(p, "stun")

# ------------------------------------------------------------------ who may hurt whom
## May p hurt q? Matches decide first, then bounties and the like, then the rule: both have switched it on,
## and neither stands on claimed land or in the station.
func foes(p: Dictionary, q: Dictionary) -> bool:
	if p.id == q.id: return true
	var best := 0
	for d in deciders:
		var v: int = d.versus(p, q)
		if absi(v) > absi(best) or v == -best and v < 0: best = v
	if best != 0: return best > 0
	return mine(p).get("pvp", false) and mine(q).get("pvp", false) and _open(p) and _open(q)
func _open(p: Dictionary) -> bool: return p.b >= 0 and Data.planets[p.b].kind != "station" and not s.nations.claimed(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])))

## May this harm come to q? by: see CONTRACTS.md.
func may(by: Dictionary, q: Dictionary) -> bool:
	if q.mode == "creative": return false
	if by.has("foe"): return by.foe.call(q)
	if not by.has("player"): return true
	var p: Dictionary = s.by_id.get(by.player, {})
	return by.player == q.id or (not p.is_empty() and foes(p, q))

# ------------------------------------------------------------------ whom something can meet
## Everybody by could harm around a place: [{"p": player} or {"beast": number, "a": animal}, and "size": half the width and the height].
func around(b: int, pos: Array, r: float, by: Dictionary, own := false) -> Array:
	var out := []
	if b < 0: return out
	for q in s.players.values():
		if not q.ready or not q.started or q.b != b or q.veh != "" or (not own and by.get("player", "") == q.id): continue
		if shots.gap(b, pos, q.pos).length() < r + 1.0 and may(by, q): out.append({"p": q, "size": Vector2(0.3, 1.8)})
	if by.has("beast") or by.get("only", "") == "players": return _boxes(out)
	for id in s.beasts.get(b, {}):
		var a: Dictionary = s.beasts[b][id]
		if absf(a.z - pos[2]) > r + 4.0: continue
		var size: Array = Data.animals[a.kind].size
		var half := (float(size[0]) + maxf(float(size[0]), float(size[2]) * 0.6)) / 4.0 * float(a.get("scale", 1.0))
		if shots.gap(b, pos, [a.x, a.y, a.z]).length() < r + half + float(size[1]): out.append({"beast": id, "a": a, "size": Vector2(half, float(size[1]) * float(a.get("scale", 1.0)))})
	return _boxes(out)
func _boxes(l: Array) -> Array:
	for e in l: e.size = Vector3(e.size.x, e.size.y, e.size.x)
	return l
func there(e: Dictionary, b: int) -> bool: return (e.p.ready and e.p.b == b and e.p.veh == "") if e.has("p") else s.beasts.get(b, {}).has(e.beast)
func where(e: Dictionary) -> Array: return e.p.pos if e.has("p") else [e.a.x, e.a.y, e.a.z]

## Harm for one of them, with everything that comes with it. o: way, what, pos, push (Vector3), breaks, stun, does.
## Returns "hit", "blocked", "parried", "broken", "dodged" or "".
func strike(b: int, e: Dictionary, n: float, why: String, by: Dictionary, o: Dictionary) -> String:
	var how := "hit"
	var left_ := 0.0
	var full := 20.0
	if e.has("p"):
		var q: Dictionary = e.p
		var seq: int = q.seq
		var all := by.duplicate()
		all.merge(o, true)
		if by.has("player") and by.player != q.id: n *= AMONG
		how = s.hurt(q, n, why, all)
		left_ = 0.0 if q.seq != seq else q.hp # they are somewhere else now
	else:
		left_ = harm(b, e.beast, n, by, o)
		full = float(Data.animals[e.a.kind].health)
	var p: Dictionary = s.by_id.get(by.get("player", ""), {})
	if p and not (e.has("p") and e.p.id == p.id):
		s.send(p, "struck", [e.beast if e.has("beast") else -e.p.peer, n, maxf(0.0, left_), e.a.get("full", full) if e.has("a") else full, o.get("full", true), how, o.get("head", false)])
	if e.has("p") and how in ["hit", "broken"] and left_ > 0:
		if o.get("push", Vector3.ZERO) != Vector3.ZERO: s.send(e.p, "shove", o.push)
		if o.get("stun", 0.0) > 0: afflict(b, e.p, "stun", o.stun, by)
		if o.get("slow", 0.0) > 0: afflict(b, e.p, "slow", o.slow, by)
	if how in ["hit", "broken"] and left_ > 0 and o.get("does", []): afflict(b, e.p if e.has("p") else e.beast, o.does[0], float(o.does[1]), by)
	return how

## Harm for an animal or enemy. Returns the health it has left.
func harm(b: int, id: int, n: float, by := {}, o := {}) -> float:
	var own = s.part("creatures")
	if own and own.has_method("harm"): return own.harm(b, id, n, by, {"push": o.get("push", Vector3.ZERO), "stun": o.get("stun", 0.0), "slow": [0.5, o.slow] if o.get("slow", 0.0) > 0 else []})
	var a: Dictionary = s.beasts.get(b, {}).get(id, {})
	if a.is_empty(): return 0.0
	a.hp -= n
	a.hurt = 6.0
	a.angry = 12.0
	if a.hp > 0: return a.hp
	var k: Dictionary = Data.animals[a.kind]
	s.beasts[b].erase(id)
	ill.erase("b%d" % id)
	var p: Dictionary = s.by_id.get(by.get("player", ""), {})
	if p:
		s.send(p, "poof", [a.x, a.y, a.z])
		s.did(p, "slay", k.id)
		for d in k.drops: if randf() <= float(d.get("chance", 1)): s.give(p, d.item, int(d.count))
	return 0.0

# ------------------------------------------------------------------ shields and strength
func wind(p: Dictionary) -> float:
	var f := state(p)
	var from := maxf(f.calc, f.spent + Arms.REST)
	if s.time > from: f.wind = minf(Arms.WIND, f.wind + Arms.WIND_BACK * (0.4 if f.up > 0 else 1.0) * (s.time - from))
	f.calc = s.time
	return f.wind
func spend(p: Dictionary, n: float) -> bool:
	if n <= 0: return true
	if wind(p) < n: return false
	p.fight.wind -= n
	p.fight.spent = s.time
	s.send(p, "wind", p.fight.wind)
	return true

func _guard(p: Dictionary, on: bool) -> void:
	var f := state(p)
	if on == (f.up > 0): return
	if on:
		if not can(p) or has(p, "jam") or Arms.guard(held(p), off(p)).is_empty(): return
		f.fresh = s.time - f.down > Arms.PARRY_AGAIN
		wind(p)
		f.up = s.time
	else:
		wind(p)
		f.up = 0.0
		f.down = s.time

## Asked by hurt() before anything else. Returns [what is left of the damage, what happened].
func guarded(q: Dictionary, n: float, by: Dictionary) -> Array:
	var f := state(q)
	if by.has("player") or by.has("beast") or by.has("foe"):
		if not may(by, q): return [0.0, ""]
		if by.get("player", "") != q.id:
			if f.safe > s.time: return [0.0, ""]
			f.last = by
			f.last_at = s.time
			var p: Dictionary = s.by_id.get(by.get("player", ""), {})
			if p: state(p).gave = s.time
	if not by.has("way"): return [n, "hit"]
	if f.dodge > s.time and by.way != "blast": return [0.0, "dodged"]
	if f.up <= 0 or not by.has("pos"): return [n, "hit"]
	var g := Arms.guard(held(q), off(q))
	if g.is_empty() or (not g.shield and by.way != "melee"): return [n, "hit"]
	var from := shots.gap(q.b, q.pos, _list(by.pos))
	if Vector2(from.x, from.z).normalized().dot(Vector2(-sin(q.yaw), -cos(q.yaw))) < Arms.FRONT: return [n, "hit"]
	if g.shield and by.way != "blast" and f.get("fresh", false) and s.time - f.up < Arms.PARRY + 0.05:
		_clash(q, "parried")
		if by.way == "melee":
			var p: Dictionary = s.by_id.get(by.get("player", ""), {})
			if p: afflict(q.b, p, "stun", 0.9, {"player": q.id})
			elif by.has("beast"): harm(q.b, by.beast, 0.0, {"player": q.id}, {"stun": 1.4})
		return [0.0, "parried"]
	var cost: float = n * float(by.get("breaks", 1.0)) * Arms.WIND / g.holds
	if g.shield: _wear_off(q)
	if cost > wind(q):
		f.up = 0.0
		f.down = s.time
		f.wind = 0.0
		f.spent = s.time
		s.send(q, "wind", 0.0)
		afflict(q.b, q, "stun", Arms.BROKEN_FOR, by)
		_clash(q, "broken")
		return [n * (1.0 - g.block * 0.5), "broken"]
	spend(q, cost)
	_clash(q, "blocked")
	return [n * (1.0 - g.block), "blocked"]
func _list(v) -> Array: return [v.x, v.y, v.z] if v is Vector3 else v
func _wear_off(_q: Dictionary) -> void: pass
func _clash(q: Dictionary, how: String) -> void: near(q.b, q.pos, 48.0, "clash", [q.peer, how])
func near(b: int, pos: Array, r: float, kind: String, d: Variant) -> void:
	for p in s.players.values(): if p.ready and p.b == b and shots.gap(b, p.pos, pos).length() < r: s.send(p, kind, d)

## The last one who hurt them, if that was a moment ago.
func culprit(q: Dictionary, by: Dictionary) -> Dictionary:
	if by.has("player") or by.has("beast") or by.has("foe"): return by
	return q.fight.last if q.has("fight") and s.time - q.fight.last_at < FIGHT else by

## They lost and wake up elsewhere.
func woke(q: Dictionary) -> void:
	q.erase("fight")
	state(q).safe = s.time + SAFE
	ill.erase("p" + q.id)
	s.send(q, "fx", {})
	s.send(q, "wind", Arms.WIND)

# ------------------------------------------------------------------ blows
## A swing: at what the player looks at (kind 0 nothing, 1 an animal, 2 a player), with a move of Arms.
func swing(p: Dictionary, kind: int, id: int, move := Arms.ONE) -> void:
	var t := Time.get_ticks_msec()
	if t - p.hit < 90 or not can(p): return
	p.hit = t
	var f := state(p)
	var it := held(p)
	var name_: String = it.get("id", "")
	var since: float = (t - p.struck) / 1000.0
	var ready := Game.charge(it, since + Game.HIT_GRACE)
	p.struck = t
	f.up = 0.0
	f.safe = 0.0
	if not Arms.melee(it): it = {}
	var full := ready >= 1.0
	if not (move in [Arms.LUNGE, Arms.SLAM, Arms.SWEEP] and full and Game.is_weapon(it) and (move != Arms.LUNGE or p.anim == 2) and spend(p, Arms.MOVES[move].cost)):
		f.row = f.row % 3 + 1 if full and Game.is_weapon(it) and f.with == name_ and since < 1.0 / Game.pace(it) + Arms.CHAIN else 1
		move = f.row
	else: f.row = 0
	f.with = name_
	blows.append({"at": s.time + float(Arms.style(it).wind), "p": p, "kind": kind, "id": id, "move": move, "it": it, "full": full, "seq": p.seq, "hit": Game.hit_damage(it, ready) * float(Arms.MOVES[move].hit)})

func _land(w: Dictionary) -> void:
	var p: Dictionary = w.p
	if not p.ready or p.seq != w.seq or p.veh != "" or not can(p): return
	var st := Arms.style(w.it)
	var m: Dictionary = Arms.MOVES[w.move]
	var reach := Arms.reach(w.it, w.move)
	var ox := int(floor(p.pos[0])); var oz := int(floor(p.pos[2]))
	var eye := Vector3(p.pos[0] - ox, p.pos[1] + (1.3 if p.anim == 5 else Game.EYE), p.pos[2] - oz)
	var dir := Arms.toward(p.yaw, p.pitch)
	var by := {"player": p.id}
	var list := []
	for e in around(p.b, p.pos, reach + 3.0, by):
		var at := eye + shots.gap(p.b, p.pos, where(e)) - Vector3(0, eye.y - p.pos[1], 0) # its feet
		var spot := eye.clamp(at - Vector3(e.size.x, 0, e.size.x), at + Vector3(e.size.x, e.size.y, e.size.x)) # the closest part of it
		var way := spot - eye
		var dist := way.length()
		var aimed: bool = (w.kind == 1 and e.get("beast", -1) == w.id) or (w.kind == 2 and e.has("p") and e.p.peer == w.id)
		var mid := at + Vector3(0, e.size.y * 0.55, 0) - eye
		var angle := rad_to_deg(Vector2(dir.x, dir.z).angle_to(Vector2(mid.x, mid.z))) if Vector2(mid.x, mid.z).length() > 0.4 else 0.0
		if m.has("round"):
			if Vector2(way.x, way.z).length() > float(m.round) + (0.8 if aimed else 0.0) or absf(at.y - p.pos[1]) > 2.0: continue
		elif dist > reach + (1.0 if aimed else 0.2) or absf(angle) > (75.0 if aimed else float(m.get("arc", st.arc))): continue
		if mid.length() > 0.6:
			var stop := Arms.wall(s.world(p.b), ox, oz, eye, mid.normalized(), mid.length() - e.size.x)
			if stop: continue
		list.append([0.0 if aimed else 1.0 + absf(angle) / 90.0 + dist, e, mid])
	if list.is_empty(): return
	list.sort_custom(func(x, y): return x[0] < y[0])
	s.wear(p)
	for i in mini(list.size(), 5):
		if i > 0 and st.share <= 0 and not m.has("round"): break
		var e: Dictionary = list[i][1]
		var n: float = w.hit * (1.0 if i == 0 else maxf(st.share, 0.5 if m.has("round") else 0.0))
		var push := Vector3(list[i][2].x, 0, list[i][2].z).normalized() * (2.0 + 1.6 * float(w.it.get("breaks", 1.0))) * float(m.get("push", 1.0)) * (1.0 if w.full else 0.4)
		if st.has("back") and w.full:
			var face := Vector2(sin(e.a.yaw), cos(e.a.yaw)) if e.has("a") else Vector2(-sin(e.p.yaw), -cos(e.p.yaw))
			if face.dot(Vector2(push.x, push.z).normalized()) > 0.5: n *= st.back
		if e.has("p") and has(e.p, "stun"): n *= 1.2
		strike(p.b, e, n, "fight", by, {"way": "melee", "what": w.it.get("id", ""), "pos": p.pos, "push": push + Vector3(0, 2.0, 0), "breaks": float(w.it.get("breaks", 1.0)) * (1.0 if w.full else 0.5), "full": w.full, "stun": float(m.get("stun", 0.0)), "slow": float(m.get("slow", 0.0))})

# ------------------------------------------------------------------ effects
func has(p: Dictionary, effect: String) -> bool: return ill.has("p" + p.id) and ill["p" + p.id].fx.has(effect)

## Fire, poison, slow, stun, jam or wet, for a player (dictionary) or an animal (number).
func afflict(b: int, target: Variant, effect: String, sec: float, by := {}) -> void:
	var k := Arms.effect(effect)
	if k.is_empty() or sec <= 0: return
	var key := ""
	if target is Dictionary:
		if not may(by, target): return
		var f := state(target)
		if f.safe > s.time: return
		if effect == "stun":
			if f.rest > s.time: return
			f.rest = s.time + sec + float(k.rest)
			f.up = 0.0
			f.draw = 0.0
			f.load = 0.0
		if effect == "jam": f.up = 0.0
		key = "p" + target.id
	else:
		if effect == "stun" or effect == "jam": harm(b, target, 0.0, by, {"stun": sec})
		elif effect == "slow": harm(b, target, 0.0, by, {"slow": sec})
		if not k.has("damage") and effect != "wet": return
		key = "b%d" % target
	if not ill.has(key): ill[key] = {"b": b, "of": target, "fx": {}}
	var fx: Dictionary = ill[key].fx
	if effect == "wet": fx.erase("burn")
	fx[effect] = {"until": maxf(s.time + sec, fx.get(effect, {}).get("until", 0.0)), "by": by, "next": fx.get(effect, {}).get("next", s.time + float(k.get("every", 0)))}
	if target is Dictionary: _tell_fx(target)

func _tell_fx(p: Dictionary) -> void:
	var d := {}
	for e in ill.get("p" + p.id, {}).get("fx", {}): d[e] = ill["p" + p.id].fx[e].until - s.time
	s.send(p, "fx", d)

func _sick() -> void:
	for key in ill.keys():
		if not ill.has(key): continue
		var i: Dictionary = ill[key]
		var p: Dictionary = i.of if i.of is Dictionary else {}
		var a: Dictionary = {} if p else s.beasts.get(i.b, {}).get(i.of, {})
		if (p and not p.ready) or (not p and a.is_empty()):
			ill.erase(key)
			continue
		var news := false
		for e in i.fx.keys():
			if not i.fx.has(e): continue
			var x: Dictionary = i.fx[e]
			var k := Arms.effect(e)
			if k.get("water", false):
				var b: int = p.b if p else i.b
				var at: Array = p.pos if p else [a.x, a.y, a.z]
				if b >= 0 and Data.watery(maxi(0, s.world(b).get_block(int(floor(at[0])), int(floor(at[1] + 0.3)), int(floor(at[2]))))): x.until = 0.0
			if x.until <= s.time:
				i.fx.erase(e)
				news = true
				continue
			if not k.has("damage") or x.next > s.time: continue
			x.next += float(k.every)
			if p and p.hp - float(k.damage) < float(k.get("leaves", 0)): continue
			var body := {"p": p} if p else {"beast": i.of, "a": a}
			strike(p.b if p else i.b, body, float(k.damage), e, x.by, {"full": false})
			if not ill.has(key): break # that was the end of them
		if not ill.has(key): continue
		if i.fx.is_empty(): ill.erase(key)
		if p and news: _tell_fx(p)

## What others see of a fight: see the bits in Arms. mine_ is what the player's own game says.
func bits(p: Dictionary) -> int:
	var n: int = p.get("stance", 0) & ~(Arms.GUARD | Arms.BURNS | Arms.STUNNED | Arms.SLOWED | Arms.JAMMED | Arms.POISONED)
	if p.has("fight") and p.fight.up > 0: n |= Arms.GUARD
	if ill.has("p" + p.id):
		var fx: Dictionary = ill["p" + p.id].fx
		for e in {"burn": Arms.BURNS, "stun": Arms.STUNNED, "slow": Arms.SLOWED, "jam": Arms.JAMMED, "poison": Arms.POISONED}: if fx.has(e): n |= {"burn": Arms.BURNS, "stun": Arms.STUNNED, "slow": Arms.SLOWED, "jam": Arms.JAMMED, "poison": Arms.POISONED}[e]
	return n

# ------------------------------------------------------------------ time
func frame(dt: float) -> void:
	shots.frame(dt)
	if blows.is_empty(): return
	var now := blows.filter(func(w): return w.at <= s.time)
	if now.is_empty(): return
	blows = blows.filter(func(w): return w.at > s.time)
	for w in now: _land(w)

func step(_dt: float) -> void: if ill: _sick()

## Each game hears whom its player may hurt, when that changes: it aims at them and shows it.
func slow(_dt: float) -> void:
	for p in s.players.values():
		if not p.ready or not p.started: continue
		var l := []
		if p.b >= 0 and p.veh == "":
			for q in s.players.values(): if q.ready and q.b == p.b and q.id != p.id and q.veh == "" and shots.gap(p.b, p.pos, q.pos).length() < 90 and may({"player": p.id}, q): l.append(q.peer)
		if told.get(p.id, []) == l: continue
		told[p.id] = l
		s.send(p, "foes", l)

# ------------------------------------------------------------------ for the other parts
func shoot(b: int, from: Array, v: Vector3, what: String, by := {}, more := {}) -> int: return shots.shoot(b, from, v, what, by, more)
func boom_at(b: int, pos: Array, r: float, hit: float, what: String, by := {}) -> void: shots.boom(b, pos, r, hit, what, by)
func hidden(b: int, from: Array, to: Array) -> bool: return shots.hidden(b, from, to)
