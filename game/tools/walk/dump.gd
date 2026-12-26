extends SceneTree
## Writes the finished land around built places, for walk.cpp. godot --headless --path project -s ../tools/walk/dump.gd -- <out folder> [id ...]
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var D := root.get_node("Data")
	var a := OS.get_cmdline_user_args()
	var kind := PackedByteArray() # what a body meets: 0 wall, 1 room, 2 water, 3 a chest
	for b in D.blocks: kind.append(3 if b.id.begins_with("loot_") else 2 if b.get("shape") == "liquid" else 0 if b.solid and b.get("use") != "door" else 1)
	for planet in D.places:
		var list := {}
		for q in D.places[planet]: if q.has("pieces") and (a.size() < 2 or q.id in a): list[q.id] = q
		if list.is_empty(): continue
		var w = D.make_world(planet)
		for e in w.places():
			if not list.has(e.id): continue
			var r := int(list[e.id].r) + 24
			var c0 := Vector2i(floori((e.x - r) / 32.0), maxi(0, floori((e.z - r) / 32.0)))
			var c1 := Vector2i(floori((e.x + r) / 32.0), floori((e.z + r) / 32.0))
			var f := FileAccess.open(a[0].path_join(e.id + ".land"), FileAccess.WRITE)
			for v in [kind.size(), c1.x - c0.x + 1, c1.y - c0.y + 1, c0.x * 32, c0.y * 32, int(e.x), int(e.z), e.chests.size(), int(planet == "aeris")]: f.store_32(v)
			f.store_buffer(kind)
			for c in e.chests: for v in [c.x, c.y, c.z]: f.store_32(int(v))
			for z in range(c0.y, c1.y + 1): for x in range(c0.x, c1.x + 1):
				var b: PackedByteArray = w.land(x, z)
				f.store_32(b.size())
				f.store_buffer(b)
	quit()
