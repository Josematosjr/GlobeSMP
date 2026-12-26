extends ServerPart
## Every shop of the game: who a player deals with, prices, stock, and the services a shop offers. What a shop has and how
## prices work: scripts/trade.gd. Other parts open a shop with open() and answer to its services with serve().

const NEAR := 9.0 ## blocks between player and keeper
var market := {} ## "shop@place" -> {"at": when, "n": {item: plenty}}

func start() -> void: market = s.store.things("market")
func kinds() -> Dictionary: return {"market": market}
func fresh() -> Dictionary: return {"day": 0, "paid": {}, "got": {}, "room": {}}
func acts() -> Dictionary: return {"trade": 3, "trade_deal": 3, "trade_serve": 2, "trade_close": 0}

## A player starts to deal with somebody. at: [body, x, y, z] of the keeper, place: id of the town, "" elsewhere.
func open(p: Dictionary, shop: String, at: Array, keeper := "", place := "") -> bool:
	var c := Trade.shop(shop)
	if c.is_empty() or p.veh != "": return false
	var d := Trade.Stand.new()
	d.id = shop
	d.name = keeper if keeper else str(c.name)
	d.place = place
	d.world = Data.planets[at[0]].id
	d.at = at
	p.stand = d
	_fill(p, d)
	if not near(p): p.stand = null; return false
	s.send(p, "shop", d.to_dict())
	return true

func stand(p: Dictionary) -> Trade.Stand: return p.get("stand")
## Does the player still stand at the counter of the shop they opened? shop: "" for any.
func near(p: Dictionary, shop := "") -> bool:
	var d := stand(p)
	if d == null or p.b != d.at[0] or p.veh != "" or (shop != "" and d.id != shop): return false
	return Vector3(Space.wrap_dx(Data.planets[p.b], d.at[1] - p.pos[0]), d.at[2] - p.pos[1], d.at[3] - p.pos[2]).length() < NEAR

func _day(p: Dictionary) -> Dictionary:
	var m := mine(p)
	if m.day != s.today():
		m.day = s.today()
		m.paid = {}
		m.got = {}
	return m

func _fill(p: Dictionary, d: Trade.Stand) -> void:
	var m := _day(p)
	d.day = m.day
	d.paid = int(m.paid.get(d.purse_key(), 0))
	d.got = {}
	for k in m.got: if k.begins_with(d.key() + "|"): d.got[k.get_slice("|", 1)] = m.got[k]
	d.lodger = d.place != "" and room(p).get("place", "") == d.place
	d.plenty = plenty(d.key())
	d.had = s.part("orders").had(p, d)
	for q in s.parts: if q.has_method("standing"): d.off = maxf(d.off, clampf(float(q.standing(p, "trader")), 0.0, 1.0) * 0.1)

## What was brought or bought lately. It is worked out when somebody asks, nothing runs meanwhile.
func plenty(k: String) -> Dictionary:
	var m: Dictionary = market.get(k, {})
	if m.is_empty(): return {}
	var calm := pow(0.5, maxf(0.0, Time.get_unix_time_from_system() - float(m.get("at", 0))) / 60.0 / Trade.rate("calm_minutes"))
	var out := {}
	for i in m.get("n", {}): if absf(m.n[i] * calm) > 0.01 and Data.items.has(i): out[i] = snappedf(m.n[i] * calm, 0.001)
	return out

func _shift(d: Trade.Stand, item: String, by: float) -> void:
	d.plenty = plenty(d.key())
	d.plenty[item] = clampf(d.plenty.get(item, 0.0) + by, -1.0, 1.0)
	market[d.key()] = {"at": int(Time.get_unix_time_from_system()), "n": d.plenty.duplicate()}
	s.mark("market", d.key())

func act(p: Dictionary, kind: String, a: Array) -> void:
	if kind == "trade_close":
		p.stand = null
		return
	if kind == "trade": return exchange(p, str(a[0]), str(a[1]), clampi(int(a[2]), 1, 99))
	if not near(p): return
	match kind:
		"trade_deal":
			if a[0] is String and a[1] is String and a[2] is int and Data.items.has(a[1]):
				_fill(p, stand(p))
				if a[0] == "sell": _sell(p, a[1], clampi(a[2], 1, 99))
				else: _buy(p, a[1], clampi(a[2], 1, 99))
		"trade_serve": if a[0] is String and (a[0] in stand(p).card().get("does", []) or (a[0] == "orders" and stand(p).order().size())) and a[1] is Array: for q in s.parts: if q.serve(p, stand(p), a[0], a[1]): break
	if stand(p): again(p)

