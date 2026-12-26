class_name Refit
## What a ship can do: how it was built plus what its owner had built in later. The same on both sides.
## A ship keeps "fit": {"guns": 0 to 3, "engines", "shield", "hold", "paint": id}. All numbers are in data/space.json.

static var _book := {}
static var _made := {} ## vehicle data of a kind of ship with its engines and hold, so nobody works it out every frame

static func book() -> Dictionary:
	if _book.is_empty(): _book = JSON.parse_string(FileAccess.get_file_as_string("res://data/space.json"))
	return _book
static func level(ship: Dictionary, what: String) -> int: return clampi(int(ship.get("fit", {}).get(what, 0)), 0, steps(what).size())
static func steps(what: String) -> Array: return book().refits[what].steps
## What the built-in step says about one number, or the usual when nothing is built in.
static func value(ship: Dictionary, what: String, k: String, usual: float) -> float:
	var n := level(ship, what)
	return float(steps(what)[n - 1].get(k, usual)) if n > 0 else usual

## A share that everything built in changes together: heavy guns turn slower, a large hold weakens the shield.
static func share(ship: Dictionary, k: String) -> float:
	var out := 1.0
	for what in book().refits: out *= value(ship, what, k, 1.0)
	return out

## The vehicle data of its item with what was built in: speed, agile (how fast it turns), burn (fuel) and the hold.
## Everything that flies a ship asks here.
static func vehicle(ship: Dictionary) -> Dictionary:
	var v: Dictionary = Data.item(ship.item).get("vehicle", {})
	if v.get("kind", "") != "ship": return v
	var k := "%s %d %d %d %d" % [ship.item, level(ship, "guns"), level(ship, "engines"), level(ship, "shield"), level(ship, "hold")]
	if not _made.has(k):
		var o := v.duplicate()
		for q in ["speed_low", "speed_high"]: o[q] = float(v[q]) * share(ship, "speed")
		o.agile = float(build(ship).get("agile", 1.0)) * share(ship, "agile")
		o.burn = share(ship, "burn")
		o.cargo = int(v.cargo) + int(value(ship, "hold", "cargo", 0.0))
		_made[k] = o
	return _made[k]

static func build(ship: Dictionary) -> Dictionary: return book().ships.get(ship.item, book().ships.ship_wren)
static func hull(ship: Dictionary) -> float: return float(build(ship).hull)
static func shield(ship: Dictionary) -> float: return float(build(ship).shield) * share(ship, "shield")
## Shield that comes back in a second.
static func back(ship: Dictionary) -> float: return shield(ship) / (float(book().blaster.back) * value(ship, "shield", "back", 1.0))

## Its blaster: hit (share of the damage of the shot), gap, heat, cool, again, kind of shot in the air and in space.
static func guns(ship: Dictionary) -> Dictionary:
	var g: Dictionary = book().blaster
	return {"hit": float(build(ship).hit) * value(ship, "guns", "hit", 1.0), "gap": float(g.gap), "heat": float(g.heat) * value(ship, "guns", "heat", 1.0), "cool": float(g.cool), "again": float(g.again)}
static func shot(b: int) -> String: return book().blaster["air" if b >= 0 else "space"]

## Nobody shoots at the station or close to it.
static func quiet(b: int, pos: Array) -> bool:
	return Data.planets[b].kind == "station" if b >= 0 else Space.dist(pos, Space.POS.meridian) < float(book().blaster.rest)

## Where shots start: in the middle of the ship, so they fly along the line of sight and meet what the ring marks.
static func middle(ship: Dictionary, q: Quaternion) -> Vector3: return Basis(q).y * Ships.spec(ship.item).high * 0.5

# ------------------------------------------------------------------ where ships are worked on
static func lifts() -> Array: return book().yards.lifts
static func lift(id: String) -> Dictionary:
	for q in lifts(): if q.id == id: return q
	return {}
## The yard a ship stands in: {"tier", "name", "does": {part: highest step}, "town"}, or {}. In the hangar of the station that
## is one of the lifts, in a town with a mechanic its yard, or anywhere in the town as long as it has none.
static func yard(ship: Dictionary) -> Dictionary:
	var b := int(ship.get("b", -1))
	if b < 0 or not Ships.is_ship(ship.item): return {}
	if Data.planets[b].kind == "station":
		return _tier(3, "") if ship.get("yard", "") != "" else {}
	if Space.flat(Data.planets[b]): return {}
	var id := Towns.at(b, ship.pos[0], ship.pos[2], 20.0)
	var t := Towns.of(id)
	if t.is_empty() or "mechanic" not in t.shops: return {}
	var own: Array = t.get("yard", [])
	if own and Vector2(Space.wrap_dx(Data.planets[b], ship.pos[0] - own[0]), ship.pos[2] - own[2]).length() > 9.0: return {}
	return _tier(int(t.get("ship", 2 if float(t.r) >= 110.0 else 1)), id)
static func _tier(n: int, town: String) -> Dictionary:
	var o: Dictionary = book().yards.tiers[str(clampi(n, 1, 3))]
	return {"tier": n, "name": o.name, "does": o.does, "town": town}
static func tank(ship: Dictionary) -> float: return clampf(float(ship.get("fuel", 1.0)), 0.0, 1.0)
static func repair_cost(ship: Dictionary) -> int: return ceili(float(ship.get("dent", 0.0)) / float(book().dent.most) * float(book().dent.credits))
static func fuel_cost(ship: Dictionary) -> int: return ceili((1.0 - tank(ship)) * float(book().fuel.credits))
