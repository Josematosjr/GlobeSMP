extends ServerPart
## Territorial defense: turrets, energy barriers, sensors, and the book in which a holder of land reads who came.
## Whom they mind is decided by the land they stand on and by nothing else: s.access.threat() and standing_with().
## On free land they sleep. Nothing here runs unless somebody is within 48 blocks of a device.
##
## Saved: "defense" per plot {"d": {"x:y:z": {"k": kind, "hp", "ammo"}}, "w": {"x:y:z": 1}} (devices and barriers),
## and "watch" per holder {"list": [[unix, kind, text], ...]}.

const NEAR := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]
const LINES := 50 ## of the book
const TOLD := 60000 ## ms until the same visitor is reported again

class Device: ## a turret or a sensor
	var at: Vector3i
	var kind: String
	var d: Dictionary ## what is saved: {"k", "hp", "ammo"}
	var hurt := 0 ## ms of the last hit
	var out := 0 ## ms until it works again after it was shot down
	var jam := 0 ## and after a pulse
	var target := 0 ## the peer of a player, minus the number of a creature, or 0
	var ready := 0 ## ms when it may shoot
	var alarm := 0 ## ms until the light of a sensor is red
	func state(now: int) -> int: return Defense.BROKEN if out > now or d.hp <= 0 else Defense.JAMMED if jam > now else Defense.EMPTY if kind == Defense.TURRET and int(d.ammo) <= 0 else Defense.READY

class Guard: ## what stands on one plot
	var id: String
	var b: int
	var d := {} ## Vector3i -> Device
	var w := {} ## Vector3i of a barrier -> the harm it has taken
	var save: Dictionary
	var near: Array = [] ## players within 48 blocks, while it is awake
	var knows := {} ## peers that were told about its turrets
	var open := {} ## barriers that are open -> ms until they close
	var rev := 0
	var box_at := -1 ## the rev that the two boxes are for
	var guns: AABB ## around all turrets
	var wall: AABB ## around all barriers
	var spots := {} ## peer -> [cell, rev, barriers around it]

var saved := {} ## "body:px:pz" -> what is saved
var books := {} ## holder -> {"list"}
var guards := {} ## body << 32 | plot -> Guard
var awake := {} ## the guards somebody is near
var ids := PackedByteArray() ## block -> 1 turret, 2 sensor, 3 barrier (0: none of ours)
var visits := {} ## holder -> {player id: {"warned": ms, "seen": ms, "told": ms}}
var dusty := {} ## guards whose ammunition changed, saved every 10 seconds
var dust := 0.0
var spare := 0 ## shots that were left in the turret that was just taken away

func kinds() -> Dictionary: return {"defense": saved, "watch": books}
func acts() -> Dictionary: return {"defense": 1}

func start() -> void:
	ids.resize(Data.blocks.size())
	for b in Data.blocks: if b.get("use", "") == "defense": ids[b.num] = 1 + [Defense.TURRET, Defense.SENSOR, Defense.BARRIER].find(b.get("of", b.id))
	saved.merge(s.store.things("defense"), true)
	books.merge(s.store.things("watch"), true)
	for id in saved:
		var q: PackedStringArray = id.split(":")
		var g := _guard(int(q[0]), int(q[1]) * 65536 + int(q[2]))
		for t in saved[id].d: _device(g, _at(t), saved[id].d[t])
		for t in saved[id].w: g.w[_at(t)] = 0.0

func _at(t: String) -> Vector3i:
	var q := t.split(":")
	return Vector3i(int(q[0]), int(q[1]), int(q[2]))
func _name(at: Vector3i) -> String: return "%d:%d:%d" % [at.x, at.y, at.z]
func _num(b: int, k: int) -> int: return b << 32 | k
func _here(b: int, x: int, z: int) -> Guard: return guards.get(_num(b, Plots.num(b, x, z)))
func _guard(b: int, k: int) -> Guard:
	var n := _num(b, k)
	if not guards.has(n):
		var g := Guard.new()
		g.b = b
		g.id = "%d:%d:%d" % [b, Plots.px(k), Plots.pz(k)]
		g.save = saved.get_or_add(g.id, {"d": {}, "w": {}})
		guards[n] = g
	return guards[n]