## The Exchange on Meridian: fixed prices for what every world has, up to a limit each day. rules.json has the prices.
func exchange(p: Dictionary, side: String, id: String, n: int) -> void:
	if p.b < 0 or Data.planets[p.b].kind != "station": return
	if p.day != s.today():
		p.day = s.today()
		p.sold = 0
	if side == "sell":
		var price := int(Data.rules.sell_prices.get(id, 0))
		if price <= 0: return
		n = mini(n, Game.count_of(p.inv, id))
		n = mini(n, (int(Data.rules.sell_daily_limit_credits) - p.sold) / price)
		if n <= 0: return s.tell(p, "The Exchange buys up to %d credits of goods from you per day." % int(Data.rules.sell_daily_limit_credits), "#ffd27a")
		Game.take_from(p.inv, id, n)
		p.sold += price * n
		s.pay("exchange", p.id, price * n, "sold %d %s" % [n, id])
	else:
		var price := int(Data.rules.buy_prices.get(id, 0))
		if price <= 0 or p.credits < price: return
		n = mini(n, p.credits / price)
		n -= Game.add_to(p.inv, id, n)
		if n <= 0 or not s.pay(p.id, "exchange", price * n, "bought %d %s" % [n, id]): return
	s.did(p, "sell" if side == "sell" else "buy", id, n)
	p.inv_dirty = true
	s.send(p, "exchange", {"sold": p.sold, "quiet": true})

## Sends the shop once more, after something changed.
func again(p: Dictionary) -> void:
	_fill(p, stand(p))
	s.send(p, "shop_news", stand(p).to_dict())

func _sell(p: Dictionary, item: String, n: int) -> void:
	var d := stand(p)
	if d.bid(item) <= 0.0: return
	n = mini(n, _fresh(p, item))
	if n <= 0: return s.tell(p, "%s only takes what isn't worn." % d.name, "#ffd27a")
	var deal := d.offer(item, n)
	if deal[1] <= 0 or deal[0] <= 0:
		return s.tell(p, "%s has no more money for you today." % d.name if d.left() < d.bid(item) else "One alone is worth less than a credit. Bring more of them.", "#ffd27a")
	_take(p, item, deal[1])
	p.inv_dirty = true
	var m := mine(p)
	m.paid[d.purse_key()] = int(m.paid.get(d.purse_key(), 0)) + deal[0]
	_shift(d, item, deal[1] * d.step(item))
	s.pay("town", p.id, deal[0], "sold %d %s to %s" % [deal[1], item, d.key()])
	s.did(p, "sell", item, deal[1])

func _fresh(p: Dictionary, item: String) -> int: ## how many of these are not worn
	var full := int(Data.item(item).get("durability", 0))
	var n := 0
	for i in Game.INV: if p.inv[i] != null and p.inv[i][0] == item and (full == 0 or p.inv[i][2] >= full): n += p.inv[i][1]
	return n
func _take(p: Dictionary, item: String, n: int) -> void:
	var full := int(Data.item(item).get("durability", 0))
	for i in range(Game.INV - 1, -1, -1):
		if n <= 0: return
		if p.inv[i] == null or p.inv[i][0] != item or (full > 0 and p.inv[i][2] < full): continue
		var k := mini(n, p.inv[i][1])
		Game.take_slot(p.inv, i, k)
		n -= k

func _buy(p: Dictionary, item: String, n: int) -> void:
	var d := stand(p)
	var free: bool = p.mode == "creative"
	n = mini(n, _room(p, item))
	if n <= 0: return s.tell(p, "Your bag is full.", "#ffd27a")
	var deal := d.bill(item, n, 1 << 40 if free else p.credits)
	if deal[1] <= 0: return
	if not free and not s.pay(p.id, "town", deal[0], "bought %d %s from %s" % [deal[1], item, d.key()]): return
	Game.add_to(p.inv, item, deal[1])
	p.inv_dirty = true
	if d.good(item)[2] > 0:
		var k := "%s|%s" % [d.key(), item]
		mine(p).got[k] = int(mine(p).got.get(k, 0)) + deal[1]
	p.dirty = true
	if not free: _shift(d, item, -deal[1] * d.step(item))
	s.did(p, "buy", item, deal[1])

func _room(p: Dictionary, item: String) -> int:
	var stack := int(Data.item(item).get("stack", 99))
	var n := 0
	for i in Game.INV:
		if p.inv[i] == null: n += stack
		elif p.inv[i][0] == item and stack > 1: n += maxi(0, stack - p.inv[i][1])
	return n

## Takes the money for a service. False, and the player is told, when it isn't there.
func charge(p: Dictionary, cost: int, why: String) -> bool:
	if cost <= 0 or p.mode == "creative" or s.pay(p.id, "town", cost, why): return true
	s.tell(p, "That costs %s." % Kit.money(cost), "#ffd27a")
	return false

