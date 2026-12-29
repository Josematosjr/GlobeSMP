extends ServerPart
## Fighting. The only place where players and creatures hurt each other: blows, shots (shots.gd), shields, effects such
## as fire and stun, ammunition. Rules both sides share: scripts/arms.gd. What others may call: CONTRACTS.md section 7.
## A game says what it wants to do, this decides what happens.

const BACK := 0.5 ## seconds a message may be late
const FIGHT := 10.0 ## seconds after a blow in which somebody is still in a fight
const AMONG := 0.7 ## players hurt each other less than they hurt creatures, so a fight is more than three blows
const SAFE := 5.0 ## seconds without harm from others after waking up. Whoever strikes gives it up
const COME := 10.0 ## and without harm from other players after joining, while the world still builds up around them

var shots := Shots.new()
var npc: Fighters ## creatures with a person's body and weapons
var life ## server/part_creatures.gd
var ways ## server/part_ways.gd: fighting styles
var ill := {} ## "p" + player id or "b" + animal -> {"b", "of": player or animal number, "fx": {effect: {"until", "by", "next"}}}
var blows: Array = [] ## swings on their way: they land a moment after the click
var onlookers: Array = [] ## parts that want to know what happens in a fight
var deciders: Array = [] ## parts with an opinion on who may hurt whom
var told := {} ## player id -> whom they may hurt, as their game knows it

func start() -> void:
	deciders = s.having("versus")
	onlookers = s.having("clashed")
	shots.s = s
	shots.c = self
	shots.start()
	life = s.part("creatures")
	ways = s.part("ways")
	npc = Fighters.new(s, self)

func fresh() -> Dictionary: return {"mag": {}, "over": {}, "arrow": "arrow"}
func acts() -> Dictionary: return {"combat_hit": 5, "combat_guard": 1, "combat_aim": 1, "combat_draw": 1, "combat_shoot": 3, "combat_throw": 4, "combat_reload": 1, "combat_dodge": 0, "combat_why": 1}
func joined(p: Dictionary) -> void:
	p.erase("fight")
	state(p).come = s.time + COME
	if mine(p).erase("pvp"): # until version 0.11 both had to switch it on
		p.dirty = true
		if p.tut < 0: s.tell(p, "New: players can fight each other everywhere, except on somebody's own plot and in the station.", "#ffd27a")
	tell_mine(p)
func left(p: Dictionary) -> void:
	ill.erase("p" + p.id)
	told.erase(p.id)

## What only matters while they are here. Times are in seconds of s.time.
func state(p: Dictionary) -> Dictionary:
	if not p.has("fight"): p.fight = {"wind": Arms.WIND, "calc": s.time, "spent": -9.0, "up": 0.0, "down": -9.0, "aim": 0.0, "draw": 0.0, "load": 0.0, "loads": "", "loader": "", "row": 0, "with": "", "dodge": -9.0, "n": 0, "shot": -9.0,
		"riposte": -9.0, "filled": -9.0, "last": {}, "last_at": -99.0, "gave": -99.0, "safe": 0.0, "come": 0.0, "rival": "", "rival_at": -99.0, "rest": 0.0, "bits": 0}
	return p.fight
func held(p: Dictionary) -> Dictionary: return Data.item(p.inv[p.slot][0]) if p.inv[p.slot] else {}
func off(p: Dictionary) -> Dictionary: return Data.item(p.inv[Game.SLOT_OF.off][0]) if p.inv[Game.SLOT_OF.off] else {}
func fighting(p: Dictionary) -> bool: return p.has("fight") and s.time - maxf(p.fight.last_at, p.fight.gave) < FIGHT
func midway(p: Dictionary) -> Dictionary: return {"stay": "You are in a fight, so you stay in the world until it is over."} if fighting(p) else {}
## For a game that lends things: every weapon of this bag is loaded, and the own rounds are out of it. Returns what to give back().
func lend(p: Dictionary, bag: Array) -> Dictionary:
	var me := mine(p)
	var kept := {"mag": me.mag, "over": me.over, "arrow": me.arrow}
	me.mag = {}
	me.over = {}
	me.arrow = "arrow"
	for e in bag:
		var it: Dictionary = Data.item(e[0]) if e else {}
		if Arms.shoots(it): me.mag[it.id] = {"ammo": Arms.next_ammo(it, bag, ""), "n": int(it.clip)}
	tell_mine(p)
	return kept
func give_back(p: Dictionary, kept: Dictionary) -> void:
	mine(p).merge(kept, true)
	tell_mine(p)
func tell_mine(p: Dictionary) -> void: s.send(p, "combat", mine(p))

