extends ServerPart
## Fishing. The rod is thrown by the client, the server decides what bites and when, the client plays the pull, and the
## server checks that nobody lands a fish faster than it can be done. Now and then a small contest starts by itself.

const SOON := [4.0, 14.0]
const CONTEST := 360.0
const PRIZE := [60, 30, 15]
var dice := RandomNumberGenerator.new()
var lines := {} ## peer -> {pos, at (time of the bite), told, fish, cm, hooked}
var best := {} ## fish id -> {"cm", "by"}: the longest on this server
var contest := {}
var next := 0.0
var wish := "" ## /fish: the next bite is this one

func start() -> void:
	Fishes.start()
	dice.randomize()
	best = s.store.things("fish")
	next = s.time + 900.0
func kinds() -> Dictionary: return {"fish": best}
func fresh() -> Dictionary: return {"log": {}}
func joined(p: Dictionary) -> void: s.send(p, "fish_log", [mine(p).log, best])
func left(p: Dictionary) -> void: _in(p)

func facts(p: Dictionary) -> Array: return [["fish", "Kinds of fish caught", "%d of %d" % [mine(p).log.size(), Fishes.list.size()]]]
func acts() -> Dictionary: return {"fish_cast": 1, "fish_pull": 0, "fish_end": 1}
func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"fish_cast":
			_in(p)
			if p.b < 0 or p.veh != "" or s.part("combat").held(p).get("id", "") != "fishing_rod" or not a[0] is Array or a[0].size() != 3: return
			var at := [float(a[0][0]), float(a[0][1]), float(a[0][2])]
			if Vector3(Space.wrap_dx(Data.planets[p.b], at[0] - p.pos[0]), at[1] - p.pos[1], at[2] - p.pos[2]).length() > Fishes.FAR + 3.0: return
			if not Fishes.water(s.world(p.b), int(floor(at[0])), int(floor(at[1])), int(floor(at[2]))): return
			lines[p.peer] = {"pos": at, "at": s.time + _wait(p), "told": false, "hooked": false}
			_show(p, at)
		"fish_pull":
			if not lines.has(p.peer): return
			var l: Dictionary = lines[p.peer]
			if not l.told or l.hooked: return _in(p)
			l.hooked = true
			l.since = s.time
			if int(l.get("fight", 0)) == 0: _landed(p, l)
			else: s.send(p, "fish_on", l.fight)
		"fish_end":
			if not lines.has(p.peer) or not lines[p.peer].hooked: return
			var l: Dictionary = lines[p.peer]
			if a[0] and s.time - l.since > 1.0 + 0.4 * int(l.fight): _landed(p, l)
			else: _in(p)

func _wait(p: Dictionary) -> float: return dice.randf_range(SOON[0], SOON[1]) * (0.75 if _night(p) else 1.0)
func _night(p: Dictionary) -> bool: return Creatures.dark(Data.planets[p.b], p.pos[0], s.time)

func _show(p: Dictionary, at) -> void: s.part("combat").near(p.b, p.pos, 60.0, "fish_line", [p.peer, at])

func _in(p: Dictionary) -> void:
	if not lines.has(p.peer): return
	lines.erase(p.peer)
	if p.b >= 0: _show(p, null)

func step(_dt: float) -> void:
	if lines.is_empty() and contest.is_empty(): return
	for peer in lines.keys():
		if not s.players.has(peer):
			lines.erase(peer)
			continue
		var p: Dictionary = s.players[peer]
		var l: Dictionary = lines[peer]
		if p.b < 0 or s.part("combat").held(p).get("id", "") != "fishing_rod" or Vector3(Space.wrap_dx(Data.planets[p.b], l.pos[0] - p.pos[0]), l.pos[1] - p.pos[1], l.pos[2] - p.pos[2]).length() > Fishes.FAR + 10.0 or (l.hooked and s.time - l.since > 60.0): _in(p)
		elif not l.told and s.time >= l.at:
			_choose(p, l)
			l.told = true
			s.part("combat").near(p.b, l.pos, 60.0, "fish_bite", peer)
		elif l.told and not l.hooked and s.time > l.at + Fishes.WINDOW + 0.35: # a moment more for a slow connection
			l.told = false
			l.at = s.time + _wait(p)
	if not contest.is_empty() and s.time > contest.until: _prizes()

func _choose(p: Dictionary, l: Dictionary) -> void:
	l.what = "fish"
	l.fight = 0
	var r := dice.randf() if wish == "" else 1.0
	if r < 0.05: l.what = "junk"
	elif r < 0.08: l.what = "bottle"
	elif r < 0.095: l.what = "chest"
	if l.what != "fish": return
	var b: String = Data.biome_info(Data.planets[p.b].id, s.world(p.b).biome(int(l.pos[0]), int(l.pos[2]))).id
	var all := [Fishes.by_id[wish]] if Fishes.by_id.has(wish) else Fishes.bites(Data.planets[p.b].id, b, _night(p))
	if all.is_empty():
		l.what = "junk"
		return
	var n := 0
	for f in all: n += Fishes.WEIGHT[f.rare]
	n = dice.randi() % n
	for f in all:
		n -= Fishes.WEIGHT[f.rare]
		if n < 0:
			l.fish = f
			break
	l.cm = snappedf(lerpf(l.fish.cm[0], l.fish.cm[1], pow(dice.randf(), 1.8)), 0.1)
	l.fight = int(l.fish.fight)
	wish = ""

