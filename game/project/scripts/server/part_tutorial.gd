extends ServerPart
## Crash sites during the tutorial. New players may take trees, ore, rocks and ground there, and it all grows back:
## what a player broke when they finish or leave, and what others still need as soon as too little of it is left.
## The materials themselves are part of the land, see native/src/starter.h. `--selftest starter` checks every site.

const GROUND := 64 ## so far from the pod broken ground is remembered and comes back
const POD := 5 ## the ground right under the pod stays
const HERE := 96 ## players this close count as being at the site
const TOOLS := ["crafting_table", "furnace", "torch"] ## may be put up near the pod, and go back into the bag at the end
const WAIT := 10.0 ## seconds a material is short before it grows back
const MOST := 6000 ## blocks remembered per player
## Items one player takes from the site for the whole tutorial, and what they already made counts too.
const NEED := {"wood": 7, "rock": 11, "coal": 6, "iron": 6, "copper": 3}
const MADE := {"wood": {"#logs": 1.0, "#planks": 0.25}, "rock": {"#cobble": 1.0, "furnace": 8.0}, "coal": {"#coal": 1.0, "fuel_cell": 2.0},
	"iron": {"raw_iron": 1.0, "iron_ingot": 1.0, "hull_plate": 2.0}, "copper": {"raw_copper": 1.0, "copper_ingot": 1.0, "wiring": 2.0, "fuel_cell": 1.0}}

var gives := {} ## block number -> [material, items]
var ship_step := 0
var sites := {} ## [body, number] -> {"list": [x, y, z, block, ...], "short": {material: seconds}}, only where somebody is learning
var later: Array = [] ## [body, places] that somebody stands in the way of
var beat := 0
var told := {} ## player -> what their card says now
var aims := {} ## player -> {"what", "at", "id", "until"}: where the marker stands
var lists := {} ## [body, x, z] -> what grows and lies there, false while the worker threads look

## Which material each block gives, for the five the tutorial asks for.
static func materials() -> Dictionary:
	var out := {}
	for b in Data.blocks:
		if not b.get("solid", false): continue
		for d in b.get("drops", []):
			if float(d.get("chance", 1)) < 1: continue
			for m in MADE: if Data.matches(MADE[m].keys()[0], d.item): out[b.num] = [m, int(d.count)]
	return out

func start() -> void:
	gives = materials()
	for i in Data.tutorial.size(): if Data.tutorial[i].goal.get("item", "") == "ship_wren": ship_step = i

func fresh() -> Dictionary: return {"broke": PackedInt32Array(), "put": [], "did": {}, "own": {}, "from": ""} ## [body, x, y, z, ...], [[body, x, y, z]], {"craft:furnace": 1}, {"furnace": [body, x, y, z]} the last one put up, planet of the crash. The last three are missing in saves before 0.12.2

func learning(p: Dictionary) -> bool: return p.started and p.tut >= 0

func allow(p: Dictionary, what: String, x: int, y: int, z: int, id: int) -> bool:
	if not learning(p) or p.b < 0 or not Places.near_site(p.b, x, z, 24): return false # further out the usual rules are enough
	var bl: Dictionary = Data.blocks[id]
	if what == "place": return Data.base(id) in TOOLS
	if bl.get("admin", false): return false
	if Places.placed(s.world(p.b), x, y, z) > 0: return _owner(p.b, x, y, z) in [p.id, ""]
	return not (Places.near_site(p.b, x, z, POD) and Data.fills(id) and not gives.get(id, [""])[0] == "wood")

## Who of the players here put this up, or "" if nobody.
func _owner(b: int, x: int, y: int, z: int) -> String:
	for q in s.players.values(): if q.ready and [b, _wrap(b, x), y, z] in mine(q).put: return q.id
	return ""

func _wrap(b: int, x: int) -> int: return posmod(x, Data.planets[b].width)

