class_name Ents
extends Node3D
## Everything that moves apart from the local player: other people, animals, vehicles, crash pods.

var c
var view: View
var people := {} ## peer -> {node, card, b, pos, yaw, ...}
var ships := {} ## id -> server record plus node
var beasts := {}
var pods := {}
var nature ## part_nature.gd: what the ground, water and trees answer to people and animals
var flyby := Flyby.new() ## ribbons and roar of ships that pass
var pops := Pops.new() ## dust from feet, hit stars, puffs. Pieces of blocks are in bits.gd
var pod_wait := 0.0

func setup(client) -> void:
	add_child(blobs)
	add_child(pops)
	c = client
	view = c.view
	add_child(flyby)
	flyby.setup(view, c.sfx)

func clear() -> void:
	flyby.hush()
	for d in [people, ships, beasts, pods]:
		for k in d: if d[k].get("node"): d[k].node.queue_free()
		d.clear()

# ------------------------------------------------------------------ server news
func who(k: Dictionary) -> void:
	if k.peer == c.me:
		c.player.avatar.hue = k.get("hue", "")
		c.player.avatar.set_gear(k.head, k.body, k.back)
		return
	if not people.has(k.peer):
		var a := Avatar.new()
		a.background = true
		add_child(a)
		var t := Label3D.new()
		Kit.as_is(t)
		t.render_priority = 30 # above clouds and glass
		t.outline_render_priority = 29
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.no_depth_test = false # only friends shine through, see part_plate.gd
		t.fixed_size = true
		t.pixel_size = 0.0011
		t.font_size = 26
		t.outline_size = 8
		t.position.y = 2.15
		a.add_child(t)
		a.visible = false
		people[k.peer] = {"node": a, "label": t, "b": -9, "pos": [0.0, 0.0, 0.0], "tp": [0.0, 0.0, 0.0], "yaw": 0.0, "tyaw": 0.0, "body": 0.0, "tbody": 0.0, "v": Vector3.ZERO, "at": 0.0, "swings": -1, "pitch": 0.0, "anim": 0, "hand": "", "veh": ""}
		a.on_step = func(hard: float) -> void: _kick_up(a, people[k.peer].pos, hard)
		a.on_bite = _crumbs
	var p: Dictionary = people[k.peer]
	if not k.has("skin"): # it comes by itself, once they are seen: skin_of()
		p.lacks = k.get("face", 0) != p.get("face", 0)
		k.skin = p.get("card", {}).get("skin", PackedByteArray())
	p.card = k
	p.label.text = ("[%s] " % k.tag if k.tag else "") + k.name
	p.node.set_gear(k.head, k.body, k.back)
	p.node.set_off(k.get("off", ""))
	p.node.set_shine(k.get("look", []))
	p.node.hue = k.get("hue", "")
	p.node.set_skin(k.skin)

var asking := {} ## people whose picture is needed now
var ask_wait := 0.0
## Somebody's picture. Empty until it has come: asking for it is what brings it.
func skin_of(peer: int) -> PackedByteArray:
	var p: Dictionary = people.get(peer, {})
	if p.get("lacks", false): asking[peer] = true
	return p.get("card", {}).get("skin", PackedByteArray())

func skin(d: Dictionary) -> void:
	if d.peer == c.me: return c.player.avatar.set_skin(d.png)
	var p: Dictionary = people.get(d.peer, {})
	if not p.has("card"): return
	p.face = hash(d.png)
	p.card.skin = d.png
	p.node.set_skin(d.png)

func _ask(dt: float) -> void:
	ask_wait -= dt
	if ask_wait > 0 or asking.is_empty(): return
	ask_wait = 0.1
	var l := asking.keys().slice(0, 8)
	for peer in l:
		asking.erase(peer)
		if people.has(peer): people[peer].lacks = false
	Net.act("skins", [l])

func gone(peer: int) -> void:
	if people.has(peer):
		people[peer].node.queue_free()
		people.erase(peer)

