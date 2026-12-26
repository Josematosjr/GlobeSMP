extends ServerPart
## Signs people write on. Whoever may take a sign down may also write on it, colour its words with a dye and make them glow, so
## land, nations and protected places need no rules of their own here. One person writes on a sign at a time.
##
## A sign with something on it: {"t": [four lines in front, four behind], "c": [dye or "", the same behind], "g": [glows, behind],
## "by": id of who wrote last, "n": their name}. A sign without words isn't saved. Limits: scripts/signs.gd.

var signs := {} ## "b:x:y:z" -> sign
var squares := {} ## "b:x:z" of a square -> {key: true}
var writing := {} ## key -> [player id, side], who writes there now

func kinds() -> Dictionary: return {"sign": signs}
func acts() -> Dictionary: return {"sign_write": 1, "sign_shut": 0, "sign_dye": 3}
func start() -> void:
	signs = s.store.things("sign")
	for k in signs: _square(k)

func _square(k: String) -> void:
	var c := Signs.cell_of(k)
	if not squares.has(c): squares[c] = {}
	squares[c][k] = true

func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"sign_write": _write(p, a[0])
		"sign_shut": _stop(p)
		"sign_dye":
			for i in 3: if not (a[i] is int or a[i] is float): return
			_dye(p, int(a[0]), int(a[1]), int(a[2]))

# ------------------------------------------------------------------ writing
func placed(p: Dictionary, x: int, y: int, z: int, id: int) -> void:
	if not Signs.is_one(id): return
	var k := Signs.key(p.b, x, y, z)
	if signs.has(k): _gone(k)
	_open(p, x, y, z, id)

func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	if not Signs.is_one(id): return false
	if p.veh == "" and s.may_break(p, x, y, z, id): _open(p, x, y, z, id)
	return true

func _open(p: Dictionary, x: int, y: int, z: int, id: int) -> void:
	var k := Signs.key(p.b, x, y, z)
	if writing.has(k) and writing[k][0] != p.id: return s.tell(p, "Somebody is writing on this sign. Try again in a moment.", "#ffd27a")
	_stop(p)
	var side := _side(p, x, z, id)
	writing[k] = [p.id, side]
	p.sign = k
	s.send(p, "sign_edit", [k, side, id, _of(k).t[side]])

func _side(p: Dictionary, x: int, z: int, id: int) -> int: return Signs.side(id, Vector3(Space.wrap_dx(Data.planets[p.b], p.pos[0] - x - 0.5), 0, p.pos[2] - z - 0.5))
func _of(k: String) -> Dictionary: return signs.get(k, {"t": [["", "", "", ""], ["", "", "", ""]], "c": ["", ""], "g": [false, false], "by": "", "n": ""})

func _stop(p: Dictionary) -> void:
	var k: String = p.get("sign", "")
	p.sign = ""
	if writing.has(k) and writing[k][0] == p.id: writing.erase(k)

func _write(p: Dictionary, v: Variant) -> void:
	var k: String = p.get("sign", "")
	if not writing.has(k) or writing[k][0] != p.id: return
	var side: int = writing[k][1]
	_stop(p)
	var q := k.split(":")
	var at := Vector3i(int(q[1]), int(q[2]), int(q[3]))
	if p.b != int(q[0]) or not s.reach_ok(p, at.x, at.y, at.z): return
	var id: int = s.near_world(p, at.x, at.y, at.z).get_block(at.x, at.y, at.z)
	if not Signs.is_one(id) or not s.may_break(p, at.x, at.y, at.z, id): return # the land may have changed hands meanwhile
	var o := _of(k)
	var lines := Signs.clean(v)
	if lines == o.t[side]: return
	if _full(p, k): return
	o.t[side] = lines
	_keep(p, k, o)
	if not Signs.blank(lines): s.say("%s wrote on a sign at %s %d %d %d: \"%s\"" % [p.name, Data.planets[p.b].id, at.x, at.y, at.z, " / ".join(lines)])

func _full(p: Dictionary, k: String) -> bool:
	if signs.has(k) or squares.get(Signs.cell_of(k), {}).size() < Signs.MOST: return false
	s.tell(p, "There are too many signs around here already.", "#ffd27a")
	return true

