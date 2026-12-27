extends ClientPart
## Fighting on this side: stance, blows, guard, dodge, bows, blasters and throwing with the hand; strength, ammunition and
## effects on the screen. Everything shows at once and the server decides (server/part_combat.gd). Rules both sides share:
## arms.gd. How it looks: fight_moves.gd (people), shots_view.gd (what flies), fight_mark.gd (screen), player_hold.gd (own hand).
##
## One rule for the buttons: left strikes or shoots. Right holds something up or aims, and what is drawn or thrown flies
## when the button is let go. An axe is a tool too: with a block and nobody under the crosshair it chops. A click is a light blow; holding on after it draws back the heavy one, which strikes when
## the button is let go. The reload key keeps the eyes on an opponent while there is a blade in the hand (_lock).

const LOCK_FAR := 16.0 ## blocks
const STANCE := 6.0 ## seconds somebody stays ready after the last thing that happened

var mark := FightMark.new()
var air := ShotsView.new()
var me := {"mag": {}, "over": {}, "arrow": "arrow"} ## as the server keeps it
var foes: Array = [] ## peers this player may hurt right now
var rivals := {} ## peer -> when one of the two last struck the other
var asked := -9.0 ## when it was last asked why somebody can't be hurt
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
var pressed := 0.0 ## since when the left button is down
var go := false ## the heavy blow strikes as soon as it is drawn back
var told_full := false
var lock := {} ## whom the eyes follow: {"kind", "id", "lost"}
var zoom := 1.0
var loose := false ## a bow lets go as soon as the string is far enough back
var chop := false ## an axe works as a tool until the left button is let go
var others := false ## the right button does something else until it is let go
var hunted := false ## somebody dangerous is close
var riposte := -9.0 ## until when a Blademaster strikes heavily at once
var calm := false ## a Marksman has aimed for long enough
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
	rivals = {}
	fx = {}
	load = {}
	vigor = Arms.WIND
	n = 0
	move = 0
	guard = false
	aim = 0.0
	draw = 0.0
	lock = {}
	air.clear()

func way() -> String: return c.part("ways").d.way
func kind() -> String: return Arms.kind(c.player.held())
func off() -> Dictionary:
	var i: int = Game.SLOT_OF.off
	return Data.item(c.inv[i][0]) if c.inv.size() > i and c.inv[i] else {}
func drawn() -> float:
	if draw <= 0.0: return 0.0
	var it: Dictionary = c.player.held()
	var hard := Arms.heavy(it)
	if hard and not Arms.throws(it): return clampf((c.now - draw) / float(hard.draw), 0.0, 1.0)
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
	if m in [Arms.HEAVY, Arms.SLAM] and kind() == "hammer": _quake(m)
	move_at = c.now
	c.player.avatar.make(m)
	c.player.swings = (c.player.swings + 1) & 255
	alert = c.now + STANCE

## The ground shakes where a hammer comes down.
func _quake(m: int) -> void:
	await get_tree().create_timer(FightMoves.wind("hammer", m)).timeout
	if move != m or c.player.veh != "": return
	var at: Vector3 = c.player.l
	c.player.shake = maxf(c.player.shake, 0.1)
	c.sfx.play("thump", -4, 0.7)
	if c.player.third == 0: FightRing.burst(c.player.get_parent(), at, float(Arms.move(c.player.held(), m).get("round", 3.0)))
	if c.player.ground: c.player.call("_puff", c.player.world(), 12)

# ------------------------------------------------------------------ keeping an eye on somebody
func _feet(q: Dictionary) -> Array: # [place, height] or [] when they are gone
	var e: Dictionary = (c.ents.beasts if q.kind == "animal" else c.ents.people).get(q.id, {})
	if e.is_empty() or not e.node.visible or e.has("fall"): return []
	return [e.node.position, float(Data.animals[e.kind].size[1]) if q.kind == "animal" else 1.8]

## Did this player and that one strike each other a moment ago?
func rival(peer: int) -> bool: return c.now - float(rivals.get(peer, -99.0)) < 15.0
## Who is under the crosshair and close enough for a blow of this reach, or {}.
func foe_at(far: float) -> Dictionary:
	var e: Dictionary = c.player.aim_ent
	return e if e.get("kind") in ["animal", "player"] and float(e.dist) <= far else {}