func _device(g: Guard, at: Vector3i, d: Dictionary) -> void:
	var q := Device.new()
	q.at = at
	q.kind = d.k
	q.d = d
	if d.hp <= 0: q.out = Time.get_ticks_msec() + int(Defense.OUT * 1000)
	g.d[at] = q

func middle(q: Device) -> Array: return [q.at.x + 0.5, q.at.y + (Defense.EYE if q.kind == Defense.TURRET else 1.0), q.at.z + 0.5]
func _gap(b: int, a: Array, z: Array) -> Vector3: return s.part("combat").shots.gap(b, a, z)
func _runs(o: String, p: Dictionary) -> bool: return s.access.standing_with(p, o) >= s.access.need(o, s.access.rec(o), "build") ## may they load, read and command these?

# ------------------------------------------------------------------ building
## Before a device is put down: only on held land, and not more than a plot may have.
func stops(p: Dictionary, kind: String, a: Array) -> bool:
	if kind != "home_place" or p.b < 0 or p.inv[p.slot] == null: return false
	var what: String = p.inv[p.slot][0]
	if not Defense.HP.has(what): return false
	var x := int(a[0])
	var z := int(a[2])
	var why := ""
	if s.nations.plots.owner(p.b, x, z) == "": why = "Defenses only work on land of your own or of your nation. Press [key:N] to claim some."
	else:
		var g := _here(p.b, x, z)
		if g != null:
			if what == Defense.BARRIER:
				if g.w.size() >= Defense.WALLS: why = "This plot can't power more than %d barriers." % Defense.WALLS
			elif g.d.size() >= Defense.PER_PLOT: why = "This plot can't power more than %d turrets and sensors." % Defense.PER_PLOT
			elif what == Defense.TURRET and g.d.values().filter(func(q): return q.kind == what).size() >= Defense.TURRETS: why = "This plot can't power more than %d turrets." % Defense.TURRETS
	if why == "": return false
	s.send(p, "tip", why)
	s.undo(p, x, int(a[1]), z)
	s.undo(p, x, int(a[1]) + 1, z)
	return true

## Whoever changed the block, this is how devices come and go.
func changed(b: int, x: int, y: int, z: int, id: int) -> void:
	var kind := ids[id] if id > 0 else 0
	if kind == 0 and guards.is_empty(): return
	var k := Plots.num(b, x, z)
	var g: Guard = guards.get(_num(b, k))
	if g == null and kind == 0: return
	var at := Vector3i(posmod(x, Data.planets[b].width), y, z)
	if kind > 0 and Data.blocks[id].get("cell", 0) != 0: return
	if g == null: g = _guard(b, k)
	var old := 3 if g.w.has(at) else 0 if not g.d.has(at) else 1 if g.d[at].kind == Defense.TURRET else 2
	if old == kind: return
	if old == 3:
		g.w.erase(at)
		g.open.erase(at)
		g.save.w.erase(_name(at))
	elif old > 0:
		if old == 1:
			spare = int(g.d[at].d.ammo)
			for p in g.near: s.send(p, "turret", [b, at, -1, 0, 0.0, 0])
		g.d.erase(at)
		g.save.d.erase(_name(at))
	if kind == 3:
		g.w[at] = 0.0
		g.save.w[_name(at)] = 1
	elif kind > 0:
		var what: String = Data.blocks[id].get("of", Data.blocks[id].id)
		var d := {"k": what, "hp": Defense.HP[what], "ammo": 0}
		g.save.d[_name(at)] = d
		_device(g, at, d)
		g.knows.clear()
	g.rev += 1
	if g.d.is_empty() and g.w.is_empty():
		saved.erase(g.id)
		guards.erase(_num(b, k))
		awake.erase(g)
	s.mark("defense", g.id)

