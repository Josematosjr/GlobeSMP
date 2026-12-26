extends ServerPart
## Stalls of players: a trade counter on one's own land, or one that is rented by the day in a town. The owner puts goods on
## it with a price of their own and says what they buy; it works while they are away. scripts/stall.gd has the limits.
##
## A stall: {"o": owner's id, "n": their name, "t": title, "g": [{"i": [id, count, wear], "p": price of one}], "w": [{"i": [id, how
## many still, 0], "p"}], "x": [stacks it bought], "u": until when the rent is paid, 0 on one's own land}.
## "m": {dish: price of a serving} for the dishes on the tables around it, only there when one is offered.
## Money of a sale goes to the owner at once, wherever they are. What a stall wants to buy is paid for in advance and waits in
## "pot:stall:<key>". When a stall ends, everything goes back to its owner: into the bag, or `held` until there is room.

const REACH := 8.0
const SEEN := 96 ## blocks, the size of the squares in which players hear about stalls
var stalls := {} ## "b:x:y:z" -> stall
var held := {} ## player id -> {"x": [stacks], "sold": credits earned while away, "n": things sold}
var squares := {} ## "b:x:z" of a square -> {key: true}
var _tick := 0

func kinds() -> Dictionary: return {"stall": stalls, "stall_held": held}
func acts() -> Dictionary: return {"stall": 4}
func start() -> void:
	stalls = s.store.things("stall")
	held = s.store.things("stall_held")
	for k in stalls: _square(k)

func key(b: int, x: int, y: int, z: int) -> String: return "%d:%d:%d:%d" % [b, posmod(x, Data.planets[b].width), y, z]
static func at(k: String) -> PackedInt32Array:
	var q := k.split(":")
	return PackedInt32Array([int(q[0]), int(q[1]), int(q[2]), int(q[3])])
static func _cell(b: int, x: int, z: int) -> String: return "%d:%d:%d" % [b, floori(x / float(SEEN)), floori(z / float(SEEN))]
func _square(k: String) -> void:
	var a := at(k)
	var c := _cell(a[0], a[1], a[3])
	if not squares.has(c): squares[c] = {}
	squares[c][k] = true
func _there(b: int, x: int, y: int, z: int) -> bool: return Stall.is_one(s.world(b).get_block(posmod(x, Data.planets[b].width), y, z))
func town(k: String) -> String: ## a counter in a town is for rent
	var a := at(k)
	return Towns.at(a[0], a[1] + 0.5, a[3] + 0.5)

## What stalls in a town look for: [[title, item, price]], the best price first.
func wishes(place: String) -> Array:
	var out := []
	for k in stalls: if stalls[k].w.size() and town(k) == place: for w in stalls[k].w: out.append([stalls[k].t, w.i[0], int(w.p)])
	out.sort_custom(func(a, b): return a[2] > b[2])
	return out.slice(0, 12)

# ------------------------------------------------------------------ beginning and end
func placed(p: Dictionary, x: int, y: int, z: int, id: int) -> void: if Stall.is_one(id): _new(p, key(p.b, x, y, z), 0)

func _new(p: Dictionary, k: String, until: int) -> void:
	stalls[k] = {"o": p.id, "n": p.name, "t": "%s's stall" % p.name, "g": [], "w": [], "x": [], "u": until}
	_square(k)
	_changed(k)

## It is gone, or the rent ran out: nothing of it gets lost.
func _end(k: String, why: String) -> void:
	var t: Dictionary = stalls[k]
	stalls.erase(k)
	s.mark("stall", k)
	var things: Array = t.x + t.g.map(func(g): return g.i)
	if things.size():
		_of(t.o).x.append_array(things)
	var left: int = s.purse("pot:stall:" + k)
	if left > 0: s.pay("pot:stall:" + k, t.o, left, "stall closed")
	_show(k)
	if s.by_id.has(t.o) and s.by_id[t.o].ready:
		if why: s.tell(s.by_id[t.o], why, "#ffd27a")
		_hand(s.by_id[t.o])

