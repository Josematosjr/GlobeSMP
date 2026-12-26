class_name TrainingTest
extends RefCounted
## Checks of the training yard that need no server, run with `-- --selftest training`. A visit: arenatest.gd.

static func run(ok: Callable) -> void:
	var st := Stage.new(1)
	var t0 := Time.get_ticks_usec()
	Training.raise(st)
	ok.call("the yard is worked out quickly", Time.get_ticks_usec() - t0 < 400000, "%d ms" % ((Time.get_ticks_usec() - t0) / 1000))
	for d in Training.DRILLS:
		var things: Array = d.inv.map(func(e): return e[0]) + ([d.off] if d.has("off") else []) + [d.icon]
		ok.call("%s: everything one gets exists" % d.name, things.all(func(id): return Data.items.has(id)), str(things))
		var course := Training.course(d.id)
		var sum := 0.0
		var sec := 0.0
		var bad := []
		var close := []
		for g in course:
			sec += g.sec
			for i in g.list.size():
				var t: Dictionary = g.list[i]
				sum += t.share
				if not Data.animal_by_id.has("training_" + t.kind): bad.append(t.kind)
				for lane in Training.COURTS: for x in [-t.get("rail", 0), 0, t.get("rail", 0)]:
					var p: Vector3 = Training.mid(lane) + Vector3(t.at.x + x, t.at.y - 1.0, t.at.z)
					if st.block(floori(p.x), floori(p.y), floori(p.z)) != 0: bad.append([t.kind, p])
				for j in i: if g.list[j].at.distance_to(t.at) < 1.3: close.append([t.kind, t.at, g.list[j].at])
				if d.get("line", false) and t.at.z > 0.0: bad.append(["behind the counter", t.at])
		ok.call("%s: every target stands free" % d.name, bad.is_empty(), str(bad))
		ok.call("%s: and none in another" % d.name, close.is_empty(), str(close))
		ok.call("%s: it is worth 1,000 points" % d.name, is_equal_approx(sum, Training.FULL) or d.has("bolts"), "%.1f, %.0f s at most" % [sum, sec])
		ok.call("%s: the medals go up" % d.name, d.medals[0] < d.medals[1] and d.medals[1] < d.medals[2] and d.medals[2] < Training.FULL and Training.medal(d.id, d.medals[1]) == 2)
		ok.call("%s: always the same course" % d.name, str(course) == str(Training.course(d.id)))
	for i in Training.COURTS: for d in Training.DRILLS:
		var p := Training.start(i, d.id)
		if st.block(floori(p.x), 1, floori(p.z)) != 0 or st.block(floori(p.x), 0, floori(p.z)) == 0: ok.call("one begins on free ground", false, str(p))
	var n := 0
	for k in st.cols: n += st.cols[k].size()
	ok.call("the yard is small enough to send", n < 45000, "%d blocks in %d columns" % [n, st.cols.size()])