func ship(s: Dictionary) -> void:
	if ships.has(s.id):
		var old: Dictionary = ships[s.id]
		s.node = old.node
		if s.id == c.player.veh and c.player.pilot and s.pilot != 0: # the pilot's own screen is ahead of the server
			for k in ["b", "pos", "q"]: s[k] = old[k]
		s.show = old.get("show", s.pos) if old.b == s.b and Space.dist(old.get("show", s.pos), s.pos) < 200.0 or old.has("ferry") else s.pos
		for k in ["ferry", "turn"]: if old.has(k): s[k] = old[k]
	else:
		s.node = Vehicle.new().build(s.item)
		add_child(s.node)
		s.show = s.pos
	if s.has("fit"): s.node.wear(s.fit)
	ships[s.id] = s

## A ship starts flying by itself: called, or left in the air. See ferry.gd.
func ferry(plan: Dictionary) -> void:
	if ships.has(plan.id): ships[plan.id].ferry = plan

func ship_gone(id: String) -> void:
	if ships.has(id):
		ships[id].node.queue_free()
		ships.erase(id)

func states(d: Array) -> void: # time, players, animals
	for e in d[1]:
		var p: Dictionary = people.get(e[0], {})
		if p.is_empty(): continue
		var at := [e[2], e[3], e[4]]
		if p.b != e[1] or Space.dist(p.pos, at) > 60: p.pos = at.duplicate()
		var gap: float = d[0] - p.at
		if p.b == e[1] and gap > 0.01 and gap < 0.9: # speed between two reports, for gliding on and for the feet
			var go := Vector3(Space.wrap_dx(Data.planets[e[1]], at[0] - p.last[0]) if e[1] >= 0 else at[0] - p.last[0], at[1] - p.last[1], at[2] - p.last[2]) / gap
			p.v = p.v.lerp(go, 0.6) if go.length() < 60.0 else Vector3.ZERO
		elif gap > 0.01: p.v = Vector3.ZERO
		if gap != 0.0:
			p.every = clampf(gap * 1.5, 0.2, 1.0) # in a crowd there is less often news of those who are farther away
			p.at = d[0]
			p.last = at.duplicate()
		p.b = e[1]
		p.tp = at
		p.tyaw = e[5]
		p.tbody = e[12] if e.size() > 12 else e[5]
		if e.size() > 13:
			var fight: int = e[15] if e.size() > 15 else 0
			p.node.bits = fight & (Arms.MOVE - 1)
			if p.swings >= 0 and p.swings != e[13]:
				if fight >= Arms.MOVE: p.node.make(fight / Arms.MOVE)
				else: p.node.swing = 1.0
			p.swings = e[13]
		p.node.eating = e.size() > 14 and e[14]
		p.pitch = e[6]
		p.anim = e[7]
		p.hand = e[8]
		p.veh = e[9]
		p.seen = c.now
		p.deck = e[16] if e.size() > 16 else []
		if e[11] and ships.has(e[9]):
			var s: Dictionary = ships[e[9]]
			if s.b != e[1]: s.show = at.duplicate()
			s.b = e[1]
			s.pos = at
			s.q = e[10]
			s.moving = c.now
	for a in d[2]:
		var x: Dictionary = beasts.get(a[0], {})
		if x.is_empty():
			x = {"node": Beast.make(a[1], a[0]), "wait": 0.0, "kind": a[1], "pos": [a[2], a[3], a[4]], "yaw": a[5], "sp": 0.0, "hurt": 0.0}
			x.node.visible = false
			x.node.on_step = _dust.bind(x)
			add_child(x.node)
			beasts[a[0]] = x
		x.tp = [a[2], a[3], a[4]]
		x.tyaw = a[5]
		if a[6] > x.hurt + 0.2: _stung(x)
		x.hurt = a[6]
		x.look = int(a[7]) if a.size() > 7 else 0 # see Beast: shorn, eating, young
		if a.size() > 11 and x.node is PersonBeast: x.node.arms(a[8], a[9], a[10], a[11])
		x.b = view.body
		x.seen = c.now

## This player hit it: shown at once, the herd tells everybody else a moment later. hard: 0 to 1.
func stung(id: int, hard: float) -> void:
	var x: Dictionary = beasts.get(id, {})
	if x.is_empty() or x.has("fall"): return
	x.hurt = 6.4 # as high as it gets, so the news from the server is not a second hit
	_stung(x, hard)

