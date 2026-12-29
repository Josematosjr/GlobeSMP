extends ServerPart
## The ranking of the Colosseum and finding somebody of the same strength to fight. The match itself: round_arena.gd,
## how the number moves: scripts/ranks.gd. Only matches that were opened as "It counts" change it.

const TOP := 10
const AGAIN := [1.0, 0.6, 0.3, 0.1, 0.0] ## what the same two count for each other, by how often they met today

var folk := {} ## player id -> {name, rate, games, wins, cups}, saved in the world
var waits: Array = [] ## those who look for an opponent: {p, since}
var met := {} ## "id id" -> how often today
var day := 0
var due := 0.0

func start() -> void: folk = s.store.things("fighters")
func kinds() -> Dictionary: return {"fighters": folk}
func acts() -> Dictionary: return {"arena_find": 1, "arena_ranks": 0}
func left(p: Dictionary) -> void: _off(p)

func rate_of(id: String) -> float: return float(folk.get(id, {}).get("rate", Ranks.START))
func _one(id: String, name_: String) -> Dictionary:
	if not folk.has(id): folk[id] = {"rate": Ranks.START, "games": 0, "wins": 0, "cups": 0}
	folk[id].name = name_
	return folk[id]

func facts(p: Dictionary) -> Array:
	if not folk.has(p.id): return []
	var a: Dictionary = folk[p.id]
	return [["r_champion", "In the Colosseum", "%s, %d" % [Ranks.name_of(a.rate)[0], roundi(a.rate)]]]

# ------------------------------------------------------------------ the number
## A match that counts is over. ranks as for Round.finish(); what changed is added to the notes.
func rated(r: Round, ranks: Array) -> void:
	var list := []
	for e in ranks:
		var q := r.seat(e.id)
		if q.bot: continue
		var a := _one(e.id, q.name)
		list.append({"id": e.id, "rate": float(a.rate), "games": int(a.games), "place": int(e.place) if q.state != "out" else 99, "e": e})
	if list.size() < 2: return
	if s.today() != day:
		day = s.today()
		met.clear()
	var pair := func(i: int, j: int) -> String: return "%s %s" % ([list[i].id, list[j].id] if list[i].id < list[j].id else [list[j].id, list[i].id])
	var change := Ranks.change(list, func(i, j): return AGAIN[mini(met.get(pair.call(i, j), 0), AGAIN.size() - 1)])
	for i in list.size():
		for j in i: met[pair.call(i, j)] = met.get(pair.call(i, j), 0) + 1
		var a: Dictionary = folk[list[i].id]
		var was: String = Ranks.name_of(a.rate)[0]
		a.rate = maxf(Ranks.LEAST, a.rate + change[i])
		a.games += 1
		if list[i].place == 1:
			a.wins += 1
			if r.mode == "cup": a.cups += 1
		s.mark("fighters", list[i].id)
		list[i].e.note += ", ranking %+d" % roundi(change[i])
		var p: Dictionary = s.by_id.get(list[i].id, {})
		var now: Array = Ranks.name_of(a.rate)
		if p and now[0] != was and change[i] > 0.0:
			s.part("news").alert(p, {"id": "rank", "title": now[0], "text": "The Colosseum knows your name.", "icon": "r_champion", "color": now[1], "seconds": 8, "keep": 1800})

func tell(p: Dictionary) -> void:
	var order := folk.keys()
	order.sort_custom(func(x, y): return folk[x].rate > folk[y].rate)
	s.send(p, "ranks", {"top": order.slice(0, TOP).map(func(id): return [folk[id].name, roundi(folk[id].rate), folk[id].wins, id == p.id]), "rate": roundi(rate_of(p.id)), "games": folk.get(p.id, {}).get("games", 0), "place": order.find(p.id) + 1, "waits": waits.any(func(w): return w.p == p), "others": waits.size()})

# ------------------------------------------------------------------ finding an opponent
func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"arena_ranks": tell(p)
		"arena_find":
			var on: bool = a[0] is bool and a[0]
			_off(p)
			if on:
				var games = s.part("games")
				if p.tut >= 0: return s.tell(p, "Finish the tutorial first, then the Colosseum is open to you.", "#ffd27a")
				if not Games.anywhere and games.door(p, "arena").is_empty(): return s.tell(p, "Ranked matches are found at the Colosseum. The page Games of the menu shows the way.", "#ffd27a")
				if games.round_of(p): return s.tell(p, "You are in a game already.", "#ffd27a")
				waits.append({"p": p, "since": s.time, "told": false})
				s.tell(p, "You are on the list. Go on playing, you are taken to the Colosseum when somebody of your strength is there.", "#ffd27a")
			for w in waits: tell(w.p)
			tell(p)
func _off(p: Dictionary) -> void: waits = waits.filter(func(w): return w.p != p)

func step(dt: float) -> void:
	if waits.size() < 2: return
	due -= dt
	if due > 0.0: return
	due = 1.0
	var games = s.part("games")
	waits = waits.filter(func(w): return w.p.ready and games.round_of(w.p) == null)
	var free := waits.filter(func(w): return games.trouble(w.p) == "")
	var best := []
	for i in free.size(): for j in i:
		var a: float = rate_of(free[i].p.id)
		var b: float = rate_of(free[j].p.id)
		if Ranks.fits(a, b, s.time - minf(free[i].since, free[j].since)) and (best.is_empty() or absf(a - b) < best[0]): best = [absf(a - b), free[i], free[j]]
	if best.is_empty(): return
	var two := [best[2].p, best[1].p]
	for p in two: _off(p)
	if games.arrange(two, "arena", {"mode": "ffa", "goal": 2, "rated": "yes"}) == null:
		for p in two: s.tell(p, "The match could not begin. You are off the list.", "#ffd27a")
		return
	for i in 2: s.tell(two[i], "%s waits for you in the Colosseum." % two[1 - i].name, "#ffd27a")
