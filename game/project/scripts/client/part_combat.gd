extends ClientPart
## Fighting on this side: stance, blows, guard, dodge, bows, blasters and throwing with the hand; strength, ammunition and
## effects on the screen. Everything shows at once and the server decides (server/part_combat.gd). Rules both sides share:
## arms.gd. How it looks: fight_moves.gd (people), shots_view.gd (what flies), fight_mark.gd (screen), player_hold.gd (own hand).
##
## One rule for the buttons: left strikes or shoots. Right holds something up or aims, and what is drawn or thrown flies
## when the button is let go.

const STANCE := 6.0 ## seconds somebody stays ready after the last thing that happened

var mark := FightMark.new()
var air := ShotsView.new()
var me := {"pvp": false, "mag": {}, "over": {}, "arrow": "arrow"} ## as the server keeps it
var foes: Array = [] ## peers this player may hurt right now
var fx := {} ## effect -> until when
var vigor := Arms.WIND
var spent := -9.0
var alert := -9.0 ## until when the stance lasts
var guard := false
var guard_at := -9.0
var aim := 0.0 ## since when they aim, 0: they don't
var draw := 0.0 ## since when the string is drawn or the arm is back to throw, 0: not
var n := 0 ## counts shots and throws
var shot_at := -9.0
var load := {} ## {"ammo", "from", "to"} while a weapon is filled
var move := 0 ## of Arms
var move_at := -9.0
var row := 0 ## how many blows in a row
var with := ""
var with_at := 0.0
var dodge_at := -9.0
var kick := 0.0
var zoom := 1.0
var others := false ## the right button does something else until it is let go
var hunted := false ## somebody dangerous is close
var look_t := 0.0
var puff_t := 0.0

func setup() -> void:
	mark.c = c
	mark.f = self
	c.ui.hud.add_child(c.ui.full(mark))
	c.ui.hud.move_child(mark, c.ui.cross.get_index() + 1)
	add_child(air)
	air.setup(c)
	c.player.fight = self

func reset() -> void:
	mark.foe = {}
	foes = []
	fx = {}
	load = {}
	vigor = Arms.WIND
	n = 0
	move = 0
	guard = false
	aim = 0.0
	draw = 0.0
	air.clear()

func kind() -> String: return Arms.kind(c.player.held())
func off() -> Dictionary:
	var i: int = Game.SLOT_OF.off
	return Data.item(c.inv[i][0]) if c.inv.size() > i and c.inv[i] else {}
func drawn() -> float:
	if draw <= 0.0: return 0.0
	var it: Dictionary = c.player.held()
	return Arms.drawn(it, c.now - draw) if Arms.bow(it) else clampf((c.now - draw) / 0.45, 0.0, 1.0)
func mag() -> Dictionary: return me.mag.get(c.player.held().get("id", ""), {"ammo": "", "n": 0})
func aimed() -> bool: return aim > 0.0 and c.now - aim > Arms.AIM_TIME
func steady() -> bool: return guard or aim > 0.0 or draw > 0.0

## What others see of it, sent along with the place of the player.
func bits() -> int:
	var b := 0
	if c.player.veh != "": return 0
	if c.now < alert or steady(): b |= Arms.READY
	if guard: b |= Arms.GUARD
	if aim > 0.0 or draw > 0.0: b |= Arms.AIM
	if load: b |= Arms.LOADING
	for e in {"burn": Arms.BURNS, "stun": Arms.STUNNED, "slow": Arms.SLOWED, "jam": Arms.JAMMED, "poison": Arms.POISONED}: if fx.has(e): b |= {"burn": Arms.BURNS, "stun": Arms.STUNNED, "slow": Arms.SLOWED, "jam": Arms.JAMMED, "poison": Arms.POISONED}[e]
	return b
func wire() -> int: return bits() + (move * Arms.MOVE if c.now - move_at < 0.6 else 0)

func make(m: int) -> void:
	move = m
	move_at = c.now
	c.player.avatar.make(m)
	c.player.swings = (c.player.swings + 1) & 255
	alert = c.now + STANCE