func act(p: Dictionary, kind: String, a: Array) -> void:
	for i in a.size(): if kind != "combat_reload" and not (a[i] is int or a[i] is float or a[i] is bool): return
	var f := state(p)
	match kind:
		"combat_why":
			var q: Dictionary = s.players.get(int(a[0]), {})
			var t := why_not(p, q) if q else ""
			if t: s.send(p, "tip", t)
			return
	if p.b < 0 or p.veh != "": return
	match kind:
		"combat_hit": swing(p, int(a[0]), int(a[1]), int(a[4]))
		"combat_guard": _guard(p, bool(a[0]))
		"combat_dodge": if can(p) and s.time - f.dodge > Arms.DODGE_GAP and spend(p, Arms.DODGE_COST * Ways.k(way_of(p), "dodge")):
			f.dodge = s.time + Arms.DODGE_TIME
			f.up = 0.0
			match way_of(p):
				"shade": p.slipped = s.time + Ways.SLIP
				"gun": _fill_fast(p)
		"combat_aim": f.aim = s.time if bool(a[0]) else 0.0
		"combat_draw":
			var it := held(p)
			f.draw = s.time if bool(a[0]) and can(p) and (Arms.bow(it) or Arms.heavy(it)) else 0.0
			if Arms.heavy(it):
				_off_guard(p)
				if f.draw > 0: f.draw += maxf(0.0, 1.0 / Game.pace(it) - (Time.get_ticks_msec() - p.struck) / 1000.0 - Game.HIT_GRACE) # not before it is ready
		"combat_shoot": fire(p, float(a[0]), float(a[1]), int(a[2]))
		"combat_throw": throw(p, float(a[0]), float(a[1]), int(a[2]), clampf(float(a[3]), 0.35, 1.0))
		"combat_reload": reload(p, str(a[0]))

func can(p: Dictionary) -> bool: return not has(p, "stun")
func way_of(p: Dictionary) -> String: return ways.of(p)

# ------------------------------------------------------------------ who may hurt whom
## May p hurt q? Matches decide first, then bounties and the like, then the rule: everybody may, unless one of them has
## peace: during the tutorial, in the station and on somebody's own plot. The land of a nation is open for fights,
## also between its own people.
func foes(p: Dictionary, q: Dictionary) -> bool:
	if p.id == q.id: return true
	var v := _opinion(p, q)
	return v > 0 if v != 0 else peace(p) == "" and peace(q) == ""
func _opinion(p: Dictionary, q: Dictionary) -> int:
	var best := 0
	for d in deciders:
		var v: int = d.versus(p, q)
		if absi(v) > absi(best) or v == -best and v < 0: best = v
	return best
func learning(p: Dictionary) -> bool: return not p.started or p.tut >= 0
## What keeps this player out of every fight with others, or "".
func peace(p: Dictionary) -> String:
	if learning(p): return "learning"
	if p.b < 0 or Data.planets[p.b].kind == "station": return "station"
	return "land" if s.access.holder(p.b, int(floor(p.pos[0])), int(floor(p.pos[2]))).begins_with("p:") else ""
## The same in words, for whoever struck at q and nothing happened. "" when they may.
func why_not(p: Dictionary, q: Dictionary) -> String:
	if q.mode == "creative": return "%s is in creative mode, so nothing hurts them." % q.name
	if foes(p, q): return "%s has just arrived. Give them a moment." % q.name if new_here(q) else ""
	if _opinion(p, q) < 0: return "You can't hurt %s right now." % q.name
	match peace(p):
		"learning": return "Finish the tutorial first, then you can fight other players."
		"station": return "Nobody fights in the station."
		"land": return "This is somebody's own plot. Players can't fight here."
	return "%s is still learning the basics. Nobody can hurt them yet." % q.name if peace(q) == "learning" else "%s stands on somebody's own plot. Players can't fight there." % q.name
## p struck q first. On land whose people q belongs to, that makes an outsider an enemy for a while, and its turrets
## answer: allies, envoys and friends too. People of one nation fight each other without any consequence (Jose, Dec 28).
func _raid(p: Dictionary, q: Dictionary) -> void:
	var o: String = s.access.holder(q.b, int(floor(q.pos[0])), int(floor(q.pos[2])))
	if o == "" or p.nation != "" and p.nation == q.nation or _opinion(p, q) != 0: return
	if s.access.standing_with(q, o) >= Access.ALLY and s.access.standing_with(p, o) < Access.MEMBER:
		s.access.provoke(p, q.b, int(floor(q.pos[0])), int(floor(q.pos[2])))
func new_here(q: Dictionary) -> bool: return maxf(state(q).safe, q.fight.come) > s.time
## Friends and people of one nation are only hurt by a blow that was meant for them.
func mates(p: Dictionary, q: Dictionary) -> bool: return p.nation != "" and p.nation == q.nation or s.friends.ok(p.id, q.id)
## Did one of the two hurt the other a moment ago?
func angry(p: Dictionary, q: Dictionary) -> bool:
	for a in [[p, q], [q, p]]: if a[0].has("fight") and s.time - a[0].fight.rival_at < FIGHT and a[0].fight.rival == a[1].id: return true
	return false

