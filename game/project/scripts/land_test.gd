class_name LandTest
extends RefCounted
## `--selftest land`: the sums behind land and access, without a server, and what the question "may they" costs.

static func run(ok: Callable) -> void:
	var L := Plots.new()
	var w: int = Data.planets[0].width
	var last := w / 64 - 1
	L.take(0, Plots.num(0, 100, 200), "n:1")
	ok.call("a plot is 64 by 64 on the grid of the discovery squares", L.owner(0, 64, 192) == "n:1" and L.owner(0, 127, 255) == "n:1" and L.owner(0, 128, 200) == "" and L.owner(0, 100, 191) == "" and Plots.num(0, 100, 200) == 1 * 65536 + 3)
	L.take(0, Plots.num(0, w - 1, 200), "n:1")
	ok.call("the world goes around", L.owner(0, -1, 200) == "n:1" and L.owner(0, w - 64, 200) == "n:1" and Plots.beside(0, 3, -1, 0) == last * 65536 + 3 and Plots.beside(0, last * 65536 + 3, 1, 0) == 3 and L.touches(0, 3, "n:1"))
	ok.call("but not over the poles", Plots.beside(0, 5 * 65536, 0, -1) == -1 and Plots.beside(0, 5 * 65536 + int(Data.planets[0].depth) / 64 - 1, 0, 1) == -1)
	L.set_shared(0, 9 * 65536 + 9, ["p:a", "", "", "n:1"])
	ok.call("a shared plot knows its quarters", L.owner(0, 9 * 64 + 1, 9 * 64 + 1) == "p:a" and L.owner(0, 9 * 64 + 40, 9 * 64 + 40) == "n:1" and L.owner(0, 9 * 64 + 40, 9 * 64 + 1) == "" and L.held("n:1") == 9 and L.held("p:a") == 1)
	L.take(0, 20 * 65536 + 20, "p:a")
	L.take(0, 20 * 65536 + 20, "n:1")
	ok.call("land changes hands without being counted twice", L.held("p:a") == 1 and L.held("n:1") == 13 and L.land("n:1", 0).size() == 3 and not L.own.has("p:a"))
	L.give_up(0, 20 * 65536 + 20)
	L.set_shared(0, 9 * 65536 + 9, Plots.NOBODY)
	ok.call("and is given up", L.held("n:1") == 8 and L.empty(0, 20 * 65536 + 20) and L.empty(0, 9 * 65536 + 9) and not L.count.has("p:a"))
	var copy := Plots.new()
	copy.read(str_to_var(var_to_str(L.own)))
	ok.call("it is read again as it was saved", copy.own == L.own and copy.count == L.count and copy.owner(0, 100, 200) == "n:1")

	var now := 1000
	var n := {"members": {"lea": {"role": "leader"}, "off": {"role": "officer"}, "cit": {"role": "citizen"}}, "banned": {"bad": "Bad"}, "envoys": {"env": "Env"}, "relations": {"7": "allied", "8": "friendly", "9": "embargo"},
		"visas": {"vis": {"until": 2000}, "old": {"until": 500}, "ever": {"until": 0}, "emb": {"until": 0}}}
	var r := func(pid: String, nat := "") -> int: return Access.rank("n:1", n, pid, nat, false, now)
	ok.call("a nation sees leader, officer and citizen", r.call("lea") == Access.OWNER and r.call("off") == Access.OFFICER and r.call("cit") == Access.MEMBER)
	ok.call("and enemies, envoys, allies, friends and strangers", r.call("bad") == Access.HOSTILE and r.call("env") == Access.ALLY and r.call("x", "7") == Access.ALLY and r.call("x", "8") == Access.GUEST and r.call("x") == Access.STRANGER and r.call("x", "5") == Access.STRANGER)
	ok.call("a visa counts until it ends, and not under an embargo", r.call("vis") == Access.GUEST and r.call("old") == Access.STRANGER and r.call("ever") == Access.GUEST and r.call("emb", "9") == Access.STRANGER)
	var h := {"trust": {"pal": "Pal"}, "banned": {"bad": "Bad"}}
	ok.call("a person's plot knows its owner, who they trust and who they shut out", Access.rank("p:me", h, "me", "", false, now) == Access.OWNER and Access.rank("p:me", h, "pal", "", false, now) == Access.ALLY and Access.rank("p:me", h, "bad", "", false, now) == Access.HOSTILE and Access.rank("p:me", h, "x", "", true, now) == Access.STRANGER)
	h.friends = true
	ok.call("friends count when the owner says so", Access.rank("p:me", h, "x", "", true, now) == Access.ALLY and Access.rank("p:me", h, "x", "", false, now) == Access.STRANGER)
	ok.call("what an action needs, unless the holder decides", Access.need("n:1", n, "build") == Access.MEMBER and Access.need("n:1", n, "use") == Access.STRANGER and Access.need("p:me", h, "open") == Access.ALLY and Access.need("n:1", {"perm": {"open": Access.GUEST}}, "open") == Access.GUEST)
	ok.call("borders: open, watched, visa, restricted", [0, 1, 2, 3].map(func(b): return Access.need("n:1", {"border": b}, "enter")) == [Access.STRANGER, Access.STRANGER, Access.GUEST, Access.ALLY])
	ok.call("defenses leave guests alone, warn strangers, and answer only enemies unless armed", Access.danger(Access.GUEST, {"border": 2}, "n:1") == 0 and Access.danger(Access.STRANGER, {"border": 2}, "n:1") == 1 and Access.danger(Access.STRANGER, {"border": 2, "armed": true}, "n:1") == 2
		and Access.danger(Access.HOSTILE, {}, "n:1") == 2 and Access.danger(Access.STRANGER, {"armed": true}, "n:1") == 0)

	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var all_painted := true
	for i in Crest.SHAPES.size():
		img.fill(Color(0, 0, 0, 0))
		Crest.paint(img, Rect2i(0, 0, 32, 32), i, 10, 0)
		var a := 0
		var b := 0
		for y in 32: for x in 32:
			if img.get_pixel(x, y).is_equal_approx(Crest.color(10)): a += 1
			elif img.get_pixel(x, y).is_equal_approx(Crest.color(0)): b += 1
		if a < 60 or b < 30 or img.get_pixel(0, 31).a > 0: all_painted = false
	Crest.paint(img, Rect2i(0, 0, 32, 32), Crest.NONE, 1, 2)
	ok.call("every emblem is painted in its two colours, and no emblem paints nothing", all_painted and Crest.ART.size() == Crest.SHAPES.size())

	# 40 nations of 40 people with all the land they may hold, and a player walking through
	var big := Plots.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 40: for j in 61 * 40: big.take(0, (i * 60 + j % 50) * 65536 + 100 + j / 50, "n:%d" % i)
	var recs := {}
	for i in 40:
		var m := {}
		for j in 40: m["p%d" % j] = {"role": "citizen"}
		recs["n:%d" % i] = {"members": m, "visas": {}, "banned": {}, "envoys": {}, "relations": {}}
	var xs := PackedInt32Array()
	for i in 20000: xs.append(rng.randi_range(0, 2400 * 64))
	var yes := 0
	var us := INF
	for turn in 5: # the best round counts, so other work on this computer doesn't
		var t := Time.get_ticks_usec()
		for i in 20000:
			var o := big.owner(0, xs[i], 6400 + (i & 2047))
			if o == "" or Access.rank(o, recs[o], "p7", "", false, now) >= Access.need(o, recs[o], "build"): yes += 1
		us = minf(us, float(Time.get_ticks_usec() - t) / 20000.0)
	print("NOTE land: 97,600 plots of 40 nations; \"may they build here\" takes %.2f microseconds" % us)
	ok.call("\"may they build here\" stays under 5 microseconds with 97,600 plots", us < 5.0 and yes > 0, "%.2f" % us)
	_stored(ok)

## The ground stored under buildings is taken from loaded land where that is untouched. It has to be the same to the last byte.
static func _stored(ok: Callable) -> void:
	for body in ["earth", "aeris"]:
		var w := Data.make_world(body)
		var at := Vector2i(1300, 1330)
		for x in 4: w.ensure(at.x + x, at.y)
		var y := w.height(at.x * 32 + 40, at.y * 32 + 5)
		var dug := w.set_block(at.x * 32 + 40, y, at.y * 32 + 5, 0) # the second column is built on
		for x in 5: w.ask_land(at.x + x, at.y, false) # the last one is not loaded
		var got := {}
		for i in 400:
			var a: Array = w.take_land()
			for j in range(0, a.size(), 3): got[a[j] - at.x] = Land.unpack(a[j + 2])
			if got.size() == 5: break
			OS.delay_msec(10)
		ok.call("stored ground of %s is what nature made, loaded, built on or neither" % body, dug and range(5).all(func(x): return got.get(x) == w.land(at.x + x, at.y)))