func broken(p: Dictionary, x: int, y: int, z: int, _id: int, _held: Dictionary) -> void:
	if not learning(p) or p.b < 0 or Space.flat(Data.planets[p.b]) or not Places.near_site(p.b, x, z, GROUND): return
	var m := mine(p)
	x = _wrap(p.b, x)
	m.put.erase([p.b, x, y, z])
	if m.broke.size() < MOST * 4:
		m.broke.append_array(PackedInt32Array([p.b, x, y, z]))
		var up: int = s.world(p.b).get_block(x, y + 1, z)
		if up > 0 and not Data.fills(up): m.broke.append_array(PackedInt32Array([p.b, x, y + 1, z])) # flowers fall with the ground
	p.dirty = true

func placed(p: Dictionary, x: int, y: int, z: int, id: int) -> void:
	if not learning(p): return
	if Data.base(id) in ["crafting_table", "furnace"]:
		if not mine(p).has("own"): mine(p).own = {}
		mine(p).own[Data.base(id)] = [p.b, _wrap(p.b, x), y, z]
		p.dirty = true
	if not Places.near_site(p.b, x, z, 24): return
	mine(p).put.append([p.b, _wrap(p.b, x), y, z])
	p.dirty = true

func left(p: Dictionary) -> void:
	told.erase(p.id)
	aims.erase(p.id)
	if learning(p): clean_up(p)

## The tutorial is over for this player, or they left: their things go back into the bag, and the site back to how it was.
func clean_up(p: Dictionary) -> void:
	var m := mine(p)
	var still := []
	for at in m.put: if not _pack(p, at): still.append(at)
	m.put = still
	var by := {}
	for i in range(0, m.broke.size(), 4):
		if not by.has(m.broke[i]): by[m.broke[i]] = PackedInt32Array()
		by[m.broke[i]].append_array(m.broke.slice(i + 1, i + 4))
	for b in by: grow(b, by[b])
	m.broke = PackedInt32Array()
	p.dirty = true

func finished(p: Dictionary) -> void:
	told.erase(p.id)
	aims.erase(p.id)
	mine(p).erase("did")
	mine(p).erase("own")
	var some: bool = not mine(p).broke.is_empty()
	clean_up(p)
	if some: s.tell(p, "Everything you took at your crash site has grown back.", "#9ff0b0")
	s.tell(p, "From now on other players can fight you and you them, except on somebody's own plot and in the station.", "#ffd27a")

## A workbench or furnace back into the bag, with what is in it. False if there is no room.
func _pack(p: Dictionary, at: Array) -> bool:
	var w: GlobeWorld = s.world(at[0])
	w.ensure(at[1] >> 5, at[3] >> 5)
	var id := Data.base(maxi(0, w.get_block(at[1], at[2], at[3])))
	if id not in TOOLS: return true
	var key := "%d:%d:%d:%d" % at
	var bag: Array = p.inv.duplicate(true)
	if Game.add_to(bag, id, 1) > 0: return false
	if s.boxes.has(key): for i in s.boxes[key].slots: if i and Game.add_to(bag, i[0], i[1], 0, Game.INV, i[2]) > 0: return false
	p.inv = bag
	p.inv_dirty = true
	if s.boxes.has(key):
		s.boxes.erase(key)
		s.mark("box", key)
	s.set_block(at[0], at[1], at[2], at[3], 0)
	return true

# ------------------------------------------------------------------ growing back
## Puts these places [x, y, z, ...] back to how the land was made, unless something was built there.
func grow(b: int, at: PackedInt32Array) -> void:
	var w: GlobeWorld = s.world(b)
	var pl: Dictionary = Data.planets[b]
	var cols := {}
	for i in range(0, at.size(), 3): cols[Vector2i(at[i] >> 5, at[i + 2] >> 5)] = true
	var built := {} # around what players built further out, dug rooms stay open
	for k in cols:
		w.ensure(k.x, k.y)
		var e := w.get_edits(k.x, k.y, false)
		for i in range(0, e.size(), 2):
			if e[i + 1] <= 0 or not Data.fills(e[i + 1]) or Data.base(e[i + 1]) in TOOLS: continue
			var c := Vector3i(k.x * 32 + (e[i] & 31), e[i] >> 10, k.y * 32 + (e[i] >> 5 & 31))
			for dx in range(-2, 3): for dy in range(-2, 3): for dz in range(-2, 3): built[c + Vector3i(dx, dy, dz)] = true
	var now := PackedInt32Array()
	var wait := PackedInt32Array()
	for i in range(0, at.size(), 3):
		var c := Vector3i(at[i], at[i + 1], at[i + 2])
		if built.has(c) or Data.fills(maxi(0, w.get_block(c.x, c.y, c.z))): continue
		(wait if _busy(b, pl, c) else now).append_array(at.slice(i, i + 3))
	if not wait.is_empty(): later.append([b, wait])
	var ch := w.restore(now)
	for i in range(0, ch.size(), 4): s.lights.changed(b, ch[i], ch[i + 2], ch[i + 3])
	s.send_blocks(b, ch)

