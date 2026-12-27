extends Round
## Showpiece, the building game: choose a theme, build it, visit every plot and give stars. What may be built where, and
## what the jury likes, is in showground.gd. Blocks go straight onto the stage: nothing is taken from anybody, nothing
## falls, grows, burns or is saved, and all of it is gone afterwards.

var state := Showground.CHOOSE
var ends := 0.0
var plots := 0
var plot: Array = [] ## of each seat
var done: Array = [] ## seats who say that they are finished
var themes: Array = []
var wish: Array = [] ## which theme each seat wants, -1 none
var theme := ""
var built: Array = [] ## for each plot {place: block} of what differs from the empty ground
var steps: Array = [] ## for each plot what can be taken back: [[place, block before], ...]
var tour: Array = [] ## the plots that are visited, in turn
var stop := -1
var shown := false ## the stars of this stop are told
var stars: Array = [] ## of each seat for this stop, 0 none yet
var scores := {} ## plot -> {stars, jury, score}
var budget := {} ## player id -> [how much they changed lately, when]

func set_() -> Dictionary: return Showground.setting(str(options.setting))
func index(p: Dictionary) -> int: return seats.find(seat(p.id))

func ready_up() -> void:
	var team := int(options.team)
	plots = ceili(seats.size() / float(team))
	plot = range(seats.size()).map(func(i): return i / team)
	var all: Array = Showground.data().themes.duplicate()
	themes = []
	for i in 3: themes.append(all.pop_at(rng.randi() % all.size()))
	done = []
	wish = seats.map(func(_q): return -1)
	built = range(plots).map(func(_i): return {})
	steps = range(plots).map(func(_i): return [])
	scores = {}
	tour = []
	stop = -1
	theme = ""
	state = Showground.CHOOSE
	ends = 0.0
	raise(func(st: Stage) -> void: Showground.build(st, plots, set_()))
	for i in seats.size(): _place(i)

func _place(i: int) -> void:
	var p := who(seats[i])
	if p.is_empty(): return
	var k: int = plot[i]
	var m := Showground.mid(k, plots)
	lend(p, {"b": Station.body(), "pos": spot(Vector3(m.x + (i % int(options.team)) * 2.0, 1.0, 3.0 * signf(m.z))), "yaw": Showground.turn(k), "creative": true, "inv": set_().get("kit", Showground.data().kit).map(func(id): return [id, 64])})

func begin() -> void: _to(Showground.CHOOSE, Showground.CHOICE)

func _to(what: int, seconds: float) -> void:
	state = what
	ends = s.time + seconds / Games.haste
	_tell()
func _tell() -> void: for p in here(): show(p)

func facts(p: Dictionary) -> Dictionary:
	var out := {"slot": stage.slot, "state": state, "ends": ends, "plots": plots, "plot": plot, "done": done, "themes": themes, "wish": wish, "theme": theme, "me": index(p), "setting": options.setting, "scores": {}}
	if state >= Showground.TOUR:
		out.tour = tour.size()
		out.stop = stop
		out.shown = shown
		if stop >= 0 and stop < tour.size(): out.at = tour[stop]
		out.gave = stars[out.me] if out.me >= 0 and stars else 0
		out.votes = _voters().filter(func(i): return stars[i] > 0).size() if stars else 0
		out.voters = _voters().size()
		out.scores = scores # only of the plots that were judged already
	return out

# ------------------------------------------------------------------ all the time
func tick(_dt: float) -> void:
	for p in here(): if p.b == Station.body() and p.pos[1] < Stage.MID.y - 24: _back(p) # fell off
	match state:
		Showground.CHOOSE: if s.time >= ends or _present().all(func(i): return wish[i] >= 0): _start()
		Showground.BUILD:
			var l := _present()
			if s.time >= ends or l.all(func(i): return i in done): _visit()
		Showground.TOUR:
			if not shown and (s.time >= ends or _voters().all(func(i): return stars[i] > 0)): _judge()
			elif shown and s.time >= ends: _next()