## Something alive was hurt: it lights up and flinches, a star where the blow landed, and chips of its colour fly off.
func _stung(x: Dictionary, hard := 0.4) -> void:
	x.node.hurt()
	if not x.node.visible: return
	var k: Dictionary = Data.animals[x.kind]
	var big: Array = k.size
	var at: Vector3 = x.node.position + (view.cam.position - x.node.position).normalized() * float(big[0]) * 0.55 + Vector3(0, float(big[1]) * 0.65, 0)
	pops.star(at, clampf(float(big[1]) * 0.26, 0.2, 0.45) * lerpf(0.8, 1.35, hard))
	pops.chips(at, Color(k.get("color", "#d0b090")), 5 + int(hard * 7.0), clampf(float(big[1]) * 0.07, 0.05, 0.13))

# ------------------------------------------------------------------ small coloured blocks for things that burst
# ------------------------------------------------------------------ every frame
var frame := 0
var blobs := Blobs.new()
func step(dt: float) -> void:
	var k := 1.0 - exp(-11.0 * dt)
	var eye := view.cam.position
	frame += 1
	for id in people:
		var p: Dictionary = people[id]
		var fresh: bool = c.now - p.get("seen", -99.0) < 3.0
		if p.veh != "" and p.get("deck", []).size() == 3: continue # below, once the ships are in their place
		p.node.visible = fresh and p.veh == "" and near(p.b, p.pos, 260)
		if c.now - p.get("seen", -99.0) < p.get("every", 0.2) and p.veh == "": for i in 3: p.tp[i] += p.v[i] * dt
		p.pos = mixp(p.b, p.pos, p.tp, k)
		if not p.node.visible: continue
		if p.get("lacks", false): asking[id] = true
		p.yaw = lerp_angle(p.yaw, p.tyaw, k)
		var was: float = p.body
		p.body = lerp_angle(p.body, p.tbody, k)
		p.node.transform = view.appear(p.b, p.pos) * Transform3D(Basis(Vector3.UP, p.body), Vector3.ZERO)
		p.node.distance = p.node.position.distance_to(eye)
		p.node.animate(dt, p.anim, p.pitch, {"vel": p.v.rotated(Vector3.UP, -p.body), "head": angle_difference(p.body, p.yaw), "turn": angle_difference(was, p.body) / maxf(dt, 0.001)})
		p.node.hold(p.hand)
	for id in ships: _craft(ships[id], dt, k)
	for id in people: if people[id].veh != "" and people[id].get("deck", []).size() == 3: _aboard(people[id], dt, k)
	for id in people: if people[id].veh != "": _seated(id, people[id], dt)
	for id in beasts.keys(): _beast(id, beasts[id], dt, eye)
	var own: Avatar = c.player.avatar
	if own and not own.on_step.is_valid():
		own.on_step = func(k: float) -> void: _kick_up(own, c.player.pos(), k)
		own.on_bite = _crumbs
	_ask(dt)
	pops.step(dt)
	if not view.shadows: # Low has no sun shadows
		var who_ := [[c.player.avatar, 1.5]] if c.player.avatar.visible else []
		for id in people: if people[id].node.visible: who_.append([people[id].node, 1.5])
		for id in beasts: who_.append([beasts[id].node, 1.1 + 1.6 * float(Data.animals[beasts[id].kind].size[0])])
		blobs.step(view, who_)
	else: blobs.visible = false
	pod_wait -= dt
	if pod_wait <= 0:
		pod_wait = 0.7
		_pods()