func placed(p: Dictionary, x: int, y: int, z: int, id: int) -> void:
	if ids[id] == 1: s.send(p, "tip", "Load the turret with energy cells or fuel cells: hold one and press [key:RMB].")

func broken(p: Dictionary, x: int, _y: int, z: int, id: int, _held: Dictionary) -> void:
	if ids[id] in [1, 2]: note(s.nations.plots.owner(p.b, x, z), "less", "%s took down a %s." % [p.name, Data.blocks[id].name.to_lower()])
	if spare >= Defense.CELLS.fuel_cell and p.mode != "creative": s.give(p, "fuel_cell", spare / int(Defense.CELLS.fuel_cell)) # the cells that are still whole
	spare = 0

# ------------------------------------------------------------------ hands on it
func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	if ids[id] == 0: return false
	var at := Pieces.root(Vector3i(x, y, z), id)
	at.x = posmod(at.x, Data.planets[p.b].width)
	var o: String = s.nations.plots.owner(p.b, at.x, at.z)
	if o == "":
		s.send(p, "tip", "Nobody holds this land. The device sleeps.")
		return true
	if not _runs(o, p):
		s.tell(p, "This belongs to %s." % s.access.who(o), "#ffd27a")
		return true
	var g := _here(p.b, at.x, at.z)
	var q: Device = g.d.get(at) if g != null else null
	var held = p.inv[p.slot]
	if q != null and q.kind == Defense.TURRET and held != null and Defense.CELLS.has(held[0]):
		var more: int = Defense.CELLS[held[0]]
		if q.d.ammo + more > Defense.MAX_AMMO: s.send(p, "tip", "It is full: %d shots." % q.d.ammo)
		else:
			q.d.ammo += more
			if p.mode != "creative":
				Game.take_slot(p.inv, p.slot, 1)
				p.inv_dirty = true
			s.mark("defense", g.id)
			_show(g, q)
			s.send(p, "tip", "Loaded. %d of %d shots." % [q.d.ammo, Defense.MAX_AMMO])
		return true
	_page(p, o, true)
	return true

func act(p: Dictionary, _kind: String, a: Array) -> void: # the page of a holder: "n" the nation, "p" one's own plot
	var o: String = "n:" + p.nation if str(a[0]) == "n" else "p:" + p.id
	if o != "n:" and _runs(o, p): _page(p, o, false)

func _page(p: Dictionary, o: String, open: bool) -> void:
	var now := Time.get_ticks_msec()
	var list := []
	var walls := 0
	for g in guards.values():
		walls += g.w.keys().filter(func(at): return s.nations.plots.owner(g.b, at.x, at.z) == o).size() if g.w else 0
		for q in g.d.values():
			if list.size() < 200 and s.nations.plots.owner(g.b, q.at.x, q.at.z) == o: list.append([q.kind, g.b, q.at, q.d.hp / Defense.HP[q.kind], q.d.ammo, q.state(now)])
	s.send(p, "defense", {"of": o, "list": list, "walls": walls, "book": books.get(o, {}).get("list", []), "open": open})

# ------------------------------------------------------------------ the book and the alarm
func note(o: String, kind: String, text: String) -> void:
	if o == "": return
	var l: Array = books.get_or_add(o, {"list": []}).list
	var now := int(Time.get_unix_time_from_system())
	for e in l.slice(0, 6): if e[2] == text and now - e[0] < 60: return
	l.push_front([now, kind, text])
	if l.size() > LINES: l.resize(LINES)
	s.mark("watch", o)

## Everybody who belongs to the land and is in the game.
func _people(o: String) -> Array:
	if o[0] == "p": return [s.by_id[o.substr(2)]] if s.by_id.has(o.substr(2)) else []
	return s.nations.all.get(o.substr(2), {}).get("members", {}).keys().filter(func(id): return s.by_id.has(id)).map(func(id): return s.by_id[id])