## May this harm come to q? by: see CONTRACTS.md.
func may(by: Dictionary, q: Dictionary) -> bool:
	if q.mode == "creative": return false
	if by.has("foe"): return by.foe.call(q)
	if by.has("beast") and life and life.has_method("may"): return life.may(s.beasts.get(q.b, {}).get(by.beast, {}), q)
	if not by.has("player"): return true
	var p: Dictionary = s.by_id.get(by.player, {})
	return by.player == q.id or (not p.is_empty() and foes(p, q))

# ------------------------------------------------------------------ whom something can meet
## Everybody by could harm around a place (ask: false leaves out whether they may): [{"p": player} or {"beast": number, "a": animal}, and "size": half the width, the height, half the width].
func around(b: int, pos: Array, r: float, by: Dictionary, own := false, ask := true) -> Array:
	var out := []
	if b < 0: return out
	var me: String = "" if own else by.get("player", "")
	for q in s.nearby.people(b, pos, r + 1.0):
		if absf(q.pos[2] - pos[2]) > r + 1.0: continue
		if not q.ready or not q.started or q.b != b or q.veh != "" or me == q.id: continue
		if shots.gap(b, pos, q.pos).length() < r + 1.0 and (not ask or may(by, q)): out.append({"p": q, "size": PERSON})
	if by.has("beast") or by.get("only", "") == "players": return out
	for q in s.part("creatures").near(b, pos, r):
		var i: int = q[1].kind
		var half: float = s.nearby.half[i]
		out.append({"beast": q[0], "a": q[1], "size": Vector3(half, s.nearby.tall[i], half)})
	return out
const PERSON := Vector3(0.3, 1.8, 0.3)
## The same, but only who could get into the way of something that flies from pos along dir in the next moment.
func ahead(b: int, pos: Array, dir: Vector3, far: float, by: Dictionary) -> Array:
	var out := []
	const STEP := 2.6 ## what somebody can move in that time, and half of their height
	var wide: float = Data.planets[b].width
	var reach := far * 0.5 + STEP
	var mid := [pos[0] + dir.x * far * 0.5, pos[1] + dir.y * far * 0.5, pos[2] + dir.z * far * 0.5]
	var mine_: String = by.get("player", "")
	for q in s.nearby.people(b, mid, reach):
		var at: Array = q.pos
		var dz: float = at[2] - mid[2]
		if absf(dz) > reach: continue
		var dx: float = at[0] - mid[0]
		if absf(dx) > wide * 0.5: dx -= signf(dx) * wide
		if absf(dx) > reach: continue
		var to := Vector3(dx, at[1] + 0.9 - mid[1], dz)
		if (to - dir * clampf(to.dot(dir), -far * 0.5, far * 0.5)).length_squared() > STEP * STEP: continue
		if q.ready and q.started and q.b == b and q.veh == "" and q.id != mine_: out.append({"p": q, "size": PERSON})
	if by.has("beast") or by.get("only", "") == "players": return out
	for id in s.nearby.beasts(b, mid, reach):
		var a: Dictionary = s.beasts[b][id]
		var dz: float = a.z - mid[2]
		var dx: float = a.x - mid[0]
		if absf(dx) > wide * 0.5: dx -= signf(dx) * wide
		if absf(dz) > reach + 6.0 or absf(dx) > reach + 6.0: continue # most are much farther away
		var half: float = s.nearby.half[a.kind]
		var tall: float = s.nearby.tall[a.kind]
		var to := Vector3(dx, a.y + tall * 0.5 - mid[1], dz)
		if (to - dir * clampf(to.dot(dir), -far * 0.5, far * 0.5)).length() < half + tall * 0.5 + 1.7: out.append({"beast": id, "a": a, "size": Vector3(half, tall, half)})
	return out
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
		if how == "hit" and all.has("way"): _clash(q, how, all)
		left_ = 0.0 if q.seq != seq else q.hp # they are somewhere else now
	else:
		var g := npc.guarded(b, e.beast, e.a, n, o)
		how = g[1]
		n = g[0]
		left_ = harm(b, e.beast, n, by, o if how in ["hit", "broken"] else {})
		full = e.a.full
	var p: Dictionary = s.by_id.get(by.get("player", ""), {})
	if p and how in ["hit", "broken"] and not (e.has("p") and e.p.id == p.id) and o.has("way"): for q in onlookers: q.clashed(p, how, o)
	if p and not (e.has("p") and e.p.id == p.id):
		s.send(p, "struck", [e.beast if e.has("beast") else -e.p.peer, n, maxf(0.0, left_), full, o.get("full", true), how, o.get("head", false)])
	if e.has("p") and how == "hit" and o.get("way", "") in ["melee", "shot"] and way_of(e.p) == "brawl":
		wind(e.p)
		e.p.fight.wind = minf(Arms.WIND, e.p.fight.wind + Ways.BACK)
		s.send(e.p, "wind", e.p.fight.wind)
	if p and how in ["hit", "broken"] and o.has("way"): _practise(p, e, o)
	if e.has("p") and how in ["hit", "broken"] and left_ > 0:
		if o.get("stun", 0.0) > 0: afflict(b, e.p, "stun", o.stun, by)
		if o.get("slow", 0.0) > 0: afflict(b, e.p, "slow", o.slow, by)
	if how in ["hit", "broken"] and left_ > 0 and o.get("does", []): afflict(b, e.p if e.has("p") else e.beast, o.does[0], float(o.does[1]), by)
	return how

