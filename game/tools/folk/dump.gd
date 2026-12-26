extends SceneTree
## Writes the finished land of towns for plan.py. godot --headless --path project -s ../tools/folk/dump.gd -- <out folder> <id ...>
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var D := root.get_node("Data")
	var a := OS.get_cmdline_user_args()
	var blocks := []
	for b in D.blocks: blocks.append({"id": b.id, "of": b.get("of", b.id), "shape": b.shape, "solid": b.get("solid", true) and b.shape != "air", "boxes": b.get("boxes", []) if b.shape == "model" else [], "use": b.get("use", ""), "turn": b.get("turn", 0), "cell": b.get("cell", 0), "step": b.get("step", false), "light": b.get("light", 0)})
	FileAccess.open(a[0].path_join("blocks.json"), FileAccess.WRITE).store_string(JSON.stringify(blocks))
	for planet in D.places:
		var list := {}
		for q in D.places[planet]: if q.has("pieces") and q.id in a: list[q.id] = q
		if list.is_empty(): continue
		var w = D.make_world(planet)
		for e in w.places():
			if not list.has(e.id): continue
			var p: Dictionary = list[e.id]
			var r := int(p.r) + 8
			var c0 := Vector2i(floori((e.x - r) / 32.0), maxi(0, floori((e.z - r) / 32.0)))
			var c1 := Vector2i(floori((e.x + r) / 32.0), floori((e.z + r) / 32.0))
			var f := FileAccess.open(a[0].path_join(e.id + ".land"), FileAccess.WRITE)
			for v in [c1.x - c0.x + 1, c1.y - c0.y + 1, c0.x * 32, c0.y * 32]: f.store_32(v)
			for z in range(c0.y, c1.y + 1): for x in range(c0.x, c1.x + 1):
				var b: PackedByteArray = w.land(x, z)
				f.store_32(b.size())
				f.store_buffer(b)
			FileAccess.open(a[0].path_join(e.id + ".json"), FileAccess.WRITE).store_string(JSON.stringify({"id": e.id, "planet": planet, "x": e.x, "z": e.z, "heights": e.pieces, "piece": p.pieces[0], "turn": p.get("turn", 0), "r": p.r, "chests": e.chests}))
	quit()