func _keep(p: Dictionary, k: String, o: Dictionary) -> void:
	if o.t.all(Signs.blank) and o.c == ["", ""] and o.g == [false, false]: return _gone(k)
	o.by = p.id
	o.n = p.name
	signs[k] = o
	_square(k)
	s.mark("sign", k)
	_show(k)

## Dye colours the words on the side one stands on, lumite makes them glow or takes the glow back.
func _dye(p: Dictionary, x: int, y: int, z: int) -> void:
	if p.b < 0 or p.veh != "" or p.inv[p.slot] == null or not s.reach_ok(p, x, y, z): return
	var id: int = s.near_world(p, x, y, z).get_block(x, y, z)
	var it: String = p.inv[p.slot][0]
	if not Signs.is_one(id) or not (it == Signs.GLOW or it.ends_with("_dye")) or not s.may_break(p, x, y, z, id): return
	var k := Signs.key(p.b, x, y, z)
	var side := _side(p, x, z, id)
	var o := _of(k)
	if Signs.blank(o.t[side]): return s.tell(p, "Write something on this side first.", "#ffd27a")
	var back: bool = it == Signs.GLOW and o.g[side]
	if it == Signs.GLOW: o.g[side] = not o.g[side]
	elif o.c[side] == it.trim_suffix("_dye"): return
	else: o.c[side] = it.trim_suffix("_dye")
	if p.mode != "creative":
		if back: s.give(p, it, 1)
		else: Game.take_slot(p.inv, p.slot, 1)
		p.inv_dirty = true
	_keep(p, k, o)

# ------------------------------------------------------------------ the end of a sign, or of somebody who writes
func changed(b: int, x: int, y: int, z: int, id: int) -> void: # keep it fast: it hears of every change in the world
	if (signs.is_empty() and writing.is_empty()) or Signs.is_one(id): return
	var k := Signs.key(b, x, y, z)
	if signs.has(k): _gone(k)
	if writing.has(k): _shut(k)

func _gone(k: String) -> void:
	if not signs.erase(k): return
	var c := Signs.cell_of(k)
	squares[c].erase(k)
	if squares[c].is_empty(): squares.erase(c)
	s.mark("sign", k)
	_show(k)

func _shut(k: String) -> void:
	var p: Dictionary = s.by_id.get(writing[k][0], {})
	writing.erase(k)
	if p.is_empty(): return
	p.sign = ""
	s.send(p, "sign_shut", k)

func left(p: Dictionary) -> void: _stop(p)

func slow(_dt: float) -> void:
	for p in s.players.values(): if p.ready and p.b >= 0: _look(p)
	for k in writing.keys(): # whoever walked or was carried away writes no more
		var p: Dictionary = s.by_id.get(writing[k][0], {})
		var q: PackedStringArray = k.split(":")
		if p.is_empty() or p.b != int(q[0]) or not s.reach_ok(p, int(q[1]), int(q[2]), int(q[3])): _shut(k)

# ------------------------------------------------------------------ what everybody near reads
func _brief(k: String) -> Array: return [k, signs[k].t, signs[k].c, signs[k].g] if signs.has(k) else [k]

func joined(p: Dictionary) -> void:
	p.sign = ""
	p.sign_cells = {}

## Tells a player about the squares around them they have not heard of, and which ones those are, so their game forgets the others.
func _look(p: Dictionary) -> void:
	var x := int(floor(p.pos[0]))
	var z := int(floor(p.pos[2]))
	var c := Signs.cell(p.b, x, z)
	if p.get("sign_cell", "") == c and p.has("sign_cells"): return
	var had: Dictionary = p.get("sign_cells", {})
	var now := {}
	var out := []
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var q := Signs.cell(p.b, x + dx * Signs.CELL, z + dz * Signs.CELL)
			now[q] = true
			if not had.has(q): for k in squares.get(q, {}): out.append(_brief(k))
	p.sign_cell = c
	p.sign_cells = now
	s.send(p, "signs", [now.keys(), out.slice(0, 100)])
	for i in range(100, out.size(), 100): s.send(p, "signs", [[], out.slice(i, i + 100)])

func _show(k: String) -> void:
	var c := Signs.cell_of(k)
	for p in s.players.values(): if p.ready and p.get("sign_cells", {}).has(c): s.send(p, "signs", [[], [_brief(k)]])