func _visit(o: String, id: String, now: int) -> Dictionary:
	var v: Dictionary = visits.get_or_add(o, {}).get_or_add(id, {"warned": 0, "seen": 0, "told": -TOLD})
	if now - v.seen > 30000: v.warned = 0 # they were gone, so they are warned again
	v.seen = now
	return v

func felled(p: Dictionary, _by: Dictionary, _why: String) -> void: s.part("news").drop(p, "defense")
func left(p: Dictionary) -> void: for g in awake: _gone(g, p)
func _gone(g: Guard, p: Dictionary) -> void:
	g.near = g.near.filter(func(q): return q.peer != p.peer)
	g.knows.erase(p.peer)
	g.spots.erase(p.peer)

# ------------------------------------------------------------------ twice a second
func slow(dt: float) -> void:
	if guards.is_empty(): return
	var now := Time.get_ticks_msec()
	var next := {}
	for p in s.players.values():
		if not p.ready or not p.started or p.b < 0: continue
		for v in NEAR:
			var g := _here(p.b, int(floor(p.pos[0])) + v.x * 48, int(floor(p.pos[2])) + v.y * 48)
			if g == null: continue
			next.get_or_add(g, {})[p.peer] = p
	for g in awake: if not next.has(g): _sleep(g)
	var before := awake
	awake = next
	for g in awake:
		if not before.has(g): _wake(g, now)
		g.near = next[g].values()
		for peer in g.knows.keys(): if not next[g].has(peer): g.knows.erase(peer)
		_watch(g, now, dt)
	dust += dt
	if dust >= 10.0:
		dust = 0.0
		for g in dusty: if saved.has(g.id): s.mark("defense", g.id)
		dusty.clear()

## After a sudden stop of the server a barrier may still stand open and a light may still be red.
func _wake(g: Guard, now: int) -> void:
	var w: GlobeWorld = s.world(g.b)
	for at in g.w:
		w.ensure(at.x >> 5, at.z >> 5)
		var id := w.get_block(at.x, at.y, at.z)
		if id > 0 and ids[id] == 3 and Data.blocks[id].lit and not g.open.has(at): g.open[at] = now
	for q in g.d.values():
		w.ensure(q.at.x >> 5, q.at.z >> 5)
		if q.kind == Defense.SENSOR and q.alarm == 0: _light(g, q, 0)

func _sleep(g: Guard) -> void:
	g.near = []
	g.knows.clear()
	g.spots.clear()
	for q in g.d.values():
		q.target = 0
		if q.alarm:
			q.alarm = 0
			_light(g, q, 0)
	_close(g, g.open.keys())

func _watch(g: Guard, now: int, dt: float) -> void:
	var by_target := {}
	var beasts := _beasts(g)
	for q in g.d.values():
		_mend(g, q, now, dt)
		var o: String = s.nations.plots.owner(g.b, q.at.x, q.at.z)
		var was: int = q.target
		if o == "" or q.state(now) != Defense.READY: q.target = 0
		elif q.kind == Defense.SENSOR: _sense(g, q, o, now)
		else: _hunt(g, q, o, now, by_target, beasts)
		if q.target != was: _show(g, q)
		if q.alarm and q.alarm < now:
			q.alarm = 0
			_light(g, q, 0)
	for p in g.near:
		if g.knows.has(p.peer): continue
		g.knows[p.peer] = true
		for q in g.d.values(): if q.kind == Defense.TURRET: s.send(p, "turret", _picture(g, q))

func _mend(g: Guard, q: Device, now: int, dt: float) -> void:
	var full: float = Defense.HP[q.kind]
	if q.out:
		if q.out > now: return
		q.out = 0
		q.d.hp = full * 0.5
		_show(g, q)
	elif q.d.hp >= full or now - q.hurt < Defense.CALM * 1000: return
	else: q.d.hp = minf(full, q.d.hp + Defense.MENDS * dt)
	dusty[g] = true