## The services this part does itself.
func serve(p: Dictionary, d: Trade.Stand, what: String, a: Array) -> bool:
	match what:
		"meal": _meal(p, d, a)
		"round": _round(p, d)
		"room": _room_for(p, d)
	if what in ["meal", "round", "room"]: return true
	if what != "repair": return false
	if a.size() < 1 or not a[0] is int or a[0] < 0 or a[0] >= Game.EQUIP: return true
	var slot = p.inv[a[0]]
	var cost := Trade.repair_cost(slot)
	if cost <= 0 or not charge(p, cost, "repaired %s at %s" % [slot[0], d.key()]): return true
	p.inv[a[0]] = [slot[0], slot[1], int(Data.item(slot[0]).durability)]
	p.inv_dirty = true
	p.dirty = true
	s.send(p, "shop_done", "repair")
	return true

# ---------------------------------------------------------------- taverns and kitchens
var fed := {} ## player id -> until when they get hungry more slowly, in milliseconds

func _meal(p: Dictionary, d: Trade.Stand, a: Array) -> void:
	var list := d.dishes()
	if a.is_empty() or not a[0] is int or a[0] < 0 or a[0] >= list.size() or p.food >= 19.5: return
	if not charge(p, int(list[a[0]][2]), "ate %s at %s" % [list[a[0]][0], d.key()]): return
	_feed(p, float(list[a[0]][3]))
	s.send(p, "shop_done", "meal")
	s.tell(p, "%s. That was good." % list[a[0]][0], "#9ff0b0")
	s.did(p, "meal", d.place)

func _feed(p: Dictionary, food: float) -> void:
	p.food = minf(20.0, p.food + food)
	p.stat_dirty = true
	fed[p.id] = Time.get_ticks_msec() + int(float(Trade.data().services.meal.minutes) * 60000.0)

func slow(dt: float) -> void: # gives back half of what walking about costs, see _slow in server.gd
	if fed.is_empty(): return
	var now := Time.get_ticks_msec()
	for id in fed.keys():
		var p: Dictionary = s.find(id)
		if p.is_empty() or now > fed[id]: fed.erase(id)
		elif p.food > 0.0: p.food = minf(20.0, p.food + dt * (0.008 if p.anim == 2 else 0.004))

## Everybody in the house eats and drinks at the cost of one.
func _round(p: Dictionary, d: Trade.Stand) -> void:
	var o: Dictionary = Trade.data().services.round
	if not charge(p, int(o.price), "a round at %s" % d.key()): return
	for q in s.players.values():
		if not q.ready or q.b != p.b or q.veh != "" or Vector3(Space.wrap_dx(Data.planets[p.b], q.pos[0] - p.pos[0]), q.pos[1] - p.pos[1], q.pos[2] - p.pos[2]).length() > float(o.near): continue
		q.food = minf(20.0, q.food + float(o.food))
		q.stat_dirty = true
		s.send(q, "shop_cheer", 0)
		if q != p: s.tell(q, "%s buys everybody a round!" % p.name, "#9ff0b0")
	s.send(p, "shop_done", "round")
	s.tell(p, "The whole house raises a glass to you!", "#9ff0b0")
	s.did(p, "round", d.place)

## A room: {"place", "b", "pos"}, where the player wakes up until they sleep in a bed of their own.
func room(p: Dictionary) -> Dictionary: return mine(p).get("room", {})
func _room_for(p: Dictionary, d: Trade.Stand) -> void:
	if d.lodger or d.place == "" or not charge(p, int(Trade.data().services.room.price), "a room at %s" % d.key()): return
	mine(p).room = {"place": d.place, "b": p.b, "pos": p.pos.duplicate()}
	p.dirty = true
	_home(p)
	s.send(p, "shop_done", "room")
	s.tell(p, "A room in %s is yours. You will wake up here after an accident, until you sleep in a bed elsewhere." % Towns.of(d.place).get("name", "town"), "#9ff0b0")
	s.did(p, "room", d.place)
func _home(p: Dictionary) -> void: if room(p).size(): s.send(p, "home", {"b": room(p).b, "pos": room(p).pos})
func leave_room(p: Dictionary) -> void:
	if room(p).is_empty(): return
	mine(p).room = {}
	p.dirty = true
func joined(p: Dictionary) -> void: _home(p)
func left(p: Dictionary) -> void: fed.erase(p.id)
func wake(p: Dictionary) -> Dictionary:
	var d := room(p)
	if d.is_empty() or int(d.b) >= Data.planets.size(): return {}
	var w: GlobeWorld = s.world(int(d.b))
	var x := int(floor(d.pos[0])); var z := int(floor(d.pos[2]))
	w.ensure(x >> 5, z >> 5)
	for up in 4: # somebody may have put something there
		var y := int(floor(d.pos[1] + 0.01)) + up
		if not Data.fills(maxi(0, w.get_block(x, y, z))) and not Data.fills(maxi(0, w.get_block(x, y + 1, z))): return {"b": int(d.b), "pos": [d.pos[0], d.pos[1] + up, d.pos[2]]}
	return {}