## Struck at somebody who can't be hurt: ask the server for the reason, it answers with a tip.
func _ask_why(far: float) -> void:
	if c.now - asked < 4.0: return
	var from: Vector3 = c.player.eye()
	for peer in c.ents.people:
		var q: Dictionary = c.ents.people[peer]
		if peer in foes or not q.node.visible or q.b != c.view.body: continue
		var at: Vector3 = q.node.position
		var d := Ents.ray_box(from, c.player.look(), at + Vector3(-0.36, 0, -0.36), at + Vector3(0.36, 1.85, 0.36))
		if d < 0.0 or d > far: continue
		asked = c.now
		return Net.act("combat_why", [peer])

## Whoever is closest to where the eyes look, within reach of a few steps and in plain sight.
func _pick_foe(not_him := {}) -> Dictionary:
	var best := {}
	var least := 0.6 # radians
	var list := []
	for id in c.ents.beasts: list.append({"kind": "animal", "id": id, "lost": 0.0})
	for id in foes: list.append({"kind": "player", "id": id, "lost": 0.0})
	for q in list:
		if q.kind == not_him.get("kind", "") and q.id == not_him.get("id"): continue
		var at := _feet(q)
		if at.is_empty() or at[0].distance_to(c.player.l) > LOCK_FAR or not _seen(at): continue
		var a: float = (at[0] + Vector3(0, at[1] * 0.6, 0) - c.player.eye()).angle_to(c.player.look())
		if q.kind == "animal" and Data.animals[c.ents.beasts[q.id].kind].get("temper", "") not in ["hunter", "proud"] or q.kind == "player" and not rival(q.id): a += 0.25 # sheep and people who only stand there last
		if a < least:
			least = a
			best = q
	return best
func _seen(at: Array) -> bool:
	var from: Vector3 = c.player.eye()
	var to: Vector3 = at[0] + Vector3(0, at[1] * 0.75, 0) - from
	return not air.clouded(from + to) and Arms.wall(c.player.world(), c.view.ox, c.view.oz, from, to.normalized(), maxf(0.1, to.length() - 0.4)).is_empty()

## Only blades and shields: bows and blasters are aimed by hand.
func _may_lock() -> bool:
	var it: Dictionary = c.player.held()
	return c.player.veh == "" and Arms.melee(it) and (Game.is_weapon(it) or off().get("arm", "") == "shield")
func _slips(id: int) -> bool:
	var q: Dictionary = c.ents.people.get(id, {})
	return q.get("card", {}).get("way", "") == "shade" and q.node.fight.move == Arms.DODGE and q.node.fight.t < 0.3
func _locking(dt: float) -> void:
	if lock.is_empty(): return
	var at := _feet(lock)
	if lock.kind == "player" and _slips(lock.id): # an Infiltrator is gone for the eyes too
		lock = {}
		return mark.no("Lost them")
	if at.is_empty() or not _may_lock() or at[0].distance_to(c.player.l) > LOCK_FAR * 1.3:
		lock = _pick_foe(lock) if at.is_empty() and _may_lock() else {} # the next one
		return
	if look_t < 0.0:
		lock.lost = 0.0 if _seen(at) else lock.lost + 0.25
		if lock.lost > 1.0: lock = {}
	if lock.is_empty(): return
	var p: Player = c.player
	var from: Vector3 = p.view.cam.position if p.third == 1 else p.eye()
	var to: Vector3 = at[0] + Vector3(0, at[1] * 0.6, 0) - from
	if Vector2(to.x, to.z).length() < 0.8: return
	var k := 1.0 - exp(-10.0 * dt)
	p.yaw = lerp_angle(p.yaw, atan2(-to.x, -to.z), k)
	p.pitch = lerpf(p.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 1.2), k * 0.6)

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
		_bow(it, right_, left_ and not p.was_down)
		return not others
	if Arms.throws(it):
		_throwing(it, right_ or (left_ and it.arm == "bomb"))
		if it.arm == "bomb": return not others
	elif aim > 0.0 or draw > 0.0 and Arms.heavy(it).is_empty(): rest()
	if left_ and not p.was_down: pressed = c.now
	_guarding(right_ and (it.is_empty() or Game.is_weapon(it)) and not Arms.throws(it) and not Arms.guard(it, off()).is_empty() and not fx.has("jam"))
	_chopping(it, left_)
	if chop: return false
	if _heavy(it, left_): return true
	if _blow(it, left_, left_ and not p.was_down): return true
	return guard or draw > 0.0