## What a game near draws: [body, place, state, target, health, shots].
func _picture(g: Guard, q: Device) -> Array: return [g.b, q.at, q.state(Time.get_ticks_msec()), q.target, q.d.hp / Defense.HP[q.kind], q.d.ammo]
func _show(g: Guard, q: Device) -> void: if q.kind == Defense.TURRET: for p in g.near: s.send(p, "turret", _picture(g, q))

func _light(g: Guard, q: Device, on: int) -> void:
	var id: int = s.world(g.b).get_block(q.at.x, q.at.y, q.at.z)
	if id > 0 and ids[id] == 2 and Data.blocks[id].lit != on: for c in Pieces.cells(s.world(g.b), q.at, id): s.set_block(g.b, c[0].x, c[0].y, c[0].z, Pieces.with(c[1], on))

## A sensor sees who has no leave to be here. On watched land it also writes down strangers who may walk through.
func _sense(g: Guard, q: Device, o: String, now: int) -> void:
	for p in g.near:
		var x := int(floor(p.pos[0]))
		var z := int(floor(p.pos[2]))
		if s.nations.plots.owner(p.b, x, z) != o or _gap(g.b, middle(q), p.pos).length() > Defense.SENSES: continue
		var t: int = s.access.threat(p, p.b, x, z)
		if t == 0 and (int(s.access.rec(o).get("border", 0)) != 1 or s.access.standing_with(p, o) >= Access.GUEST or s.access._free(p)): continue
		if t > 0:
			if q.alarm == 0: _light(g, q, 1)
			q.alarm = now + 6000
		var v := _visit(o, p.id, now)
		if now - v.told < TOLD: continue
		v.told = now
		var where := "%s, %d, %d" % [Data.planets[p.b].name, x, z]
		note(o, "seen", "%s came in without leave at %s." % [p.name, where] if t else "%s passed through at %s." % [p.name, where])
		for m in _people(o): s.part("news").alert(m, {"id": "watch:" + p.id, "title": "%s is on %s" % [p.name, "your land" if o[0] == "p" else "our land"], "text": "%s. %s" % [where, "They have no leave to be there." if t else "They may walk there."], "icon": "sos" if t else "people", "color": "#ff8a6a" if t else "#9fd4ff"})
		if t: for m in g.near: s.send(m, "siren", [g.b, q.at])

# ------------------------------------------------------------------ turrets
## Does the holder of this land want this player gone by force, here and now? Whoever attacked is also met just outside the border.
func foe(o: String, p: Dictionary) -> bool:
	if not p.ready or not p.started or p.mode == "creative" or p.veh != "" or p.b < 0: return false
	var now := Time.get_ticks_msec()
	if s.access.angry.get(o, {}).get(p.id, 0) > now and s.access.standing_with(p, o) == Access.HOSTILE: return true
	var x := int(floor(p.pos[0]))
	var z := int(floor(p.pos[2]))
	if s.nations.plots.owner(p.b, x, z) != o or s.access.threat(p, p.b, x, z) != 2: return false
	var v: Dictionary = visits.get(o, {}).get(p.id, {})
	return not v.is_empty() and v.warned > 0 and now - v.warned > Defense.WARNING * 1000

## Somebody comes near a loaded turret where it may shoot at them: they are told, and have time to leave.
func _warn(o: String, p: Dictionary, now: int) -> void:
	var x := int(floor(p.pos[0]))
	var z := int(floor(p.pos[2]))
	if p.mode == "creative" or s.nations.plots.owner(p.b, x, z) != o or s.access.threat(p, p.b, x, z) != 2: return
	var v := _visit(o, p.id, now)
	if v.warned: return
	v.warned = now
	s.part("news").alert(p, {"id": "defense", "title": "Turrets are watching you", "text": "You are not welcome on %s. Leave within %d seconds." % [s.access.title(o), Defense.WARNING], "icon": "sos", "color": "#ff6b5e", "seconds": Defense.WARNING, "first": true})
	note(o, "warn", "The turrets warned %s." % p.name)

