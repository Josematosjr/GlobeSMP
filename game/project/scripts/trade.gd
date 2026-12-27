class_name Trade
extends RefCounted
## What things are worth and what every shop has, the same on both sides. Data: data/trade.json and trade.<part>.json.
## Everything has one value, worked out from what it is made of. A shop asks more than that and pays less, so nobody earns
## by carrying things from one counter to the next. What is cheap or dear depends on the world, on the town and on how
## much of it was brought or bought there lately ("plenty", -1 to 1, which goes back to 0 by itself).

static var _d := {}
static var _shops := {}
static var _worth := {}
static var _raw := {}
static var _by := {} ## item -> recipes that make it

static func data() -> Dictionary:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://data/trade.json"))
		for e in Data.PARTS:
			var path := "res://data/trade.%s.json" % e
			if not FileAccess.file_exists(path): continue
			var more: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			_d.shops.append_array(more.get("shops", []))
			for k in ["values", "services", "worlds", "sorts"]: _d[k].merge(more.get(k, {}), true)
			for q in _d.shops: for l in more.get("also", {}).get(q.id, {}): q[l].append_array(more.also[q.id][l]) # "also": {"cook": {"buys": [..]}} adds to a shop of another part
	return _d
static func rate(k: String) -> float: return float(data().rates[k])

static func shop(id: String) -> Dictionary:
	if _shops.is_empty(): for q in data().shops: _shops[q.id] = q
	return _shops.get(id, {})

# ------------------------------------------------------------------ worth
## Credits for one of these between friends. 0: nobody trades it.
static func worth(id: String) -> float:
	if _raw.is_empty(): _learn()
	return _find(id, 0)

static func _learn() -> void:
	for k in data().values:
		for id in (Data.groups.get(k, []) if k.begins_with("#") else [k]): if not _raw.has(id) or not k.begins_with("#"): _raw[id] = float(_d.values[k])
	for r in Data.recipes:
		if not _by.has(r.out.item): _by[r.out.item] = []
		_by[r.out.item].append(r)

static func _find(id: String, deep: int) -> float:
	if _raw.has(id): return _raw[id]
	if _worth.has(id): return _worth[id]
	if deep > 12: return 0.0
	_worth[id] = 0.0 # what is made of itself is worth nothing on that way
	var best := 0.0
	for r in _by.get(id, []):
		var sum := 0.0
		for q in r["in"]:
			var one := 0.0
			for o in (Data.groups.get(q.item, []) if q.item.begins_with("#") else [q.item]):
				var v := _find(o, deep + 1)
				if v > 0.0 and (one == 0.0 or v < one): one = v
			if one == 0.0:
				sum = 0.0
				break
			sum += one * float(q.count)
		if r.station == "furnace" and sum > 0.0: sum += 0.35
		sum *= rate("work") / float(r.out.count)
		if sum > 0.0 and (best == 0.0 or sum < best): best = sum
	if best > 0.0: _worth[id] = best
	else: _worth.erase(id)
	return best

## Which goods this belongs to: worlds have their own prices for each of these. "": the same everywhere.
static var _rocks := {}
static func rock(world: String) -> Dictionary: ## what the ore of a world gives: {item: true}
	if not _rocks.has(world):
		_rocks[world] = {}
		for o in Data.planets[Data.planet_index[world]].get("ores", []):
			for b in [o.block] + o.get("hosts", {}).values():
				var what := Lode.ore(Data.bid(b))
				if what: _rocks[world][what] = true
	return _rocks[world]
static func skill(ore: String) -> int: return int(Lode.d().ores.get(ore, [0])[0]) ## from which level of a miner on it is their business

