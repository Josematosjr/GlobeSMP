extends ServerPart
## The museum on the station. Players bring pieces for its stands; the first one to bring a piece has their name on its
## sign, for everybody and for good. Everybody can give each piece once. What belongs there: data/museum.json.

var given := {} ## piece -> {"by": name, "id": player, "n": how many brought one}

func start() -> void:
	Museum.start()
	given = s.store.things("museum")
	for t in Museum.stands.values(): _stand(t)
func kinds() -> Dictionary: return {"museum": given}
func fresh() -> Dictionary: return {"gave": {}}
func joined(p: Dictionary) -> void: s.send(p, "museum", [given, mine(p).gave.keys()])

func filled(t: Dictionary) -> int: return t.pieces.filter(func(e): return given.has(e.id)).size()

func _stand(t: Dictionary) -> void:
	var have := ""
	for e in t.pieces: have += "1" if given.has(e.id) else "0"
	s.part("spots").add({"id": "museum:" + t.id, "kind": "stand:%s:%s" % [t.id, have], "from": name, "b": Station.body(), "x": t.at[0], "y": t.at[1], "z": t.at[2], "yaw": t.yaw, "name": t.name, "hint": "Look at the stand", "see": 90.0, "reach": 4.2, "solid": 1.15, "sign": [34.0, -6.6]})

func spot(p: Dictionary, o: Dictionary) -> void: s.send(p, "museum_open", o.id.trim_prefix("museum:"))

func facts(p: Dictionary) -> Array: return [["star", "Pieces given to the museum", "%d of %d" % [mine(p).gave.size(), Museum.pieces.size()]]]
func acts() -> Dictionary: return {"museum_give": 1}
func act(p: Dictionary, _kind: String, a: Array) -> void:
	var e: Dictionary = Museum.pieces.get(str(a[0]), {})
	if e.is_empty() or mine(p).gave.has(e.id) or not Museum.near(p.b, p.pos, e.stand) or not has(p, e): return
	if e.has("item"):
		Game.take_from(p.inv, e.item, int(e.n))
		p.inv_dirty = true
	var t: Dictionary = Museum.stands[e.stand]
	var first := not given.has(e.id)
	if first: given[e.id] = {"by": p.name, "id": p.id, "n": 0}
	given[e.id].n = int(given[e.id].n) + 1
	s.mark("museum", e.id)
	mine(p).gave[e.id] = 1
	p.dirty = true
	var pay := int(e.pay) if first else int(e.pay) / 2
	s.pay("globe", p.id, pay, "museum")
	s.part("rep").gain(p, t.path, 5.0 if first else 3.0)
	s.did(p, "museum", e.id, 1)
	var news: ServerPart = s.part("news")
	news.alert(p, {"id": "museum", "title": e.name, "text": ("The first one here. Your name is on the sign.\n" if first else "Thank you. The museum keeps the best of them.\n") + "%d credits" % pay, "icon": "star", "color": t.color, "seconds": 8})
	for q in s.players.values(): if q.ready: s.send(q, "museum_piece", [e.id, given[e.id], q == p])
	if not first: return
	_stand(t)
	if filled(t) == t.pieces.size(): for q in s.players.values(): if q.ready and q.started: news.alert(q, {"id": "museum_full", "title": "\"%s\" is complete" % t.name, "text": "%s brought the last piece. Come and see it in the Atrium on Meridian." % p.name, "icon": "star", "color": t.color, "seconds": 10})

func has(p: Dictionary, e: Dictionary) -> bool:
	if e.has("item"): return Game.count_of(p.inv, e.item) >= int(e.n)
	if e.has("fish"): return s.part("fish").mine(p).log.has(e.fish)
	return int(s.part("photo").mine(p).guide.get(e.photo, 0)) >= int(e.stars)