## Hostile creatures a turret of this plot could reach, looked up once for all of them: [[number, creature, where to aim]].
func _beasts(g: Guard) -> Array:
	if g.box_at != g.rev:
		g.box_at = g.rev
		g.guns = AABB()
		g.wall = AABB()
		for q in g.d.values(): if q.kind == Defense.TURRET: g.guns = AABB(q.at, Vector3.ONE) if g.guns.size == Vector3.ZERO else g.guns.merge(AABB(q.at, Vector3.ONE))
		for at in g.w: g.wall = AABB(at, Vector3.ONE) if g.wall.size == Vector3.ZERO else g.wall.merge(AABB(at, Vector3.ONE))
	if g.guns.size == Vector3.ZERO: return []
	var mid := g.guns.get_center()
	var at := [mid.x, mid.y, mid.z]
	var out := []
	for id in s.nearby.beasts(g.b, at, Defense.RANGE + g.guns.size.length() * 0.5):
		var a: Dictionary = s.beasts[g.b][id]
		var k: Dictionary = Data.animals[a.kind]
		if k.group != "herd" and k.group != "sea" and k.group != "deep": out.append([id, a, Creatures.tall(k) * 0.55])
	return out

func _hunt(g: Guard, q: Device, o: String, now: int, busy: Dictionary, beasts: Array) -> void:
	if q.target != 0 and q.ready > now + 250 and _there(g, q.target): # between two shots it only follows
		busy[q.target] = busy.get(q.target, 0) + 1
		return
	var from := middle(q)
	var list := [] # [distance, target, where, height]
	for p in g.near:
		var d := _gap(g.b, from, p.pos).length()
		if d > Defense.RANGE + 12.0: continue
		_warn(o, p, now)
		if d < Defense.RANGE and foe(o, p): list.append([d, p.peer, p.pos, 1.0])
	if list.is_empty():
		for e in beasts:
			var at := [e[1].x, e[1].y, e[1].z]
			var d := _gap(g.b, from, at).length()
			if d < Defense.RANGE: list.append([d, -int(e[0]), at, e[2]])
	var was: int = q.target
	q.target = 0
	if list.is_empty(): return
	list.sort_custom(func(a, z): return a[0] < z[0])
	for t in list.slice(0, 3):
		if busy.get(t[1], 0) >= Defense.AT_ONCE: continue
		var to := [t[2][0], t[2][1] + t[3], t[2][2]]
		var way := _gap(g.b, from, to)
		var dir := way.normalized()
		var ox := int(floor(from[0]))
		var oz := int(floor(from[2]))
		var start_ := Vector3(from[0] - ox, from[1], from[2] - oz) + dir * Defense.MUZZLE
		if way.length() < Defense.MUZZLE + 0.3 or s.part("combat").hidden(g.b, from, to): continue
		if not Arms.wall(s.world(g.b), ox, oz, start_, dir, way.length() - Defense.MUZZLE - 0.3).is_empty(): continue
		q.target = t[1]
		busy[t[1]] = busy.get(t[1], 0) + 1
		if q.target != was: q.ready = maxi(q.ready, now + 700) # it turns first
		elif q.ready <= now: _fire(g, q, o, dir, now)
		return

func _there(g: Guard, t: int) -> bool: return s.players.has(t) if t > 0 else s.beasts.get(g.b, {}).has(-t)

func _fire(g: Guard, q: Device, o: String, dir: Vector3, now: int) -> void:
	var m := middle(q)
	dir = (dir + Vector3(randfn(0, Defense.SPREAD), randfn(0, Defense.SPREAD), randfn(0, Defense.SPREAD))).normalized()
	var from := [m[0] + dir.x * Defense.MUZZLE, m[1] + dir.y * Defense.MUZZLE, m[2] + dir.z * Defense.MUZZLE]
	if s.part("combat").shoot(g.b, from, dir * Defense.SPEED, "turret_bolt", {"foe": func(p): return foe(o, p), "name": "turret", "way": "shot", "pos": from}, {"hit": Defense.HIT} if q.target > 0 else {}) == 0: return
	q.ready = now + int(Defense.PAUSE * 1000) - 100
	q.d.ammo -= 1
	dusty[g] = true
	_show(g, q)
	if q.target > 0: note(o, "shot", "A turret shot at %s." % s.players[q.target].name if s.players.has(q.target) else "somebody")
	if q.d.ammo == 0:
		q.target = 0
		note(o, "empty", "A turret at %d, %d has no shots left." % [q.at.x, q.at.z])
		for p in _people(o): s.send(p, "tip", "One of your turrets has no shots left.")