## Is a player or a ship in this place?
func _busy(b: int, pl: Dictionary, c: Vector3i) -> bool:
	for q in s.players.values():
		if q.ready and q.b == b and absf(Space.wrap_dx(pl, q.pos[0] - c.x - 0.5)) < 1.2 and absf(q.pos[2] - c.z - 0.5) < 1.2 and q.pos[1] < c.y + 1.2 and q.pos[1] + 2.0 > c.y: return true
	for q in s.ships.values():
		if q.b == b and Vector2(Space.wrap_dx(pl, q.pos[0] - c.x - 0.5), q.pos[2] - c.z - 0.5).length() < Ships.radius(q.item) + 1.0 and absf(q.pos[1] - c.y) < 8.0: return true
	return false

func slow(_dt: float) -> void:
	beat += 1
	for p in s.players.values(): if p.ready and learning(p) and p.tut < Data.tutorial.size(): tell(p, false)
	if beat % 4: return # every two seconds
	var tries := later
	later = []
	for t in tries: grow(t[0], t[1])
	var here := {}
	for p in s.players.values():
		if not p.ready or not learning(p) or p.b < 0 or Space.flat(Data.planets[p.b]): continue
		var i := Places.nearest_site(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])), HERE)
		if i < 0: continue
		var k := [p.b, i]
		if not here.has(k): here[k] = []
		here[k].append(p)
	for k in sites.keys(): if not here.has(k): sites.erase(k)
	for b in s.worlds.size():
		if s.worlds[b] == null: continue
		var made: Array = s.worlds[b].take_starters()
		for i in range(0, made.size(), 3): lists[[b, made[i], made[i + 1]]] = made[i + 2]
	for k in here: s.soon(tag, _look_at.bind(k, here[k]))

func _look_at(k: Array, ps: Array) -> void:
	if not sites.has(k):
		if not _loaded(k): return
		var t: PackedInt32Array = Data.sites[Data.planets[k[0]].id]
		var at := [k[0], t[k[1]], t[k[1] + 1]]
		if not lists.has(at):
			lists[at] = false
			s.world(k[0]).ask_starter(at[1], at[2])
		if not lists[at] is PackedInt32Array: return
		_open(k, ps, lists[at])
	_stock(sites[k], k[0], ps, 2.0)

## Is the ground of the whole site there? What isn't is on its way, for the next look.
func _loaded(k: Array) -> bool:
	var t: PackedInt32Array = Data.sites[Data.planets[k[0]].id]
	var w: GlobeWorld = s.world(k[0])
	var all := true
	for cz in range((t[k[1] + 1] - GROUND) >> 5, ((t[k[1] + 1] + GROUND) >> 5) + 1): for cx in range((t[k[1]] - GROUND) >> 5, ((t[k[1]] + GROUND) >> 5) + 1):
		if not w.is_loaded(cx * 32, cz * 32):
			w.request(cx, cz)
			all = false
	return all