## Somebody who walks around in the room of a ship. Only those who are in there too see them.
func _aboard(p: Dictionary, dt: float, k: float) -> void:
	p.node.visible = p.veh == c.player.veh and c.player.cabin.room.visible and c.now - p.get("seen", -99.0) < 3.0
	p.pos = p.tp.duplicate()
	if not p.node.visible: return
	if p.get("lacks", false): asking[p.card.peer] = true
	var to := Vector3(p.deck[0], p.deck[1], p.deck[2])
	var was: Vector3 = p.get("stands", to)
	p.stands = was.lerp(to, k) if was.distance_to(to) < 3.0 else to
	p.yaw = lerp_angle(p.yaw, p.tyaw, k)
	p.body = lerp_angle(p.body, p.tbody, k)
	p.node.transform = Transform3D(Basis(c.player.q), c.player.l) * Transform3D(Basis(Vector3.UP, p.body), p.stands)
	p.node.distance = p.node.position.distance_to(view.cam.position)
	p.node.animate(dt, p.anim, p.pitch, {"vel": ((p.stands - was) / maxf(dt, 0.001)).rotated(Vector3.UP, -p.body), "head": angle_difference(p.body, p.yaw), "turn": 0.0})
	p.node.hold(p.hand)

## Somebody in an open boat.
func _seated(peer: int, p: Dictionary, dt: float) -> void:
	var v: Dictionary = ships.get(p.veh, {})
	var n := BoatShape.seat(v, peer)
	if n < 0 or not v.node.visible or c.now - p.get("seen", -99.0) > 3.0: return
	p.node.visible = near(v.b, v.show, 200)
	if not p.node.visible: return
	if p.get("lacks", false): asking[peer] = true
	p.pos = v.show.duplicate()
	p.node.transform = v.node.transform * BoatShape.sits(n)
	p.node.distance = p.node.position.distance_to(view.cam.position)
	p.node.hold("")
	p.node.animate(dt, Avatar.SIT, 0.0, {"vel": Vector3.ZERO, "head": 0.0, "turn": 0.0})

## Somebody took a bite.
func _crumbs(at: Vector3, id: String) -> void: if id != "": view.bits.pop(at, Meal.color(id), 6, "bite")

const FAR := 40.0 ## animals beyond this many blocks have a plain shape, throw no shadow and move in fewer steps
const FAR_LOW := 22.0 ## the same on Low. Nothing is ever left out: whoever strikes must be seen
func _beast(id: int, a: Dictionary, dt: float, eye: Vector3) -> void:
	var n: Beast = a.node
	if a.has("fall"): # just killed: it tips over
		a.fall += dt * 2.2
		n.basis = Basis(Vector3.UP, a.yaw) * Basis(Vector3.BACK, minf(1.0, a.fall * a.fall) * 1.45)
	if c.now - a.seen > 1.5 or a.b != view.body or a.get("fall", 0.0) > 1.6:
		n.queue_free()
		beasts.erase(id)
		return
	if a.has("fall") or not n.dress(a.look): return
	n.visible = true
	var was: Array = a.pos
	a.pos = mixp(a.b, was, a.tp, 1.0 - exp(-7.0 * dt))
	if a.has("path"): _fly(a, was, dt)
	var go := Vector3(Space.wrap_dx(Data.planets[a.b], a.pos[0] - was[0]), a.pos[1] - was[1], a.pos[2] - was[2]) / maxf(dt, 0.001)
	a.sp = lerpf(a.sp, Vector2(go.x, go.z).length(), 0.1)
	var yaw := lerp_angle(a.yaw, a.tyaw, 1.0 - exp(-4.0 * dt))
	a.spin = lerpf(a.get("spin", 0.0), angle_difference(a.yaw, yaw) / maxf(dt, 0.001), 0.2)
	a.yaw = yaw
	a.climb = lerpf(a.get("climb", 0.0), go.y, 0.1)
	n.transform = view.appear(a.b, a.pos) * Transform3D(Basis(Vector3.UP, a.yaw), Vector3.ZERO)
	if n is PersonBeast: n.step_v = n.step_v.lerp(go.rotated(Vector3.UP, -a.yaw) * Vector3(-1, 1, -1), 1.0 - exp(-10.0 * dt)) # they also walk sideways
	var off := n.position.distance_squared_to(eye)
	var most := FAR if view.shadows else FAR_LOW
	if n.far != (off > most * most): n.set_far(not n.far)
	a.wait += dt
	if (off > 400.0 and (frame + id) % 2) or (n.far and (frame + id) % 4): return
	var see: Variant = null # animals close by look at us now and then
	if off < 64.0 and a.sp < 0.4:
		var to := n.basis.inverse() * (eye - n.position - Vector3(0, float(Data.animals[a.kind].size[1]) * 0.8, 0))
		see = Vector2(atan2(to.x, to.z), atan2(to.y, Vector2(to.x, to.z).length()))
	n.move(minf(a.wait, 0.2), a.sp, a.spin, see, clampf(atan2(a.climb, maxf(a.sp, 0.8)), -0.6, 0.6))
	a.wait = 0.0