func _present() -> Array: return range(seats.size()).filter(func(i): return seats[i].state == "in")
func _voters() -> Array: return _present().filter(func(i): return stop >= 0 and stop < tour.size() and plot[i] != tour[stop])
func _back(p: Dictionary) -> void:
	var i := index(p)
	var k: int = plot[i] if i >= 0 else 0
	move(p, Station.body(), spot(Vector3(Showground.mid(k, plots).x, 1.5, 0)), Showground.turn(k))

func _start() -> void:
	var n := [0, 0, 0]
	for w in wish: if w >= 0: n[w] += 1
	var top: Array = range(3).filter(func(i): return n[i] == n.max())
	theme = themes[top[rng.randi() % top.size()]]
	_to(Showground.BUILD, float(options.time) * 60.0)

# ------------------------------------------------------------------ building
func allows(p: Dictionary, kind: String, a: Array) -> bool:
	match kind:
		"move", "close", "put_back": return true
		"take_creative": return a.size() == 2 and Showground.may(str(a[0]))
		"drop": # nothing lies around here, it is just gone
			if a.size() and a[0] is int and a[0] >= 0 and a[0] < Game.INV:
				p.inv[a[0]] = null
				p.inv_dirty = true
		"place": if _numbers(a, 3): _put(p, _cell(a), posmod(int(a[3]), 4) if a.size() > 3 else 0, 0)
		"home_place": if _numbers(a, 5): _put(p, _cell(a), posmod(int(a[3]), 4), 1 if int(a[4]) else 0)
		"break": if _numbers(a, 3): _dig(p, _cell(a))
	return false

func _numbers(a: Array, n: int) -> bool: return a.size() >= n and a.slice(0, n).all(func(x): return x is int or x is float)
func _cell(a: Array) -> Vector3i: return Vector3i(int(a[0]), int(a[1]), int(a[2])) - Vector3i(Stage.MID.x, Stage.MID.y, Stage.MID.z + stage.slot * Stage.APART)
func _world(c: Vector3i) -> Vector3i: return c + Vector3i(Stage.MID.x, Stage.MID.y, Stage.MID.z + stage.slot * Stage.APART)

## May this player build now, and not faster than hands can?
func _busy(p: Dictionary, n: float) -> bool:
	var i := index(p)
	if state != Showground.BUILD or i < 0 or seats[i].state != "in": return true
	var b: Array = budget.get(p.id, [0.0, s.time])
	b = [maxf(0.0, b[0] - (s.time - b[1]) * 15.0) + n, s.time]
	if b[0] > 30.0: return true
	budget[p.id] = b
	return false

func _put(p: Dictionary, at: Vector3i, turn: int, flip: int) -> void:
	var it = p.inv[p.slot]
	var cells := [[at, 0]]
	if it != null and Showground.may(it[0]):
		var b: Dictionary = Data.blocks[Data.bid(Data.item(it[0]).places)]
		var w: GlobeWorld = s.world(Station.body())
		var at_w := _world(at)
		var ok := true
		if b.get("hold", false):
			var how := Pieces.hold(w, b.id, at_w, turn, flip)
			ok = not how.is_empty()
			if ok: turn = how[0]; flip = how[1]
		if b.get("piece", false):
			var old: Dictionary = Data.blocks[maxi(0, stage.block(at.x, at.y, at.z))]
			cells = [[at, Data.bid(b.cut)]] if b.has("slab") and old.get("of") == b.id else Pieces.plan(b.id, at, turn, flip)
		else: cells = [[at, Data.turned(b.num, turn)]]
		var half: bool = b.has("slab") and cells.size() == 1 and cells[0][1] == Data.bid(b.get("cut", ""))
		var i := index(p)
		for c in cells:
			var was := stage.block(c[0].x, c[0].y, c[0].z)
			if i < 0 or not Showground.holds(plot[i], plots, c[0]) or not (half or Pieces.gives_way(was) or not Data.fills(was)) or _inside(c[0], c[1]): ok = false
		if ok and s.reach_ok(p, at_w.x, at_w.y, at_w.z) and not _busy(p, 1.0): return _change(plot[i], cells)
	for c in cells: _undo(p, c[0]) # the player's own game shows it already
	
