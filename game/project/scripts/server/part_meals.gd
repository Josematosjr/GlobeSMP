extends ServerPart
## Cooking at the stove and dishes that people share at a table. What a dish is: meals.gd.
## Nothing is taken before a dish is done, so a cook who walks away or loses the connection loses nothing.

const CALM := 60000 ## milliseconds between two calls to friends by the same person
const RECENT := 180000 ## who ate from a dish this long ago still counts as company
const FULL_AGAIN := 300.0 ## seconds until an animal has milk again

var pots := {} ## peer -> {"r": recipe, "b", "at": Vector3i of the stove, "t": seconds so far}
var hosts := {} ## "body:x:y:z" -> {"id", "name" of who put it down, "ate": {player id: when}}. Not saved: after a start only the land decides.
var plates := {} ## peer -> {"at": Vector3i, "b", "dish", "since": ms}: who holds a serving
var wear := {} ## peer -> servings in the dish they are about to put down
var called := {} ## player id -> when they last called their friends
var loose: Array = [] ## [body, place] of dishes whose table went away

func acts() -> Dictionary: return {"meals_take": 3, "meals_eat": 3}

func act(p: Dictionary, kind: String, a: Array) -> void:
	if p.b < 0 or p.veh != "": return
	var at := Vector3i(int(a[0]), int(a[1]), int(a[2]))
	if kind == "meals_take": _take(p, at)
	else: _eat(p, at)

func fresh() -> Dictionary: return {"fed": 0.0}

func left(p: Dictionary) -> void:
	for d in [pots, plates, wear]: d.erase(p.peer)
	called.erase(p.id)

func joined(p: Dictionary) -> void: if float(mine(p).fed) > 0.0: _feed(p, mine(p).fed)

func _key(b: int, at: Vector3i) -> String: return "%d:%d:%d:%d" % [b, posmod(at.x, Data.planets[b].width), at.y, at.z]

# ------------------------------------------------------------------ cooking
## Asked for by act_craft() for recipes with the station "stove".
func cook(p: Dictionary, r: Dictionary) -> void:
	if pots.has(p.peer): return s.tell(p, "Your %s isn't done yet." % Data.item_name(pots[p.peer].r.out.item), "#ffd27a")
	if not Game.has_all(p.inv, r): return
	var at = s.station_near(p, "stove")
	if at == null:
		if p.mode != "creative": return s.tell(p, "You need to stand near a stove.", "#ffd27a")
		at = Vector3i(int(floor(p.pos[0])), int(floor(p.pos[1])) - 1, int(floor(p.pos[2])))
	pots[p.peer] = {"r": r, "b": p.b, "at": at, "t": 0.0}
	var n := Data.item_name(r.out.item)
	s.part("news").track(p, "cook", {"title": "Cooking " + n, "text": "Stay close to the stove.", "icon": "food", "color": "#ffb45a", "seconds": float(r.time)})
	_show(p.b, at, "meals_pot", [p.b, at.x, at.y, at.z, float(r.time)])

func _show(b: int, at: Vector3i, kind: String, d: Variant) -> void:
	for q in s.nearby.people(b, [at.x + 0.5, float(at.y), at.z + 0.5], 40.0): s.send(q, kind, d)

func step(dt: float) -> void:
	for peer in pots.keys():
		var k: Dictionary = pots[peer]
		var p: Dictionary = s.players.get(peer, {})
		k.t += dt
		if p.is_empty(): pots.erase(peer)
		elif p.b != k.b or p.veh != "" or _far(p, k.at) > Meals.STOVE: _stop(p, "You left the stove, so nothing was cooked. You still have everything.")
		elif k.t >= float(k.r.time): _done(p, k)
	for peer in plates.keys():
		var p: Dictionary = s.players.get(peer, {})
		if p.is_empty() or Time.get_ticks_msec() - plates[peer].since > 6000: _down(peer)
	if not loose.is_empty(): _fall()

func _far(p: Dictionary, at: Vector3i) -> float: return Vector3(Space.wrap_dx(Data.planets[p.b], at.x + 0.5 - p.pos[0]), at.y + 0.5 - p.pos[1], at.z + 0.5 - p.pos[2]).length()

func _stop(p: Dictionary, why: String) -> void:
	var k: Dictionary = pots[p.peer]
	pots.erase(p.peer)
	s.part("news").track(p, "cook", {})
	_show(k.b, k.at, "meals_pot", [k.b, k.at.x, k.at.y, k.at.z, 0.0])
	s.tell(p, why, "#ffd27a")

func _done(p: Dictionary, k: Dictionary) -> void:
	var r: Dictionary = k.r
	if not Game.has_all(p.inv, r): return _stop(p, "Something for the %s is missing now." % Data.item_name(r.out.item))
	pots.erase(p.peer)
	s.part("news").track(p, "cook", {})
	for i in r["in"]: Game.take_from(p.inv, i.item, int(i.count))
	s.give(p, r.out.item, int(r.out.count))
	p.inv_dirty = true
	s.send(p, "crafted", [r.out.item, int(r.out.count)])
	s.did(p, "craft", r.out.item, 1)
	s.did(p, "cook", r.out.item, 1)

