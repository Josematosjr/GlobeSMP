class_name HomeTest
## Checks furniture, doors and beds. Run with `-- --selftest home`; `--sheet <file.png>` also draws every shape once, `--only dress` the wardrobes.

const MOST := 700 ## triangles in one shape. LIMITS.md: a furnished house has to fit into the frame of a slow laptop.

static func run(ok: Callable) -> void:
	var most := 0
	var worst := ""
	var all := 0
	for n in Data.models:
		if n == "": continue
		var k := Models.triangles(n)
		all += k
		if k > most:
			most = k
			worst = n
		if k == 0 or k > MOST: ok.call("shape " + n, false, "%d triangles" % k)
	ok.call("every shape is drawn and small enough", most > 0 and most <= MOST, "%d shapes, mean %d triangles, most %d (%s)" % [Data.models.size() - 1, all / maxi(1, Data.models.size() - 1), most, worst])
	_bodies(ok)
	_table(ok)
	var sheet: String = preload("res://scripts/main.gd").arg("--sheet")
	if sheet: _sheet(sheet)

static func _sheet(path: String) -> void:
	var only: String = preload("res://scripts/main.gd").arg("--only") # such as "dress": only blocks with this value or of this set, and larger
	var size := 380 if only else 150
	var list := []
	var seen := {}
	for b in Data.blocks:
		if b.shape != "model" or not b.has("model") or b.model == "" or seen.has(b.model) or (only and not (b.has(only) or only in b.get("set", "") or Array(only.split(",")).any(func(x): return x in b.id))): continue
		seen[b.model] = true
		list.append(b)
	for id in [] if only else ["oak_stairs", "stone_brick_slab", "cobblestone_wall", "glass_pane"]: if Data.block_id.has(id): list.append(Data.blocks[Data.bid(id)])
	var row := 5 if only else 10
	var im := Image.create(size * row, size * ceili(float(list.size()) / row), false, Image.FORMAT_RGBA8)
	im.fill(Color("5a6478"))
	var t := Time.get_ticks_usec()
	for i in list.size():
		var p := Models.icon(list[i].num, size).get_image()
		im.blend_rect(p, Rect2i(0, 0, size, size), Vector2i(i % row * size, i / row * size))
	print("sheet: %d pictures, %.1f ms each" % [list.size(), (Time.get_ticks_usec() - t) / 1000.0 / list.size()])
	im.save_png(path)
	for i in list.size(): print("%d,%d %s" % [i / row, i % row, list[i].get("model", list[i].id)])