# ------------------------------------------------------------------ the hands
## Called by player_hands.gd before mining and using. True: the buttons were for fighting.
func hands() -> bool:
	var p: Player = c.player
	var it := p.held()
	var left_: bool = p.down_now
	var right_: bool = p.use_now
	if right_ and not p.use_was: others = _taken(it)
	if not right_: others = false
	if others: right_ = false
	_armed(it)
	if fx.has("stun"):
		rest()
		return true
	if Arms.shoots(it):
		_aiming(right_)
		_gun(it, left_, left_ and not p.was_down)
		return not others
	if Arms.bow(it):
		_bow(it, left_ or right_)
		return not others
	if Arms.throws(it):
		_throwing(it, right_ or (left_ and it.arm == "bomb"))
		if it.arm == "bomb": return not others
	elif draw > 0.0 or aim > 0.0: rest()
	_guarding(right_ and (it.is_empty() or Game.is_weapon(it)) and not Arms.throws(it) and not Arms.guard(it, off()).is_empty() and not fx.has("jam"))
	if _blow(it, left_, left_ and not p.was_down): return true
	return guard or draw > 0.0

## Something else was taken into the hand: what was begun is over.
func _armed(it: Dictionary) -> void:
	var id: String = it.get("id", "")
	if id == with: return
	rest()
	if load: load = {}
	with = id
	with_at = c.now
	row = 0
	shot_at = maxf(shot_at, c.now - 1.0 / Game.pace(it) + 0.25) # no shot before it is up

func rest() -> void:
	_guarding(false)
	_aiming(false)
	if draw > 0.0:
		if Arms.bow(c.player.held()): Net.act("combat_draw", [false])
		draw = 0.0
		air.path(Vector3.ZERO, Vector3.ZERO, 0.0)

## Is there something the right button does here anyway: a door, a chest, somebody to talk to?
func _taken(it: Dictionary) -> bool:
	var p: Player = c.player
	if p.aim_ent.get("kind") == "ship": return true
	if p.target.has("id") and Data.blocks[p.target.id].has("use") and not p.crouching(): return true
	for q in c.parts: if q != self and "[key:RMB]" in q.says(p.target, it): return true
	return false

func _guarding(on: bool) -> void:
	if on and c.now - move_at < FightMoves.long(kind(), move) * 0.8 and move != Arms.DODGE and move != Arms.HURT: on = false # a blow comes first
	if on == guard: return
	guard = on
	Net.act("combat_guard", [on])
	if on:
		guard_at = c.now
		alert = c.now + STANCE
		c.sfx.play("soft", -13, 1.3)

func _aiming(on: bool) -> void:
	if on == (aim > 0.0): return
	aim = c.now if on else 0.0
	if on: alert = c.now + STANCE
	Net.act("combat_aim", [on])

## Blows. A click strikes at once, holding the button strikes each time the weapon is ready.
func _blow(it: Dictionary, down: bool, click: bool) -> bool:
	var p: Player = c.player
	var foe: Dictionary = p.aim_ent if p.aim_ent.get("kind") in ["animal", "player"] else {}
	var weapon := Game.is_weapon(it)
	if foe.is_empty() and not (weapon and (hunted or not p.target.has("x"))): return false
	if not down: return not foe.is_empty() and not p.use_now
	var k := p.charge()
	if p.hit_wait > 0.0 or not (k >= 1.0 or click): return true
	var id: String = it.get("id", "")
	var since: float = c.now - p.struck
	var m := Arms.ONE
	if weapon and k >= 1.0:
		if p.crouching() and p.ground: m = Arms.SWEEP
		elif not p.ground and p._off > 0.12 and not p.in_water and not p.fly: m = Arms.SLAM
		elif p.sprinting and p.anim() == Avatar.RUN: m = Arms.LUNGE
		if vigor < float(Arms.MOVES[m].cost): m = Arms.ONE
	if m == Arms.ONE:
		row = row % 3 + 1 if k >= 1.0 and weapon and since < 1.0 / Game.pace(it) + Arms.CHAIN else 1
		m = row
	else:
		row = 0
		if m == Arms.LUNGE: p.rush(p.look() * Vector3(1, 0, 1), 8.5, 0.16)
		elif m == Arms.SLAM: p.vel.y = minf(p.vel.y, -5.0)
	guard = false # the server lowers it too
	p.hit_wait = 0.1
	p.struck = c.now
	if FightMoves.ROWS.has(kind()): make(m)
	else: # tools chop as always
		p.hand_swing = 1.0
		p.avatar.swing = 1.0
		alert = c.now + STANCE
	var heavy := kind() == "hammer"
	c.sfx.play("swish", lerpf(-22, -8, k), lerpf(1.5, 1.0, k) * {"dagger": 1.35, "fist": 1.3, "hammer": 0.62, "axe": 0.8}.get(kind(), 1.0))
	if heavy: c.sfx.play("soft", -14, 0.6)
	Net.act("combat_hit", [0 if foe.is_empty() else (1 if foe.kind == "animal" else 2), 0 if foe.is_empty() else absi(foe.id), p.yaw, p.pitch, m])
	if foe.get("kind") == "animal": for q in c.parts: q.attack(foe, it)
	return true

