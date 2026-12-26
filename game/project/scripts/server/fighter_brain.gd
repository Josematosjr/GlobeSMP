class_name FighterBrain
## How creatures with a person's body fight (raiders, fighters of an arena). They think like a player with the same weapons:
## shooters keep their distance, walk sideways and load behind something; blades come in zigzag, strike and step back; shields
## walk on behind their shield. Wounded ones fall back once, behind smoke if they carry it. What a weapon does is decided by
## server/fighters.gd, whom they may hurt and how many at once by part_creatures.gd, the same for all creatures.
## Data: "arms" (one of them is held), "offs" (shields), "bag" (things to throw, one of each), "close" (a blade for when somebody
## comes near a shooter), "skill" 0 to 1, "mindless": walks straight on, never dodges or falls back,
## "slow": how much longer it takes between blows, "calls": shows those of its "kin" around it where the player is.

const WARN := 0.55 ## seconds they aim before the first shot

## One step of somebody who hunts. d: from it to the player, gap: blocks between the two.
static func fight(life: ServerPart, b: int, id: int, a: Dictionary, k: Dictionary, p: Dictionary, d: Vector3, gap: float, dt: float, w: GlobeWorld, pl: Dictionary) -> void:
	var npc = life.combat.npc
	var now: float = life.clock
	if not a.has("bag"): a.merge({"bag": k.get("bag", []).duplicate(), "main": a.held, "burst": 0, "aim_till": 0.0, "act": 0.0, "blind": 0.0, "skill": float(k.get("skill", 0.45)), "ready_": maxf(a.ready_, now + randf_range(1.0, 2.2))}, true) # first they look at you
	var yaw := atan2(d.x, d.z)
	a.pitch = atan2(d.y, maxf(gap, 0.5))
	if now >= a.get("peek", 0.0): # looks about four times a second, not in every step
		a.peek = now + 0.24
		a.sees = life._clear(b, a, k, p, d) and not life.combat.hidden(b, [a.x, a.y + 1.5, a.z], [p.pos[0], p.pos[1] + 1.4, p.pos[2]])
	var sees: bool = a.sees
	a.blind = 0.0 if sees else a.blind + dt
	if a.get("slip", 0.0) > now: # in the middle of a dodge
		life._move(a, k, w, a.slip_to, Arms.DODGE_SPEED, dt, 0.0, true)
		a.yaw = yaw
		return
	if k.get("calls", false) and sees and not a.has("called"): _call(life, b, id, a, k, p)
	if not k.get("mindless", false) and a.hurt > 5.6 and a.hp > 0.0 and now > a.get("slip", 0.0) + 2.5 and randf() < 0.35 + a.skill * 0.4 and npc.dodge(b, id) > 0.0:
		a.slip = now + Arms.DODGE_TIME
		a.slip_to = yaw + (1.6 if randf() < 0.5 else -1.6)
		return
	_hands(npc, a, k, gap)
	var shoots: bool = not Arms.melee(Data.item(a.held))
	var span := Fighters.span(Data.item(a.held))
	_walk(life, npc, b, id, a, k, p, d, gap, dt, w, pl, shoots, span)
	if absf(angle_difference(a.yaw, yaw)) < 1.2: a.yaw = yaw
	if npc.busy(a) > 0.0: return
	if a.plan[0] == "cover":
		if shoots and a.has("duel") and a.duel.left == 0: npc.shoot(b, id, [0, 0, 0]) # loads
		return
	var to := [p.pos[0], p.pos[1] + 1.1, p.pos[2]]
	if a.burst > 0 and shoots and sees: # goes on with what it began
		_shoot(npc, b, id, a, p, to)
		if a.burst <= 0: a.ready_ = now + randf_range(1.1, 2.0)
		return
	if now < a.ready_: return
	var turn: bool = a.kept or now > life.pace.get(p.peer, 0.0)
	if not turn or life.busy.get(p.peer, 0) >= Creatures.TOGETHER: return _shield(npc, b, id, a, gap)
	if a.bag and now > a.get("threw", 0.0): # somebody behind a wall gets a grenade, somebody far away a knife
		for it in a.bag:
			var r := Fighters.span(Data.item(it))
			if gap < r.x or gap > r.y or it == "smoke_bomb": continue
			if (a.blind > 2.5) == (Data.item(it).arm == "bomb") and npc.throw(b, id, to, it) > 0.0:
				a.bag.erase(it)
				a.threw = now + 9.0
				return _began(life, a, p, 1.4, 1.5)
	if not sees: return
	if shoots:
		if gap > span.y or (gap < span.x and gap > 3.0 and span.x < 10.0): return
		if a.aim_till <= 0.0: # raises the weapon, so one sees it coming
			a.aim_till = now + WARN
			npc.duel(a).aim = npc.s.time + WARN + 1.0
			npc._show(b, id, a, 0)
			life._tell(b, a, "beast_does", [id, -1, WARN])
			return
		if now < a.aim_till: return
		a.aim_till = 0.0
		var it := Data.item(a.held)
		a.burst = 1 if Arms.bow(it) or it.arm in ["rifle", "cannon"] else randi_range(2, 4)
		_shoot(npc, b, id, a, p, to)
		if a.burst <= 0: a.ready_ = now + npc.busy(a) + randf_range(1.2, 2.2)
		return _began(life, a, p, 0.9, 0.0)
	var move := 0
	if gap > span.y:
		if gap < span.y + 1.0 and randf() < 0.3: move = Arms.LUNGE
		else: return _shield(npc, b, id, a, gap)
	elif randf() < 0.22: move = Arms.HEAVY # drawn back for all to see
	elif randf() < 0.12: move = Arms.SWEEP
	var sec: float = npc.strike(b, id, move)
	if sec <= 0.0: return
	var again: bool = npc.duel(a).row < 3 and randf() < a.skill # up to three in a row, like a player
	_began(life, a, p, sec, 0.0 if again else randf_range(0.7, 1.5) * float(k.get("slow", 1.0)))