func _of(id: String) -> Dictionary: ## what is held for them, to be changed now
	if not held.has(id): held[id] = {"x": [], "sold": 0, "n": 0}
	s.mark("stall_held", id)
	return held[id]

## What waits for a player goes into the bag, as much as fits.
func _hand(p: Dictionary) -> void:
	if not held.has(p.id) or held[p.id].x.is_empty(): return
	var rest := _into(p, held[p.id].x)
	if rest.is_empty(): held.erase(p.id)
	else: held[p.id].x = rest
	s.mark("stall_held", p.id)
	s.tell(p, "The goods of your stall are back in your bag." if rest.is_empty() else "Some goods of your stall wait until there is room in your bag.", "#ffe08a")

func _into(p: Dictionary, list: Array) -> Array: ## gives back what found no room
	var rest := []
	for i in list:
		var left := Game.add_to(p.inv, i[0], i[1], 0, Game.INV, i[2])
		if left > 0: rest.append([i[0], left, i[2]])
	p.inv_dirty = true
	p.dirty = true
	return rest

func joined(p: Dictionary) -> void:
	p.squares = {}
	var m: Dictionary = held.get(p.id, {})
	if int(m.get("sold", 0)) > 0:
		s.tell(p, "Your stalls sold %d thing%s for %s while you were away." % [m.n, "" if m.n == 1 else "s", Kit.money(m.sold)], "#ffe08a")
		_of(p.id).merge({"sold": 0, "n": 0}, true)
		if m.x.is_empty(): held.erase(p.id)
	_hand(p)
	for k in stalls: if stalls[k].o == p.id and stalls[k].n != p.name: stalls[k].n = p.name; _changed(k)

func changed(b: int, x: int, y: int, z: int, id: int) -> void:
	if stalls.is_empty(): return
	var k := key(b, x, y, z)
	if stalls.has(k) and not Stall.is_one(id): _end(k, "Your stall is gone. ")

func stops(p: Dictionary, kind: String, a: Array) -> bool:
	if kind != "break" or p.b < 0 or stalls.is_empty(): return false
	var k := key(p.b, int(a[0]), int(a[1]), int(a[2]))
	if _is_served(p, a): return true
	var t: Dictionary = stalls.get(k, {})
	if t.is_empty() or (t.o == p.id and t.g.is_empty() and t.x.is_empty() and t.w.is_empty()): return false
	var q := at(k)
	var land: String = s.nations.plots.owner(p.b, q[1], q[3])
	if t.o != p.id and (p.mode == "creative" and p.role == "admin" or land != "" and land == "p:" + p.id): return false # it goes, the goods return to their owner
	s.tell(p, "Take everything off your stall first." if t.o == p.id else "This is the stall of %s." % t.n, "#ffd27a")
	s.undo(p, q[1], q[2], q[3])
	return true

func slow(_dt: float) -> void:
	for p in s.players.values(): if p.ready and p.b >= 0: _look(p)
	_tick += 1
	if _tick % 60: return
	var now := Time.get_unix_time_from_system()
	for k in stalls.keys(): if stalls[k].u > 0 and stalls[k].u < now: _end(k, "The rent of your stall in %s ran out. " % Towns.of(town(k)).get("name", "town"))

# ------------------------------------------------------------------ what everybody near sees
func _brief(k: String) -> Array:
	var t: Dictionary = stalls.get(k, {})
	if t.is_empty(): return [k]
	return [k, t.t, t.n, t.g.slice(0, 4).map(func(g): return g.i[0]), t.w.slice(0, 1).map(func(g): return g.i[0]), t.get("m", {})]

