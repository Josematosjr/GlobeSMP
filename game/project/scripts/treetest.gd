class_name TreeTest
## Checks how trees fall, run with `-- --selftest trees`: 40 trees of every kind grow as from a sapling, and whoever cuts them at the foot brings all of it down.

const KINDS := ["oak", "birch", "spruce", "palm", "acacia", "jungle", "redwood", "cherry", "maple", "mangrove", "cypress", "puff", "flat", "willow", "pine", "baobab", "coil"]
const EACH := 40
const Y := 200

static func run(ok: Callable) -> void:
	var w: GlobeWorld = Data.make_world("earth")
	var log_ := Data.bid("oak_log")
	var leaf := Data.bid("oak_leaves")
	var floor_ := Data.bid("dirt")
	var x := 156300
	var z := 45480
	for cz in range((z - 32) >> 5, ((z + 32) >> 5) + 1): for cx in range((x - 32) >> 5, ((x + 32) >> 5) + 1): w.ensure(cx, cz)
	for a in range(-10, 11): for c in range(-10, 11): w.set_block(x + a, Y - 1, z + c, floor_)
	for kind in KINDS:
		var left := []
		var cuts := 0
		for i in EACH:
			var shape: PackedInt32Array = w.tree_shape(Data.TREES[kind], log_, leaf, 1000 + i)
			var grown := PackedInt32Array()
			for k in range(0, shape.size(), 4):
				w.set_block(x + shape[k], Y + shape[k + 1], z + shape[k + 2], shape[k + 3])
				grown.append_array([x + shape[k], Y + shape[k + 1], z + shape[k + 2]])
			w.add_grown(grown)
			# cut every trunk at the foot, one log after another, as a player does
			var todo := [Vector2i(0, 0)]
			for k in range(0, shape.size(), 4): if shape[k + 1] == 0 and shape[k + 3] == log_: todo.append(Vector2i(shape[k], shape[k + 2]))
			for t in todo:
				if w.get_block(x + t.x, Y, z + t.y) != log_ or (kind != "mangrove" and t != todo[0] and w.get_block(x + t.x, Y + 1, z + t.y) != log_): continue
				cuts += 1
				w.set_block(x + t.x, Y, z + t.y, 0)
				var fall: PackedInt32Array = w.falling_logs(x + t.x, Y, z + t.y, log_)
				for k in range(0, fall.size(), 3): w.set_block(fall[k], fall[k + 1], fall[k + 2], 0)
			var n := 0
			for k in range(0, grown.size(), 3):
				if w.get_block(grown[k], grown[k + 1], grown[k + 2]) == log_: n += 1
				w.set_block(grown[k], grown[k + 1], grown[k + 2], 0)
			if n: left.append("%d: %d logs" % [1000 + i, n])
		ok.call("%s falls whole, cut at the foot" % kind, left.is_empty(), "%.1f cuts each; left standing %s" % [float(cuts) / EACH, str(left.slice(0, 6))])