## Did they just use the gift of their style on somebody who fights back?
func _practise(p: Dictionary, e: Dictionary, o: Dictionary) -> void:
	var w := way_of(p)
	if w == "" or not real(e, p): return
	var f := state(p)
	var on := false
	match w:
		"blade": on = o.get("riposte", false)
		"mark": on = o.way == "shot" and o.get("slow", 0.0) > 0
		"shade": on = o.way == "melee" and s.time - f.dodge < Ways.AFTER
		"gun": on = o.way == "shot" and s.time - f.filled < Ways.AFTER
		"brawl": on = o.get("move", 0) == Arms.THREE and o.get("full", false)
	if on: ways.practise(p, w)
func real(e: Dictionary, p: Dictionary) -> bool:
	if e.has("p"): return e.p.id != p.id
	var k: Dictionary = Data.animals[e.a.kind]
	return not k.get("post", false) and k.get("temper", "") in ["hunter", "proud"]

## Harm for an animal or enemy. Returns the health it has left.
func harm(b: int, id: int, n: float, by := {}, o := {}) -> float:
	var more := {}
	if o.get("push", Vector3.ZERO) != Vector3.ZERO: more.push = o.push
	if o.get("stun", 0.0) > 0: more.stun = o.stun
	if o.get("slow", 0.0) > 0: more.slow = [float(Arms.effect("slow").share), o.slow]
	return s.part("creatures").harm(b, id, n, s.by_id.get(by.get("player", ""), {}), more)

## The blow also pushes. by.push is a Vector3, or how hard, away from where it came from.
func shoved(q: Dictionary, by: Dictionary) -> void:
	if not by.has("push") or q.veh != "": return
	var push := Vector3.ZERO
	if by.push is Vector3: push = by.push
	elif by.has("pos"):
		var away := shots.gap(q.b, _list(by.pos), q.pos)
		push = Vector3(away.x, 0, away.z).normalized() * float(by.push) + Vector3(0, float(by.push) * 0.3, 0)
	if push != Vector3.ZERO: s.send(q, "shove", push)

# ------------------------------------------------------------------ shields and strength
func wind(p: Dictionary) -> float:
	var f := state(p)
	var from: float = f.calc if f.up > 0 else maxf(f.calc, f.spent + Arms.REST)
	if s.time > from: f.wind = Arms.wind_after(f.wind, s.time - from, f.up > 0, Ways.k(way_of(p), "hold"))
	f.calc = s.time
	return f.wind
func spend(p: Dictionary, n: float) -> bool:
	if n <= 0: return true
	if wind(p) < n: return false
	p.fight.wind -= n
	p.fight.spent = s.time
	s.send(p, "wind", p.fight.wind)
	return true

## All strength back at once.
func rested(p: Dictionary) -> void:
	wind(p)
	p.fight.wind = Arms.WIND
	s.send(p, "wind", Arms.WIND)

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
			var p: Dictionary = s.by_id.get(by.get("player", ""), {})
			if p: # whoever strikes can be struck
				state(p).safe = 0.0
				p.fight.come = 0.0
			if f.safe > s.time or p and f.come > s.time: return [0.0, ""]
			f.last = by
			f.last_at = s.time
			if p:
				p.fight.gave = s.time
				if p.fight.rival != q.id or s.time - p.fight.rival_at > FIGHT: _raid(p, q)
				if f.rival != p.id or s.time - f.rival_at > 3.0: s.send(q, "rival", p.peer)
				f.rival = p.id
				f.rival_at = s.time
	if not by.has("way"): return [n, "hit"]
	if f.dodge > s.time and by.way != "blast":
		for x in onlookers: x.clashed(q, "dodged", by)
		return [0.0, "dodged"]
	if not by.has("pos"): return [n, "hit"]
	var g := Arms.guard(held(q), off(q)) if f.up > 0 else {}
	if g.is_empty() or (not g.shield and by.way != "melee") or not _faces(q, by): return _covered(q, n, by)
	if g.shield and by.way != "blast" and f.get("fresh", false) and s.time - f.up < Arms.PARRY + 0.05:
		_clash(q, "parried", by)
		for x in onlookers: x.clashed(q, "parried", by)
		if way_of(q) == "blade": f.riposte = s.time + Ways.RIPOSTE + 0.2
		if by.way == "melee":
			var p: Dictionary = s.by_id.get(by.get("player", ""), {})
			if p: afflict(q.b, p, "stun", 0.9, {"player": q.id})
		return [0.0, "parried"]
	var cost: float = n * float(by.get("breaks", 1.0)) * Arms.WIND / g.holds * Ways.k(way_of(q), "block")
	if g.shield: _wear_off(q)
	if cost > wind(q):
		f.up = 0.0
		f.down = s.time
		f.wind = 0.0
		f.spent = s.time
		s.send(q, "wind", 0.0)
		afflict(q.b, q, "stun", Arms.BROKEN_FOR, by)
		_clash(q, "broken", by)
		return [n * (1.0 - g.block * 0.5), "broken"]
	spend(q, cost)
	_clash(q, "blocked", by)
	for x in onlookers: x.clashed(q, "blocked", by)
	if g.shield and by.get("full", true) and way_of(q) == "guard" and _real_by(q, by): ways.practise(q, "guard")
	return [n * (1.0 - g.block), "blocked"]
