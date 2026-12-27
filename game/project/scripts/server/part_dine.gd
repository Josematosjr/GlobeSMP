extends ServerPart
## Restaurants (data/houses.json, data/dine.json): a player sits at a table, orders, pays, and the waiter brings it. Everybody near is
## told when the waiter leaves the kitchen, the walk itself follows from the clock (waiter.gd). Whoever gets up before the food is
## there gets their money back. What the food does is the same as a meal in a tavern, see part_trade.gd.

var out := {} ## player id -> {"b", "h": card of the house, "table", "seat", "dish", "from", "there": when it stands on the table, "paid", "left": helpings, "bite", "gone": since when they are up}

func acts() -> Dictionary: return {"dine_in": 1, "dine_order": 1, "dine_lift": 0, "dine_bite": 0}

func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"dine_in": if a[0] is int: _seat(p, a[0])
		"dine_order": if a[0] is int: _order(p, a[0])
		"dine_lift": if _served(p): p.dish = out[p.id].dish[1] # everybody sees it in their hands
		"dine_bite": _bite(p)

## Where this player sits, see Dine.place.
func _at(p: Dictionary) -> Dictionary:
	var q: PackedStringArray = str(p.get("sat", "")).split(":")
	return Dine.place(int(q[0]), int(q[1]), int(q[2]), int(q[3])) if q.size() == 4 and p.b == int(q[0]) else {}

func _waiter(h: Dictionary) -> AlienRound: return Dine.waiter(s.part("aliens").crowd(Towns.crowd(h.id)), h.id)

# ---------------------------------------------------------------- a table
## Somebody asked the waiter (their number in the crowd) for a table: the closest free chair.
func _seat(p: Dictionary, i: int) -> void:
	if p.b < 0 or p.veh != "": return
	var h := Towns.house(p.b, p.pos[0], p.pos[2], 8.0)
	if h.get("what", "") != "table": return
	var w := _waiter(h)
	if w == null or w.i != i or not s.part("aliens").near(p, w.id): return
	var best := Vector3i.ZERO
	var far := INF
	for t in h.tables:
		var all: Array = t.seats.map(func(q): return Vector3i(int(h.x) + int(q[0]), int(q[1]), int(h.z) + int(q[2])))
		var company: bool = all.any(func(q): return s.part("home").taken(p.b, q))
		for n in all.size():
			if int(t.seats[n][3]) != 1 or s.part("home").taken(p.b, all[n]) or s.world(p.b).get_block(all[n].x, all[n].y, all[n].z) <= 0: continue
			var d: float = Vector3(Space.wrap_dx(Data.planets[p.b], all[n].x + 0.5 - p.pos[0]), all[n].y - p.pos[1], all[n].z + 0.5 - p.pos[2]).length() + (12.0 if company else 0.0)
			if d < far:
				far = d
				best = all[n]
	if far == INF: return s.tell(p, "Every table is taken. Somebody is just finishing.", "#ffd27a")
	s.part("home").seat(p, best)

## Guests who live here come first at their tables.
func stops(p: Dictionary, kind: String, a: Array) -> bool:
	if kind != "home_sit" or p.b < 0 or a.size() < 3 or not (a[0] is int and a[1] is int and a[2] is int): return false
	var q := Dine.place(p.b, a[0], a[1], a[2])
	if q.is_empty() or q.free: return false
	for o in s.part("aliens").crowd(Towns.crowd(q.house.id)):
		if o.job != "visitor": continue
		o.go(s.time)
		var at: Array = s.part("aliens").spot(o)
		if not o.gone and Vector2(Space.wrap_dx(Data.planets[p.b], at[1] - a[0] - 0.5), at[3] - a[2] - 0.5).length() < 0.8:
			s.tell(p, "Somebody already sits here.", "#ffd27a")
			return true
	return false

# ---------------------------------------------------------------- an order
func _order(p: Dictionary, i: int) -> void:
	var q := _at(p)
	if q.is_empty(): return s.tell(p, "Take a seat first.", "#ffd27a")
	if out.has(p.id): return s.tell(p, "Your %s is on its way." % out[p.id].dish[0] if s.time < out[p.id].there else "Finish what is on your plate first.", "#ffd27a")
	var list := Dine.menu(q.house.id)
	var w := _waiter(q.house)
	if i < 0 or i >= list.size() or w == null: return
	var dish: Array = list[i]
	var cost := int(dish[2])
	var free: bool = p.mode == "creative"
	if not s.part("trade").charge(p, cost, "ate %s at %s" % [dish[0], q.house.name]): return
	var from: float = w.waiter.ready_at(s.time)
	w.waiter.add(q.table, from, dish[1], p.id)
	out[p.id] = {"b": p.b, "h": q.house, "table": q.table, "seat": q.seat, "dish": dish, "from": from, "there": from + w.waiter.there(q.table) + Waiter.PUT * 0.5, "paid": 0 if free else cost, "left": Dine.HELPINGS, "bite": 0.0, "gone": 0.0}
	_tell(out[p.id], "dine_order", [q.house.id, q.table, q.seat, dish[1], from, p.id])
	s.send(p, "dine_mine", [i, from, out[p.id].there, Dine.HELPINGS])
	s.part("aliens").remember(p, w.id, "meal", "", 1)

func _tell(o: Dictionary, kind: String, d: Array) -> void: for q in s.nearby.people(o.b, [float(o.h.x), 0.0, float(o.h.z)], 90.0): s.send(q, kind, d)

func _served(p: Dictionary) -> bool:
	if not out.has(p.id) or s.time < out[p.id].there - 0.3: return false
	var q := _at(p)
	return q.size() > 0 and q.house.id == out[p.id].h.id and q.table == out[p.id].table

func _bite(p: Dictionary) -> void:
	p.dish = ""
	if not _served(p): return
	var o: Dictionary = out[p.id]
	var now := Time.get_ticks_msec() / 1000.0
	if now - o.bite < Game.MEAL * 0.7: return
	o.bite = now
	o.left -= 1
	s.part("trade")._feed(p, float(o.dish[3]) / Dine.HELPINGS)
	if o.left > 0: return
	_away(p.id)
	s.tell(p, "%s. That was good." % o.dish[0], "#9ff0b0")
	s.did(p, "meal", o.h.get("by", o.h.id))

## The table is cleared. Money comes back for what never arrived.
func _away(id: String) -> void:
	var o: Dictionary = out[id]
	out.erase(id)
	var w := _waiter(o.h)
	if s.time < o.there:
		if w: w.waiter.drop(id)
		if o.paid > 0: s.pay("town", id, o.paid, "%s at %s never came" % [o.dish[0], o.h.name])
	_tell(o, "dine_done", [o.h.id, id])

func left(p: Dictionary) -> void: if out.has(p.id): _away(p.id)

func slow(dt: float) -> void:
	for id in out.keys():
		var o: Dictionary = out[id]
		var p: Dictionary = s.find(id)
		if p.is_empty(): _away(id); continue
		var q := _at(p)
		if q.size() and q.house.id == o.h.id and q.table == o.table:
			o.gone = 0.0
			continue
		o.gone += dt
		if s.time < o.there and o.gone > 1.2:
			_away(id)
			s.tell(p, "You got up, so your order was called off." + (" You have your money back." if o.paid > 0 else ""), "#ffd27a")
		elif o.gone > Dine.STAYS: _away(id)

func midway(p: Dictionary) -> Dictionary: return {"text": "Your table is cleared."} if out.has(p.id) else {}
