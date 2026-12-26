extends ServerPart
## Pictures for the field guide. The client raises the camera and says "now"; what is in the picture and how good it is
## is worked out here from where the player stands and looks. The pictures themselves stay on the player's own computer.

const PAY := {"shy": 7, "calm": 6, "proud": 12, "hunter": 16} ## credits for the first picture of an animal
const BETTER := 3 ## for each star more than before
const PLACE := 6
var last := {} ## peer -> [time, id]

func fresh() -> Dictionary: return {"guide": {}}
func joined(p: Dictionary) -> void: s.send(p, "photo_guide", mine(p).guide)
func left(p: Dictionary) -> void: last.erase(p.peer)
func facts(p: Dictionary) -> Array: return [["camera", "Animals in the field guide", "%d of %d" % [mine(p).guide.keys().filter(func(k): return Data.animal_by_id.has(k)).size(), Data.animals.size()]]]
func acts() -> Dictionary: return {"photo_take": 1}

func act(p: Dictionary, _kind: String, a: Array) -> void:
	if p.b < 0 or p.veh != "" or s.part("combat").held(p).get("id", "") != "camera" or s.time - last.get(p.peer, [-9.0])[0] < 0.7: return
	var zoom: float = Photos.ZOOM[clampi(int(a[0]), 0, 2)]
	var got := subject(p, zoom)
	var was: Array = last.get(p.peer, [-99.0, ""])
	var one := str(got.get("beast", got.get("id", "")))
	last[p.peer] = [s.time, one]
	if got.is_empty(): return s.send(p, "photo_took", {})
	var g: Dictionary = mine(p).guide
	var had := int(g.get(got.id, 0))
	var pay := 0
	if had == 0: pay = got.pay
	if got.stars > maxi(had, 1): pay += BETTER * (got.stars - maxi(had, 1))
	if got.stars > had:
		g[got.id] = got.stars
		p.dirty = true
	if pay > 0: s.pay("globe", p.id, pay, "photo")
	if one != was[1] or s.time - was[0] > 60.0: s.did(p, "photo", got.id, 1) # the same cow ten times is one picture
	if got.has("beast"):
		var id: String = s.part("events").lost(p.b, got.beast)
		if id: s.part("events").found(p, id)
	s.send(p, "photo_took", {"id": got.id, "name": got.name, "stars": got.stars, "first": had == 0, "better": got.stars > had, "pay": pay})

## The best thing in front of the lens: an animal before a place.
func subject(p: Dictionary, zoom: float) -> Dictionary:
	var look := Arms.toward(p.yaw, p.pitch)
	var eye := [p.pos[0], p.pos[1] + Game.EYE, p.pos[2]]
	var best := {}
	var pl: Dictionary = Data.planets[p.b]
	var w: GlobeWorld = s.world(p.b)
	for e in s.part("creatures").near(p.b, p.pos, Photos.FAR * maxf(1.0, zoom * 0.7)):
		var a: Dictionary = e[1]
		var k: Dictionary = Data.animals[a.kind]
		var to := Vector3(Space.wrap_dx(pl, a.x - eye[0]), a.y + k.size[1] * 0.55 - eye[1], a.z - eye[2])
		var r := Photos.rate(to, look, Photos.long(k), zoom)
		if r.is_empty() or r.worth <= best.get("worth", 0.0): continue
		var ox := int(floor(eye[0]))
		var oz := int(floor(eye[2]))
		var hit: Dictionary = w.raycast(ox, oz, Vector3(eye[0] - ox, eye[1], eye[2] - oz), to.normalized(), maxf(0.1, to.length() - k.size[2] * 0.5), false)
		if hit.has("x") and Data.blocks[hit.id].get("solid", false): continue # behind a wall
		best = {"id": k.id, "name": k.name, "stars": r.stars, "worth": r.worth, "pay": PAY.get(k.get("temper", "shy"), 6) * (2 if k.get("huge", false) else 1), "beast": e[0]}
	if not best.is_empty(): return best
	for q in Data.places.get(pl.id, []):
		if Quests.off(p.b, p.pos, q) > 135.0: continue
		var r := Photos.place(q, p.b, eye, look, zoom)
		if not r.is_empty() and r.worth > best.get("worth", 0.0): best = {"id": "place:" + q.id, "name": q.name, "stars": r.stars, "worth": r.worth, "pay": PLACE}
	return best