func _faces(q: Dictionary, by: Dictionary) -> bool:
	var from := shots.gap(q.b, q.pos, _list(by.pos))
	return Vector2(from.x, from.z).normalized().dot(Vector2(-sin(q.yaw), -cos(q.yaw))) >= Arms.FRONT
func _real_by(q: Dictionary, by: Dictionary) -> bool:
	if by.has("player"): return by.player != q.id
	var a: Dictionary = s.beasts.get(q.b, {}).get(by.get("beast", -1), {})
	return not a.is_empty() and real({"a": a}, q)

## The shield of a Vanguard also stops what is meant for a friend who stands behind it.
func _covered(q: Dictionary, n: float, by: Dictionary) -> Array:
	if by.way == "blast": return [n, "hit"]
	for p in s.nearby.people(q.b, q.pos, Ways.COVER):
		if p.id == q.id or not p.ready or p.b != q.b or not p.has("fight") or p.fight.up <= 0 or way_of(p) != "guard" or by.get("player", "") == p.id: continue
		var g := Arms.guard(held(p), off(p))
		if g.is_empty() or not g.shield or shots.gap(q.b, p.pos, q.pos).length() > Ways.COVER or not _faces(p, by): continue
		if shots.gap(q.b, p.pos, _list(by.pos)).length() > shots.gap(q.b, q.pos, _list(by.pos)).length() or _opinion(p, q) > 0 or angry(p, q): continue
		if not spend(p, n * float(by.get("breaks", 1.0)) * Arms.WIND / g.holds): continue
		_wear_off(p)
		_clash(p, "blocked", by)
		for x in onlookers: x.clashed(p, "blocked", by)
		if _real_by(q, by): ways.practise(p, "guard", 3)
		return [n * (1.0 - g.block), "blocked"]
	return [n, "hit"]
func _list(v) -> Array: return [v.x, v.y, v.z] if v is Vector3 else v
func _wear_off(q: Dictionary) -> void: s.wear(q, Game.SLOT_OF.off)
## Everybody near sees and hears it: [whose peer, how, from where]
func _clash(q: Dictionary, how: String, by := {}) -> void: near(q.b, q.pos, 48.0, "clash", [q.peer, how, _list(by.pos) if by.has("pos") else []])
func near(b: int, pos: Array, r: float, kind: String, d: Variant) -> void:
	s.send_to(s.nearby.peers(b, pos, r), kind, d)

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
	var ready := Game.charge(it, since + Game.grace(it))
	p.struck = t
	_off_guard(p)
	if not Arms.melee(it): it = {}
	var full := ready >= 1.0
	var hard := Arms.heavy(it)
	var riposte: bool = f.riposte > s.time and not hard.is_empty()
	var drawn: bool = riposte or f.draw > 0 and hard and f.with == name_ and s.time - f.draw + Game.HIT_GRACE >= float(hard.draw)
	f.draw = 0.0
	var more := 1.0
	if move == Arms.HEAVY and drawn and full and spend(p, hard.cost * Ways.k(way_of(p), "heavy")):
		f.riposte = -9.0
		if f.row == 2 and since < 1.0 / Game.pace(it) + Arms.CHAIN + float(hard.draw): more = Arms.AFTER_TWO
		f.row = 0
	elif not (move in [Arms.LUNGE, Arms.SLAM, Arms.SWEEP] and full and Game.is_weapon(it) and (move != Arms.LUNGE or p.anim == 2) and spend(p, Arms.MOVES[move].cost)):
		f.row = f.row % 3 + 1 if full and Game.is_weapon(it) and f.with == name_ and since < 1.0 / Game.pace(it) + Arms.CHAIN else 1
		move = f.row
	else: f.row = 0
	f.with = name_
	blows.append({"at": s.time + float(Arms.style(it).wind), "p": p, "kind": kind, "id": id, "move": move, "it": it, "full": full, "seq": p.seq, "riposte": riposte and move == Arms.HEAVY, "hit": Game.hit_damage(it, ready) * float(Arms.move(it, move).hit) * more})

