extends ServerPart
## Things in the world that are not blocks: notice boards, wrecks, supply crates, meteorites, hidden and buried things.
## They pin no ground, nobody can break them, and one that belongs to a single player is seen by that player only.
## Whoever makes one is asked when a player uses it with F: func spot(p, spot) of the part named in "from".
##
## add({"id", "kind", "from", "b", "x", "z"}) with, if needed: "y" (else on open ground near x, z), "yaw", "name",
## "hint" (what F does), "to" (a player id), "until" (server time), "see" (blocks), "solid" (nobody walks closer to its middle), "sign" [height, front, size] (the name is written there, in sixteenths), "look" {} for the drawing,
## "space" [x, y, z] instead of b, x, z for open space, "float" true for the sea, "afloat" the kind it becomes when there is only water. drop(id) takes it away.
## Nothing of this is saved. The client's half: client/part_spots.gd, shapes in client/spot_art.gd.

const CELL := 256
const REACH := 6.0
var things := {}
var cells := {} ## "b:x:z" -> {id: true}
var sky := {} ## those in open space
var shown := {} ## peer -> {id: true}
var acc := 0.0

func acts() -> Dictionary: return {"spots_use": 1}
func left(p: Dictionary) -> void:
	shown.erase(p.peer)
	for id in things.keys(): if things[id].get("to", "") == p.id: drop(id)

func _cell(b: int, x: float, z: float) -> String: return "%d:%d:%d" % [b, posmod(int(floor(x)), Data.planets[b].width) / CELL, int(floor(z)) / CELL]

func add(o: Dictionary) -> Dictionary:
	drop(o.id)
	things[o.id] = o
	if o.has("space"): sky[o.id] = true
	else:
		o.x = fposmod(float(o.x), Data.planets[o.b].width)
		o.cell = _cell(o.b, o.x, o.z)
		cells.get_or_add(o.cell, {})[o.id] = true
	return o

func drop(id: String) -> void:
	if not things.has(id): return
	var o: Dictionary = things[id]
	things.erase(id)
	sky.erase(id)
	if o.has("cell"):
		cells[o.cell].erase(id)
		if cells[o.cell].is_empty(): cells.erase(o.cell)
	for peer in shown:
		if shown[peer].erase(id) and s.players.has(peer): s.send(s.players[peer], "spot_gone", id)

## Something about it changed: tell those who see it.
func again(id: String) -> void: for peer in shown: if shown[peer].has(id): s.send(s.players[peer], "spot", _tell(things[id]))

func _tell(o: Dictionary) -> Dictionary:
	var d := {}
	for k in ["id", "kind", "b", "x", "y", "z", "yaw", "name", "hint", "look", "space", "reach", "solid", "sign"]: if o.has(k): d[k] = o[k]
	return d

func slow(dt: float) -> void:
	acc += dt
	if acc < 1.0 or things.is_empty(): return
	acc = 0.0
	for id in things.keys(): if things[id].has("until") and s.time > things[id].until: drop(id)
	for p in s.players.values():
		if not p.ready or not p.started: continue
		var near := {}
		if p.b < 0:
			for id in sky: if Space.dist(p.pos, things[id].space) < float(things[id].get("see", 6000)): near[id] = true
		else:
			for dz in [-1, 0, 1]: for dx in [-1, 0, 1]:
				for id in cells.get(_cell(p.b, p.pos[0] + dx * CELL, p.pos[2] + dz * CELL), {}):
					var o: Dictionary = things[id]
					if o.get("to", p.id) == p.id and Vector2(Space.wrap_dx(Data.planets[p.b], o.x - p.pos[0]), o.z - p.pos[2]).length() < float(o.get("see", 120)): near[id] = true
		var had: Dictionary = shown.get_or_add(p.peer, {})
		for id in had.keys():
			if not near.has(id):
				had.erase(id)
				s.send(p, "spot_gone", id)
		for id in near:
			if had.has(id) or (not things[id].has("y") and not things[id].has("space") and not _settle(things[id])): continue
			had[id] = true
			s.send(p, "spot", _tell(things[id]))

