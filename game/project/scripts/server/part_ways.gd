extends ServerPart
## Fighting styles on the server: who has which, practice, titles and looks for weapons. What a style does in a fight is in
## part_combat.gd, the rules for both sides are in scripts/ways.gd.

func fresh() -> Dictionary: return {"way": "", "pts": {}, "day": 0, "today": 0, "title": "", "look": "", "told": false}
func acts() -> Dictionary: return {"way": 1, "way_title": 1, "way_look": 1}
func joined(p: Dictionary) -> void: tell(p)
func of(p: Dictionary) -> String: return mine(p).way

func done(p: Dictionary) -> Dictionary:
	var best: Dictionary = s.part("games").mine(p).get("best", {})
	var golds: int = Training.DRILLS.filter(func(d): return Training.medal(d.id, int(best.get("train_" + d.id, 0))) >= 3).size()
	var a: Dictionary = s.part("arena").folk.get(p.id, {})
	return {"pts": mine(p).pts, "cups": int(best.get("arena_cups", 0)), "rate": float(a.get("rate", Ranks.START)), "games": int(a.get("games", 0)), "golds": golds}
func tell(p: Dictionary) -> void:
	var m := mine(p)
	s.send(p, "way", {"way": m.way, "title": m.title, "look": m.look, "today": m.today if m.day == s.today() else 0, "f": done(p)})

func card(p: Dictionary, d: Dictionary) -> void:
	var m := mine(p)
	if m.way != "": d.way = m.way
	if m.title == "" and m.look == "": return
	var f := done(p)
	for t in Ways.titles(f): if t[0] == m.title: d.title = [t[1], t[2]]
	for l in Ways.looks(f): if l[0] == m.look and l[4]: d.look = [l[0], l[5]]

func facts(p: Dictionary) -> Array:
	var w := Ways.of(of(p))
	return [["r_champion", "Fights as", "%s, %s" % [w.name, Ways.NAMES[Ways.level(mine(p).pts.get(w.id, 0.0))]]]] if w else []

func act(p: Dictionary, kind: String, a: Array) -> void:
	var m := mine(p)
	var id := str(a[0])
	match kind:
		"way":
			if id != "" and Ways.of(id).is_empty() or id == m.way: return
			var r = s.part("games").round_of(p)
			if s.part("combat").fighting(p) or s.part("games").inside(p) and r and r.phase == Games.PLAY: return s.tell(p, "Not in the middle of a fight.", "#ffd27a")
			m.way = id
		"way_title":
			if id != "" and not Ways.titles(done(p)).any(func(t): return t[0] == id): return
			m.title = id
		"way_look":
			if id != "" and not Ways.looks(done(p)).any(func(l): return l[0] == id and l[4]): return
			m.look = id
	p.dirty = true
	tell(p)
	s.recard(p)

## Somebody used the gift of their style on a real opponent.
func practise(p: Dictionary, way: String, n := 1) -> void:
	var m := mine(p)
	if m.way != way: return
	if m.day != s.today():
		m.day = s.today()
		m.today = 0
	n = mini(n, Ways.DAILY - int(m.today))
	if n <= 0: return
	m.today += n
	var was := Ways.level(m.pts.get(way, 0))
	m.pts[way] = int(m.pts.get(way, 0)) + n
	p.dirty = true
	tell(p)
	var now := Ways.level(m.pts[way])
	if now == was: return
	var w := Ways.of(way)
	s.part("news").alert(p, {"id": "way", "title": "%s %s" % [Ways.NAMES[now], w.name], "text": ["", "You are getting used to it.", "You may wear this title now, and its light behind your weapons.", "Your title has grown.", "The light of your weapon burns longer now."][now], "icon": "r_champion", "color": w.color, "seconds": 8, "keep": 1800})
	s.recard(p)

## The first time somebody has fought and has no style yet, they hear that there are some.
func did(p: Dictionary, what: String, _id: String, _n: int) -> void:
	if what in ["cup", "medal"]: tell(p)
	if not what in ["slay_enemy", "medal"] or mine(p).told or of(p) != "": return
	mine(p).told = true
	p.dirty = true
	s.part("news").alert(p, {"id": "way", "title": "How do you want to fight?", "text": "There are six styles, each with a gift and a price. Choose one on your own profile: [key:I]", "icon": "r_champion", "color": "#FF7A6B", "seconds": 14})
