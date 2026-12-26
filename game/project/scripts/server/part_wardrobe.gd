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
	if p.veh == "" and Wear.at_mirror(p.b, p.pos): return true
	var q: Array = p.get("closet", [])
	return not q.is_empty() and q[0] == p.b and p.veh == "" and s.reach_ok(p, q[1], q[2], q[3]) and Pieces.of(maxi(0, s.near_world(p, q[1], q[2], q[3]).get_block(q[1], q[2], q[3]))).get("dress", false)

func _wear(p: Dictionary, list: Array) -> void:
	if not _at_closet(p): return s.tell(p, "Clothes are changed at a wardrobe or a mirror.", "#ffd27a")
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
	j.task = WorkerThreadPool.add_task(func(): j.png = _picture(png, base, worn))
	jobs.append(j)

## In another thread. Painting takes longer than a step of the server may.
static func _picture(png: PackedByteArray, base: PackedByteArray, worn: Array) -> PackedByteArray:
	if base.is_empty(): return Wear.paint(Wear.dressed(SkinArt.open(png)[1], worn)).save_png_to_buffer()
	var r := Wear.open(base)
	var o := Wear.dressed(r[0], worn)
	return base if o == Wear.dressed(r[0], Wear.pieces(r[0])) else Wear.paint(o, r[1], r[0]).save_png_to_buffer()

func step(_dt: float) -> void:
	for j in jobs.duplicate():
		if not WorkerThreadPool.is_task_completed(j.task): continue
		WorkerThreadPool.wait_for_task_completion(j.task)
		jobs.erase(j)
		if j.png.size() > 65536:
			s.tell(j.p, "Your painted picture has too much fine detail to wear this with it.", "#ffd27a")
			continue
		s.set_skin(j.p, j.png)
		if j.p.ready: s.broadcast("who", s.card(j.p))

func left(p: Dictionary) -> void: # they are saved right after this
	for j in jobs:
		if j.p != p: continue
		WorkerThreadPool.wait_for_task_completion(j.task)
		if j.png.size() <= 65536: s.set_skin(p, j.png)
	jobs = jobs.filter(func(j): return j.p != p)

# ---------------------------------------------------------------- buying
func _buy(p: Dictionary, kind: String, q: Array) -> void:
	if q.is_empty() or p.veh != "" or q[0] not in Wear.sells(kind): return
	if Wear.counter(p.b, p.pos, kind).is_empty(): return
	var cost := Wear.price(q[0], q[1])
	var have := own(p)
	if cost <= 0 or q in have: return
	if have.size() >= Wear.MOST: return s.tell(p, "Your wardrobe is full.", "#ffd27a")
	if p.mode != "creative" and not s.pay(p.id, "exchange", cost, "bought %s" % Wear.title(q)): return s.tell(p, "That costs %s." % Kit.money(cost), "#ffd27a")
	have.append(q)
	p.dirty = true
	_tell(p)