func _settle(o: Dictionary) -> bool:
	if o.get("float", false):
		o.y = Space.SEA + 1.0
		return true
	var at := level(s.world(o.b), o.b, o.x, o.z, hash(o.id), float(o.get("spread", 0.0)))
	if at.is_empty(): # only water here
		if o.has("afloat"): o.kind = o.afloat
		if o.has("afloat") and Data.planets[o.b].get("liquid"): o.y = Space.SEA + 1.0
		else: o.y = maxf(s.ground(o.b, o.x, o.z), 1.0)
		return true
	o.x = at[0]
	o.y = at[1]
	o.z = at[2]
	return true

## Open, level ground near x, z, not on a roof, in a tree or in the water: [x, y, z], or [] when there is only water.
static func level(w: GlobeWorld, b: int, at_x: float, at_z: float, chance: int, spread := 0.0) -> Array:
	var best := []
	var turn: float = posmod(chance, 628) / 100.0
	for i in 160:
		if i > 40 and not best.is_empty() and best[0] <= 5: break
		var r := 1.6 * sqrt(i) * (1.0 + spread)
		var x := int(floor(at_x + cos(turn + i * 2.4) * r))
		var z := clampi(int(floor(at_z + sin(turn + i * 2.4) * r)), 4, Data.planets[b].depth - 5)
		w.ensure(x >> 5, z >> 5)
		var y := w.top_y(x, z)
		if y < Space.SEA and Data.planets[b].get("liquid"): continue
		var id := w.get_block(x, y, z)
		if id <= 0 or not Data.blocks[id].solid or Data.blocks[id].shape != "cube" or Data.blocks[id].get("pattern", "") in ["leaves", "log"]: continue
		var rough := absi(y - w.height(x, z)) * 2
		for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
			w.ensure((x + q[0]) >> 5, (z + q[1]) >> 5)
			rough += absi(w.top_y(x + q[0], z + q[1]) - y)
		if best.is_empty() or rough < best[0]: best = [rough, x, y, z]
		if rough <= 1: break
	return [] if best.is_empty() or best[0] > 14 and Data.planets[b].get("liquid") else [fposmod(best[1] + 0.5, Data.planets[b].width), best[2] + 1.0, best[3] + 0.5, best[0]]

func reach(p: Dictionary, o: Dictionary) -> bool:
	var far := float(o.get("reach", REACH)) + 2.0 + (30.0 if p.veh != "" else 0.0)
	if o.has("space"): return p.b < 0 and Space.dist(p.pos, o.space) < float(o.get("reach", 400)) + 200.0
	return p.b == o.b and Vector3(Space.wrap_dx(Data.planets[p.b], o.x - p.pos[0]), o.get("y", p.pos[1]) - p.pos[1], o.z - p.pos[2]).length() < far

func act(p: Dictionary, _kind: String, a: Array) -> void:
	var o: Dictionary = things.get(str(a[0]), {})
	if o.is_empty() or o.get("to", p.id) != p.id or not shown.get(p.peer, {}).has(o.id) or not reach(p, o): return
	if o.from == name: return _found(p, o)
	var q: ServerPart = s.part(o.from)
	if q.has_method("spot"): q.spot(p, o)

# ------------------------------------------------------------------ hidden things of quests
## g: {"do": "find", "name", "look", "where": {"near": place, "r": blocks}}. The same place for the same player each time.
func hide(p: Dictionary, key: String, g: Dictionary) -> void:
	var at := Quests.place(g.get("where", {}).get("near", ""))
	var n := int(g.get("n", 1))
	for i in n:
		var id := "hid:%s:%s:%d" % [p.id, key, i]
		if at.is_empty() or things.has(id): continue
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(id)
		var a := dice.randf() * TAU
		var r := float(at.r) * 0.45 + dice.randf() * float(g.where.get("r", 24))
		add({"id": id, "kind": g.get("look", "bundle"), "from": name, "to": p.id, "b": Data.planet_index[at.planet], "x": at.x + cos(a) * r, "z": at.z + sin(a) * r, "spread": 1.0, "name": g.get("name", ""), "hint": g.get("hint", "Pick up"), "quest": key})
func unhide(p: Dictionary, key: String) -> void: for id in things.keys(): if id.begins_with("hid:%s:%s" % [p.id, key]): drop(id)
func _found(p: Dictionary, o: Dictionary) -> void:
	drop(o.id)
	var k: PackedStringArray = o.quest.rsplit("#", true, 1)
	s.send(p, "spot_took", [o.kind, o.get("name", "")])
	s.part("quests").advance(p, k[0], int(k[1]), 1)