func _inside(c: Vector3i, id: int) -> bool: ## would somebody be stuck in it?
	if not Data.blocks[id].solid: return false
	for q in here():
		var l := Stage.local(stage.slot, q.pos)
		if absf(l.x - c.x - 0.5) < 0.75 and absf(l.z - c.z - 0.5) < 0.75 and l.y < c.y + 0.95 and l.y + 1.75 > c.y: return true
	return false

func _undo(p: Dictionary, c: Vector3i) -> void:
	var w := _world(c)
	s.undo(p, w.x, w.y, w.z)

func _dig(p: Dictionary, at: Vector3i) -> void:
	var i := index(p)
	var id := stage.block(at.x, at.y, at.z)
	var w := _world(at)
	if id <= 0 or i < 0 or not Showground.holds(plot[i], plots, at) or not s.reach_ok(p, w.x, w.y, w.z) or _busy(p, 1.0): return
	_change(plot[i], _all_of(at, id).filter(func(c): return Showground.holds(plot[i], plots, c)).map(func(c): return [c, 0]))

## All cells of the piece that this block belongs to.
func _all_of(at: Vector3i, id: int) -> Array:
	var b: Dictionary = Data.blocks[id]
	if not b.has("at"): return [at]
	var root := Pieces.root(at, id)
	var out := [at]
	for i in b.at.size():
		var c: Vector3i = root + Pieces.around(b.at[i], b.get("turn", 0))
		if c != at and Data.base(stage.block(c.x, c.y, c.z)) == Data.base(id): out.append(c)
	return out

func _change(k: int, cells: Array, back := false) -> void:
	var before := []
	var list := []
	for c in cells:
		var was := stage.block(c[0].x, c[0].y, c[0].z)
		if was == c[1]: continue
		before.append([c[0], was])
		list.append([c[0].x, c[0].y, c[0].z, c[1]])
		if c[1] == Showground.ground(c[0].y, set_()): built[k].erase(c[0])
		else: built[k][c[0]] = c[1]
	if list.is_empty(): return
	stage.change(s, list)
	if back: return
	steps[k].append(before)
	if steps[k].size() > 120: steps[k].pop_front()

## Fills everything between two corners with what the player holds, or empties it with "" .
func _fill(p: Dictionary, a: Vector3i, b: Vector3i, item: String) -> void:
	var i := index(p)
	var lo := Vector3i(mini(a.x, b.x), mini(a.y, b.y), mini(a.z, b.z))
	var hi := Vector3i(maxi(a.x, b.x), maxi(a.y, b.y), maxi(a.z, b.z))
	var size := hi - lo + Vector3i.ONE
	if i < 0 or not Showground.holds(plot[i], plots, lo) or not Showground.holds(plot[i], plots, hi): return
	if size.x * size.y * size.z > Showground.FILL: return s.tell(p, "That is too much at once. Take a smaller part.", "#ffd27a")
	var id := 0
	if item != "":
		if not Showground.may(item): return
		var bl: Dictionary = Data.blocks[Data.bid(Data.item(item).places)]
		if bl.shape != "cube" and bl.shape != "liquid": return s.tell(p, "Only full blocks can fill a space.", "#ffd27a")
		id = bl.num
	if _busy(p, 10.0): return
	var cells := []
	for x in range(lo.x, hi.x + 1): for y in range(lo.y, hi.y + 1): for z in range(lo.z, hi.z + 1):
		var c := Vector3i(x, y, z)
		if not _inside(c, id): cells.append([c, id])
	_change(plot[i], cells)