static func sort_of(id: String) -> String:
	for k in data().sorts: for q in _d.sorts[k]: if Data.matches(q, id): return k
	var it: Dictionary = Data.item(id)
	var icon: String = it.get("icon", "")
	if icon in ["food", "seed"] or float(it.get("food", 0)) > 0.0: return "plant" if icon == "seed" else "food"
	if it.has("tool"): return "tool"
	if icon == "gem": return "gem"
	if icon == "ingot" or id.begins_with("raw_"): return "metal"
	if icon in ["part", "cell", "tank", "helmet", "suit", "plate"]: return "tech"
	for g in it.get("groups", []):
		if g in ["logs", "planks"]: return "wood"
		if g in ["saplings", "plants", "flowers"]: return "plant"
		if g in ["wool", "dyes"]: return "cloth"
	return ""

## How dear this is in one place, 1 is usual. place: of data/towns.json, or "".
static func local(world: String, place: String, id: String) -> float:
	var k := sort_of(id)
	if k == "": return 1.0
	return float(data().worlds.get(world, {}).get(k, 1.0)) * float(Towns.of(place).get("prices", {}).get(k, 1.0))

# ------------------------------------------------------------------ a shop today
class Stand: ## one shop with everything that decides its prices, on both sides
	var id := ""
	var name := "" ## of the keeper, or of the shop
	var place := "" ## town, or ""
	var world := ""
	var at := [] ## body, x, y, z
	var day := 0
	var plenty := {} ## item -> -1 to 1
	var paid := 0 ## what it has paid this player today
	var got := {} ## item -> how many this player bought today, of what is limited
	var off := 0.0 ## less for friends, 0 to 0.1
	var lodger := false ## the player has a room here
	var had := [0, 0] ## how much of today's order is here, and how much of it this player brought
	var _goods: Array = []
	func key() -> String: return "%s@%s" % [id, place if place else world]
	func card() -> Dictionary: return Trade.shop(id)
	## The services it has, for the screen and for the server. Who sells clothes lets people try them on, and some shops order things.
	func does() -> Array:
		var out: Array = card().get("does", []).duplicate()
		if (card().has("wear") or card().has("rare")) and "fitting" not in out: out.append("fitting")
		if order().size(): out.append("orders")
		if contracts().size(): out.append("contracts")
		return out
	## The service of a shop that has nothing else, such as a barber: it starts at once, without a counter in between. "" for others.
	func only() -> String: return does()[0] if does().size() == 1 and card().get("sells", []).is_empty() and card().get("buys", []).is_empty() and not card().has("daily") else ""
	func purse_key() -> String: return place if place else key()
	func purse() -> int: return int(card().get("purse", Trade.rate("purse") if place else Trade.rate("shop_purse")))
	func left() -> int: return maxi(0, purse() - paid)
	func to_dict() -> Dictionary: return {"id": id, "name": name, "place": place, "world": world, "at": at, "day": day, "plenty": plenty, "paid": paid, "got": got, "off": off, "lodger": lodger, "had": had}
	static func from(d: Dictionary) -> Stand:
		var s := Stand.new()
		for k in d: s.set(k, d[k])
		return s

	## [[item, price, how many a day or 0]], first what is always there, then what is only there today
	func goods() -> Array:
		if _goods.is_empty():
			for q in card().get("sells", []): _add(q, false)
			var more: Dictionary = card().get("daily", {})
			var from: Array = more.get("from", []).filter(func(q): return Data.items.has(q if q is String else q[0]))
			var r := RandomNumberGenerator.new()
			r.seed = hash("%s %d" % [key(), day])
			for i in mini(int(more.get("pick", 0)), from.size()): _add(from.pop_at(r.randi() % from.size()), true)
		return _goods
	func _add(q: Variant, today: bool) -> void:
		var a: Array = [q] if q is String else q
		if not Data.items.has(a[0]) or _goods.any(func(o): return o[0] == a[0]): return
		var price := 0 # how it is written: "item", ["item", price], ["item", price, how many a day] or ["item", how many a day] below 5
		var most := 0
		if a.size() > 1:
			if a.size() == 2 and int(a[1]) < 5: most = int(a[1])
			else: price = int(a[1])
		if a.size() > 2: most = int(a[2])
		if price == 0 and Trade.worth(a[0]) <= 0.0: return
		_goods.append([a[0], price, most, today])
	## The clothes it has: [[slot, number in Look's list, price, only today]]. In the card: "wear": [["back", "Long cloak", 240], ...],
	## a slot, the name or number, and a price, or the one of data/wardrobe.json. "rare": {"pick": 2, "from": {world: [...]}} hangs there for a day.
	func wear() -> Array:
		var out := []
		var add := func(q: Array, today: bool) -> void:
			var v: int = Wear.names(q[0]).find(q[1]) if q[1] is String else int(q[1])
			var price := int(q[2]) if q.size() > 2 else Wear.price(q[0], v)
			if v >= 0 and price > 0 and not out.any(func(o): return o[0] == q[0] and o[1] == v): out.append([q[0], v, price, today])
		for q in card().get("wear", []): add.call(q, false)
		var more: Dictionary = card().get("rare", {})
		var from: Array = more.get("from", {}).get(world, []).duplicate()
		var r := RandomNumberGenerator.new()
		r.seed = hash("%s wear %d" % [key(), day])
		for i in mini(int(more.get("pick", 0)), from.size()): add.call(from.pop_at(r.randi() % from.size()), true)
		return out
	func wear_price(slot: String, v: int) -> int:
		for q in wear(): if q[0] == slot and q[1] == v: return q[2]
		return 0
	## What the kitchen makes today: [[name, item whose picture it shows, price, food]]
	func dishes() -> Array:
		var d: Dictionary = Trade.data().services.meal
		var from: Array = d.dishes.get(world, d.dishes.earth).duplicate()
		var r := RandomNumberGenerator.new()
		r.seed = hash("%s meal %d" % [key(), day])
		while from.size() > int(d.pick): from.remove_at(r.randi() % from.size())
		return from

	func good(item: String) -> Array:
		for q in goods(): if q[0] == item: return q
		return []
	func limit(item: String) -> int: ## how many more this player may buy today, -1: no limit
		var q := good(item)
		return 0 if q.is_empty() else -1 if q[2] <= 0 else maxi(0, int(q[2]) - int(got.get(item, 0)))

	## What one costs, 0: not for sale here. more: after this many others were bought.
	func ask(item: String, more := 0.0) -> int:
		var q := good(item)
		if q.is_empty(): return 0
		var v: float = float(q[1]) if q[1] > 0 else Trade.worth(item) * Trade.rate("sell") * Trade.local(world, place, item)
		return maxi(1, ceili(v * (1.0 - Trade.rate("swing") * (clampf(_lot(item) - more, -1.0, 1.0))) * (1.0 - off) - 0.001))

	func wants(item: String) -> bool:
		for q in card().get("buys", []): if Data.matches(q if q is String else q[0], item): return true
		return false
	## What the shop pays for one, not yet rounded, 0: it doesn't want it.
	func bid(item: String, more := 0.0) -> float:
		for q in card().get("buys", []):
			var n: String = q if q is String else q[0]
			if not Data.matches(n, item): continue
			var v: float = float(q[1]) if q is Array else Trade.worth(item) * Trade.rate("love") * Trade.local(world, place, item)
			if item == wish(): v *= Trade.rate("wish")
			return v * (1.0 - Trade.rate("swing") * clampf(_lot(item) + more, -1.0, 1.0))
		return 0.0
	func _lot(item: String) -> float: return float(plenty.get(item, 0.0))
	## How far one of these moves its price.
	static func step(item: String) -> float: return clampf(Trade.worth(item) / Trade.rate("move"), 0.002, 0.25)

	## One thing the shop is short of today and pays more for.
	func wish() -> String:
		var list: Array = card().get("buys", []).filter(func(q): return q is String and not q.begins_with("#") and Data.items.has(q) and Trade.worth(q) > 0.0)
		return "" if place == "" or list.is_empty() else list[posmod(hash("%s wish %d" % [key(), day]), list.size())]

	## What this shop orders today: [item, how many in all, credits for each], [] when it needs nothing. Only in towns.
	func order() -> Array:
		var o: Dictionary = Trade.data().orders
		var list: Array = o.from.get(id, []).filter(func(q): return Data.items.has(q) and Trade.worth(q) >= 1.5)
		if place == "" or list.is_empty(): return []
		var item: String = list[posmod(hash("%s order %d" % [key(), day]), list.size())]
		var one := maxi(1, roundi(Trade.worth(item) * Trade.local(world, place, item) * 1.04))
		return [item, clampi(roundi(float(o.value) / one), 1, 48), one]

	## What one piece of ore brings in a contract.
	func _each(ore: String) -> float: return Trade.worth(ore) * Trade.local(world, place, ore) * float(Trade.data().contracts.pay)

	## Contracts of the day for miners: quests in the shape of quests.gd, with "level" for the miner they want and "what", "n". [] elsewhere.
	func contracts() -> Array:
		var o: Dictionary = Trade.data().contracts
		if place == "" or not o.from.has(id): return []
		var out := []
		var rock := Trade.rock(world)
		var list: Array = o.from[id].filter(func(q): return rock.has(q) and Trade.worth(q) > 0.0)
		for i in int(o.offers.get(id, 2)):
			var g: Array = o.grades[i]
			var least := int(g[0])
			var next: int = 99 if i + 1 >= o.grades.size() else int(o.grades[i + 1][0])
			var free := list.filter(func(q): return not out.any(func(c): return c.what == q) and _each(q) * 64.0 >= float(g[1])) # what is too cheap would need more than anybody carries
			var fit := free.filter(func(q): return Trade.skill(q) >= least and Trade.skill(q) < next)
			if fit.is_empty(): fit = free.filter(func(q): return Trade.skill(q) < next) # nothing that rare here: more of the plain one
			if fit.is_empty(): continue
			var name_ := "contract:%s:%d:%d" % [key(), day, i]
			var what: String = fit[posmod(hash(name_), fit.size())]
			var one := _each(what)
			var n := clampi(roundi(float(g[1]) / one), 3, 64)
			var say := {"shop": card().name, "town": Towns.of(place).get("name", "town"), "n": n, "what": Data.item_name(what).to_lower()}
			var pay := maxi(1, int(n * one))
			out.append({"id": name_, "job": "contract", "from": "person:%s/%s" % [place, id], "again": true, "back": false, "title": "%s for %s" % [o.names[i], say.town],
				"text": str(o.text[posmod(hash(name_ + "t"), o.text.size())]).format(say), "thanks": o.thanks[posmod(hash(name_ + "y"), o.thanks.size())],
				"goals": [{"do": "bring", "what": what, "n": n}], "pay": pay, "rep": g[2], "level": maxi(least, Trade.skill(what)), "grade": i, "what": what, "n": n})
		return out

	## [credits, how many] for selling up to n
	func offer(item: String, n: int) -> Array:
		var sum := 0.0
		var k := 0
		while k < n:
			var one := bid(item, k * step(item))
			if one <= 0.0 or int(sum + one) > left(): break
			sum += one
			k += 1
		return [int(sum + 0.001), k]
	## [credits, how many] for buying up to n with this much money
	func bill(item: String, n: int, money: int) -> Array:
		var sum := 0
		var k := 0
		if limit(item) >= 0: n = mini(n, limit(item))
		while k < n:
			var one := ask(item, k * step(item))
			if one <= 0 or sum + one > money: break
			sum += one
			k += 1
		return [sum, k]

## What a worn tool costs to repair, 0: nothing to do.
static func repair_cost(slot: Variant) -> int:
	if slot == null: return 0
	var full := int(Data.item(slot[0]).get("durability", 0))
	if full <= 0 or slot[2] >= full or worth(slot[0]) <= 0.0 or Data.item(slot[0]).has("serving"): return 0
	return maxi(2, ceili(worth(slot[0]) * 0.45 * (1.0 - float(slot[2]) / full)))