# ------------------------------------------------------------------ harm
func in_way(b: int, from: Array, dir: Vector3, far: float, _shot: Dictionary) -> Dictionary:
	if awake.is_empty() or b < 0: return {}
	var to := [from[0] + dir.x * (far + 0.02), from[1] + dir.y * (far + 0.02), from[2] + dir.z * (far + 0.02)]
	var g := _here(b, int(floor(to[0])), int(floor(to[2])))
	if g == null: return {}
	var at := Vector3i(posmod(int(floor(to[0])), Data.planets[b].width), int(floor(to[1])), int(floor(to[2])))
	if g.w.has(at): return {"dist": far, "what": [g, at]} if not g.open.has(at) else {}
	for c in [at, at + Vector3i.DOWN]: if g.d.has(c): return {"dist": far, "what": [g, c]}
	return {}

func shot_hit(what: Variant, shot: Dictionary, _at: Array) -> void: _harm(what[0], what[1], float(shot.hit), shot.by)

func boom(b: int, pos: Array, r: float, what: String, by: Dictionary) -> void:
	if what == "smoke" or b < 0 or awake.is_empty(): return
	var now := Time.get_ticks_msec()
	var seen := {}
	for v in NEAR:
		var g := _here(b, int(floor(pos[0] + v.x * r)), int(floor(pos[2] + v.y * r)))
		if g == null or seen.has(g): continue
		seen[g] = true
		for q in g.d.values():
			var d := _gap(b, pos, middle(q)).length()
			if d > r + 0.7: continue
			if what == "pulse":
				q.jam = now + int(Defense.PULSE * 1000)
				q.target = 0
				_show(g, q)
			else: _harm(g, q.at, 10.0 * Arms.burst(maxf(0.0, d - 0.7), r), by)
		var hit: Array = g.w.keys().filter(func(at): return not g.open.has(at) and _gap(b, pos, [at.x + 0.5, at.y + 0.5, at.z + 0.5]).length() < r + 0.5)
		if hit.is_empty(): continue
		if what == "pulse":
			_provoke(b, hit[0], by)
			_open(g, hit, now + int(Defense.PULSE * 1000), "down")
		else: _harm(g, hit[0], 10.0, by)

## Shots of the people of this land do nothing to it. Everybody else becomes an enemy of the holder for a while.
func _provoke(b: int, at: Vector3i, by: Dictionary) -> bool:
	var p: Dictionary = s.by_id.get(by.get("player", ""), {})
	if p.is_empty(): return by.has("beast")
	var o: String = s.nations.plots.owner(b, at.x, at.z)
	if o == "" or s.access.standing_with(p, o) >= Access.ALLY: return false
	s.access.provoke(p, b, at.x, at.z)
	return true