## The Avatar of a player or of a creature with a person's body, or null.
static func person(x: Dictionary) -> Avatar:
	var n = x.get("node")
	return n.man if n is PersonBeast else n as Avatar

## In the middle of a jump: the way is known, so it is as smooth as the screen. See part_creatures.gd.
func _fly(a: Dictionary, was: Array, dt: float) -> void:
	var q: Dictionary = a.path
	q.t += dt
	var u := clampf(q.t / q.sec, 0.0, 1.0)
	var to := mixp(a.b, q.from, q.to, u)
	to[1] += q.high * 4.0 * u * (1.0 - u)
	a.pos = mixp(a.b, was, to, 1.0 - exp(-30.0 * dt))
	if q.t > q.sec + 0.15: a.erase("path")

## Somebody runs or lands.
func _kick_up(who_: Node3D, p: Array, k: float) -> void:
	if nature and who_.is_inside_tree() and nature.foot(who_, p, (view.loc(p) if who_ == c.player.avatar else who_.position), (c.player.body_yaw if who_ == c.player.avatar else who_.rotation.y), k): return
	var col := ground(p)
	if col.a > 0.0 and who_.is_inside_tree(): pops.dust((view.loc(p) if who_ == c.player.avatar else who_.position) + Vector3(0, 0.08, 0), col, 2 if k < 1.0 else int(3.0 + k * 1.6), 0.1 + 0.03 * k)

## The colour of the dust where somebody stands, see-through where there is none.
func ground(p: Array) -> Color:
	var w := view.here()
	var id := w.get_block(floori(p[0]), floori(p[1] - 0.3), floori(p[2])) if w else -1
	if id <= 0 or Data.watery(id): return Color.TRANSPARENT
	return Color(Data.blocks[id].get("color_top", Data.blocks[id].color)).lerp(Color("#fff4e2"), 0.45)

## A foot came down: a little dust in the colour of the ground, for those close enough to see it.
func _dust(at: Vector3, k: float, a: Dictionary) -> void:
	var n: Beast = a.node
	if n.position.distance_squared_to(view.cam.position) > 24.0 * 24.0: return
	var p: Array = a.pos
	if nature:
		var hoof: bool = a.kind in nature.HOOFED
		var there := n.transform * at
		var o := there - n.position
		if nature.foot(a, [p[0] + o.x, p[1], p[2] + o.z], there, a.yaw, 0.35 + 0.35 * k, clampf(float(Data.animals[a.kind].size[0]) * 0.75, 0.3, 1.5), 2 if hoof else 1): return
	var col := ground(p)
	if col.a > 0.0: pops.dust(n.transform * at + Vector3(0, 0.06, 0), col, 2 if k > 0.5 else 1, clampf(float(Data.animals[a.kind].size[1]) * 0.1, 0.07, 0.24) * (0.6 + 0.4 * k))

## Somebody of a kind that just died here falls over.
func fall(at: Vector3) -> void:
	for a in beasts.values(): if not a.has("fall") and a.node.position.distance_to(at) < 1.5 and a.hurt > 0.0:
		a.fall = 0.0
		return