## Tells a player about the squares around them they have not heard of.
func _look(p: Dictionary) -> void:
	var c := _cell(p.b, int(p.pos[0]), int(p.pos[2]))
	if not p.has("squares") or p.squares.get("", "") == c: return
	var now := {"": c}
	var out := []
	for dx in [-SEEN, 0, SEEN]:
		for dz in [-SEEN, 0, SEEN]:
			var q := _cell(p.b, posmod(int(p.pos[0]) + dx, Data.planets[p.b].width), int(p.pos[2]) + dz)
			now[q] = true
			if not p.squares.has(q): for k in squares.get(q, {}): if stalls.has(k): out.append(_brief(k))
	p.squares = now
	if out.size(): s.send(p, "stalls", out)

func _show(k: String) -> void:
	var a := at(k)
	var c := _cell(a[0], a[1], a[3])
	for p in s.players.values():
		if not p.ready: continue
		if p.get("squares", {}).has(c): s.send(p, "stalls", [_brief(k)])
		if p.get("stall", "") == k: _open(p, k)

func _changed(k: String) -> void:
	s.mark("stall", k)
	_show(k)

# ------------------------------------------------------------------ at the counter
func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	if not Stall.is_one(id): return false
	var k := key(p.b, x, y, z)
	if not stalls.has(k) and town(k) == "":
		if not s.can_build(p, p.b, x, z, true): return true
		_new(p, k, 0) # a counter nobody has claimed
	p.stall = k
	_open(p, k)
	return true

func _near(p: Dictionary, k: String) -> bool:
	var a := at(k)
	return p.b == a[0] and p.veh == "" and Vector3(Space.wrap_dx(Data.planets[p.b], a[1] + 0.5 - p.pos[0]), a[2] - p.pos[1], a[3] + 0.5 - p.pos[2]).length() < REACH

func _tax(k: String) -> int:
	var a := at(k)
	var n: String = s.nations.nation_at(a[0], a[1], a[3])
	return int(s.nations.all[n].get("tax", 0)) if n != "" and s.nations.all.has(n) else 0

func _open(p: Dictionary, k: String) -> void:
	var a := at(k)
	var t: Dictionary = stalls.get(k, {})
	var where := town(k)
	if t.is_empty() and where == "": return s.send(p, "stall", {})
	var d := {"at": [a[1], a[2], a[3]], "town": where, "tax": _tax(k)}
	if t.size(): d.merge({"n": t.n, "t": t.t, "mine": t.o == p.id, "until": t.u, "g": t.g.map(func(g): return [g.i, g.p]), "w": t.w.map(func(g): return [g.i[0], g.i[1], g.p]), "x": t.x if t.o == p.id else [], "m": t.get("m", {})})
	s.send(p, "stall", d)

## [x, y, z, what, ...]
func act(p: Dictionary, _kind: String, a: Array) -> void:
	if p.b < 0 or not a[3] is String: return
	for i in 3: if not (a[i] is int or a[i] is float): return
	var k := key(p.b, int(a[0]), int(a[1]), int(a[2]))
	if a[3] == "close":
		p.stall = ""
		return
	if not _near(p, k) or not _there(p.b, int(a[0]), int(a[1]), int(a[2])): return
	var v: Array = a.slice(4)
	for q in v: if not (q is int or q is float or q is String): return
	if a[3] == "rent": return _rent(p, k, clampi(int(v[0]) if v.size() else 1, 1, Stall.DAYS))
	if not stalls.has(k): return
	var t: Dictionary = stalls[k]
	if a[3] in ["buy", "sell"]:
		if v.size() < 4: return
		if a[3] == "buy": _buy(p, k, int(v[0]), str(v[1]), int(v[2]), int(v[3]))
		else: _sell(p, k, int(v[0]), str(v[1]), int(v[2]), int(v[3]))
	elif t.o == p.id: _own(p, k, t, a[3], v)