func _land(w: Dictionary) -> void:
	var p: Dictionary = w.p
	if not p.ready or p.seq != w.seq or p.veh != "" or not can(p): return
	var st := Arms.style(w.it)
	var m: Dictionary = Arms.move(w.it, w.move)
	var reach := Arms.reach(w.it, w.move)
	var ox := int(floor(p.pos[0])); var oz := int(floor(p.pos[2]))
	var eye := Vector3(p.pos[0] - ox, p.pos[1] + (1.42 if p.anim == 5 else Game.EYE), p.pos[2] - oz)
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
			if Vector2(way.x, way.z).length() > float(m.round) + (Arms.LATE if aimed else 0.0) or absf(at.y - p.pos[1]) > 2.0: continue
		elif dist > reach + (Arms.LATE if aimed else 0.2) or absf(angle) > (75.0 if aimed else float(m.get("arc", st.arc))): continue
		if mid.length() > 0.6:
			var stop := Arms.wall(s.world(p.b), ox, oz, eye, mid.normalized(), mid.length() - e.size.x)
			if stop: continue
		if e.has("p") and not aimed and mates(p, e.p) and _opinion(p, e.p) == 0 and not angry(p, e.p): continue
		list.append([0.0 if aimed else 1.0 + absf(angle) / 90.0 + dist, e, mid])
	if list.is_empty(): return
	list.sort_custom(func(x, y): return x[0] < y[0])
	s.wear(p)
	for i in mini(list.size(), 5):
		if i > 0 and st.share <= 0 and not m.has("round"): break
		var e: Dictionary = list[i][1]
		var n: float = w.hit * (1.0 if i == 0 else maxf(st.share, 0.5 if m.has("round") else 0.0))
		var push := Vector3(list[i][2].x, 0, list[i][2].z).normalized() * (2.0 + 1.6 * float(w.it.get("breaks", 1.0))) * float(m.get("push", 1.0)) * (1.0 if w.full else 0.4) * (Ways.THROW if w.move == Arms.THREE and way_of(p) == "brawl" else 1.0)
		if st.has("back") and w.full:
			var face := Vector2(sin(e.a.yaw), cos(e.a.yaw)) if e.has("a") else Vector2(-sin(e.p.yaw), -cos(e.p.yaw))
			if face.dot(Vector2(push.x, push.z).normalized()) > 0.5: n *= st.back
		if e.has("p") and has(e.p, "stun"): n *= 1.2
		strike(p.b, e, n, "fight", by, {"way": "melee", "what": w.it.get("id", ""), "move": w.move, "riposte": w.riposte, "pos": p.pos, "push": push + Vector3(0, 2.0, 0), "breaks": float(w.it.get("breaks", 1.0)) * float(m.get("breaks", 1.0)) * (1.0 if w.full else 0.5), "full": w.full, "stun": float(m.get("stun", 0.0)), "slow": float(m.get("slow", 0.0))})

# ------------------------------------------------------------------ bows, blasters, throwing
func _eye(p: Dictionary) -> Array: return [p.pos[0], p.pos[1] + Game.EYE - (0.2 if p.anim == 5 else 0.0), p.pos[2]]