func _dodge() -> bool:
	var p: Player = c.player
	if p.veh != "" or p.fly or not p.sit.is_empty() or p.view.body < 0 or (p.in_water and not p.ground) or fx.has("stun") or c.now - dodge_at < Arms.DODGE_TIME + Arms.DODGE_GAP: return false
	if vigor < Arms.DODGE_COST:
		mark.short = 0.5
		return true
	dodge_at = c.now
	rest()
	var go := Basis(Vector3.UP, p.yaw) * Vector3(p.down(KEY_D) - p.down(KEY_A), 0, p.down(KEY_S) - p.down(KEY_W))
	if go.length() < 0.1: go = Basis(Vector3.UP, p.yaw) * Vector3.BACK
	p.rush(go, Arms.DODGE_SPEED, 0.26)
	vigor -= Arms.DODGE_COST
	spent = c.now
	make(Arms.DODGE)
	c.sfx.play("swish", -9, 0.75)
	if p.ground: p.call("_puff", p.world(), 4)
	Net.act("combat_dodge")
	return true

# ------------------------------------------------------------------ bows, blasters, throwing
## Where the crosshair points, seen from the eyes: [yaw, pitch].
func _line() -> Array:
	var p: Player = c.player
	if p.third != 1: return [p.yaw, p.pitch]
	var from := p.eye()
	var d := p.look()
	var o := p.view.cam.position
	o += d * maxf(0.0, (from - o).dot(d))
	var t := p.world().raycast(p.view.ox, p.view.oz, o, d, 80.0, false)
	var far: float = minf(t.dist if t.has("dist") else 80.0, c.ents.pick(o, d, 80.0).get("dist", 80.0))
	var to := (o + d * maxf(far, 2.5) - from).normalized()
	return [atan2(-to.x, -to.z), asin(clampf(to.y, -1.0, 1.0))]

## Where a shot seems to leave the weapon, away from the eyes.
func _muzzle(far := 0.7) -> Vector3:
	var p: Player = c.player
	if p.third > 0: return p.avatar.muzzle() - p.eye()
	if p.rig.thing and p.rig.kind == "gun" and far > 0.3: return p.hand.global_transform * p.rig.gun(true) - p.view.cam.global_position
	return p.view.cam.basis * Vector3(0.05 if aim > 0.0 else 0.29, -0.16, -far)

func _count(id: String) -> int: return 99 if c.creative() else Game.count_of(c.inv, id)
func _any(it: Dictionary) -> String: return Arms.next_ammo(it, c.inv, me.arrow if Arms.bow(it) else mag().ammo, c.creative())

func _gun(it: Dictionary, down: bool, click: bool) -> void:
	if not down or load: return
	if fx.has("jam"):
		if click: c.sfx.play("click", -4, 0.6)
		return
	var m := mag()
	if m.n <= 0 and not c.creative():
		if click or c.now - shot_at > 0.25 and c.now - shot_at < 1.2: _reload(it, "")
		return
	if c.now - shot_at < 1.0 / Game.pace(it): return
	n += 1
	shot_at = c.now
	var ammo: String = m.ammo if m.ammo != "" else it.ammo[0]
	if not c.creative(): m.n -= 1
	var at := _line()
	var k := Arms.shot(Data.item(ammo).shot)
	var dir := Arms.scatter(Arms.toward(at[0], at[1]), float(it.aimed if aimed() else it.spread), n)
	var p: Player = c.player
	var from := p.view.absolute(p.eye())
	var out := _muzzle({"rifle": 1.05, "cannon": 0.95}.get(it.arm, 0.75))
	air.own_shot(Data.item(ammo).shot, p.view.body, from, dir * float(k.speed), n, out)
	c.ents.pops.star(p.eye() + out, 0.09 if p.third == 0 else 0.16, Color(k.color), 3)
	air._flash(p.eye() + out, Color(k.color), 1.6)
	c.sfx.play({"rifle": "beam", "cannon": "thump"}.get(it.arm, "zap"), -5, randf_range(0.96, 1.05))
	kick = {"rifle": 1.5, "cannon": 2.0}.get(it.arm, 0.7)
	p.pitch = minf(p.pitch + {"rifle": 0.022, "cannon": 0.035}.get(it.arm, 0.004), 1.55)
	if it.arm == "cannon": p.vel -= dir * Vector3(1, 0, 1) * 2.5
	make(Arms.SHOOT)
	Net.act("combat_shoot", [at[0], at[1], n])