func _own(p: Dictionary, k: String, t: Dictionary, what: String, v: Array) -> void:
	match what:
		"put": # from a place in the bag, for this price each
			var i := int(v[0]) if v.size() > 1 else -1
			if i < 0 or i >= Game.INV or p.inv[i] == null: return
			if not Stall.sellable(p.inv[i]): return s.tell(p, "That can't be sold.", "#ffd27a")
			var it: Array = p.inv[i]
			var cost := Stall.price(v[1])
			var same: Array = t.g.filter(func(g): return g.i[0] == it[0] and g.i[2] == it[2])
			if same.is_empty() and t.g.size() >= Stall.GOODS: return s.tell(p, "There is no more room on this stall.", "#ffd27a")
			if same.is_empty(): t.g.append({"i": it.duplicate(), "p": cost})
			else:
				if same[0].i[1] + it[1] > 999: return s.tell(p, "That is enough of it for one stall.", "#ffd27a")
				same[0].i[1] += it[1]
				same[0].p = cost
			p.inv[i] = null
			p.inv_dirty = true
			p.dirty = true
		"price": if v.size() > 1 and int(v[0]) >= 0 and int(v[0]) < t.g.size(): t.g[int(v[0])].p = Stall.price(v[1])
		"take":
			var i := int(v[0]) if v.size() else -1
			if i < 0 or i >= t.g.size(): return
			var rest := _into(p, [t.g[i].i])
			if rest.size(): t.g[i].i = rest[0]; s.tell(p, "Your bag is full.", "#ffd27a")
			else: t.g.remove_at(i)
		"collect": t.x = _into(p, t.x); if t.x.size(): s.tell(p, "Your bag is full.", "#ffd27a")
		"want": # item, how many, for this price each. The money is put aside now.
			if v.size() < 3 or not Stall.sellable([str(v[0]), 1, 0]): return
			var n := clampi(int(v[1]), 1, 999)
			var cost := Stall.price(v[2])
			if t.w.size() >= Stall.WANTS: return s.tell(p, "This stall can't look for more things at once.", "#ffd27a")
			if t.w.any(func(g): return g.i[0] == str(v[0])): return
			if not s.pay(p.id, "pot:stall:" + k, n * cost, "stall wants %d %s" % [n, v[0]]): return s.tell(p, "Put %s aside to buy that many." % Kit.money(n * cost), "#ffd27a")
			t.w.append({"i": [str(v[0]), n, 0], "p": cost})
		"unwant":
			var i := int(v[0]) if v.size() else -1
			if i < 0 or i >= t.w.size(): return
			s.pay("pot:stall:" + k, p.id, t.w[i].i[1] * t.w[i].p, "stall wants nothing")
			t.w.remove_at(i)
		"title": t.t = str(v[0]).strip_edges().replace("\n", " ").left(Stall.TITLE) if v.size() and str(v[0]).strip_edges() != "" else "%s's stall" % p.name
		"menu": # a dish, and what a serving of it costs, 0 to stop
			if v.size() < 2 or not Data.items.has(str(v[0])) or not Data.item(str(v[0])).has("serving"): return
			if not t.has("m"): t.m = {}
			if int(v[1]) > 0: t.m[str(v[0])] = Stall.price(v[1])
			else: t.m.erase(str(v[0]))
			if t.m.is_empty(): t.erase("m")
		"leave": if t.u > 0: return _end(k, "You gave up your stall. ")
		_: return
	_changed(k)

func _rent(p: Dictionary, k: String, days: int) -> void:
	var where := town(k)
	if where == "" or (stalls.has(k) and stalls[k].o != p.id): return
	var now := Time.get_unix_time_from_system()
	var had: float = stalls[k].u if stalls.has(k) else now
	if had + days * Stall.DAY > now + Stall.DAYS * Stall.DAY + 3600.0: return s.tell(p, "You can pay up to %d days ahead." % Stall.DAYS, "#ffd27a")
	if not stalls.has(k):
		var mine_ := stalls.keys().filter(func(q): return stalls[q].o == p.id and stalls[q].u > 0)
		if mine_.size() >= Stall.IN_ALL: return s.tell(p, "You already rent %d stalls." % mine_.size(), "#ffd27a")
		if mine_.any(func(q): return town(q) == where): return s.tell(p, "One stall for each person in a town.", "#ffd27a")
	if p.mode != "creative" and not s.pay(p.id, "town", days * Stall.RENT, "rent of a stall"): return s.tell(p, "That costs %s." % Kit.money(days * Stall.RENT), "#ffd27a")
	if stalls.has(k):
		stalls[k].u = int(had + days * Stall.DAY)
		_changed(k)
	else: _new(p, k, int(now + days * Stall.DAY))
	s.did(p, "stall_rent", where, days)