## Lets the string go or pulls the trigger. n counts this player's shots, so both sides scatter the same way.
func fire(p: Dictionary, yaw: float, pitch: float, n: int) -> void:
	var f := state(p)
	var it := held(p)
	if n <= f.n or not can(p): return
	f.n = n
	var dir := Arms.toward(yaw, clampf(pitch, -1.56, 1.56))
	var what := ""
	var hit := 0.0
	var speed := 1.0
	var calm: bool = way_of(p) == "mark" and (Arms.bow(it) and f.draw > 0 and s.time - f.draw + Game.HIT_GRACE > float(it.draw) + Ways.CALM or Arms.shoots(it) and f.aim > 0 and s.time - maxf(f.aim, f.shot) + Game.HIT_GRACE > Ways.CALM)
	if Arms.bow(it):
		var k := Arms.drawn(it, s.time - f.draw + Game.HIT_GRACE) if f.draw > 0 else 0.0
		f.draw = 0.0
		if k < Arms.BOW_LEAST: return
		var arrow := Arms.next_ammo(it, p.inv, mine(p).arrow, p.mode == "creative")
		if arrow == "": return
		if p.mode != "creative":
			Game.take_from(p.inv, arrow, 1)
			p.inv_dirty = true
		what = Data.item(arrow).shot
		hit = float(Arms.shot(what).hit) * float(it.damage) / 7.0 * Arms.bow_hit(k)
		speed = float(it.get("fast", 1.0)) * Arms.bow_speed(k)
	elif Arms.shoots(it):
		if has(p, "jam") or f.load > 0 or s.time - f.shot < 1.0 / Game.pace(it) - Game.grace(it): return
		var m: Dictionary = mine(p).mag.get(it.id, {"ammo": "", "n": 0})
		if m.n <= 0 and p.mode != "creative": return reload(p, "")
		if p.mode == "creative" and m.ammo == "": m.ammo = it.ammo[0]
		what = Data.item(m.ammo).shot
		if p.mode != "creative":
			m.n -= 1
			p.dirty = true
		hit = float(Arms.shot(what).hit)
		dir = Arms.scatter(dir, float(it.aimed if f.aim > 0 and s.time - f.aim > Arms.AIM_TIME - Game.HIT_GRACE else it.spread), n)
	else: return
	_off_guard(p)
	f.shot = s.time
	s.wear(p)
	shots.shoot(p.b, _eye(p), dir * float(Arms.shot(what).speed) * speed, what, {"player": p.id}, {"hit": hit, "n": n, "slow": Ways.PIN if calm else 0.0})

func throw(p: Dictionary, yaw: float, pitch: float, n: int, power: float) -> void:
	var f := state(p)
	var it := held(p)
	if n <= f.n or not can(p) or not Arms.throws(it) or s.time - f.shot < 1.0 / Game.pace(it) - Game.grace(it): return
	f.n = n
	f.shot = s.time
	_off_guard(p)
	if p.mode != "creative":
		var i: Array = p.inv[p.slot]
		p.inv[p.slot] = [i[0], i[1] - 1, i[2]] if i[1] > 1 else null
		p.inv_dirty = true
	var k := Arms.shot(it.shot)
	var more := {"n": n}
	if p.mode == "creative": more.free = true
	shots.shoot(p.b, _eye(p), Arms.thrown(yaw, clampf(pitch, -1.56, 1.56)) * float(k.speed) * (0.4 + 0.6 * power), it.shot, {"player": p.id}, more)

## Whoever attacks gives up their guard, and the rest after waking up.
func _off_guard(p: Dictionary) -> void:
	var f := state(p)
	f.safe = 0.0
	if f.up <= 0: return
	wind(p)
	f.down = s.time
	f.up = 0.0

## Fills the weapon in the hand. want: this ammunition, or "" to go on with the same. A full weapon changes to the next kind.
func reload(p: Dictionary, want: String) -> void:
	var it := held(p)
	var me := mine(p)
	if not it.has("ammo"): return
	var free: bool = p.mode == "creative"
	var f := state(p)
	if Arms.bow(it):
		me.arrow = want if want in it.ammo else Arms.after(it, p.inv, Arms.next_ammo(it, p.inv, me.arrow, free), free)
		p.dirty = true
		return tell_mine(p)
	if f.load > 0 or not can(p): return
	var m: Dictionary = me.mag.get(it.id, {"ammo": "", "n": 0})
	var ammo := want if want in it.ammo else ""
	if ammo == "": ammo = Arms.after(it, p.inv, m.ammo, free) if m.n >= int(it.clip) else m.ammo
	if not _has_rounds(p, ammo): ammo = Arms.next_ammo(it, p.inv, ammo, free)
	if ammo == "" or not free and not _has_rounds(p, ammo) or ammo == m.ammo and m.n >= int(it.clip): return
	var sec: float = float(it.reload) * Ways.k(way_of(p), "reload")
	f.load = s.time + sec
	f.loads = ammo
	f.loader = it.id
	loading.append(p)
	s.send(p, "loading", [it.id, ammo, sec])

## A Gunslinger's dodge fills what they hold.
func _fill_fast(p: Dictionary) -> void:
	var it := held(p)
	if not Arms.shoots(it): return
	var f := state(p)
	if f.load <= 0 and int(mine(p).mag.get(it.id, {"n": 0}).n) < int(it.clip): reload(p, "")
	if f.load <= 0: return
	f.load = s.time + Arms.DODGE_TIME
	f.filled = s.time
	s.send(p, "loading", [it.id, f.loads, Arms.DODGE_TIME])

func _has_rounds(p: Dictionary, ammo: String) -> bool: return ammo != "" and (p.mode == "creative" or mine(p).over.get(ammo, 0) > 0 or Game.count_of(p.inv, ammo) > 0)