## Does an axe chop now, or strike? Chopping goes on while the button stays down, also when the block is gone, so the
## end of a tree is no blow. With somebody dangerous close it only cuts what an axe is for, everything else is a blow.
func _chopping(it: Dictionary, down: bool) -> void:
	var p: Player = c.player
	var was := chop
	chop = false
	if not down or guard or draw > 0.0 or it.get("tool", "") != "axe" or not lock.is_empty() or not foe_at(Arms.reach(it)).is_empty(): pass
	elif not p.target.has("x"): chop = was and not hunted
	else: chop = not hunted or Gear.fits(it, Data.blocks[p.target.id].get("tool")) and c.guarded(p.target) == ""
	if was and not chop: pressed = c.now # held on for a fight: a light blow comes first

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

func rest_arm() -> void:
	draw = 0.0
	Net.act("combat_draw", [false])

func rest() -> void:
	_guarding(false)
	_aiming(false)
	if draw > 0.0:
		if not Arms.throws(c.player.held()): Net.act("combat_draw", [false])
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
		if draw > 0.0: rest_arm() # a heavy blow that was only a feint
		guard_at = c.now
		alert = c.now + STANCE
		c.sfx.play("soft", -13, 1.3)

func _aiming(on: bool) -> void:
	if on == (aim > 0.0): return
	aim = c.now if on else 0.0
	if on: alert = c.now + STANCE
	Net.act("combat_aim", [on])

## The heavy blow: true while it is drawn back.
func _heavy(it: Dictionary, down: bool) -> bool:
	var hard := Arms.heavy(it)
	if hard.is_empty() or Arms.throws(it) or guard: return false
	var p: Player = c.player
	if draw <= 0.0:
		var at_once: bool = down and c.now < riposte
		if not at_once and (not down or pressed < with_at or c.now - pressed < 0.2 or move == 0 and c.now - p.struck > 3.0): return false
		if p.charge() < 1.0: return true
		if vigor < float(hard.cost) * Ways.k(way(), "heavy"):
			if mark.short <= 0.0: mark.short = 0.3
			return false # light ones instead
		draw = c.now - (float(hard.draw) if at_once else 0.0)
		riposte = -9.0
		go = at_once
		told_full = false
		alert = c.now + STANCE
		Net.act("combat_draw", [true])
		c.sfx.play("creak", -16, 1.5)
		return true
	if not down: go = true
	var k := drawn()
	if k >= 1.0 and not told_full:
		told_full = true
		c.sfx.play("ting", -13, 1.25)
		if p.third > 0: c.ents.pops.star(p.avatar.muzzle(), 0.22, FightTrail.tint(with), 4)
	if k < 1.0 or p.charge() < 1.0 or not (go or c.now - draw > float(hard.draw) + 1.6): return true
	draw = 0.0
	row = 0
	p.hit_wait = 0.1
	p.struck = c.now
	pressed = c.now # held on: the next one is drawn
	if hard.has("reach") and p.ground: p.rush(p.look() * Vector3(1, 0, 1), 9.0, 0.16)
	make(Arms.HEAVY)
	kick = 0.0
	c.sfx.play("swish", -6, {"dagger": 1.0, "hammer": 0.5, "axe": 0.62}.get(kind(), 0.75))
	var foe := foe_at(Arms.reach(it, Arms.HEAVY) + (1.0 if hard.has("reach") else 0.0)) # the leap comes on top
	Net.act("combat_hit", [0 if foe.is_empty() else (1 if foe.kind == "animal" else 2), 0 if foe.is_empty() else absi(foe.id), p.yaw, p.pitch, Arms.HEAVY])
	if foe.get("kind") == "animal": for q in c.parts: q.attack(foe, it)
	return true