## Somebody starts at a site where nobody else is learning: whatever is still missing there comes back first.
func _open(k: Array, ps: Array, l: PackedInt32Array) -> void:
	var all := {}
	for i in range(3, l.size(), 4): if gives.has(l[i]): all[gives[l[i]][0]] = all.get(gives[l[i]][0], 0) + gives[l[i]][1]
	sites[k] = {"list": l, "all": all, "short": {}}
	var held := {}
	for p in ps:
		var m: PackedInt32Array = mine(p).broke
		for i in range(0, m.size(), 4): held[Vector3i(m[i + 1], m[i + 2], m[i + 3])] = true
	var back := PackedInt32Array()
	var gone: PackedInt32Array = s.world(k[0]).missing(l)
	for i in range(0, gone.size(), 4): if not held.has(Vector3i(gone[i], gone[i + 1], gone[i + 2])): back.append_array(gone.slice(i, i + 3))
	grow(k[0], back)

## Enough of everything for everybody who is learning here? What runs short grows back, whoever took it.
func _stock(site: Dictionary, b: int, ps: Array, dt: float) -> void:
	var l: PackedInt32Array = s.world(b).missing(site.list)
	if l.is_empty(): return
	var have: Dictionary = site.all.duplicate()
	var gone := {}
	for i in range(0, l.size(), 4):
		var g: Array = gives.get(l[i + 3], ["wood", 0]) # leaves and bushes come back with the trunks
		have[g[0]] -= g[1]
		if not gone.has(g[0]): gone[g[0]] = PackedInt32Array()
		gone[g[0]].append_array(l.slice(i, i + 3))
	for m in NEED:
		var want := 0.0
		for p in ps:
			if p.tut > ship_step: continue
			var held := 0.0
			for id in MADE[m]: held += Game.count_of(p.inv, id) * MADE[m][id]
			want += maxf(0.0, NEED[m] - held)
		if have.get(m, 0) >= want or not gone.has(m):
			site.short.erase(m)
			continue
		site.short[m] = site.short.get(m, 0.0) + dt
		if site.short[m] < WAIT: continue
		site.short.erase(m)
		grow(b, gone[m])

# ------------------------------------------------------------------ what the player is told
## The card: the step in the words of this planet, a line for everything it takes with how much of it is there, what to
## make now, and where to go for the next line that is open. What was wasted or burned is asked for again.

const BASE := {"#cobble": "rock", "#coal": "coal", "#planks": "wood", "iron_ingot": "iron", "copper_ingot": "copper"} ## counting stops at these, and this is where they come from
const RAW := {"iron_ingot": "raw_iron", "copper_ingot": "raw_copper"}

func did(p: Dictionary, what: String, id: String, _n: int) -> void:
	if not learning(p) or what not in ["craft", "place", "move"]: return
	var m := mine(p)
	if p.tut == 0: m.did = {} # also when somebody starts over
	if what == "move": return
	if not m.has("did"): m.did = {}
	m.did[what + ":" + id] = 1

## Did the player do this before the step that asks for it?
func already(p: Dictionary, goal: Dictionary) -> bool: return goal.type in ["craft", "place"] and mine(p).get("did", {}).has("%s:%s" % [goal.type, goal.item])

func words(p: Dictionary) -> Dictionary:
	if p.b >= 0 and Data.tutorial_words.has(Data.planets[p.b].id) and mine(p).get("from", "") != Data.planets[p.b].id:
		mine(p).from = Data.planets[p.b].id
		p.dirty = true
	return Data.tutorial_words.get(mine(p).get("from", ""), Data.tutorial_words.earth)

## always: send it even if nothing changed.
func tell(p: Dictionary, always := true) -> void:
	var d := card_of(p)
	var h := hash(d)
	if not always and told.get(p.id) == h: return
	told[p.id] = h
	s.send(p, "tut", d)

