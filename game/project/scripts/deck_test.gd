class_name DeckTest
extends RefCounted
## The rooms inside ships: can every spot be reached on foot, does all of it lie within the real hull, and does the
## picture fit what the feet meet? `-- --selftest deck`

static func run(ok: Callable) -> void:
	for item in Deck.PLANS: _plan(ok, item)
	_shapes(ok)

static func _plan(ok: Callable, item: String) -> void:
	var plan: Dictionary = Deck.PLANS[item]
	for k in ["door", "helm", "bed"]: ok.call("%s: one can stand at the %s" % [item, k], Deck.free_at(item, plan[k]), str(plan[k]))
	# everywhere the feet get to from the door, in steps as in the game
	var seen := {}
	var todo := [plan.door]
	var spots := {}
	var out := ""
	var hull := _hull(item)
	while todo.size() and seen.size() < 6000:
		var p: Vector3 = todo.pop_back()
		for i in 8:
			var q: Vector3 = Deck.move(item, p, Vector3(0.12 * cos(i * PI / 4), 0, 0.12 * sin(i * PI / 4)))[0]
			for n in 20:
				var fall := Deck.move(item, q, Vector3(0, -0.1, 0))
				q = fall[0]
				if fall[1]: break
			var key := Vector3i((q * 10.0).round())
			if seen.has(key): continue
			seen[key] = true
			todo.append(q)
			for k in plan.spots:
				if not spots.has(k) and Deck.near(item, q, (plan.spots[k][0] - q - Vector3(0, Deck.EYE, 0)).normalized()) == k: spots[k] = q
			if out == "" and hull and not _within(hull, q + Vector3(0, Deck.EYE, 0)): out = str(q)
	ok.call("%s: from the door one reaches everything" % item, spots.size() == plan.spots.size() and seen.size() < 6000, "%d places, not reached: %s" % [seen.size(), plan.spots.keys().filter(func(k): return not spots.has(k))])
	ok.call("%s: the head never leaves the hull" % item, out == "", out)
	var bad := []
	for i in Deck.seats(item).size():
		var e: Array = Deck.seats(item)[i]
		var up := (e[0] as Vector3) + Vector3(0, Deck.SITS + 0.18, 0)
		if not Deck.free_at(item, e[2]) or not _within(hull, up) or not seen.has(Vector3i((Deck.move(item, e[2], Vector3(0, -0.1, 0))[0] * 10.0).round())) and not seen.keys().any(func(k): return Vector3(k).distance_to(e[2] * 10.0) < 2.5): bad.append(i)
		elif Deck.near(item, e[2], (e[0] + Vector3(0, 0.5 - Deck.EYE, 0) - e[2]).normalized()) != "seat:%d" % i: bad.append("look at %d" % i)
	ok.call("%s: every seat can be reached, seen and left, the head stays inside" % item, bad.is_empty() and Deck.seats(item).size() == int(Data.item(item).vehicle.seats) - 1, str(bad))
	var low := INF
	for q in seen: low = minf(low, q.y / 10.0)
	ok.call("%s: nobody falls through the floor" % item, low > plan.room.position.y - 0.06, "%.2f" % low)
	var kept := Deck.move(item, plan.helm, Vector3(0, 0, -30))[0] as Vector3
	ok.call("%s: a huge step stays inside" % item, plan.room.grow(0.01).has_point(kept), str(kept))

static func _hull(item: String) -> Array:
	return {"ship_pelican": [ShipShapes.PELICAN_HULL, ShipShapes.PELICAN_GLASS], "ship_heron": [ShipShapes.HERON_HULL, ShipShapes.HERON_GLASS], "ship_wren": [ShipShapes.WREN_HULL, ShipShapes.WREN_GLASS]}.get(item, [])

static func _within(skins: Array, p: Vector3, grow := 0.0) -> bool:
	for sec in skins:
		if p.z < sec[0][0] or p.z > sec[-1][0]: continue
		var s := Curved.at(sec, p.z)
		var y: float = p.y - s[4]
		if pow(absf(p.x) / (s[1] + grow), s[6]) + pow(absf(y) / ((s[2] if y > 0 else s[3]) + grow), s[6]) <= 1.0: return true
	return false

static func _shapes(ok: Callable) -> void:
	for item in Inside.ROOMS:
		var mesh: Mesh = Inside.of(item)[0]
		var hull := _hull(item)
		var many := 0
		var wrong := 0
		var where := ""
		for n in mesh.get_surface_count():
			var v: PackedVector3Array = mesh.surface_get_arrays(n)[Mesh.ARRAY_VERTEX]
			many += (mesh.surface_get_array_index_len(n) if mesh.surface_get_array_index_len(n) else v.size()) / 3
			for p in v: if not _within(hull, p, 0.2): # floors run a little into the skin
				wrong += 1
				if wrong % 5 == 1: where += str(p)
		ok.call("%s: the interior lies within the real hull" % item, wrong == 0, "%d corners outside, such as %s" % [wrong, where])
		ok.call("%s: the interior is light to draw" % item, many < 24000 and mesh.get_surface_count() <= 2, "%d triangles, %d draws" % [many, mesh.get_surface_count()])
	for item in ["ship_wren", "ship_heron", "ship_pelican"]:
		var V: Node3D = (load("res://scripts/client/vehicle.gd") as GDScript).new().build(item)
		var near := 0
		var far := 0
		for m: MeshInstance3D in V.find_children("*", "MeshInstance3D", true, false):
			var t := 0
			for n in m.mesh.get_surface_count():
				var i: int = m.mesh.surface_get_array_index_len(n)
				t += (i if i else m.mesh.surface_get_array_len(n)) / 3
			if m.visibility_range_begin > 0: far += t
			else: near = maxi(near, t)
		ok.call("%s: the hull stays within the limits" % item, near <= 8000 and far <= 800, "%d triangles, far away %d" % [near, far])
		V.free()