# ------------------------------------------------------------------ what players ask for
func act(q: Dictionary, what: String, a: Array) -> void:
	var i := seats.find(q)
	if q.state != "in": return
	match what:
		"wish":
			if state == Showground.CHOOSE and a.size() and a[0] is int and a[0] >= 0 and a[0] < 3 and wish[i] != a[0]:
				wish[i] = a[0]
				tell("wish", {"wish": wish})
		"done":
			if state != Showground.BUILD: return
			if i in done: done.erase(i)
			else: done.append(i)
			tell("done", {"done": done})
		"fill": if state == Showground.BUILD and a.size() == 7 and _numbers(a, 6): _fill(who(q), Vector3i(int(a[0]), int(a[1]), int(a[2])), Vector3i(int(a[3]), int(a[4]), int(a[5])), str(a[6]))
		"back":
			var k: int = plot[i]
			if state != Showground.BUILD or steps[k].is_empty() or _busy(who(q), 1.0): return
			_change(k, steps[k].pop_back().filter(func(c): return not _inside(c[0], c[1])), true)
		"stars":
			if state == Showground.TOUR and not shown and a.size() and a[0] is int and a[0] >= 1 and a[0] <= 5 and i in _voters():
				stars[i] = a[0]
				tell("votes", {"votes": _voters().filter(func(j): return stars[j] > 0).size(), "voters": _voters().size()})

# ------------------------------------------------------------------ the tour
func _visit() -> void:
	tour = range(plots).filter(func(k): return not built[k].is_empty())
	for i in range(tour.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: int = tour[i]
		tour[i] = tour[j]
		tour[j] = t
	stop = -1
	_next()

func _next() -> void:
	stop += 1
	if stop >= tour.size(): return _over()
	shown = false
	stars = seats.map(func(_q): return 0)
	_gather(tour[stop])
	_to(Showground.TOUR, Showground.LOOK if not _voters().is_empty() else Showground.LOOK * 0.4) # alone with the jury

func _gather(k: int) -> void: ## everybody in front of this plot
	var l := here()
	for n in l.size():
		move(l[n], Station.body(), spot(Showground.stand(k, plots, n, l.size())), Showground.turn(k))
		s.send(l[n], "games", {"k": "fly", "may": true, "on": true})

func _judge() -> void:
	shown = true
	var k: int = tour[stop]
	var given := stars.filter(func(n): return n > 0)
	var jury := Showground.jury(built[k])
	scores[k] = {"stars": given, "jury": jury, "score": Showground.score(given, jury)}
	_to(Showground.TOUR, Showground.TELL)

func _over() -> void:
	var l := range(seats.size()).filter(func(i): return seats[i].state != "out")
	var worth := func(i): return snappedf(scores[plot[i]].score, 0.01) if scores.has(plot[i]) else 0.0
	l.sort_custom(func(a, b): return worth.call(a) > worth.call(b))
	var ranks := []
	for n in l.size():
		var i: int = l[n]
		var v: float = worth.call(i)
		ranks.append({"id": seats[i].id, "place": ranks[-1].place if n > 0 and is_equal_approx(worth.call(l[n - 1]), v) else n + 1, "note": "%.1f stars" % v if v > 0 else "nothing built"})
		if v > 0 and not who(seats[i]).is_empty(): hub.best(who(seats[i]), "showpiece", v, false)
	state = Showground.END
	if l and scores.has(plot[l[0]]):
		stop = tour.find(plot[l[0]])
		_gather(plot[l[0]])
	_tell()
	finish(ranks)

# ------------------------------------------------------------------ coming and going
func watch(p: Dictionary) -> void:
	lend(p, {"b": Station.body(), "pos": spot(Vector3(0, 9, 0)), "fly": true, "unseen": true})
func back(q: Dictionary) -> void:
	_place(seats.find(q))
	if state >= Showground.TOUR and stop >= 0 and stop < tour.size(): _gather(tour[stop])
func gone(q: Dictionary) -> void:
	done.erase(seats.find(q))