## Raises an arm and calls once: everybody of its people within 28 blocks comes.
static func _call(life: ServerPart, b: int, id: int, a: Dictionary, k: Dictionary, p: Dictionary) -> void:
	a.called = true
	a.ready_ = maxf(a.ready_, life.clock + 1.6)
	life._tell(b, a, "beast_mood", [id, "warn", a.who])
	for q in life.near(b, [a.x, a.y, a.z], 28.0):
		if q[0] == id or q[1].mood != "roam" or Data.animals[q[1].kind].get("kin", "") != k.kin: continue
		q[1].angry = life.clock + 20.0
		q[1].who = p.peer
		life._mood(b, q[0], q[1], "hunt")

## Loads, shoots or pulls the string, at where the player will be.
static func _shoot(npc, b: int, id: int, a: Dictionary, p: Dictionary, to: Array) -> void:
	npc.shoot(b, id, to, p.get("vel", Vector3.ZERO), a.skill)
	a.burst -= 1
	if a.has("duel") and a.duel.left == 0:
		a.burst = 0
		a.empty = true

## Counts as a blow for everybody who hunts this player: they take turns.
static func _began(life: ServerPart, a: Dictionary, p: Dictionary, sec: float, rest: float) -> void:
	a.act = life.clock + sec
	if rest > 0.0: a.ready_ = life.clock + sec + rest
	life.busy[p.peer] = life.busy.get(p.peer, 0) + 1
	life.pace[p.peer] = maxf(life.pace.get(p.peer, 0.0), life.clock + sec + 0.7)

static func _shield(npc, b: int, id: int, a: Dictionary, gap: float) -> void:
	if a.off == "" or npc.busy(a) > 0.0: return
	var up: bool = npc.duel(a).up > 0.0
	if gap > 16.0: if up: npc.guard(b, id, false)
	elif not up and npc._wind(a) > 45.0: npc.guard(b, id, true)
	elif up and npc._wind(a) < 15.0: npc.guard(b, id, false)

## A shooter who is reached takes out a blade, and puts it away again.
static func _hands(npc, a: Dictionary, k: Dictionary, gap: float) -> void:
	if not k.has("close") or npc.busy(a) > 0.0: return
	if a.held == a.main and gap < 2.2: a.held = life_has(k.close, a.main)
	elif a.held != a.main and gap > 5.5: a.held = a.main
	else: return
	a.burst = 0
	a.aim_till = 0.0
static func life_has(id: String, or_: String) -> String: return id if not Data.item(id).is_empty() else or_

