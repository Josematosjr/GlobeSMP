class_name IndoorsTest
## `--selftest indoors`: what counts as a roof, a room and a home. See client/indoors.gd.

static func run(ok: Callable) -> void:
	var w := Data.make_world("earth")
	var x := 147200
	var z := 66300
	for a in range(-2, 3): for b in range(-2, 3): w.ensure((x >> 5) + a, (z >> 5) + b)
	var y := int(w.height(x, z)) + 1
	var fill := func(x1: int, y1: int, z1: int, x2: int, y2: int, z2: int, id: String) -> void:
		for i in range(x1, x2 + 1): for j in range(y1, y2 + 1): for k in range(z1, z2 + 1): w.set_block(x + i, y + j, z + k, Data.bid(id))
	var clean := func() -> void:
		fill.call(-14, 0, -14, 14, 40, 14, "air")
		fill.call(-14, -1, -14, 14, -1, 14, "grass_block")
	## A house of 9 by 9 with walls of four blocks.
	var house := func(walls: String, roof: String) -> void:
		clean.call()
		fill.call(-5, -1, -5, 5, 3, 5, walls)
		fill.call(-4, 0, -4, 4, 3, 4, "air")
		fill.call(-5, 4, -5, 5, 4, 5, roof)
	var feel := func(deep := 0.0) -> Array: return Indoors.judge(w.room(x, y + 1, z), deep)
	var dry := func() -> bool: return w.roofs(x, z, 1)[0] > y + 2 # rain stops above the head
	var words := func(f: Array) -> String: return "room %.2f, home %.2f" % f

	clean.call()
	var f: Array = feel.call()
	ok.call("a meadow is outside", f == [0.0, 0.0] and not dry.call(), words.call(f))
	for roof in ["oak_planks", "oak_slab", "oak_slab~flip", "oak_stairs", "stone_brick_slab", "glass", "oak_trapdoor"]:
		house.call("spruce_planks", roof)
		f = feel.call()
		ok.call("a house with a roof of %s is dry and a home" % roof, f[0] > 0.95 and f[1] > 0.95 and dry.call(), words.call(f))
	ok.call("a closed roof of slabs keeps daylight out, glass lets it in", _dark(w, house, "oak_slab", x, y, z) and _dark(w, house, "oak_stairs", x, y, z) and not _dark(w, house, "glass", x, y, z))
	house.call("spruce_planks", "metal_grate")
	ok.call("rain falls through a grate", not dry.call())
	house.call("spruce_planks", "oak_slab")
	fill.call(0, 0, 5, 0, 1, 5, "air")
	f = feel.call()
	ok.call("an open doorway leaves it a home", f[0] > 0.9 and f[1] > 0.9, words.call(f))
	fill.call(-3, 1, -5, 3, 2, -5, "air")
	fill.call(-1, 4, -1, 0, 4, 0, "air")
	w.set_block(x, y + 4, z, Data.bid("oak_slab"))
	f = feel.call()
	ok.call("so do empty windows and a small hole in the roof of a ruin", f[0] > 0.6, words.call(f))
	ok.call("but rain comes in through the hole", w.roofs(x - 1, z - 1, 1)[0] <= y)
	house.call("spruce_planks", "oak_slab")
	fill.call(-5, 0, -5, 5, 3, 4, "air")
	f = feel.call()
	ok.call("a porch with one wall is outside, though dry", f[0] < 0.1 and dry.call(), words.call(f))
	house.call("stone", "stone")
	f = feel.call()
	ok.call("a stone hut is a room and a little of a home", f[0] > 0.95 and f[1] > 0.3 and f[1] < 0.8, words.call(f))
	f = feel.call(1.0)
	ok.call("deep down the same is a cave", f[0] > 0.95 and f[1] < 0.1, words.call(f))
	fill.call(-4, -1, -4, 4, -1, 4, "oak_planks")
	fill.call(-3, 0, -4, 3, 0, -4, "bookshelf")
	w.set_block(x + 2, y, z + 2, Data.bid("bed"))
	w.set_block(x - 2, y, z + 2, Data.bid("oak_table"))
	f = feel.call(1.0)
	ok.call("a floor of planks and furniture make a home down there", f[1] > 0.6, words.call(f))
	var cosy := 0
	for q in w.places(): # houses to find, all with a way in, some without a door
		if q.id not in ["earth_fern_hollow_cabin", "earth_osprey_cabin", "earth_bearpaw_lodge", "earth_the_late_snow_hut"]: continue
		var ch: Vector3 = q.chests[0]
		for a in range(-1, 2): for b in range(-1, 2): w.ensure((int(ch.x) >> 5) + a, (int(ch.z) >> 5) + b)
		for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			if w.get_block(ch.x + d.x, ch.y + 1, ch.z + d.z) != 0: continue
			f = Indoors.judge(w.room(ch.x + d.x, ch.y + 1, ch.z + d.z), 0.0)
			if f[1] > 0.8:
				cosy += 1
				break
	ok.call("found cabins are homes beside their chests", cosy == 4, "%d of 4" % cosy)
	clean.call()
	fill.call(0, 0, -1, 0, 6, -1, "oak_log")
	fill.call(-3, 5, -3, 3, 7, 3, "oak_leaves")
	f = feel.call()
	ok.call("under a tree one is outside, though it is dry there", f[0] < 0.05 and dry.call(), words.call(f))
	fill.call(-14, 6, -14, 14, 6, 14, "stone") # the largest thing it ever has to walk through
	fill.call(-14, 0, -14, 14, 5, -14, "stone")
	var t := Time.get_ticks_usec()
	for i in 20: w.room(x, y + 1, z)
	var room_us := (Time.get_ticks_usec() - t) / 20.0
	t = Time.get_ticks_usec()
	for i in 20: w.roofs(x - 32, z - 32, 64)
	var roofs_us := (Time.get_ticks_usec() - t) / 20.0
	ok.call("looking around costs next to nothing", room_us < 4000.0 and roofs_us < 2000.0, "%.0f us for a hall, %.0f us for the roofs" % [room_us, roofs_us])

static func _dark(w: GlobeWorld, house: Callable, roof: String, x: int, y: int, z: int) -> bool:
	house.call("spruce_planks", roof)
	return not w.sky_open(x, y + 1, z)
