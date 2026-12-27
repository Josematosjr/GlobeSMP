extends ServerPart
## Clothes people own, changing at a wardrobe, and buying in the shops of the station. What a piece is: scripts/wear.gd.
## The picture the server has saved is the one that counts: after the start nobody sends a new one.

const WAIT := 1000 ## ms between two changes of clothes

var jobs := [] ## pictures being painted in the background

func acts() -> Dictionary: return {"wardrobe_mine": 0, "wardrobe_open": 3, "wardrobe_wear": 1, "wardrobe_buy": 2}

## own: pieces. base: the last picture painted by hand, so its head, hair and first clothes are kept.
func fresh() -> Dictionary: return {"own": [], "base": PackedByteArray()}

func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"wardrobe_mine": _tell(p)
		"wardrobe_open": _open(p, [a[0], a[1], a[2]])
		"wardrobe_wear": if a[0] is Array: _wear(p, a[0])
		"wardrobe_buy": _buy(p, str(a[0]), Wear.clean(a[1]))

## New players choose freely, but not what only the shops have.
func dress(p: Dictionary, png: PackedByteArray) -> bool:
	if p.started and not p.skin.is_empty(): return false
	if png.size() > 65536: return false
	var im := Image.new()
	if im.load_png_from_buffer(png) != OK: return false
	var o := SkinArt.read(im)
	return o.is_empty() or Look.SHOP_ONLY.keys().all(func(k): return o[k] not in Look.SHOP_ONLY[k])

## What a player owns. The first time it is what they have on, also for those who played before there were wardrobes.
func own(p: Dictionary) -> Array:
	var m := mine(p)
	if m.own.is_empty():
		var r := Wear.open(p.skin)
		m.own = Wear.pieces(r[0])
		if r[2] and not p.skin.is_empty(): m.base = p.skin
		p.dirty = true
	return m.own

func _tell(p: Dictionary) -> void: s.send(p, "wardrobe", {"own": own(p), "base": mine(p).base})

# ---------------------------------------------------------------- changing
func _open(p: Dictionary, at: Array) -> void:
	if not at.all(func(v): return v is int or v is float): return
	var x := int(at[0]); var y := int(at[1]); var z := int(at[2])
	if p.veh != "" or not s.reach_ok(p, x, y, z): return
	if not Pieces.of(maxi(0, s.near_world(p, x, y, z).get_block(x, y, z))).get("dress", false): return
	p.closet = [p.b, x, y, z]
	_tell(p)

func _at_closet(p: Dictionary) -> bool:
	if s.part("trade").near(p) and s.part("trade").stand(p).wear().size(): return true # the mirror of a tailor
	if p.veh == "" and Wear.at_wardrobe(p.b, p.pos): return true
	var deck: ServerPart = s.part("deck")
	if deck and deck.place(p) != null and deck._off(s.ships[p.veh], deck.place(p), "locker"): return true # the lockers of a ship
	var q: Array = p.get("closet", [])
	return not q.is_empty() and q[0] == p.b and p.veh == "" and s.reach_ok(p, q[1], q[2], q[3]) and Pieces.of(maxi(0, s.near_world(p, q[1], q[2], q[3]).get_block(q[1], q[2], q[3]))).get("dress", false)

func _wear(p: Dictionary, list: Array) -> void:
	if not _at_closet(p): return s.tell(p, "Clothes are changed at a wardrobe.", "#ffd27a")
	if list.size() > Wear.SLOTS.size() or jobs.any(func(j): return j.p == p) or Time.get_ticks_msec() - int(p.get("changed", -WAIT)) < WAIT: return
	var have := own(p)
	var worn := []
	var slots := {}
	for v in list:
		var q := Wear.clean(v)
		if q.is_empty() or slots.has(q[0]) or q not in have: return
		slots[q[0]] = true
		worn.append(q)
	if not slots.has("outfit"): return
	p.changed = Time.get_ticks_msec()
	var j := {"p": p, "png": PackedByteArray()}
	var png: PackedByteArray = p.skin
	var base: PackedByteArray = mine(p).base
	var em := crest(p)
	j.task = WorkerThreadPool.add_task(func(): j.png = _picture(png, base, worn, em))
	jobs.append(j)

## In another thread. Painting takes longer than a step of the server may.
static func _picture(png: PackedByteArray, base: PackedByteArray, worn: Array, em := {}) -> PackedByteArray:
	if base.is_empty(): return Wear.paint(Wear.crested(Wear.dressed(SkinArt.open(png)[1], worn), em)).save_png_to_buffer()
	var r := Wear.open(base)
	var o := Wear.crested(Wear.dressed(r[0], worn), em)
	return base if o == Wear.dressed(r[0], Wear.pieces(r[0])) else Wear.paint(o, r[1], r[0]).save_png_to_buffer()