# ------------------------------------------------------------------ where they go
static func _walk(life: ServerPart, npc, b: int, id: int, a: Dictionary, k: Dictionary, p: Dictionary, d: Vector3, gap: float, dt: float, w: GlobeWorld, pl: Dictionary, shoots: bool, span: Vector2) -> void:
	var yaw := atan2(d.x, d.z)
	var now: float = life.clock
	var plan: Array = a.get("plan", ["", 0.0, 1.0]) # what, until when, which side
	var near := clampf(span.x + 5.0, 8.0, 17.0) if shoots else 0.0
	if k.get("mindless", false): plan = ["", now + 1.0, 1.0]
	elif a.hp < a.full * 0.35 and not a.has("fled"):
		a.fled = true
		if "smoke_bomb" in a.bag and npc.throw(b, id, [a.x + d.x * 0.25, a.y, a.z + d.z * 0.25], "smoke_bomb") > 0.0: a.bag.erase("smoke_bomb")
		plan = _cover(life, b, a, k, p, w, pl, 3.5)
	elif now > float(plan[1]): plan = _next(life, b, a, k, p, gap, near, w, pl)
	a.plan = plan
	var pace := Arms.pace(Data.item(a.held), Data.item(a.off) if a.off else {}, npc.bits(a) & (Arms.GUARD | Arms.AIM))
	if npc.busy(a) > 0.0 and not shoots: pace *= 0.45 # a blow is struck standing, nearly
	var speed := float(k.run) * pace
	match plan[0]:
		"cover":
			var to: Vector3 = life._to(pl, a, plan[3])
			if Vector2(to.x, to.z).length() > 0.7 and not life._toward(a, k, w, atan2(to.x, to.z), speed, dt, 0.0): plan[1] = 0.0
		"side":
			var out := 1.45 if shoots else 0.75 # blades come closer while they do it
			if shoots and gap < near * 0.55: out = 2.3
			elif shoots and gap > near * 1.5: out = 0.8
			if (shoots or gap > 1.0) and not life._toward(a, k, w, yaw + plan[2] * out, speed * (0.75 if shoots else 1.0), dt, d.y): plan[1] = 0.0
		"back": if not life._move(a, k, w, yaw + PI + plan[2] * 0.5, speed * 0.8, dt, d.y, true): plan[1] = 0.0
		"stand": pass
		_:
			if gap < 0.8: pass
			elif life._toward(a, k, w, yaw, speed, dt, d.y): a.stuck = maxf(0.0, a.stuck - dt)
			else: a.stuck += dt
	a.yaw = yaw

static func _next(life: ServerPart, b: int, a: Dictionary, k: Dictionary, p: Dictionary, gap: float, near: float, w: GlobeWorld, pl: Dictionary) -> Array:
	var now: float = life.clock
	var side := 1.0 if randf() < 0.5 else -1.0
	if near > 0.0: # a shooter
		if a.get("empty", false):
			a.empty = false
			return _cover(life, b, a, k, p, w, pl, randf_range(1.6, 2.4))
		if gap > near * 2.0 or a.blind > 1.5: return ["", now + 0.6, side]
		return ["side", now + randf_range(0.8, 2.0), side] if randf() < 0.75 else ["stand", now + randf_range(0.3, 0.8), side]
	if now < a.ready_ and gap < 2.5 and not k.get("steady", false): return ["back", now + randf_range(0.4, 0.8), side]
	if k.get("steady", false) or gap < 2.0: return ["", now + 0.5, side]
	return ["side", now + randf_range(0.5, 1.1), side]

## The closest spot where the player can't see it, or a few steps back when there is none.
static func _cover(life: ServerPart, b: int, a: Dictionary, k: Dictionary, p: Dictionary, w: GlobeWorld, pl: Dictionary, sec: float) -> Array:
	var best := []
	var far := 99.0
	for i in 14:
		var ang := i * TAU / 14.0
		var r := 3.0 if i % 2 else 5.5
		var x := fposmod(a.x + cos(ang) * r, float(pl.width))
		var z: float = a.z + sin(ang) * r
		var y: int = life._floor(w, int(floor(x)), int(floor(a.y + 0.2)), int(floor(z)), k, 1, 2)
		if y < 0 or r >= far or not life._may_enter(a, int(floor(x)), int(floor(z))): continue
		var to := Vector3(x - floorf(x), y + 1.1, z - floorf(z))
		var at := Vector3(to.x + Space.wrap_dx(pl, p.pos[0] - x), p.pos[1] + 1.5, to.z + p.pos[2] - z)
		if at.distance_to(to) < 3.0 or w.raycast(int(floor(x)), int(floor(z)), to, at - to, at.distance_to(to) - 0.4, false).is_empty(): continue
		far = r
		best = [x, float(y), z]
	if best.is_empty(): return ["back", life.clock + minf(sec, 1.4), 1.0 if randf() < 0.5 else -1.0]
	return ["cover", life.clock + sec + 1.0, 1.0, best]
