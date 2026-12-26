class_name SignsTest
## Signs without a server: which letters are allowed, how they stand, on which side one reads. `-- --selftest signs`

static func run(ok: Callable) -> void:
	ok.call("four lines, no longer than they may be", Signs.clean(["a".repeat(500), "  hello  ", "", "x", "five"]) == ["a".repeat(Signs.LONG), "hello", "", "x"], str(Signs.clean(["a".repeat(500), "  hello  "])))
	ok.call("whatever isn't text is nothing", [null, 7, "text", {}, [1, null, [], {}], []].all(func(v): return Signs.clean(v) == ["", "", "", ""]))
	ok.call("no hidden, turning or piled up letters", Signs.clean(["a\u202eb\u200bc\nd\te", "z\u0301\u0302\u0303\u0304", "\u2066\ufeff", "[b]ok[/b]"]) == ["abcde", "z", "", "[b]ok[/b]"], str(Signs.clean(["a\u202eb\u200bc\nd\te", "z\u0301\u0302"])))
	ok.call("letters of other languages stay", Signs.clean(["São Tomé", "Žižkov ñ", "Привет", "日本語"]) == ["São Tomé", "Žižkov ñ", "Привет", "日本語"])
	for pl in Data.planets: if int(pl.width) % Signs.CELL: ok.call("squares fit around " + pl.id, false)
	var w := Data.make_world("earth")
	var o := Vector3i(3000, 200, 40000)
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: w.ensure((o.x >> 5) + i, (o.z >> 5) + j)
	for x in range(-3, 4): for z in range(-3, 4): w.set_block(o.x + x, o.y - 1, o.z + z, Data.bid("stone"))
	var woods := Data.blocks.filter(func(b): return b.get("use", "") == "sign" and b.of == b.id)
	ok.call("a sign of every wood", woods.size() == Data.blocks.filter(func(b): return b.id.ends_with("_planks")).size() and woods.all(func(b): return Data.recipes.any(func(r): return r.out.item == b.id)), str(woods.size()))
	var b: Dictionary = Data.blocks[Data.bid("oak_sign")]
	var bad := []
	for e in 16: # it always faces whoever puts it down
		var yaw := e * PI / 8 + 0.02
		var how := Pieces.stance(b, yaw, Vector3.UP, Vector3(0.5, 1, 0.5))
		how = Pieces.hold(w, b.id, o, how[0], how[1])
		var id: int = Pieces.plan(b.id, o, how[0], how[1])[0][1]
		if absf(angle_difference(Signs.angle(id), yaw)) > PI / 8 + 0.05 or Signs.on_wall(id): bad.append([e, Data.blocks[id].id])
		var them := Vector3(sin(yaw), 0, cos(yaw))
		if Signs.side(id, them) != 0 or Signs.side(id, -them) != 1: bad.append([e, "side"])
	ok.call("it stands in eight ways and faces whoever puts it down", bad.is_empty(), str(bad))
	w.set_block(o.x, o.y, o.z, Data.bid("stone"))
	bad = []
	for n in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var how := Pieces.stance(b, 0.3, n, Vector3(0.5, 0.5, 0.5))
		how = Pieces.hold(w, b.id, o + n, how[0], how[1])
		var id: int = Pieces.plan(b.id, o + n, how[0], how[1])[0][1]
		if not Signs.on_wall(id) or Vector3(sin(Signs.angle(id)), 0, cos(Signs.angle(id))).distance_to(n) > 0.01 or not Pieces.held_up(w, o + n, id) or Signs.side(id, -Vector3(n)) != 0: bad.append([n, Data.blocks[id].id])
	ok.call("on a wall it looks away from it", bad.is_empty(), str(bad))
	ok.call("not in the air", Pieces.hold(w, b.id, o + Vector3i(0, 9, 0), 0, 0).is_empty())
	ok.call("a torch still stands as before", Pieces.hold(w, "torch", o + Vector3i(2, 0, 2), 3, 0) == [0, 0] and Pieces.hold(w, "torch", o + Vector3i(1, 0, 0), 1, 1) == [1, 1])
	bad = woods.filter(func(q): return Signs.contrast(Signs.ink(q.num, ""), Color(q.tints[0])) < 3.5).map(func(q): return [q.id, Signs.contrast(Signs.ink(q.num, ""), Color(q.tints[0]))])
	ok.call("words can be read on every wood", bad.is_empty(), str(bad))
