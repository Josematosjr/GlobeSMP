extends ClientPart
## Restaurants on the player's side: the menu when somebody sits down, the plates on the tables, the waiter's orders and eating.
## Rules: scripts/dine.gd, server/part_dine.gd. The people themselves: part_aliens.gd.

const SEEN := 48.0 ## blocks

var orders := {} ## house -> [[table, when the waiter leaves the kitchen, dish, whose, seat], ...]
var mine := {} ## what the player ordered: {"house", "table", "seat", "dish": line of the menu, "from", "there", "left": helpings}
var place := {} ## where the player sits, see Dine.place
var plates := {} ## "house:whose:seat" -> Dining.Plate
var view: DishView
var _cell := Vector3i.MAX
var _look := 0.0

func reset() -> void:
	orders.clear()
	mine = {}
	place = {}
	_cell = Vector3i.MAX
	for k in plates: plates[k].queue_free()
	plates.clear()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"dine_order":
			var h: Dictionary = Towns.houses().get(d[0], {})
			if h.is_empty(): return true
			var now: float = c.view.time
			var list: Array = orders.get(d[0], []).filter(func(o): return o[1] > now - 600.0 and o[3] != d[5])
			list.append([d[1], d[4], d[3], d[5], d[2]])
			orders[d[0]] = list
			_look = 0.0
			if d[5] == c.my_id:
				mine = {"house": h, "table": d[1], "seat": d[2]}
				var w := waiter(d[0])
				if w: c.part("aliens").tell(w.i, ["Coming right up.", "Good choice.", "The cook will be happy.", "At once."].pick_random())
		"dine_mine":
			if mine.is_empty(): return true
			mine.merge({"dish": Dine.menu(mine.house.id)[d[0]], "from": d[1], "there": d[2], "left": d[3]})
			c.sfx.play("chime", -10)
		"dine_done":
			if orders.has(d[0]): orders[d[0]] = orders[d[0]].filter(func(o): return o[3] != d[1])
			if d[1] == c.my_id: _clear()
			_look = 0.0
		_: return false
	return true

func _clear() -> void:
	mine = {}
	if c.player.served: c.player.stop_meal()

func waiter(house: String) -> AlienRound: return Dine.waiter(c.part("aliens").people, house)

func step(_dt: float) -> void:
	_sits()
	_look -= _dt
	if _look > 0.0: return
	_look = 0.25
	_plates()

## Sitting down at a table opens the menu, once.
func _sits() -> void:
	var seat: Dictionary = c.part("home").seat
	var cell: Vector3i = seat.cell if seat.size() else Vector3i.MAX
	if cell == _cell: return
	_cell = cell
	place = {} if seat.is_empty() else Dine.place(seat.b, cell.x, cell.y, cell.z)
	if seat.is_empty() and c.player.served: c.player.stop_meal()
	if place.size() and mine.is_empty(): show_menu()

func show_menu(at := "") -> void: ## at: of this restaurant, else of the one where the player sits
	var h: Dictionary = Towns.houses()[at] if at else place.house
	var w := waiter(h.id)
	view = DishView.new()
	view.open(c, h, w.card.name if w else "")
	c.show_menu(view)

func served() -> bool: return mine.has("there") and c.view.time >= mine.there and place.size() and place.house.id == mine.house.id and place.table == mine.table

func says(_t: Dictionary, _it: Dictionary) -> String:
	if place.is_empty() or c.player.meal > 0.0: return ""
	if served(): return "[key:F] Eat"
	if mine.has("dish"):
		var w := waiter(mine.house.id)
		return "%s is %s your %s" % [w.card.name if w else "The waiter", "bringing" if c.view.time > mine.from else "waiting in the kitchen for", mine.dish[0]]
	return "[key:F] Look at the menu"

func key(k: Key) -> bool:
	if k != KEY_F or place.is_empty() or c.menu != null: return false
	if served():
		if c.player.meal <= 0.0: _lift()
	elif mine.is_empty(): show_menu()
	return true

func _lift() -> void:
	Net.act("dine_lift", [])
	c.player.serve(mine.dish[1])

## One helping is eaten. The next one follows by itself.
func bite() -> void:
	Net.act("dine_bite", [])
	if mine.is_empty(): return
	mine.left -= 1
	_look = 0.0
	if mine.left > 0 and served(): _lift()

# ---------------------------------------------------------------- what stands on the tables
func _plates() -> void:
	var want := {}
	var b: int = c.view.body
	if b >= 0 and c.view.cam:
		var at: Array = c.view.absolute(c.view.cam.position)
		var h := Towns.house(b, at[0], at[2], SEEN)
		if h.get("what", "") == "table":
			var w := waiter(h.id)
			if w: w.waiter.orders = orders.get(h.id, [])
			for o in orders.get(h.id, []): if w and c.view.time > o[1] + w.waiter.there(o[0]) + Waiter.PUT * 0.5: want["%s:%s:%d" % [h.id, o[3], o[4]]] = [h, o[0], o[4], o[2], _rest(o[3])]
			if w: for r in w.waiter.standing(c.view.time): for i in h.tables[r[0]].seats.size(): want["%s:guest%d:%d" % [h.id, r[0], i]] = [h, r[0], i, r[1], 1.0]
	for k in plates.keys(): if not want.has(k):
		plates[k].queue_free()
		plates.erase(k)
	for k in want:
		var q: Array = want[k]
		if not plates.has(k):
			plates[k] = Dining.Plate.new(q[3])
			add_child(plates[k])
		var spot := Dine.plate(q[0], q[1], q[2], _high(q[0], q[1]))
		plates[k].position = c.view.loc([float(q[0].x) + spot.x, spot.y, float(q[0].z) + spot.z])
		plates[k].left(maxf(0.001, q[4]))
		plates[k].visible = not (k.contains(c.my_id) and c.player.served)

func _rest(who: String) -> float: return float(mine.get("left", 3)) / Dine.HELPINGS if who == c.my_id else 1.0

func _high(h: Dictionary, table: int) -> float: ## of the top of the table
	var t: Array = h.tables[table].at
	var id: int = c.view.here().get_block(posmod(int(h.x) + int(t[0]), Data.planets[c.view.body].width), int(t[1]), int(h.z) + int(t[2]))
	var top := 0.0
	for q in Data.blocks[maxi(0, id)].get("boxes", []): top = maxf(top, q[4] / 16.0)
	return top if top > 0.0 else 1.0
