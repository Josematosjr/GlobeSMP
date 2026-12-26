extends ServerPart
## The harm that dangers of the land do (perils.gd): burns, poison, sparks, cold. What throws or carries somebody is done by
## their own game, like every other step. Whoever meets a kind for the first time is told what it is, before it bursts.

const LOOK := 24.0 ## blocks: this near, a player is told
var around := {} ## peer -> {"b", "at": square, "list", "known", "done": {kind: the burst that already hurt}}

func fresh() -> Dictionary: return {"met": []}
func left(p: Dictionary) -> void: around.erase(p.peer)

func step(_dt: float) -> void:
	for p in s.players.values():
		if not p.ready or not p.started or p.b < 0 or p.veh != "": continue
		if not Perils.data().lands.has(Data.planets[p.b].id): continue
		var me: Dictionary = around.get_or_add(p.peer, {"b": -1, "at": Vector2i.ZERO, "list": [], "known": {}, "done": {}})
		var at := Vector2i(floori(p.pos[0] / 16.0), floori(p.pos[2] / 16.0))
		if me.b != p.b or me.at != at:
			if me.b != p.b: me.known = {}
			me.b = p.b
			me.at = at
			me.list = Perils.near(p.b, s.world(p.b), p.pos[0], p.pos[2], 48.0, me.known)
		for q in me.list: _meet(p, me, q)

func _meet(p: Dictionary, me: Dictionary, q: Dictionary) -> void:
	var st := Perils.stage(q, s.time)
	if st[0] == "": return
	var o := Perils.off(q, s.time)
	var d := Vector3(Space.wrap_dx(Data.planets[p.b], p.pos[0] - q.x) - o.x, p.pos[1] - q.y, p.pos[2] - q.z - o.z)
	if d.length_squared() > LOOK * LOOK or not Perils.open(s.world(p.b), q): return
	var k := Perils.kind(q.kind)
	if not mine(p).met.has(q.kind):
		mine(p).met.append(q.kind)
		p.dirty = true
		s.part("news").alert(p, {"id": "peril", "title": k.name, "text": k.say, "icon": "star", "color": k.color, "seconds": 11})
		s.did(p, "peril", q.kind)
	if st[0] != "on" or p.mode == "creative" or not Perils.reaches(q, d): return
	if not s.world(p.b).sky_open(floori(p.pos[0]), floori(p.pos[1] + 1.0), floori(p.pos[2])): return # under a roof
	var fight: ServerPart = s.part("combat")
	var first: bool = me.done.get(q.kind, -1) != st[2]
	match q.kind:
		"embers":
			if first: s.hurt(p, 2.0, "burn")
			fight.afflict(p.b, p, "burn", 2.5)
		"spores": fight.afflict(p.b, p, "poison", 3.0)
		"frost": fight.afflict(p.b, p, "slow", 1.2)
		"sparks": if first:
			s.hurt(p, 3.0, "spark")
			fight.afflict(p.b, p, "stun", 0.8)
			fight.near(p.b, p.pos, 64.0, "peril_spark", [[q.x, q.y, q.z], p.pos.duplicate()])
	me.done[q.kind] = st[2]
