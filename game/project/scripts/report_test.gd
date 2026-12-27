class_name ReportTest
## `-- --selftest report`: what is told about people and creatures arrives as it was, and only at those who should get it.

static func run(ok: Callable) -> void:
	seed(7)
	var things: Array = Data.items.keys()
	var list := []
	var text := PackedByteArray()
	var ends := PackedInt32Array()
	var who := PackedFloat64Array()
	var hidden := {}
	for i in 60:
		var b := randi() % 4 - 1
		var wide: float = Data.planets[b].width if b >= 0 else 0
		var riding := randf() < 0.3
		var x := fposmod(randf_range(-600, 600) * (1 if i % 3 else 12), wide) if b >= 0 else randf_range(-1.2e6, 1.2e6)
		var e := [i * 7919 + 2, b, x, randf_range(-5, 250), randf_range(20000, 20600) if b >= 0 else randf_range(-1.2e6, 1.2e6), randf_range(-PI, PI), randf_range(-1.5, 1.5), randi() % 9, things.pick_random() if i % 4 else "", str(i * 1000003) if riding else "",
			[0.1, -0.7, 0.7, 0.1, 1.0, 0.5, 0.0, 1.0] if riding else [], riding and i % 2 == 0, randf_range(-PI, PI), randi() % 256, i % 5 == 0, randi() & 0xffffffff]
		list.append(e)
		Report.put_person(text, e)
		ends.append(text.size())
		if i % 11 == 0: hidden[e[0]] = true
		who.append_array([e[0], b, e[2], e[4], wide, int(riding) + (2 if hidden.has(e[0]) else 0)])
	var back := Report.people(text)
	var off := 0.0
	var same := back.size() == list.size()
	for i in mini(back.size(), list.size()):
		for k in 16:
			var u = list[i][k]
			var v = back[i][k]
			if u is float: off = maxf(off, absf(u - v))
			elif u is Array:
				same = same and u.size() == v.size()
				for m in mini(u.size(), v.size()): off = maxf(off, absf(u[m] - v[m]))
			else: same = same and u == v and typeof(u) == typeof(v)
	ok.call("people arrive as they were", same and off < 0.0021, "off by %.4f at most, %d bytes each" % [off, text.size() / list.size()])
	ok.call("a message cut short does no harm", Report.people(text.slice(0, text.size() - 5)).size() == 59)
	var right := true
	for turn in 31:
		var got := GlobeWorld.share_out(who, text, ends, turn)
		for i in list.size():
			var want := _people(list, list[i], hidden, turn)
			var have := Report.people(got[i]).map(func(e): return e[0])
			want.sort()
			have.sort()
			if want != have: right = false
	ok.call("everybody is told about the right people", right)
	_crowd(ok)

	var beasts := {}
	var at := PackedFloat64Array()
	var wide_: float = Data.planets[0].width
	for i in 300: beasts[i + 5] = {"kind": randi() % Data.animals.size(), "x": fposmod(randf_range(-300, 300), wide_), "y": randf() * 90, "z": randf_range(20000, 20600), "yaw": randf_range(-20, 20), "hurt": randf() * 6.0, "look": randi() % 8}
	for id in beasts: if id % 7 == 0: beasts[id].merge({"held": things.pick_random(), "off": things.pick_random() if id % 2 else "", "bits": randi() & 0xffffffff, "pitch": randf_range(-1.5, 1.5)})
	var bytes := PackedByteArray()
	bytes.resize(300 * Report.BEAST)
	var n := 0
	for id in beasts:
		Report.put_beast(bytes, n * Report.BEAST, id, beasts[id])
		at.append_array([beasts[id].x, beasts[id].z])
		n += 1
		if not beasts[id].has("held"): continue
		Report.put_arms(bytes, n * Report.BEAST, beasts[id], beasts[id].bits)
		at.append_array([beasts[id].x, beasts[id].z])
		n += 1
	var eyes := PackedFloat64Array([10.0, 20100.0, wide_ - 40.0, 20300.0, 5000.0, 20300.0])
	var lots := GlobeWorld.share_near(eyes, at, bytes, Report.BEAST, wide_, 90.0, 0)
	right = true
	for i in 3:
		var have := Report.beasts(lots[i])
		var want := beasts.keys().filter(func(id): return absf(Space.wrap_dx(Data.planets[0], beasts[id].x - eyes[i * 2])) < 90 and absf(beasts[id].z - eyes[i * 2 + 1]) < 90)
		if have.map(func(e): return e[0]) != want: right = false
		for e in have:
			var a: Dictionary = beasts[e[0]]
			if e[1] != a.kind or absf(e[2] - a.x) > 0.002 or absf(e[3] - a.y) > 0.002 or absf(e[4] - a.z) > 0.002 or absf(angle_difference(e[5], a.yaw)) > 0.001 or absf(e[6] - a.hurt) > 0.02 or e[7] != a.look: right = false
			if e.size() != (12 if a.has("held") else 8): right = false
			elif a.has("held") and (e[8] != a.held or e[9] != a.off or e[10] != a.bits or absf(e[11] - a.pitch) > 0.001): right = false
	ok.call("creatures within 90 blocks arrive as they were, across the seam too", right and lots[0].size() > 0 and lots[1].size() > 0 and lots[2].is_empty(), "%d and %d" % [lots[0].size() / Report.BEAST, lots[1].size() / Report.BEAST])

## The rule in plain words: the unseen only for their like; the same world or space, those far away less often, other worlds once a second.
static func _people(list: Array, p: Array, hidden: Dictionary, turn: int) -> Array:
	var near := []
	for e in list:
		if e[0] == p[0] or (hidden.has(e[0]) and not hidden.has(p[0])): continue
		if e[1] == p[1] and p[1] >= 0:
			var d := maxf(absf(Space.wrap_dx(Data.planets[p[1]], e[2] - p[2])), absf(e[4] - p[4]))
			if d > 4000 and turn % 15: continue
			if d > 200 and e[9] == "" and (turn + e[0]) % 3: continue
			near.append(e[0])
		elif e[1] == p[1] or e[1] < 0 or p[1] < 0 or turn % 15 == 0: near.append(e[0])
	return near

## Two hundred in one spot: the closest are told every time, everybody within a second, and what one is sent has an end.
static func _crowd(ok: Callable) -> void:
	var who := PackedFloat64Array()
	var text := PackedByteArray()
	var ends := PackedInt32Array()
	for i in 200:
		who.append_array([i + 1, 0, 1000.0 + i * 0.5, 20000.0, float(Data.planets[0].width), 0])
		Report.put_person(text, [i + 1, 0, 1000.0 + i * 0.5, 60.0, 20000.0, 0.0, 0.0, 0, "", "", [], false, 0.0, 0, false, 0])
		ends.append(text.size())
	var met := {}
	var most := 0
	var close := true
	for turn in 10:
		var have := Report.people(GlobeWorld.share_out(who, text, ends, turn)[0]).map(func(e): return e[0])
		most = maxi(most, have.size())
		for n in range(2, 26): close = close and have.has(n)
		for n in have: met[n] = true
	ok.call("in a crowd the closest come every time and everybody within ten", close and met.size() == 199 and most < 70, "%d of 199, at most %d at once" % [met.size(), most])