func _harm(g: Guard, at: Vector3i, n: float, by: Dictionary) -> void:
	if n <= 0 or not _provoke(g.b, at, by): return
	var now := Time.get_ticks_msec()
	var o: String = s.nations.plots.owner(g.b, at.x, at.z)
	var who: String = s.by_id[by.player].name if by.has("player") else "A creature"
	if g.w.has(at):
		g.w[at] += n
		if g.w[at] < Defense.HP[Defense.BARRIER]: return
		var hole: Array = g.w.keys().filter(func(q): return (q - at).length_squared() <= 6)
		for q in hole: g.w[q] = 0.0
		_open(g, hole, now + int(Defense.DOWN * 1000), "down")
		note(o, "down", "%s broke through a barrier at %d, %d." % [who, at.x, at.z])
		return
	var q: Device = g.d.get(at)
	if q == null or q.out > now: return
	q.hurt = now
	q.d.hp = maxf(0.0, q.d.hp - n)
	dusty[g] = true
	if q.d.hp <= 0:
		q.out = now + int(Defense.OUT * 1000)
		q.target = 0
		if q.alarm:
			q.alarm = 0
			_light(g, q, 0)
		note(o, "down", "%s shot down a %s at %d, %d." % [who, "turret" if q.kind == Defense.TURRET else "sensor", at.x, at.z])
		for p in _people(o): s.part("news").alert(p, {"id": "down", "title": "Your defenses are under attack", "text": "%s shot down a %s at %d, %d." % [who, "turret" if q.kind == Defense.TURRET else "sensor", at.x, at.z], "icon": "sos", "color": "#ff6b5e", "first": true})
	_show(g, q)

# ------------------------------------------------------------------ barriers
## Five times a second: they open for those who are let in and close behind them.
func step(_dt: float) -> void:
	if awake.is_empty(): return
	var now := Time.get_ticks_msec()
	for g in awake:
		if g.w.is_empty(): continue
		for p in g.near:
			if p.veh != "" or p.b != g.b: continue
			if g.box_at == g.rev and (p.pos[1] < g.wall.position.y - 4 or p.pos[1] > g.wall.end.y + 2 or absf(Space.wrap_dx(Data.planets[g.b], p.pos[0] - g.wall.get_center().x)) > g.wall.size.x * 0.5 + 3 or p.pos[2] < g.wall.position.z - 3 or p.pos[2] > g.wall.end.z + 3): continue
			var cell := Vector3i(int(floor(p.pos[0])), int(floor(p.pos[1])), int(floor(p.pos[2])))
			var had: Array = g.spots.get(p.peer, [])
			if had.is_empty() or had[0] != cell or had[1] != g.rev:
				had = [cell, g.rev, _around(g, p, cell)]
				g.spots[p.peer] = had
			if had[2]: _open(g, had[2], now + 500, "open")
		var shut := []
		for at in g.open: if g.open[at] < now: shut.append(at)
		if shut: _close(g, shut)

func _around(g: Guard, p: Dictionary, cell: Vector3i) -> Array:
	var out := []
	for x in range(-2, 3): for z in range(-2, 3): for y in range(-1, 4):
		var at := cell + Vector3i(x, y, z)
		at.x = posmod(at.x, Data.planets[g.b].width)
		if g.w.has(at): out.append(at)
	if out.is_empty(): return out
	var o: String = s.nations.plots.owner(g.b, out[0].x, out[0].z)
	return out if o == "" or s.access._free(p) or s.access.standing_with(p, o) >= maxi(Access.GUEST, s.access.need(o, s.access.rec(o), "enter")) else []

func _open(g: Guard, list: Array, until: int, how: String) -> void:
	var new := []
	for at in list:
		if not g.open.has(at): new.append(at)
		g.open[at] = maxi(until, g.open.get(at, 0))
	if new: _turn(g, new, 1, how)

func _close(g: Guard, list: Array) -> void:
	var free := []
	for at in list:
		if s.part("home")._crowded(g.b, [[at, Pieces.num(Defense.BARRIER)]]): continue # not while somebody stands in it
		g.open.erase(at)
		free.append(at)
	if free: _turn(g, free, 0, "close")

func _turn(g: Guard, list: Array, on: int, how: String) -> void:
	var w: GlobeWorld = s.world(g.b)
	s.together(g.b, func():
		for at in list:
			w.ensure(at.x >> 5, at.z >> 5)
			var id := w.get_block(at.x, at.y, at.z)
			if id > 0 and ids[id] == 3 and Data.blocks[id].lit != on: s.set_block(g.b, at.x, at.y, at.z, Pieces.with(id, on)))
	for p in g.near: s.send(p, "barrier", [g.b, list[0], how])