# ---------------------------------------------------------------- clothes of a nation
## The emblem somebody may wear now, {} without a nation.
func crest(p: Dictionary) -> Dictionary:
	var n: Dictionary = s.nations.all.get(p.nation, {})
	return Crest.of(n) if n else {}

## Whoever joined, left or logged in, or whose nation has a new emblem, gets the clothes of their nation painted again.
## Called by the nations at once, and looked at every second for everything else.
func dress_nation(_id := "") -> void:
	for p in s.players.values(): if p.ready: _dress(p)

func joined(p: Dictionary) -> void: _dress(p) # opening a picture takes a while: one after the other, while they come in

func _dress(p: Dictionary) -> void:
	if p.skin.is_empty(): return
	var em := crest(p)
	if p.get("crest") == em or jobs.any(func(j): return j.p == p): return
	p.crest = em.duplicate()
	var o := Wear.who(p.skin)
	var now := Wear.crested(o.duplicate(), em)
	if now == o: return
	var j := {"p": p, "png": PackedByteArray()}
	var png: PackedByteArray = p.skin
	var base: PackedByteArray = mine(p).base
	var worn := Wear.pieces(o)
	j.task = WorkerThreadPool.add_task(func(): j.png = _picture(png, base, worn, em))
	jobs.append(j)

func slow(_dt: float) -> void: dress_nation()

func step(_dt: float) -> void:
	for j in jobs.duplicate():
		if not WorkerThreadPool.is_task_completed(j.task): continue
		jobs.erase(j)
		if not _done(j): s.tell(j.p, "Your painted picture has too much fine detail to go with this.", "#ffd27a")
		elif j.p.ready:
			s.reface(j.p)
			if j.has("cost"): s.send(j.p, "shop_done", "hair")

func _done(j: Dictionary) -> bool:
	WorkerThreadPool.wait_for_task_completion(j.task)
	if j.png.size() > 65536 or j.get("base", PackedByteArray()).size() > 65536:
		if j.get("cost", 0) > 0: s.pay("town", j.p.id, j.cost, "a cut that did not work")
		return false
	if j.get("base", PackedByteArray()).size(): mine(j.p).base = j.base
	s.set_skin(j.p, j.png)
	return true

func left(p: Dictionary) -> void: # they are saved right after this
	for j in jobs:
		if j.p == p: _done(j)
	jobs = jobs.filter(func(j): return j.p != p)

# ---------------------------------------------------------------- buying
func _buy(p: Dictionary, kind: String, q: Array) -> void:
	if q.is_empty() or p.veh != "" or q[0] not in Wear.sells(kind): return
	if Wear.counter(p.b, p.pos, kind).is_empty(): return
	_sell(p, q, Wear.price(q[0], q[1]), "exchange")

func _sell(p: Dictionary, q: Array, cost: int, to: String) -> void:
	var have := own(p)
	if cost <= 0 or q in have: return
	if Wear.nation(q[0], q[1]) and crest(p).is_empty(): return s.tell(p, "These are made for the members of a nation.", "#ffd27a")
	if have.size() >= Wear.MOST: return s.tell(p, "Your wardrobe is full.", "#ffd27a")
	if p.mode != "creative" and not s.pay(p.id, to, cost, "bought %s" % Wear.title(q)): return s.tell(p, "That costs %s." % Kit.money(cost), "#ffd27a")
	have.append(q)
	p.dirty = true
	_tell(p)
	s.did(p, "buy", "clothes")

# ---------------------------------------------------------------- the tailor and the barber, see "Shops, prices and services"
func serve(p: Dictionary, d: Trade.Stand, what: String, a: Array) -> bool:
	match what:
		"fitting":
			var q := Wear.clean(a[0]) if a.size() else []
			if q.size(): _sell(p, q, d.wear_price(q[0], q[1]), "town")
		"hair": _style(p, d, a)
		_: return false
	return true

func _style(p: Dictionary, d: Trade.Stand, list: Array) -> void:
	if p.skin.is_empty() or jobs.any(func(j): return j.p == p): return
	var was := Wear.who(p.skin)
	var now := Wear.styled(was, list)
	if now.is_empty(): return
	var cost := Wear.style_cost(was, now)
	own(p) # so that a picture painted by hand is known as one
	if cost <= 0 or not s.part("trade").charge(p, cost, "a cut at %s" % d.key()): return
	var j := {"p": p, "png": PackedByteArray(), "base": PackedByteArray(), "cost": 0 if p.mode == "creative" else cost}
	var base: PackedByteArray = mine(p).base
	var em := crest(p)
	j.task = WorkerThreadPool.add_task(func():
		if base.is_empty(): j.png = Wear.paint(now).save_png_to_buffer()
		else:
			var r := Wear.open(base)
			j.base = Wear.restyle(r[1], r[0], Wear.styled(r[0], list))[0].save_png_to_buffer()
			j.png = _picture(j.base, j.base, Wear.pieces(now), em))
	jobs.append(j)
	s.did(p, "salon", d.place)