func _craft(s: Dictionary, dt: float, k: float) -> void:
	var p: Player = c.player
	var n: Vehicle = s.node
	if s.id == p.veh and view.body == s.b: # the one we sit in is ahead of the server
		s.show = p.pos()
		n.visible = p.third > 0 or p.cabin.room.visible # from the room one sees the wings through the windows
		n.transform = Transform3D(Basis(p.q), p.l)
		var ship: bool = p.veh_info().get("kind", "") == "ship"
		if ship:
			n.thrust(maxf(p.flight.push, p.fx.heat), maxf(p.flight.boost, p.fx.heat * 0.45 + p.fx.warp * 0.3), p.flight.up, p.fx.heat)
			n.set_gear(p.flight.gear)
		elif s.item == "hovercraft":
			n.thrust(p.hover.x * 0.5, p.hover.y * 0.1, 0.25)
			p.fx.dust(s.id, s.b, s.show, 0.14 + p.hover.x * 0.3, dt)
		elif s.item == "gull": n.visible = true # an open boat is all there, from the seat too
		else: n.roll(dt, p.speed * dt, p.steer)
		return
	var push := 0.0
	var boost := 0.0
	var up := 0.0
	var gear := 1.0
	var was: Array = s.show
	if s.has("ferry"):
		var o := Ferry.at(s.ferry, view.time)
		s.show = o.pos
		s.turn = o.q
		push = o.push; boost = o.boost; up = o.up; gear = o.gear
		s.b = s.ferry.b
		p.fx.dust(s.id, s.b, o.pos, up, dt)
		if near(s.b, o.pos, 2400): _pass(s, o)
		if o.done:
			s.show = s.ferry.to.duplicate()
			s.erase("ferry")
	else:
		s.show = mixp(s.b, s.show, s.pos, k)
		var q := Quaternion(s.q[0], s.q[1], s.q[2], s.q[3]).normalized()
		s.turn = (s.get("turn", q) as Quaternion).slerp(q, k)
		if s.q.size() > 7 and s.pilot != 0 and c.now - s.get("moving", -9.0) < 1.5:
			push = s.q[4]; boost = s.q[5]; up = s.q[6]; gear = s.q[7]
	n.visible = s.b >= -1 and near(s.b, s.show, 2400 if push + up > 0.05 else 1200) # below: it waits for its pilot
	if s.get("stored", false) and int(s.get("bay", -1)) < 0: n.visible = false # the hangar shows eight
	if not n.visible: return
	n.transform = view.appear(s.b, s.show) * Transform3D(Basis(s.turn), Vector3.ZERO)
	n.thrust(push, boost, up, 0.0)
	n.set_gear(gear)
	if s.b >= 0 and Ships.is_ship(s.item) == false:
		var d := Vector3(Space.wrap_dx(Data.planets[s.b], s.show[0] - was[0]), 0, s.show[2] - was[2])
		n.roll(dt, -(Basis(s.turn).z.dot(d)), 0.0)

## A called ship that flies past: ribbons behind the wing tips and its sound.
func _pass(s: Dictionary, o: Dictionary) -> void:
	var plan: Dictionary = s.ferry
	var since: float = plan.t0 + (plan.cut * Ferry.DT + plan.spool if plan.cut > 0 and view.time > plan.t0 + plan.spool + plan.cut * Ferry.DT else 0.0)
	var where := func(ago: float) -> Transform3D:
		var e := Ferry.at(plan, maxf(since, view.time - ago))
		return view.appear(plan.b, e.pos) * Transform3D(Basis(e.q), Vector3.ZERO)
	var sp := Ships.spec(plan.item)
	var here: Transform3D = where.call(0.0)
	flyby.trail(where, sp.half - 0.5, 1.4, sp.long * 0.55, Flyby.ICE, smoothstep(24.0, 80.0, o.speed) * 0.85, 1.5)
	flyby.hear(plan.id, here.origin, (here.origin - (where.call(0.1) as Transform3D).origin) / 0.1, sp.half / 4.7)

func shift(s: Vector3) -> void: pops.shift(s)

func mixp(b: int, a: Array, t: Array, k: float) -> Array:
	var dx: float = t[0] - a[0]
	if b >= 0: dx = Space.wrap_dx(Data.planets[b], dx)
	return [a[0] + dx * k, a[1] + (t[1] - a[1]) * k, a[2] + (t[2] - a[2]) * k]

func near(b: int, p: Array, r: float) -> bool:
	if b == view.body: return (view.loc(p) - view.cam.position).length() < r
	if b >= 0 and view.body >= 0: return false
	var s := p if b < 0 else Space.to_space(Data.planets[b], p[0], p[1], p[2], view.time)
	return Space.dist(s, view.eye_space) < r