## Blows. A click strikes at once, holding the button strikes each time the weapon is ready.
func _blow(it: Dictionary, down: bool, click: bool) -> bool:
	var p: Player = c.player
	var foe := foe_at(Arms.reach(it))
	var weapon := Game.is_weapon(it)
	if click and foe.is_empty(): _ask_why(Arms.reach(it))
	if foe.is_empty() and not (weapon and (hunted or it.has("arm") or not p.target.has("x"))): return false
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
		if m == Arms.LUNGE:
			foe = foe_at(Arms.reach(it, m) + 1.0) # the leap comes on top
			p.rush(p.look() * Vector3(1, 0, 1), 8.5, 0.16)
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

func _vanish(at: Vector3) -> void:
	for i in 9: c.ents.pops._add(at + Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 1.7), randf_range(-0.4, 0.4)), Vector3(randf_range(-0.6, 0.6), 0.5, randf_range(-0.6, 0.6)), randf_range(0.45, 0.8), randf_range(0.3, 0.55), Color("#6b5a86").lerp(Color("#2f2a44"), randf()), Pops.PUFF, 0.4)
func _dodge() -> bool:
	var p: Player = c.player
	if p.veh != "" or p.fly or p.falls or p.aloft != "" or not p.sit.is_empty() or p.view.body < 0 or (p.in_water and not p.ground) or fx.has("stun") or c.now - dodge_at < Arms.DODGE_TIME + Arms.DODGE_GAP: return false
	var cost := Arms.DODGE_COST * Ways.k(way(), "dodge")
	if vigor < cost:
		mark.short = 0.5
		return true
	dodge_at = c.now
	rest()
	var go := Basis(Vector3.UP, p.yaw) * Vector3(p.down(KEY_D) - p.down(KEY_A), 0, p.down(KEY_S) - p.down(KEY_W))
	if go.length() < 0.1: go = Basis(Vector3.UP, p.yaw) * Vector3.BACK
	p.rush(go, Arms.DODGE_SPEED, 0.26)
	vigor -= cost
	spent = c.now
	make(Arms.DODGE)
	c.sfx.play("swish", -9, 0.75)
	if p.ground: p.call("_puff", p.world(), 4)
	if way() == "shade": _vanish(p.l)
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
	if foe_at(99.0).is_empty(): _ask_why(40.0)