func card_of(p: Dictionary) -> Dictionary:
	var st: Dictionary = Data.tutorial[p.tut]
	var w := words(p)
	var g: Dictionary = st.goal
	var out := {"n": p.tut + 1, "of": Data.tutorial.size(), "title": st.title.format(w), "text": st.text.format(w), "have": p.tut_n, "count": int(g.count), "type": g.type, "rows": [], "make": []}
	var oven := _oven(p)
	var aim := ""
	for q in _lacks(p, st, oven):
		out.rows.append(_row(w, q[0], q[1], q[2], q[3]))
		if aim == "": aim = q[4]
	for q in st.get("parts", []):
		if q.has("put"):
			var up := not _stands(p, q.put).is_empty()
			if not up or g.type != "collect": out.rows.append(_row(w, q.put, 1 if up else 0, 1, "", "Place the %s" % Data.item_name(q.put).to_lower()))
			continue
		var n := 0
		for id in [q.item] + q.get("also", []):
			var k := Game.count_of(p.inv, id)
			if g.type == "collect" and id == g.item: k = maxi(k, p.tut_n)
			n += k
		if q.get("oven", false): for i in [0, 2]: if oven.slots[i]: n += int(oven.slots[i][1])
		var done: bool = n >= int(q.n)
		if done and q.item == "stone_pickaxe" and g.type == "collect": continue # only said when it is missing
		out.rows.append(_row(w, q.item, mini(n, int(q.n)), int(q.n), "" if done else _how(w, q.item)))
		if done: continue
		var id := _plank(p) if q.item == "#planks" else str(q.item)
		var r := _recipe(id)
		if not r.is_empty() and r.station != "furnace":
			for i in r["in"]: # its planks first
				if i.item == "#planks" and Game.count_of(p.inv, i.item) < int(i.count) and Game.count_of(p.inv, "#logs") > 0 and _plank(p) not in out.make: out.make.append(_plank(p))
			out.make.append(id)
		if aim == "": aim = q.get("at", "")
	var at := _aim(p, aim)
	if not at.is_empty(): out.at = at + [w.spots[aim]]
	return out

func _row(w: Dictionary, item: String, have: int, n: int, how := "", name_ := "") -> Dictionary:
	return {"icon": w.icons.get(item, item), "name": name_ if name_ else _name(w, item), "have": have, "n": n, "how": how}

func _name(w: Dictionary, item: String) -> String: return w.names.get(item, Data.item_name(item))

func _recipe(item: String) -> Dictionary:
	var l := Craft.made(item)
	for r in l: if r.id == item: return r
	return l[0] if l.size() else {}

func _how(w: Dictionary, item: String) -> String:
	if item == "#planks": return "1 log makes 4"
	var r := _recipe(item)
	if r.is_empty() or r.station == "furnace" or item == "ship_wren": return "" # the Wren is made of the lines above it
	var l: Array = r["in"].map(func(i): return "%d %s%s" % [int(i.count), _name(w, i.item).to_lower(), "s" if int(i.count) > 1 and not w.names.has(i.item) else ""])
	return "%s %s" % ["Takes" if int(r.out.count) == 1 else "%d take" % int(r.out.count), " and ".join(l)]

## Planks of the wood the player carries.
func _plank(p: Dictionary) -> String:
	for i in Game.INV:
		if p.inv[i] == null or not Data.matches("#logs", p.inv[i][0]): continue
		for id in Data.groups["#planks"]: for r in Craft.made(id): if r["in"].size() == 1 and r["in"][0].item == p.inv[i][0]: return id
	return "oak_planks"

## Where this player's workbench or furnace stands: [body, x, y, z], or [].
func _stands(p: Dictionary, id: String) -> Array:
	var m := mine(p)
	var l: Array = m.put.duplicate()
	if m.get("own", {}).has(id): l.append(m.own[id])
	l.reverse()
	for at in l:
		var now: int = s.world(at[0]).get_block(at[1], at[2], at[3])
		if now > 0 and Data.base(now) == id: return at
	return []

func _oven(p: Dictionary) -> Dictionary:
	var at := _stands(p, "furnace")
	return s.boxes.get("%d:%d:%d:%d" % at, {"slots": [null, null, null], "burn": 0.0}) if at.size() else {"slots": [null, null, null], "burn": 0.0}