func _bow(it: Dictionary, hold: bool) -> void:
	if hold:
		if draw > 0.0 or c.now - shot_at < 0.3: return
		if _any(it) == "":
			if c.now - with_at > 0.3 and mark.no_t <= 0.0: mark.no("No arrows")
			return
		draw = c.now
		alert = c.now + STANCE
		Net.act("combat_draw", [true])
		return c.sfx.play("creak", -10, 1.0 / float(it.draw))
	if draw <= 0.0: return
	var k := drawn()
	draw = 0.0
	var arrow := _any(it)
	if k < Arms.BOW_LEAST or arrow == "": return Net.act("combat_draw", [false])
	n += 1
	shot_at = c.now
	var at := _line()
	var sh := Arms.shot(Data.item(arrow).shot)
	var p: Player = c.player
	air.own_shot(Data.item(arrow).shot, p.view.body, p.view.absolute(p.eye()), Arms.toward(at[0], at[1]) * float(sh.speed) * float(it.get("fast", 1.0)) * Arms.bow_speed(k), n, _muzzle(0.5))
	c.sfx.play("twang", lerpf(-14, -3, k), lerpf(1.3, 1.0, k))
	kick = k
	make(Arms.SHOOT)
	Net.act("combat_shoot", [at[0], at[1], n])

func _throwing(it: Dictionary, hold: bool) -> void:
	var p: Player = c.player
	var sh := Arms.shot(it.shot)
	var at := _line()
	var k := 0.35 + 0.65 * drawn()
	var v := Arms.thrown(at[0], at[1]) * float(sh.speed) * (0.4 + 0.6 * k)
	if hold:
		if draw <= 0.0 and c.now - shot_at >= 1.0 / Game.pace(it):
			draw = c.now
			alert = c.now + STANCE
		if draw > 0.0: air.path(p.eye() + _muzzle(0.3) * 0.4, v, Arms.pull(sh, p.view.body))
		return
	if draw <= 0.0: return
	draw = 0.0
	air.path(Vector3.ZERO, Vector3.ZERO, 0.0)
	n += 1
	shot_at = c.now
	p.struck = c.now
	air.own_shot(it.shot, p.view.body, p.view.absolute(p.eye()), v, n, _muzzle(0.4))
	c.sfx.play("swish", -6, 0.85)
	make(Arms.THROW)
	Net.act("combat_throw", [at[0], at[1], n, k])

func _reload(it: Dictionary, want: String) -> void:
	if _any(it) == "" and int(me.over.get(mag().ammo, 0)) <= 0:
		c.sfx.play("click", -4, 0.8)
		return mark.no("No " + Data.item_name(it.ammo[0]) + "s left")
	Net.act("combat_reload", [want])

func key(k: Key) -> bool:
	if c.player.veh != "": return false
	match k:
		KEY_R:
			var it: Dictionary = c.player.held()
			if not it.has("ammo") or load: return false
			if Arms.bow(it) and _any(it) == "": mark.no("No arrows")
			else: _reload(it, "")
			return true
		KEY_X: return _dodge()
	return false

# ------------------------------------------------------------------ news from the server
func msg(what: String, d: Variant) -> bool:
	match what:
		"combat": me = d
		"foes": foes = d
		"wind":
			vigor = d
			spent = c.now
		"struck": _struck(d)
		"clash": _clash(d)
		"beast_move": # [number, move, what it holds, bits]: a creature with a person's body
			var who = Ents.person(c.ents.beasts.get(d[0], {}))
			if who is Avatar:
				who.hold(d[2])
				who.bits = d[3]
				if d[1]: who.make(d[1])
		"shove":
			c.player.vel += d
			c.player.slip = 0.32
			if d.y > 0: c.player.ground = false
		"fx":
			fx = {}
			for e in d: fx[e] = c.now + float(d[e])
		"loading":
			load = {} if d.is_empty() else {"id": d[0], "ammo": d[1], "from": c.now, "to": c.now + float(d[2]), "half": false}
			if load:
				make(Arms.RELOAD)
				c.sfx.play("click", -3, 0.7)
			elif move == Arms.RELOAD:
				move = 0
				c.sfx.play("click", -2, 1.1)
		"shot": air.shot(d)
		"shot_turn": air.turn(d)
		"shot_end": air.ended(d)
		"boom": air.boom(d)
		_: return false
	return true