func _pods() -> void:
	var keep := {}
	if view.body >= 0 and view.cam.position.y < 900:
		var pl: Dictionary = Data.planets[view.body]
		var s: PackedInt32Array = Data.sites[pl.id]
		var w := view.here()
		for i in range(0, s.size(), 2):
			var dx := Space.wrap_dx(pl, s[i] - view.ox - view.cam.position.x)
			var dz := s[i + 1] - view.oz - view.cam.position.z
			if dx * dx + dz * dz > 500 * 500: continue
			var k := "%s%d" % [pl.id, i]
			keep[k] = true
			var y := float(w.top_y(s[i], s[i + 1]) + 1) if w.is_loaded(s[i], s[i + 1]) else float(w.height(s[i], s[i + 1]))
			if not pods.has(k):
				pods[k] = {"node": Vehicle.new().build("pod")}
				add_child(pods[k].node)
			pods[k].node.position = view.loc([s[i] + 0.5, y - 0.35, s[i + 1] + 0.5])
			pods[k].node.rotation.y = i * 1.7
	for k in pods.keys():
		if not keep.has(k):
			pods[k].node.queue_free()
			pods.erase(k)

## Pieces of something that breaks. They bounce on the ground below, see Bits.
func burst(at: Vector3, col: Color, n := 7) -> void: view.bits.pop(at, col, n)

# ------------------------------------------------------------------ picking
static func ray_box(o: Vector3, d: Vector3, lo: Vector3, hi: Vector3) -> float:
	var a := 0.0
	var b := 1e9
	for i in 3:
		if absf(d[i]) < 1e-6:
			if o[i] < lo[i] or o[i] > hi[i]: return -1.0
			continue
		var t0 := (lo[i] - o[i]) / d[i]
		var t1 := (hi[i] - o[i]) / d[i]
		a = maxf(a, minf(t0, t1))
		b = minf(b, maxf(t0, t1))
	return a if a <= b else -1.0

func pick(o: Vector3, d: Vector3, best: float) -> Dictionary:
	var out := {}
	for id in beasts:
		var a: Dictionary = beasts[id]
		var s: Array = Data.animals[a.kind].size
		var r := maxf(float(s[0]), float(s[2])) * 0.5
		var p: Vector3 = a.node.position
		var t := ray_box(o, d, p + Vector3(-r, 0, -r), p + Vector3(r, float(s[1]), r))
		if t >= 0 and t < best:
			best = t
			out = {"kind": "animal", "id": id, "name": Data.animals[a.kind].name, "dist": t}
	for id in c.player.fight.foes: # people only while a fight with them is allowed
		var q: Dictionary = people.get(id, {})
		if q.is_empty() or not q.node.visible or q.b != view.body: continue
		var p: Vector3 = q.node.position
		var t := ray_box(o, d, p + Vector3(-0.36, 0, -0.36), p + Vector3(0.36, 1.85, 0.36))
		if t >= 0 and t < best:
			best = t
			out = {"kind": "player", "id": -id, "name": q.card.name, "dist": t}
	for id in ships:
		if ships[id].b != view.body: continue
		var p: Vector3 = ships[id].node.position
		var z := Ships.spec(ships[id].item)
		var turn: Basis = ships[id].node.basis.transposed()
		var t := ray_box(turn * (o - p), turn * d, Vector3(-z.half * 0.8, 0, -z.long), Vector3(z.half * 0.8, z.high, z.long))
		if t >= 0 and t < best:
			best = t
			out = {"kind": "ship", "id": id, "name": Data.item(ships[id].item).name, "owner": ships[id].owner_name, "dist": t, "lent": Data.item(ships[id].item).get("bound", false)}
	return out

func nearest_ship(l: Vector3, r: float) -> String:
	var out := ""
	for id in ships:
		if ships[id].b != view.body or view.body < 0 or ships[id].has("ferry"): continue
		var d: float = view.loc(ships[id].pos).distance_to(l) - Ships.radius(ships[id].item) + 3.0 # from the hull, not the middle
		if d < r:
			r = d
			out = id
	return out