## One button aims and draws, the other shoots, like a blaster. Whoever stops aiming lowers the bow and keeps the arrow.
func _bow(it: Dictionary, aims: bool, shoots: bool) -> void:
	if not aims:
		if draw > 0.0: rest_arm()
		elif shoots: c.ui.tip("Hold [key:RMB] to aim, then shoot with [key:LMB].")
		return
	if draw <= 0.0:
		loose = false
		if c.now - shot_at < 0.3: return
		if _any(it) == "":
			if c.now - with_at > 0.3 and mark.no_t <= 0.0: mark.no("No arrows")
			return
		draw = c.now
		alert = c.now + STANCE
		Net.act("combat_draw", [true])
		return c.sfx.play("creak", -10, 1.0 / float(it.draw))
	loose = loose or shoots
	var k := drawn()
	if not loose or k < Arms.BOW_LEAST: return
	loose = false
	var arrow := _any(it)
	if arrow == "": return rest_arm()
	draw = 0.0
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
	if foe_at(99.0).is_empty(): _ask_why(40.0)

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
			if _may_lock():
				if lock: lock = {}
				else:
					lock = _pick_foe()
					if lock.is_empty(): mark.no("Nobody to watch")
				c.sfx.play("click", -9, 1.3 if lock else 0.9)
				return true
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
		"rival": rivals[d] = c.now
		"struck":
			if d[0] < 0: rivals[-d[0]] = c.now
			_struck(d)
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
				if move != Arms.DODGE or c.now - move_at > Arms.DODGE_TIME: make(Arms.RELOAD)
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
			if d[0] > 0 and d[1] > 0.0: c.ents.stung(d[0], clampf(float(d[1]) / 10.0, 0.0, 1.0))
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
		"hit":
			if not own or c.player.third > 0: who.sting()
			if who is Avatar and (who.fight.move == 0 or who.fight.t > 0.3): who.make(Arms.HURT)
		"broken": c.ents.pops.star(spot, 0.6, Color("#ffb04a"), 9)
		"parried": c.ents.pops.star(spot, 0.7, Color("#7fe9ff"), 9)
		"blocked": c.ents.pops.star(spot, 0.22, Color("#ffe9b0"), 4)
	if d[1] == "hit": if not own or c.player.third > 0: c.ents.pops.star(spot, 0.32)
	air.sound(at, {"hit": "thud", "broken": "glass", "parried": "ting", "blocked": "clang"}[d[1]], 0.0)
	if not own: return
	alert = c.now + STANCE
	mark.from(way, d[1])
	if d[1] == "broken": guard = false
	if d[1] == "parried" and way() == "blade" and Arms.heavy(c.player.held()):
		riposte = c.now + Ways.RIPOSTE
		c.sfx.play("ting", -8, 1.6)

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	var p: Player = c.player
	for e in fx.keys(): if fx[e] < c.now: fx.erase(e)
	if guard or c.now - spent > Arms.REST: vigor = Arms.wind_after(vigor, dt, guard, Ways.k(way(), "hold"))
	_calm()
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
	p.pace = Arms.pace(it, off(), bits(), way()) if on_foot and not p.fly else 1.0
	if steady() or fx.has("slow") or fx.has("stun"): p.sprinting = false
	var far := 1.0
	if Arms.bow(it): far = lerpf(1.0, float(it.get("zoom", 1.0)), drawn())
	elif aim > 0.0: far = float(it.get("zoom", 1.0))
	var was := zoom
	zoom = lerpf(zoom, far, 1.0 - exp(-13.0 * dt))
	if absf(zoom - 1.0) < 0.002 and far == 1.0: zoom = 1.0
	if zoom != was: p.zoom = zoom # the camera for photos uses it too
	var a: Avatar = p.avatar
	a.bits = bits()
	a.set_off(off().get("id", ""))
	air.step(dt)
	mark.step(dt)
	look_t -= dt
	_locking(dt)
	if look_t < 0.0:
		look_t = 0.25
		hunted = _hunted()
	_ills(dt)

## A ring says when a shot is a calm one.
func _calm() -> void:
	var it: Dictionary = c.player.held()
	var was := calm
	calm = way() == "mark" and (Arms.bow(it) and draw > 0.0 and c.now - draw > float(it.draw) + Ways.CALM or Arms.shoots(it) and aim > 0.0 and c.now - maxf(aim, shot_at) > Ways.CALM)
	if calm and not was: c.sfx.play("ting", -14, 1.9)

func _hunted() -> bool:
	var at: Vector3 = c.player.l
	for id in c.ents.beasts:
		var b: Dictionary = c.ents.beasts[id]
		if Data.animals[b.kind].get("temper", "") in ["hunter", "proud"] and b.node.position.distance_to(at) < 9.0: return true
	for peer in rivals: if rival(peer) and c.ents.people.has(peer) and c.ents.people[peer].node.visible and c.ents.people[peer].node.position.distance_to(at) < 9.0: return true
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
	var game: GameView = c.part("games").view
	if c.now - with_at > 7.0 or game and not game.bag() or c.player.aim_ent.get("kind") == "ship" or Data.blocks[maxi(0, c.player.target.get("id", 0))].has("use"): return ""
	if Arms.shoots(it): return "[key:LMB] Shoot   [key:RMB] Aim   [key:R] Reload"
	if Arms.bow(it): return "[key:LMB] Shoot   [key:RMB] Aim   [key:R] Other arrows"
	if it.get("arm") == "bomb": return "[key:RMB] Hold, let go to throw"
	if it.get("arm") == "throw": return "[key:LMB] Strike   [key:RMB] Hold, let go to throw"
	if it.has("arm") and it.get("tool", "") == "axe": return "[key:LMB] Chop, hold for a heavy blow   [key:RMB] Guard   [key:R] Lock on"
	if it.has("arm") and Game.is_weapon(it): return "[key:LMB] Strike, hold for a heavy blow   [key:RMB] Guard   [key:R] Lock on"
	return ""