## id and price are what the player saw: when something changed meanwhile, nothing happens.
func _buy(p: Dictionary, k: String, i: int, id: String, n: int, seen: int) -> void:
	var t: Dictionary = stalls[k]
	if t.o == p.id or i < 0 or i >= t.g.size() or t.g[i].i[0] != id or t.g[i].p != seen: return _open(p, k)
	var g: Dictionary = t.g[i]
	n = mini(clampi(n, 1, 99), mini(g.i[1], p.credits / g.p))
	if n <= 0: return s.tell(p, "That costs %s." % Kit.money(g.p), "#ffd27a")
	n -= Game.add_to(p.inv, id, n, 0, Game.INV, g.i[2])
	if n <= 0: return s.tell(p, "Your bag is full.", "#ffd27a")
	p.inv_dirty = true
	p.dirty = true
	_money(p.id, t.o, k, n * g.p, "bought %d %s at a stall" % [n, id])
	g.i[1] -= n
	if g.i[1] <= 0: t.g.remove_at(i)
	s.did(p, "stall_buy", id, n)
	_earned(p, t, k, n, "%d %s" % [n, Data.item_name(id)], n * seen)
	if s.by_id.has(t.o): s.did(s.by_id[t.o], "stall_sell", id, n)
	_changed(k)

func _sell(p: Dictionary, k: String, i: int, id: String, n: int, seen: int) -> void:
	var t: Dictionary = stalls[k]
	if t.o == p.id or i < 0 or i >= t.w.size() or t.w[i].i[0] != id or t.w[i].p != seen: return _open(p, k)
	var trade: ServerPart = s.part("trade")
	var g: Dictionary = t.w[i]
	n = mini(clampi(n, 1, 99), mini(g.i[1], trade._fresh(p, id)))
	if n <= 0: return s.tell(p, "%s only takes what isn't worn." % t.n, "#ffd27a")
	var full := int(Data.item(id).get("durability", 0))
	var stack := int(Data.item(id).get("stack", 99))
	var room := 0
	for q in t.x: if q[0] == id and stack > 1: room += maxi(0, stack - q[1])
	n = mini(n, room + maxi(0, Stall.KEPT - t.x.size()) * stack)
	if n <= 0: return s.tell(p, "This stall is full. Its owner has to come by first.", "#ffd27a")
	trade._take(p, id, n)
	p.inv_dirty = true
	p.dirty = true
	var left := n
	for q in t.x:
		if q[0] != id or stack <= 1 or left <= 0: continue
		var m := mini(left, maxi(0, stack - q[1]))
		q[1] += m
		left -= m
	while left > 0:
		t.x.append([id, mini(left, stack), full])
		left -= mini(left, stack)
	_money("pot:stall:" + k, p.id, k, n * seen, "sold %d %s at a stall" % [n, id])
	g.i[1] -= n
	if g.i[1] <= 0: t.w.remove_at(i)
	s.did(p, "stall_sell", id, n)
	if s.by_id.has(t.o): s.tell(s.by_id[t.o], "%s sold %d %s to your stall." % [p.name, n, Data.item_name(id)], "#ffe08a")
	_changed(k)

# ------------------------------------------------------------------ meals by the serving
## A dish on a table near a stall can have a price for each serving. Guests pay and eat, also while the owner is away, and
## when it is empty the next one comes from the stock of the stall. The eating itself is server/part_meals.gd.

