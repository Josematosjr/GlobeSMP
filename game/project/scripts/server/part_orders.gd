extends ServerPart
## What the shops of a town order: one thing a day for each, filled by all players together. What is ordered follows from the
## day (Trade.Stand.order), only how much of it is there has to be kept. Paid at once, and once more when it is full.

var orders := {} ## "shop@place" -> {"day", "n": how many are there, "by": {player id: {"n", "c": credits}}}

func fresh() -> Dictionary: return {"day": 0, "signed": []} ## contracts taken today
func kinds() -> Dictionary: return {"order": orders}
func start() -> void:
	orders = s.store.things("order")
	for k in orders.keys(): if int(orders[k].get("day", 0)) < s.today() - 1: _drop(k)
func _drop(k: String) -> void:
	orders.erase(k)
	s.mark("order", k)

func _of(k: String) -> Dictionary:
	var o: Dictionary = orders.get(k, {})
	return o if int(o.get("day", 0)) == s.today() else {}

## [how much of today's order is there, how much of it this player brought]
func had(p: Dictionary, d: Trade.Stand) -> Array:
	var o := _of(d.key())
	return [int(o.get("n", 0)), int(o.get("by", {}).get(p.id, {}).get("n", 0))]

func serve(p: Dictionary, d: Trade.Stand, what: String, a: Array) -> bool:
	if what == "contracts": return _contracts(p, d, a)
	if what != "orders": return false
	if a.size() and a[0] is int and a[0] > 0: _bring(p, d, a[0])
	s.send(p, "orders", {"shops": Towns.of(d.place).get("shops", []).map(func(q): return [q, int(_of("%s@%s" % [q, d.place]).get("n", 0))]), "stalls": s.part("stalls").wishes(d.place)})
	return true

func _bring(p: Dictionary, d: Trade.Stand, n: int) -> void:
	var w := d.order()
	if w.is_empty(): return
	var trade = s.part("trade")
	var o := _of(d.key())
	if o.is_empty(): o = {"day": s.today(), "n": 0, "by": {}}
	var paid: Dictionary = trade._day(p).paid
	var most := int(Trade.data().orders.day) - int(paid.get("orders", 0))
	n = mini(mini(n, int(w[1]) - int(o.n)), trade._fresh(p, w[0]))
	if n <= 0: return
	if most < w[2]: return s.tell(p, "You have earned enough with orders for today. Leave some for the others.", "#ffd27a")
	n = mini(n, most / int(w[2]))
	trade._take(p, w[0], n)
	p.inv_dirty = true
	p.dirty = true
	var sum: int = n * int(w[2])
	paid.orders = int(paid.get("orders", 0)) + sum
	o.n = int(o.n) + n
	var me: Dictionary = o.by.get_or_add(p.id, {"n": 0, "c": 0})
	me.n = int(me.n) + n
	me.c = int(me.c) + sum
	orders[d.key()] = o
	s.mark("order", d.key())
	s.pay("town", p.id, sum, "brought %d %s for the order of %s" % [n, w[0], d.key()])
	s.did(p, "order", w[0], n)
	if o.n >= w[1]: _full(d, w, o)
	else: s.send(p, "shop_done", "order")

## Everybody who helped gets a little more, also whoever is away.
func _full(d: Trade.Stand, w: Array, o: Dictionary) -> void:
	for id in o.by:
		var more := maxi(1, int(float(o.by[id].c) * float(Trade.data().orders.bonus)))
		s.pay("town", id, more, "the order of %s is full" % d.key())
		var q: Dictionary = s.find(id)
		if q.is_empty() or not q.ready: continue
		s.tell(q, "%s in %s has all %d x %s. %s on top for you." % [d.card().name, Towns.of(d.place).get("name", "town"), w[1], Data.item_name(w[0]), Kit.money(more)], "#9ff0b0")
		s.send(q, "shop_done", "order")
		s.did(q, "order_full", d.place)

# ------------------------------------------------------------------ contracts for miners
## [i] signs that one of today, [] only asks. What they are: Trade.Stand.contracts(). From then on they are quests: part_quests.gd
## counts what is brought, pays and saves them.
func _contracts(p: Dictionary, d: Trade.Stand, a: Array) -> bool:
	var m := mine(p)
	if m.day != s.today():
		m.day = s.today()
		m.signed = []
	var quests = s.part("quests")
	var level: int = s.part("rep").level(p, "miner")
	var list := d.contracts()
	if a.size() and a[0] is int and a[0] >= 0 and a[0] < list.size() and list[a[0]].id not in m.signed:
		var q: Dictionary = list[a[0]]
		var open: Array = quests.mine(p).open.keys().filter(func(id): return id.begins_with("contract:"))
		if level < q.level: s.tell(p, "That one is for a miner of level %d." % q.level, "#ffd27a")
		elif open.size() >= int(Trade.data().contracts.open): s.tell(p, "You have %d contracts already. Finish one first." % open.size(), "#ffd27a")
		elif quests.mine(p).open.size() >= Quests.OPEN: s.tell(p, "You have %d quests already. Finish or drop one first." % Quests.OPEN, "#ffd27a")
		else:
			quests.offer(p, q)
			m.signed.append(q.id)
			p.dirty = true
			s.send(p, "shop_done", "order")
	s.send(p, "contracts", {"signed": m.signed, "level": level})
	return true