# ------------------------------------------------------------------ on the table
## A dish that is put down keeps the servings it had in the bag: remembered here, used in placed().
func stops(p: Dictionary, kind: String, _a: Array) -> bool:
	if kind == "home_place" or kind == "place":
		wear.erase(p.peer)
		var q = p.inv[p.slot]
		if q != null and Data.item(q[0]).has("serving"): wear[p.peer] = int(q[2])
	return false

func placed(p: Dictionary, x: int, y: int, z: int, id: int) -> void:
	var b := Meals.dish(id)
	if b.is_empty(): return
	var n := int(wear.get(p.peer, b.servings))
	wear.erase(p.peer)
	if n > 0 and n < int(b.servings): s.set_block(p.b, x, y, z, Meals.block(b.of, b.turn, n))
	else: n = int(b.servings)
	hosts[_key(p.b, Vector3i(x, y, z))] = {"id": p.id, "name": p.name, "ate": {}}
	var text := "%s, %d %s" % [b.name, n, "serving" if n == 1 else "servings"]
	for q in s.nearby.people(p.b, p.pos, Meals.NEAR):
		if q.peer != p.peer and q.started: s.part("news").alert(q, {"id": "meal:" + p.id, "title": "%s serves a meal" % p.name, "text": text + ". Help yourself.", "icon": "food", "color": "#ffb45a", "seconds": 8})
	if Time.get_ticks_msec() - int(called.get(p.id, -CALM)) >= CALM and not _friends(p).is_empty():
		s.part("news").alert(p, {"id": "call:%d:%d:%d:%d" % [p.b, x, y, z], "title": "Dinner is served", "text": "%s. Call your friends to the table?" % text, "icon": "food", "color": "#ffb45a", "seconds": 15, "answers": ["Call friends"], "from": name})

## Friends and people of the same nation who are in the game but not at the table.
func _friends(p: Dictionary) -> Array:
	return s.players.values().filter(func(q): return q.peer != p.peer and q.ready and q.started and (s.friends.ok(p.id, q.id) or (p.nation != "" and p.nation == q.nation)) and (q.b != p.b or Space.dist(q.pos, p.pos) > Meals.NEAR))

func answered(p: Dictionary, id: String, _n: int) -> void:
	var q := id.split(":")
	if q.size() != 5 or Time.get_ticks_msec() - int(called.get(p.id, -CALM)) < CALM: return
	if q[0] == "call":
		called[p.id] = Time.get_ticks_msec()
		var at := Vector3i(int(q[2]), int(q[3]), int(q[4]))
		var b := Meals.dish(s.world(int(q[1])).get_block(at.x, at.y, at.z))
		if b.is_empty(): return
		var list := _friends(p)
		for f in list:
			s.part("news").alert(f, {"id": "dinner:" + p.id, "title": "%s invites you to eat" % p.name, "text": "%s on %s. The table is marked for you." % [b.name, Data.planets[int(q[1])].name], "icon": "food", "color": "#ffb45a", "seconds": 12})
			s.part("news").track(f, "dinner:" + p.id, {"title": "%s at %s's table" % [b.name, p.name], "icon": "food", "color": "#ffb45a", "seconds": 180, "at": [int(q[1]), at.x + 0.5, at.y + 0.5, at.z + 0.5]})
		s.tell(p, "You called %d %s to the table." % [list.size(), "friend" if list.size() == 1 else "friends"], "#9ff0b0")

## May they take from this dish? Whoever may use things on this land, and every guest while the host is around.
func _may(p: Dictionary, at: Vector3i) -> bool:
	if p.role == "admin" or s.access.may(p, "use", p.b, at.x, at.z): return true
	var h: Dictionary = hosts.get(_key(p.b, at), {})
	var q: Dictionary = s.by_id.get(h.get("id", ""), {})
	return not q.is_empty() and q.ready and q.b == p.b and _far(q, at) < Meals.NEAR and s.access.may(q, "use", p.b, at.x, at.z)

func host(b: int, at: Vector3i) -> String: return hosts.get(_key(b, at), {}).get("id", "")

func _dish(p: Dictionary, at: Vector3i) -> Dictionary:
	return Meals.dish(s.near_world(p, at.x, at.y, at.z).get_block(at.x, at.y, at.z)) if s.reach_ok(p, at.x, at.y, at.z) else {}

func _take(p: Dictionary, at: Vector3i) -> void:
	var b := _dish(p, at)
	if b.is_empty(): return
	var bill: Array = s.part("stalls").till(p, at, b.of) # a dish that is sold by the serving, see part_stalls.gd
	if bill.size():
		if p.credits < bill[0]: return s.tell(p, "A serving costs %s here." % Kit.money(bill[0]), "#ffd27a")
	elif not _may(p, at): return s.tell(p, "This belongs to %s. Ask them to serve you." % s.nations.owner_name(p.b, at.x, at.z), "#ffd27a")
	plates[p.peer] = {"at": at, "b": p.b, "dish": b.of, "since": Time.get_ticks_msec(), "price": bill[0] if bill.size() else 0}
	p.dish = b.of # everybody sees it in their hand, see states() in server.gd

