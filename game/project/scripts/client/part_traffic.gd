extends ClientPart
## Draws the ships that pass by. Where they are comes from traffic.gd and the time, see there.

const Models_ := preload("res://scripts/client/traffic_ships.gd")
const TRAIL := {"npc_manta": Color(0.45, 1.0, 0.72), "npc_barge": Color(1.0, 0.8, 0.55)}
var plans := {} ## id -> {plan, nodes}

func reset() -> void:
	for id in plans.keys(): _drop(id)

func msg(kind: String, d: Variant) -> bool:
	if kind != "traffic": return false
	plans[d.id] = {"plan": d, "nodes": []}
	return true

func _drop(id: String) -> void:
	for n in plans[id].nodes: n.queue_free()
	plans.erase(id)

func step(_dt: float) -> void:
	var v: View = c.view
	for id in plans.keys():
		var plan: Dictionary = plans[id].plan
		var t: float = v.time - plan.t0
		if t > Traffic.length(plan) + 1.0 or t < -30.0: # over, or the clock was moved
			_drop(id)
			continue
		var nodes: Array = plans[id].nodes
		if nodes.is_empty():
			for s: Array in plan.ships:
				var n := Models_.dressed(s[0], int(s[1]))
				n.set_gear(0.0)
				n.visible = false
				add_child(n)
				nodes.append(n)
		for i in nodes.size(): _ship(id, plan, i, nodes[i])

func _ship(id: String, plan: Dictionary, i: int, n: Vehicle) -> void:
	var v: View = c.view
	var o := Traffic.at(plan, i, v.time)
	n.visible = o.on and c.ents.near(plan.b, o.pos, Traffic.RANGE)
	if not n.visible: return
	n.transform = _place(plan, o)
	n.thrust(o.push, o.boost, 0.0, 0.0)
	var kind: String = plan.ships[i][0]
	var size: Dictionary = Traffic.SHIPS[kind]
	var first := maxf(0.0, plan.t0 + plan.ships[i][4] + 0.45)
	var where := func(ago: float) -> Transform3D:
		var e := Traffic.at(plan, i, maxf(first, v.time - ago))
		if not e.on: return n.transform
		for k in 3: e.pos[k] += plan.vel[k] * minf(ago, v.time - first) # the air, or the player, moves along
		return _place(plan, e)
	c.ents.flyby.trail(where, size.half - 0.5, 1.4, size.long * 0.55, TRAIL.get(kind, Flyby.ICE), 0.55 + 0.35 * o.boost, 1.6 + o.boost)
	if i < 2: c.ents.flyby.hear("%s:%d" % [id, i], n.position, (n.position - (where.call(0.1) as Transform3D).origin) / 0.1, size.loud)

func _place(plan: Dictionary, o: Dictionary) -> Transform3D: return c.view.appear(plan.b, o.pos) * Transform3D(Basis(o.q), Vector3.ZERO)