## [animal or -peer, damage, health left, full health, was it a full hit, how, on the head]
func _struck(d: Array) -> void:
	mark.hit(d)
	alert = maxf(alert, c.now + STANCE)
	match d[5]:
		"hit", "broken":
			c.sfx.play("thud", -3.0 if d[4] else -12.0, clampf(1.35 - float(d[1]) * 0.05, 0.6, 1.35))
			if d[4] and move in [Arms.THREE, Arms.SLAM, Arms.LUNGE]: c.player.shake = maxf(c.player.shake, 0.07)
		"parried": kick = 2.0

## Somebody's fight that everybody near sees: [peer, how, from where]
func _clash(d: Array) -> void:
	var own: bool = d[0] == c.me
	var who = c.player.avatar if own else Ents.person(c.ents.people.get(d[0], {}) if d[0] > 0 else c.ents.beasts.get(-d[0], {}))
	if who == null: return
	var at: Vector3 = (c.player.l if own else who.position) + Vector3(0, 1.15, 0)
	var way := Vector3.ZERO
	if d.size() > 2 and d[2]: way = (c.view.loc(d[2]) + Vector3(0, 1.1, 0) - at).normalized()
	var spot := at + way * 0.55
	match d[1]:
		"hit": if who is Avatar and (who.fight.move == 0 or who.fight.t > 0.3): who.make(Arms.HURT)
		"broken": c.ents.pops.star(spot, 0.6, Color("#ffb04a"), 9)
		"parried": c.ents.pops.star(spot, 0.7, Color("#7fe9ff"), 9)
		"blocked": c.ents.pops.star(spot, 0.22, Color("#ffe9b0"), 4)
	if d[1] == "hit": if not own or c.player.third > 0: c.ents.pops.star(spot, 0.32)
	air.sound(at, {"hit": "thud", "broken": "glass", "parried": "ting", "blocked": "clang"}[d[1]], 0.0)
	if not own: return
	alert = c.now + STANCE
	mark.from(way, d[1])
	if d[1] == "broken": guard = false

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	var p: Player = c.player
	for e in fx.keys(): if fx[e] < c.now: fx.erase(e)
	if c.now - spent > Arms.REST: vigor = minf(Arms.WIND, vigor + Arms.WIND_BACK * (0.4 if guard else 1.0) * dt)
	if move and c.now - move_at > FightMoves.long(kind(), move) and not (move == Arms.RELOAD and load): move = 0
	kick = maxf(0.0, kick - dt * 7.0)
	if load and c.now > load.to + 0.8: load = {}
	if load and not load.half and c.now > lerpf(load.from, load.to, 0.6):
		load.half = true
		c.sfx.play("click", -5, 1.3)
	var on_foot: bool = p.veh == "" and p.view.body >= 0
	if not on_foot or not c.playing():
		if steady(): rest()
	var it := p.held()
	p.pace = Arms.pace(it, off(), bits()) if on_foot and not p.fly else 1.0
	if steady() or fx.has("slow") or fx.has("stun"): p.sprinting = false
	var far := 1.0
	if Arms.bow(it): far = lerpf(1.0, float(it.get("zoom", 1.0)), drawn())
	elif aim > 0.0: far = float(it.get("zoom", 1.0))
	zoom = lerpf(zoom, far, 1.0 - exp(-13.0 * dt))
	p.zoom = zoom
	var a: Avatar = p.avatar
	a.bits = bits()
	a.set_off(off().get("id", ""))
	air.step(dt)
	mark.step(dt)
	look_t -= dt
	if look_t < 0.0:
		look_t = 0.25
		hunted = _hunted()
	_ills(dt)