## What is missing for the things this step makes: [[item, have, needed, a word on it, where to go], ...]
func _lacks(p: Dictionary, st: Dictionary, oven: Dictionary) -> Array:
	var bag := {}
	for i in Game.INV: if p.inv[i]: bag[p.inv[i][0]] = bag.get(p.inv[i][0], 0) + int(p.inv[i][1])
	var lack := {}
	var all := {}
	for id in st.get("make", []):
		if id == "stone_pickaxe" and Game.count_of(p.inv, "iron_pickaxe") > 0 or id == "furnace" and not _stands(p, id).is_empty(): continue
		_want(bag, id, 1, lack, all)
	if st.get("fuel", false) and Game.count_of(p.inv, "#coal") == 0 and oven.slots[1] == null and oven.burn <= 0 and p.tut_n + (int(oven.slots[2][1]) if oven.slots[2] else 0) < int(st.goal.count):
		all["#coal"] = all.get("#coal", 0) + 1
		lack["#coal"] = lack.get("#coal", 0) + 1
	var out := []
	for id in lack:
		var inside := false # it only has to be taken out, or smelted
		for q in oven.slots: inside = inside or q != null and (Data.matches(id, q[0]) or q[0] == RAW.get(id, ""))
		var raw: bool = RAW.has(id) and bag.get(RAW[id], 0) > 0
		out.append([id, all[id] - lack[id], all[id], "Look in your furnace" if inside else ("Smelt it in the furnace" if raw else "You need more"), "furnace" if inside or raw else BASE[id]])
	return out

## Takes n of this out of the bag, or what it is made of.
func _want(bag: Dictionary, item: String, n: int, lack: Dictionary, all: Dictionary) -> void:
	if BASE.has(item): all[item] = all.get(item, 0) + n
	for id in bag:
		if n > 0 and Data.matches(item, id):
			var k := mini(n, bag[id])
			bag[id] -= k
			n -= k
	if item == "#planks":
		for id in bag:
			if n > 0 and Data.matches("#logs", id):
				var k := mini(ceili(n / 4.0), bag[id])
				bag[id] -= k
				n -= k * 4
	if n <= 0: return
	if BASE.has(item):
		lack[item] = lack.get(item, 0) + n
		return
	var r := _recipe(item)
	if r.is_empty(): return
	for i in r["in"]: _want(bag, i.item, int(i.count) * ceili(float(n) / int(r.out.count)), lack, all)

## The place of this: [body, x, y, z], or [] when nobody knows. It stays until that block is gone or another is much closer.
func _aim(p: Dictionary, what: String) -> Array:
	if what == "" or p.b < 0 or p.veh != "" or Space.flat(Data.planets[p.b]): return []
	if what in ["furnace", "crafting_table"]:
		var at := _stands(p, what)
		return at if at.size() and at[0] == p.b else []
	var i := Places.nearest_site(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])), HERE)
	if i < 0 or not sites.has([p.b, i]): return []
	var w: GlobeWorld = s.world(p.b)
	var a: Dictionary = aims.get(p.id, {})
	var good: bool = a.get("what", "") == what and a.at[0] == p.b and w.get_block(a.at[1], a.at[2], a.at[3]) == a.id
	if good and s.time < a.until: return a.at
	var l: PackedInt32Array = sites[[p.b, i]].list
	var pl: Dictionary = Data.planets[p.b]
	var best := INF
	var to := {}
	for k in range(0, l.size(), 4):
		if not gives.has(l[k + 3]) or gives[l[k + 3]][0] != what: continue
		var far := Vector3(Space.wrap_dx(pl, l[k] + 0.5 - p.pos[0]), l[k + 1] - p.pos[1], l[k + 2] + 0.5 - p.pos[2]).length()
		if far >= best or w.get_block(l[k], l[k + 1], l[k + 2]) != l[k + 3]: continue
		if Data.fills(maxi(0, w.get_block(l[k], l[k + 1] + 1, l[k + 2]))) and what != "wood": far += 5.0 # rather one that lies open
		if far >= best: continue
		best = far
		to = {"what": what, "at": [p.b, l[k], l[k + 1], l[k + 2]], "id": l[k + 3], "until": s.time + 4.0, "far": far}
	if to.is_empty():
		aims.erase(p.id)
		return []
	if good:
		var old := Vector3(Space.wrap_dx(pl, a.at[1] + 0.5 - p.pos[0]), a.at[2] - p.pos[1], a.at[3] + 0.5 - p.pos[2]).length()
		if to.far > old * 0.6:
			a.until = s.time + 4.0
			return a.at
	aims[p.id] = to
	return to.at
