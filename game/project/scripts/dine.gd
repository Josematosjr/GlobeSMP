class_name Dine
## Restaurants where one is served at the table, the same on both sides: what they have (data/dine.json) and which chair belongs to
## which table (data/houses.json). Sit down, order, a waiter brings it, eat. The walk: waiter.gd. The server's part: server/part_dine.gd.

const HELPINGS := 3 ## a plate is eaten in so many goes
const STAYS := 60.0 ## seconds a plate waits for somebody who got up

static var _d := {}
static func menu(house: String) -> Array: ## [[name, the dish it looks like, price, food, a line about it], ...]
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string("res://data/dine.json")).menus
	return _d.get(house, [])

static func guest_dish(house: String, i: int) -> String: ## what the i-th guest of the day gets
	var m := menu(house)
	return m[posmod(hash("%s %d" % [house, i]), m.size())][1] if m.size() else "stew_pot"

## Which place at which table this chair is: {"house": card, "table", "seat", "free": for players}, {} when it belongs to no restaurant.
static func place(b: int, x: int, y: int, z: int) -> Dictionary:
	var h := Towns.house(b, x + 0.5, z + 0.5)
	if h.get("what", "") != "table": return {}
	var at := [roundi(Space.wrap_dx(Data.planets[b], x - float(h.x))), y, z - int(h.z)]
	for t in h.tables.size():
		for i in h.tables[t].seats.size():
			var s: Array = h.tables[t].seats[i]
			if int(s[0]) == at[0] and int(s[1]) == at[1] and int(s[2]) == at[2]: return {"house": h, "table": t, "seat": i, "free": int(s[3]) == 1}
	return {}

## Where the plate of this seat stands, from the middle of the house: at the edge of the table before it.
static func plate(h: Dictionary, table: int, seat: int, high := 1.0) -> Vector3:
	var t: Dictionary = h.tables[table]
	var s: Array = t.seats[seat]
	return Vector3(t.at[0] + 0.5 + (s[0] - t.at[0]) * 0.24, t.at[1] + high, t.at[2] + 0.5 + (s[2] - t.at[2]) * 0.24)

## The waiter of a house among these people.
static func waiter(people: Array, house: String) -> AlienRound:
	for a in people: if a.waiter and a.waiter.house == house: return a
	return null