func _hunted() -> bool:
	var at: Vector3 = c.player.l
	for id in c.ents.beasts:
		var b: Dictionary = c.ents.beasts[id]
		if Data.animals[b.kind].get("temper", "") in ["hunter", "proud"] and b.node.position.distance_to(at) < 9.0: return true
	for peer in foes: if c.ents.people.has(peer) and c.ents.people[peer].node.visible and c.ents.people[peer].node.position.distance_to(at) < 9.0: return true
	return false

## Flames, poison and stars around whoever suffers them.
func _ills(dt: float) -> void:
	puff_t -= dt
	if puff_t > 0.0: return
	puff_t = 0.09
	var pops: Pops = c.ents.pops
	var list := [[c.player.avatar, c.player.l, bits()]] if c.player.third > 0 else []
	for id in c.ents.people:
		var q: Dictionary = c.ents.people[id]
		if q.node.visible and q.node.distance < 40.0: list.append([q.node, q.node.position, q.node.bits])
	if c.player.third == 0 and fx.has("burn"): pops._add(c.view.cam.position + c.view.cam.basis * Vector3(randf_range(-0.7, 0.7), -0.5, -0.9), Vector3(0, 1.3, 0), 0.4, 0.13, Color("#ff9a3a"), Pops.PUFF, 0.8)
	for q in list:
		var b: int = q[2]
		if b < 8: continue
		var side := Vector3(randf_range(-0.35, 0.35), randf_range(0.2, 1.7), randf_range(-0.35, 0.35))
		if b & Arms.BURNS: pops._add(q[1] + side, Vector3(0, 1.6, 0), 0.45, randf_range(0.14, 0.26), Color("#ff7a2a").lerp(Color("#ffe25a"), randf()), Pops.PUFF, 0.8)
		if b & Arms.POISONED and randf() < 0.5: pops._add(q[1] + side, Vector3(0, 0.7, 0), 0.6, 0.13, Color("#8fe03a"), Pops.PUFF, 0.3)
		if b & Arms.JAMMED and randf() < 0.5: pops._add(q[1] + side, Vector3.ZERO, 0.2, 0.16, Color("#9a7bff"), Pops.STAR, 1.0, randf() * 3.0)
		if b & Arms.STUNNED:
			var t: float = c.now * 5.0
			for i in 2: pops._add(q[1] + Vector3(cos(t + i * PI) * 0.42, 2.02, sin(t + i * PI) * 0.42), Vector3.ZERO, 0.22, 0.2, Color("#ffe25a"), Pops.STAR, 0.7, t)
		if b & Arms.SLOWED and randf() < 0.4: pops._add(q[1] + Vector3(side.x, 0.15, side.z), Vector3.ZERO, 0.5, 0.18, Color("#b78cff"), Pops.RING, 0.4)

## A shot of this player that other parts fire, such as a ship's: see ShotsView.own_shot.
func own_shot(what: String, b: int, from: Array, v: Vector3, n_: int, muzzle := Vector3.ZERO, drift := Vector3.ZERO) -> void: air.own_shot(what, b, from, v, n_, muzzle, drift)

# ------------------------------------------------------------------ words
func says(_target: Dictionary, it: Dictionary) -> String:
	if c.now - with_at > 7.0 or c.player.aim_ent.get("kind") == "ship": return ""
	if Arms.shoots(it): return "[key:LMB] Shoot   [key:RMB] Aim   [key:R] Reload"
	if Arms.bow(it): return "Hold [key:RMB] and let go to shoot   [key:R] Other arrows"
	if it.get("arm") == "bomb": return "Hold [key:RMB] to aim, let go to throw"
	if it.get("arm") == "throw": return "[key:LMB] Strike   [key:RMB] Hold and let go to throw"
	if it.has("arm") and Game.is_weapon(it): return "[key:LMB] Strike   [key:RMB] Guard   [key:X] Dodge"
	return ""

## A line for the screen with all players: fighting between players is off until both have switched it on.
func switch() -> Control:
	var on: bool = me.get("pvp", false)
	return Kit.col([Kit.row([Kit.label("Fights with other players", 16), Kit.label("on" if on else "off", 16, Kit.WARM if on else Kit.DIM), Kit.space(), Kit.button("Switch off" if on else "Switch on", func():
		Net.act("combat_pvp", [not on])
		get_tree().create_timer(0.3).timeout.connect(func(): if c.ui.name_ == "players": c.ui.refresh.call()), not on)], 10),
		Kit.label("You can only hurt each other when both have switched it on, and never on claimed land or in the station.", 13, Kit.DIM, true)], 3)
