extends ServerPart
## Reputation. It listens to what players do and counts by data/reputation.json. Rules: scripts/repute.gd.
## For other parts: gain(p, path, points), level(p, path), standing(p, path) from 0.0 to 1.0.

var by_word := {} ## word -> [gains]
var hours := {} ## player id -> seconds

func start() -> void:
	Repute.start()
	for g in Repute.data.gains: by_word.get_or_add(g.do, []).append(g)
func fresh() -> Dictionary: return {"pts": {}, "day": 0, "today": {}, "show": ""}
func acts() -> Dictionary: return {"rep_show": 1}

func joined(p: Dictionary) -> void:
	if mine(p).pts.is_empty() and not p.seen.is_empty(): # somebody from before there was reputation
		for k in p.seen: for g in by_word.discover: if Quests.fits(g.get("id"), k): mine(p).pts[g.path] = float(mine(p).pts.get(g.path, 0.0)) + float(g.points)
	push(p)
func left(p: Dictionary) -> void: hours.erase(p.id)
func push(p: Dictionary) -> void: s.send(p, "rep", {"pts": mine(p).pts, "show": mine(p).show})

func did(p: Dictionary, what: String, id: String, n: int) -> void:
	for g in by_word.get(what, []): if Quests.fits(g.get("id"), id): gain(p, g.path, float(g.points) * n, g.get("free", false))

func gain(p: Dictionary, path: String, points: float, free := true) -> void:
	if not Repute.paths.has(path) or points <= 0: return
	var m := mine(p)
	if not free:
		if m.day != s.today():
			m.day = s.today()
			m.today = {}
		points = minf(points, float(Repute.paths[path].get("daily", Repute.data.daily)) - float(m.today.get(path, 0.0)))
		if points <= 0.0: return
		m.today[path] = float(m.today.get(path, 0.0)) + points
	var before := Repute.level(m.pts.get(path, 0.0))
	var worn := shown(p)
	m.pts[path] = snappedf(float(m.pts.get(path, 0.0)) + points, 0.01)
	p.dirty = true
	var now := Repute.level(m.pts[path])
	if now > before:
		push(p)
		s.part("news").alert(p, {"id": "rep:" + path, "title": Repute.title(path, now), "text": Repute.paths[path].about, "icon": Repute.paths[path].icon, "color": Repute.paths[path].color, "seconds": 8, "keep": 1800})
		if shown(p) != worn or shown(p)[0] == path: s.recard(p)
	elif points >= 1.0: push(p)
	else: p.rep_late = true # small change: with the next tick of slow()

func slow(dt: float) -> void:
	for p in s.players.values():
		if not p.ready or not p.started: continue
		if p.get("rep_late", false) and Engine.get_process_frames() % 10 < 5:
			p.rep_late = false
			push(p)
		hours[p.id] = hours.get(p.id, 0.0) + dt
		if hours[p.id] >= 3600.0:
			hours[p.id] = 0.0
			s.did(p, "hour")

func level(p: Dictionary, path: String) -> int: return Repute.level(mine(p).pts.get(path, 0.0))
func levels(p: Dictionary) -> Dictionary:
	var out := {}
	for k in mine(p).pts: out[k] = Repute.level(mine(p).pts[k])
	return out
## For prices and doors: 0.0 nobody in particular, 1.0 known to everybody.
func standing(p: Dictionary, path: String) -> float: return level(p, "merchant" if path == "trader" else path) / float(Repute.data.levels.size()) # shops ask for "trader"

## What stands beside the name: the path the player chose, or their best. ["", 0] when there is nothing yet.
func shown(p: Dictionary) -> Array:
	var m := mine(p)
	var best: String = m.show if level(p, m.show) > 0 else ""
	if best == "": for k in Repute.paths: if level(p, k) > (level(p, best) if best else 0): best = k
	return [best, level(p, best) if best else 0]
func card(p: Dictionary, d: Dictionary) -> void:
	var a := shown(p)
	if a[1] > 0: d.rep = a

func act(p: Dictionary, _kind: String, a: Array) -> void:
	if str(a[0]) != "" and level(p, str(a[0])) < 1: return
	mine(p).show = str(a[0])
	p.dirty = true
	push(p)
	s.recard(p)