func _down(peer: int) -> void:
	plates.erase(peer)
	if s.players.has(peer): s.players[peer].dish = ""

func _eat(p: Dictionary, at: Vector3i) -> void:
	var k: Dictionary = plates.get(p.peer, {})
	_down(p.peer)
	if k.is_empty() or k.at == null or k.at != at or k.b != p.b or Time.get_ticks_msec() - k.since < Game.MEAL * 700: return
	var b := _dish(p, at)
	if b.is_empty() or b.of != k.dish: return
	var stalls: ServerPart = s.part("stalls")
	var bill: Array = stalls.till(p, at, b.of)
	if bill.is_empty(): if not _may(p, at): return
	if bill.size() and (bill[0] != k.price or not stalls.serving(p, bill, b.of)): return
	var n := int(b.left) - 1
	var key := _key(p.b, at)
	if n <= 0 and bill.size(): n = stalls.next_dish(bill, b.of)
	if n > 0: s.set_block(p.b, at.x, at.y, at.z, Meals.block(b.of, b.turn, n))
	else: s.gone(p.b, at.x, at.y, at.z, b.num)
	p.food = minf(20.0, p.food + float(Data.item(b.of).serving))
	p.stat_dirty = true
	var h: Dictionary = hosts.get_or_add(key, {"id": "", "name": "", "ate": {}})
	var now := Time.get_ticks_msec()
	for id in h.ate.keys(): if now - h.ate[id] > RECENT: h.ate.erase(id)
	var first: bool = not h.ate.has(p.id)
	h.ate[p.id] = now
	for id in h.ate: # good company counts for everybody at the table
		var q: Dictionary = s.by_id.get(id, {})
		if not q.is_empty() and q.ready and (id == p.id or (first and q.b == p.b and _far(q, at) < Meals.NEAR)): _feed(q, Meals.fed(h.ate.size()))
	plates[p.peer] = {"at": null, "b": p.b, "dish": b.of, "since": now - 5600} # the plate stays in the hands for a moment
	p.dish = b.of
	s.send(p, "ate", b.of)
	s.did(p, "eat", b.of)
	var host: Dictionary = s.by_id.get(h.id, {})
	if first and h.id != p.id and not host.is_empty() and host.ready: s.did(host, "serve", b.of)
	if n <= 0: hosts.erase(key)

## No hunger for so many seconds. A longer time stays.
func _feed(p: Dictionary, sec: float) -> void:
	var m := mine(p)
	m.fed = maxf(float(m.fed), sec)
	p.fed = true
	p.dirty = true
	s.part("news").track(p, "fed", {"title": "Well fed", "text": "You don't get hungry for now.", "icon": "food", "color": "#9ff0b0", "seconds": m.fed})

func slow(dt: float) -> void:
	for p in s.players.values():
		if not p.get("fed", false): continue
		var m := mine(p)
		m.fed = maxf(0.0, float(m.fed) - dt)
		if m.fed > 0.0: continue
		p.fed = false
		s.part("news").track(p, "fed", {})

# ------------------------------------------------------------------ picking up, and tables that go away
## A dish comes back with the servings that are left, given in broken().
func drops(_p: Dictionary, id: int, _held: Dictionary, list: Array) -> Array: return [] if not Meals.dish(id).is_empty() else list

func broken(p: Dictionary, x: int, y: int, z: int, id: int, _held: Dictionary) -> void:
	var b := Meals.dish(id)
	if b.is_empty(): return
	hosts.erase(_key(p.b, Vector3i(x, y, z)))
	if p.mode != "creative": s.give(p, b.of, 1, int(b.left))

func changed(b: int, x: int, y: int, z: int, id: int) -> void: # keep it fast: it hears of every change in the world
	if id > 0 and Data.blocks[id].solid: return
	var up: int = s.world(b).get_block(x, y + 1, z)
	if up > 0 and Data.blocks[up].has("servings"): loose.append([b, Vector3i(x, y + 1, z)])

func _fall() -> void:
	var list := loose
	loose = []
	for q in list:
		var at: Vector3i = q[1]
		var w: GlobeWorld = s.world(q[0])
		var b := Meals.dish(w.get_block(at.x, at.y, at.z))
		var under := w.get_block(at.x, at.y - 1, at.z)
		if b.is_empty() or (under > 0 and Data.blocks[under].solid): continue
		s.gone(q[0], at.x, at.y, at.z, b.num)
		hosts.erase(_key(q[0], at))
		s.part("drops").lay(q[0], at, b.of, 1, int(b.left))

# ------------------------------------------------------------------ milk
func apply_animal(p: Dictionary, an: Dictionary, item: Dictionary) -> bool:
	if item.id != "bucket" or not Meals.MILK.has(an.kind): return false
	var now := Time.get_unix_time_from_system()
	if float(an.get("milked", 0.0)) > now: s.tell(p, "It has no milk right now.", "#ffd27a")
	else:
		an.milked = now + FULL_AGAIN
		s.give(p, "milk", 2)
		s.did(p, "farm", "milk", 2)
	return true