## What a walking person feels: steps, slabs, fences, doors.
static func _bodies(ok: Callable) -> void:
	var w := Data.make_world("earth")
	var o := Vector3i(3000, 200, 40000)
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: w.ensure((o.x >> 5) + i, (o.z >> 5) + j)
	for x in range(-8, 9): for z in range(-8, 9): w.set_block(o.x + x, o.y - 1, o.z + z, Data.bid("stone"))
	var put := func(id: String, z: int, y := 0) -> void: for x in [-1, 0, 1]: w.set_block(o.x + x, o.y + y, o.z + z, Data.bid(id))
	var clear := func() -> void: for x in [-1, 0, 1]: for y in 4: for z in range(-6, 7): w.set_block(o.x + x, o.y + y, o.z + z, 0)
	var walk := func(z0: float, by: float, y0 := 0.0) -> Vector3: # north, with gravity
		var p := Vector3(0.5, o.y + y0, z0)
		for i in int(absf(by) / 0.08):
			var q := w.move(o.x, o.z, p, Game.HALF, Game.HEIGHT, Vector3(0, -0.08 if y0 == 0.0 else 0.0, signf(by) * 0.08))
			p = Vector3(q[0], q[1], q[2])
		return p - Vector3(0, o.y, 0)
	var p: Vector3
	put.call("oak_slab", 0)
	p = walk.call(3.0, -2.6)
	ok.call("one walks onto a slab without jumping", absf(p.y - 0.5) < 0.01 and p.z < 0.6, str(p))
	clear.call()
	put.call("oak_stairs", 0)
	put.call("oak_stairs", -1, 1)
	put.call("stone", -2, 1)
	p = walk.call(3.0, -4.6)
	ok.call("and up a staircase", absf(p.y - 2.0) < 0.01, str(p))
	clear.call()
	put.call("oak_fence", 0)
	p = walk.call(3.0, -4.0, 1.25)
	ok.call("a fence is too high to jump", p.z > 0.8, str(p))
	clear.call()
	put.call("oak_door", 0)
	p = walk.call(3.0, -4.0)
	ok.call("a closed door stops people", p.z > 1.2, str(p))
	put.call("oak_door~on", 0)
	p = walk.call(3.0, -4.0)
	ok.call("an open one doesn't", p.z < -0.5, str(p))
	clear.call()
	put.call("oak_table", 0)
	p = walk.call(3.0, -4.0)
	ok.call("a table stops people", p.z > 1.2 and p.y < 0.01, str(p))
	var hit := w.raycast(o.x, o.z, Vector3(0.5, o.y + 1.6, 2.5), Vector3(0, -0.25, -1).normalized(), 5.0, false)
	ok.call("one points at the top of the table", hit.get("id") == Data.bid("oak_table") and absf(hit.normal.y) + absf(hit.normal.z) == 1.0 and is_equal_approx(hit.hi.y, 1.0), str(hit))
	clear.call()
	# thin things on the ground are no higher than they look
	w.set_block(o.x, o.y, o.z, Data.bid("pebbles"))
	w.set_block(o.x, o.y, o.z - 1, Data.bid("stone"))
	hit = w.raycast(o.x, o.z, Vector3(0.5, o.y + 1.6, 2.5), Vector3(0, -0.45, -1).normalized(), 6.0, false)
	ok.call("one digs what is behind pebbles, right above them", hit.get("id") == Data.bid("stone") and int(hit.z) == o.z - 1, str(hit))
	hit = w.raycast(o.x, o.z, Vector3(0.5, o.y + 1.6, 1.5), Vector3(0, -1.6, -1).normalized(), 6.0, false)
	ok.call("and can still pick them up", hit.get("id") == Data.bid("pebbles") and hit.hi.y < 0.1 and hit.normal.y == 1.0, str(hit))
	clear.call()
	var at := Vector3i(o.x, o.y, o.z)
	w.set_block(at.x, at.y, at.z - 1, Data.bid("loot_chest"))
	w.set_block(at.x, at.y, at.z, Data.bid("stone"))
	ok.call("a loot chest turns its front to an open side", Pieces.facing(w, at - Vector3i(0, 0, 1), Data.bid("loot_chest")) == 2)
	w.set_block(at.x, at.y, at.z, 0)
	w.set_block(at.x + 1, at.y, at.z - 1, Data.bid("stone"))
	ok.call("and rather has a wall behind it", Pieces.facing(w, at - Vector3i(0, 0, 1), Data.bid("loot_chest")) == 3)
	w.set_block(at.x, at.y, at.z, Data.bid("oak_slab"))
	ok.call("a torch hangs on full sides only", not Pieces.firm(Data.bid("oak_slab"), Vector3i(0, 0, 1)) and Pieces.firm(Data.bid("oak_slab~flip"), Vector3i.UP) and Pieces.firm(Data.bid("stone"), Vector3i(1, 0, 0)) and not Pieces.firm(Data.bid("pebbles"), Vector3i.UP) and not Pieces.firm(Data.bid("chest"), Vector3i.UP) and Pieces.firm(Data.bid("furnace"), Vector3i.UP))
	clear.call()

## The data: every way of a piece finds its way back, everything can be made, nothing lacks a sentence.
static func _table(ok: Callable) -> void:
	var made := {}
	for r in Data.recipes: made[r.out.item] = true
	var lost := []
	var silent := []
	var odd := []
	for b in Data.blocks:
		if not b.get("piece", false): continue
		if b.get("of", b.id) == b.id:
			if not made.has(b.id) and b.id not in Lode.minerals(): lost.append(b.id) # those come out of geodes
			if str(Data.item(b.id).get("info", "")) == "": silent.append(b.id)
		if b.has("at") and Pieces.num(b.of, b.turn, b.cell, b.lit, b.flipped) != b.num: odd.append(b.id)
		if b.has("on") and Pieces.with(Pieces.with(b.num, 1), b.lit) != b.num: odd.append(b.id)
	ok.call("every piece can be made", lost.is_empty(), str(lost.slice(0, 9)))
	ok.call("every piece says what it is for", silent.is_empty(), str(silent.slice(0, 9)))
	ok.call("every way a piece can stand is known", odd.is_empty(), "%d blocks in all %s" % [Data.blocks.size(), odd.slice(0, 9)])
