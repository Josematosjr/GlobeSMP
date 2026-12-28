class_name GuideTest
extends RefCounted
## The way into the station from every pad is free, and every place of the guide is where the guide says and can be reached
## from everywhere: `-- --selftest guide`.

static func run(ok: Callable) -> void:
	var places: Dictionary = Guide.data().places
	var listed := []
	for g in Guide.data().groups: listed.append_array(g[1])
	ok.call("every place of the guide is on its screen", listed.size() == places.size() and listed.all(func(id): return places.has(id)))
	ok.call("every sign of it has a picture and words", places.values().all(func(q): return Glyph.ART.has(q.icon) and q.text != "" and q.get("tip", "") != ""))
	# from the pads into the station
	var shut := []
	var narrow := []
	for pad in Station.pads():
		var deg := 15.0 + 30.0 * int(pad.pier)
		var way := Guide.walk([pad.pos[0], 108.0, pad.pos[2]], Guide.polar(deg, 166.0, 108.0))
		if way.is_empty() or Guide.far(way) > 110.0: shut.append(int(pad.id) + 1)
	for i in 12:
		for r in range(170, 200, 1):
			var free := 0
			for k in range(-4, 5):
				var a := deg_to_rad(15.0 + 30.0 * i)
				var at := Vector2(256.0 + sin(a) * r + cos(a) * k, 256.0 - cos(a) * r + sin(a) * k)
				if Guide.room(2, int(at.x), int(at.y)) > 0: free += 1
			if free < 7: narrow.append("%s at %d: %d" % ["ABCDEFGHIJKL"[i], r, free])
	ok.call("from every pad one walks straight into the station", shut.is_empty() and Station.pads().size() > 40, str(shut))
	ok.call("nothing stands in the way in at any dock", narrow.is_empty(), str(narrow.slice(0, 8)))
	# the ways
	var bad := []
	var walls := []
	var slow := 0
	var most := 0.0
	for id in places:
		if not places[id].has("pos"): continue
		var to: Array = places[id].pos
		var g := Guide.ground(Guide.level(to), to[0], to[2])
		if g.x < 0 or Vector2(g).distance_to(Vector2(to[0], to[2])) > 2.5: bad.append(id + " is no place to stand")
		for from in Station.data().places:
			var t := Time.get_ticks_msec()
			var p := Guide.plan(Station.place(from).pos, to)
			if from != "concourse": slow = maxi(slow, Time.get_ticks_msec() - t)
			if p.way.is_empty(): bad.append("%s from %s" % [id, from])
			else: most = maxf(most, Guide.far(p.way))
			for v: Vector3 in p.way: if Guide.room(Guide.level([v.x, v.y, v.z]), int(v.x), int(v.z)) == 0 and v.x < 390.0: walls.append("%s from %s at %s" % [id, from, v])
			if p.via:
				var rest := Guide.plan(Station.place(p.via).pos, to)
				if rest.via != "" or rest.way.is_empty(): bad.append("%s from %s needs two gates" % [id, from])
	ok.call("every place can be reached from every stop, with one gate at most", bad.is_empty(), "%s, longest walk %d blocks, slowest search %d ms" % [str(bad.slice(0, 6)), most, slow])
	ok.call("no way leads through a wall", walls.is_empty(), "%d %s" % [walls.size(), str(walls.slice(0, 4))])
	# the places are where the people and things are
	var there := {"trader": "dobb", "accessories": "ixa", "barber": "sorrel", "baker": "orrin", "smith": "juno", "curios": "quill", "shipyard": "brakka", "clothes": "vessa"}
	var gone := []
	var folk: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/aliens.json")).people
	for id in there:
		var who: Dictionary = folk.filter(func(q): return q.id == there[id])[0]
		var at := Guide.polar(who.spot[2], who.spot[3], places[id].pos[1])
		if Space.dist(at, places[id].pos) > 6.5: gone.append("%s %.1f" % [id, Space.dist(at, places[id].pos)])
	var desk: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json")).offices[0].at
	if Space.dist([desk[0], desk[1], desk[2]], places.work.pos) > 5.0: gone.append("work")
	for b in Station.data().black.boards: if Space.dist([b[0], b[1], b[2]], places.bounty.pos) < 4.0: there.bounty = true
	ok.call("the guide leads to where they really are", gone.is_empty() and there.has("bounty"), str(gone))
	var names := {}
	for id in Station.data().places: names[id] = Guide.district(Station.place(id).pos)
	ok.call("every part of the station has its name in the corner", names.market == Station.place("market").name and names.dock4 == "Dock E" and names.hangar == Station.place("hangar").name and names.homes == Station.place("homes").name, str(names))