var loading: Array = [] ## players who are filling a weapon
func _load() -> void:
	for p in loading.duplicate():
		var f := state(p)
		var it := held(p)
		if p.ready and f.load > s.time and it.get("id", "") == f.loader and can(p): continue
		loading.erase(p)
		var done: bool = f.load > 0 and f.load <= s.time and it.get("id", "") == f.loader
		f.load = 0.0
		if not p.ready: continue
		if done: _fill(p, it, f.loads)
		s.send(p, "loading", [])
		tell_mine(p)

## Rounds that don't fit, or are left of another kind, stay in the pocket as loose rounds.
func _fill(p: Dictionary, it: Dictionary, ammo: String) -> void:
	var me := mine(p)
	var m: Dictionary = me.mag.get(it.id, {"ammo": "", "n": 0})
	if m.ammo != ammo:
		if m.ammo != "" and m.n > 0: me.over[m.ammo] = int(me.over.get(m.ammo, 0)) + m.n
		m = {"ammo": ammo, "n": 0}
	var need: int = int(it.clip) - m.n
	var loose: int = me.over.get(ammo, 0)
	if p.mode == "creative": loose += need
	while loose < need and Game.count_of(p.inv, ammo) > 0:
		Game.take_from(p.inv, ammo, 1)
		p.inv_dirty = true
		loose += int(Data.item(ammo).rounds)
	m.n += mini(need, loose)
	me.over[ammo] = loose - mini(need, loose)
	if me.over[ammo] <= 0: me.over.erase(ammo)
	me.mag[it.id] = m
	p.dirty = true

# ------------------------------------------------------------------ effects
func ill_with(beast: int, effect: String) -> bool: return ill.has("b%d" % beast) and ill["b%d" % beast].fx.has(effect)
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
		if not k.has("damage") and not effect in ["wet", "jam"]: return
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
	if loading: _load()
	npc.frame()
	if blows.is_empty(): return
	var now := blows.filter(func(w): return w.at <= s.time)
	if now.is_empty(): return
	blows = blows.filter(func(w): return w.at > s.time)
	for w in now: _land(w)

func step(_dt: float) -> void: if ill: _sick()

## Each game hears whom its player may hurt, when that changes: it aims at them and shows it.
## Two who stand on free land may: that is most of them, and quickly found. Only those for whom
## something else may count (a match, a bounty) are asked about one by one, spread over the next frames.
const SIGHT := 90.0
const ASK := 8 ## players in one job
func slow(_dt: float) -> void:
	var free := {} ## planet -> [their places, their peers]
	var special := {} ## id -> true
	var here := []
	for p in s.players.values():
		if not p.ready or p.b < 0 or p.veh != "": continue
		here.append(p)
		if deciders.any(func(d): return d.has_say(p)): special[p.id] = true
		elif p.mode != "creative" and peace(p) == "":
			var f: Array = free.get_or_add(p.b, [PackedFloat64Array(), PackedInt32Array()])
			f[0].append_array([p.pos[0], p.pos[1], p.pos[2]])
			f[1].append(p.peer)
	var may_ := {} ## peer -> peers
	for b in free:
		var l := GlobeWorld.pairs(free[b][0], free[b][1], 0.0 if Space.flat(Data.planets[b]) else float(Data.planets[b].width), SIGHT)
		for i in l.size(): may_[free[b][1][i]] = l[i]
	if special.is_empty():
		for p in s.players.values(): _foes(p, may_.get(p.peer, PackedInt32Array()))
		return
	for p in s.players.values(): if p.b < 0 or p.veh != "": _foes(p, PackedInt32Array())
	for i in range(0, here.size(), ASK): s.soon("part combat", _ask_foes.bind(here.slice(i, i + ASK), special, may_))

func _ask_foes(ps: Array, special: Dictionary, may_: Dictionary) -> void:
	for p in ps:
		if not s.players.has(p.peer) or p.b < 0: continue
		var l: PackedInt32Array = may_.get(p.peer, PackedInt32Array())
		var by := {"player": p.id}
		for q in s.nearby.people(p.b, p.pos, SIGHT):
			if q.id == p.id or not (special.has(p.id) or special.has(q.id)) or not q.ready or q.b != p.b or q.veh != "": continue
			if shots.gap(p.b, p.pos, q.pos).length() < SIGHT and may(by, q): l.append(q.peer)
		l.sort()
		_foes(p, l)

func _foes(p: Dictionary, l: PackedInt32Array) -> void:
	if not p.ready or not p.started or told.get(p.id, PackedInt32Array()) == l: return
	told[p.id] = l
	s.send(p, "foes", Array(l))

# ------------------------------------------------------------------ for the other parts
func shoot(b: int, from: Array, v: Vector3, what: String, by := {}, more := {}) -> int: return shots.shoot(b, from, v, what, by, more)
func boom_at(b: int, pos: Array, r: float, hit: float, what: String, by := {}) -> void: shots.boom(b, pos, r, hit, what, by)
func hidden(b: int, from: Array, to: Array) -> bool: return shots.hidden(b, from, to)