func _landed(p: Dictionary, l: Dictionary) -> void:
	_in(p)
	var got := {"what": l.what, "pos": l.pos}
	match l.what:
		"junk":
			var j: Array = [["stick", "A stick. It fought bravely."], ["leather", "Half a boot. The other half got away."], ["dried_kelp", "Weeds. The sea is tidying up."], ["paper", "A very wet newspaper. Rain is expected."]][dice.randi() % 4]
			s.give(p, j[0], 1)
			got.text = j[1]
			got.item = j[0]
		"bottle":
			got.text = "A bottle with a map in it." if s.part("treasure").draw(p, null, [260, 700]) else "An empty bottle. Somebody was faster."
		"chest":
			got.pay = dice.randi_range(25, 60)
			got.text = "A small box, and it rattles."
			s.pay("globe", p.id, got.pay, "treasure")
		"fish":
			var f: Dictionary = l.fish
			var m: Dictionary = mine(p).log
			var had: Array = m.get(f.id, [0, 0.0])
			got.merge({"fish": f.id, "cm": l.cm, "first": int(had[0]) == 0, "longer": int(had[0]) > 0 and l.cm > float(had[1])})
			if got.first:
				got.pay = Fishes.FIRST[f.rare]
				s.pay("globe", p.id, got.pay, "fish")
			m[f.id] = [int(had[0]) + 1, maxf(float(had[1]), l.cm)]
			s.give(p, "raw_fish", 1 + int(l.cm > 60.0) + int(l.cm > 140.0))
			if l.cm > float(best.get(f.id, {}).get("cm", 0.0)):
				got.record = best.has(f.id) and best[f.id].by != p.name
				best[f.id] = {"cm": l.cm, "by": p.name}
				s.mark("fish", f.id)
				for q in s.players.values(): if q.ready: s.send(q, "fish_best", [f.id, best[f.id]])
			s.did(p, "catch", f.id, 1)
			_enter(p, f, l.cm)
	p.dirty = true
	s.send(p, "fish_got", got)

# ------------------------------------------------------------------ the contest: who lands the longest in six minutes
func _enter(p: Dictionary, f: Dictionary, cm: float) -> void:
	if contest.is_empty():
		if s.time < next or dice.randf() > 0.3: return
		contest = {"b": p.b, "until": s.time + CONTEST, "best": {}, "names": {}}
		for q in s.players.values(): if q.ready and q.b == p.b: s.part("news").alert(q, {"id": "contest", "title": "Fishing contest", "text": "The longest fish of the next six minutes wins %d credits. Any water on %s will do." % [PRIZE[0], Data.planets[p.b].name], "icon": "fish", "color": "#6fd3ff", "seconds": 12})
	if contest.b != p.b: return
	if cm > contest.best.get(p.id, [0.0])[0]: contest.best[p.id] = [cm, p.name, f.name]
	var l := _order()
	for i in l.size():
		if s.by_id.has(l[i]): s.part("news").track(s.by_id[l[i]], "contest", {"title": "Fishing contest", "text": "You are number %d. In front: %s, %d cm" % [i + 1, contest.best[l[0]][1], int(contest.best[l[0]][0])], "icon": "fish", "color": "#6fd3ff", "seconds": maxi(0, int(contest.until - s.time))})

func _order() -> Array:
	var l: Array = contest.best.keys()
	l.sort_custom(func(a, b): return contest.best[a][0] > contest.best[b][0])
	return l

func _prizes() -> void:
	var l := _order()
	next = s.time + dice.randf_range(2400.0, 4200.0)
	for i in l.size():
		if not s.by_id.has(l[i]): continue
		var q: Dictionary = s.by_id[l[i]]
		s.part("news").track(q, "contest", {})
		var pay: int = (PRIZE[i] if i < 3 else 0) if l.size() > 1 else 20 # alone it is only a nice afternoon
		if pay > 0: s.pay("globe", q.id, pay, "contest")
		if i == 0 and l.size() > 1: s.did(q, "win", "fishing", 1)
		s.part("news").alert(q, {"id": "contest", "title": "Number %d" % (i + 1) if l.size() > 1 else "The only one who came", "text": "%s won with a %s of %d cm.%s" % [contest.best[l[0]][1], contest.best[l[0]][2], int(contest.best[l[0]][0]), "\n%d credits" % pay if pay else ""], "icon": "fish", "color": "#6fd3ff", "seconds": 10})
	contest = {}