## [price of a serving, key of the stall] when this player has to pay for the dish at this place, else [].
func till(p: Dictionary, at_: Vector3i, dish: String) -> Array:
	var best := []
	var near := Stall.TABLES
	var wide: int = Data.planets[p.b].width
	var cells := {}
	for dx in [-near, near]: for dz in [-near, near]: cells[_cell(p.b, posmod(at_.x + int(dx), wide), at_.z + int(dz))] = true
	for c in cells:
		for k in squares.get(c, {}):
			var t: Dictionary = stalls.get(k, {})
			if not t.get("m", {}).has(dish): continue
			var q := at(k)
			var far := Vector2(Space.wrap_dx(Data.planets[p.b], q[1] - at_.x), q[3] - at_.z).length()
			if far > near or absi(q[2] - at_.y) > 4 or not _same_land(p.b, q[1], q[3], at_): continue
			near = far
			best = [] if t.o == p.id else [int(t.m[dish]), k]
	if best.size():
		var host: String = s.part("meals").host(p.b, at_)
		if host != "" and host != stalls[best[1]].o: return [] # somebody else brought it along
	return best

func _same_land(b: int, x: int, z: int, at_: Vector3i) -> bool:
	return s.nations.plots.owner(b, x, z) == s.nations.plots.owner(b, at_.x, at_.z) and s.nations.nation_at(b, x, z) == s.nations.nation_at(b, at_.x, at_.z)

## Nobody carries away what is sold by the serving.
func _is_served(p: Dictionary, a: Array) -> bool:
	var q := Vector3i(int(a[0]), int(a[1]), int(a[2]))
	var b := Meals.dish(s.world(p.b).get_block(q.x, q.y, q.z))
	if b.is_empty() or (p.mode == "creative" and p.role == "admin") or s.nations.plots.owner(p.b, q.x, q.z) == "p:" + p.id: return false
	var t := till(p, q, b.of)
	if t.is_empty(): return false
	s.tell(p, "This is sold by the serving, %s each." % Kit.money(t[0]), "#ffd27a")
	s.undo(p, q.x, q.y, q.z)
	return true

## A guest pays for a serving. False: they can't.
func serving(p: Dictionary, bill: Array, dish: String) -> bool:
	if p.credits < bill[0]:
		s.tell(p, "A serving costs %s here." % Kit.money(bill[0]), "#ffd27a")
		return false
	var t: Dictionary = stalls[bill[1]]
	_money(p.id, t.o, bill[1], bill[0], "ate %s at a stall" % dish)
	s.did(p, "stall_meal", dish)
	_earned(p, t, bill[1], 1, "a serving of %s" % Data.item_name(dish), bill[0])
	if s.by_id.has(t.o): s.did(s.by_id[t.o], "stall_serve", dish)
	return true

## The dish is empty: how many servings the next one has that comes from the stock, 0 when there is none.
func next_dish(bill: Array, dish: String) -> int:
	var t: Dictionary = stalls.get(bill[1], {})
	for g in t.get("g", []):
		if g.i[0] != dish: continue
		var n := int(g.i[2])
		g.i[1] -= 1
		if g.i[1] <= 0: t.g.erase(g)
		_changed(bill[1])
		return n
	return 0

## The owner hears about a sale now, or all of them together when they come back.
func _earned(p: Dictionary, t: Dictionary, k: String, n: int, what: String, price: int) -> void:
	var sum := price - Stall.tax(price, _tax(k))
	if s.by_id.has(t.o): return s.tell(s.by_id[t.o], "%s bought %s at your stall. You get %s." % [p.name, what, Kit.money(sum)], "#ffe08a")
	var h := _of(t.o)
	h.sold = int(h.sold) + sum
	h.n = int(h.n) + n

## From one to the other, the nation of the land takes its part first.
func _money(from: String, to: String, k: String, sum: int, why: String) -> void:
	var a := at(k)
	var part_ := Stall.tax(sum, _tax(k))
	if part_ > 0: s.pay(from, "nation:" + s.nations.nation_at(a[0], a[1], a[3]), part_, "tax of a stall")
	if not s.pay(from, to, sum - part_, why): s.pay(from, "town", sum - part_, why) # there is no such player any more
