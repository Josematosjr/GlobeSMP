extends ClientPart
## What comes down from the sky in a world event (server/part_events.gd). What lies on the ground is part_spots.gd.

const FALL := 4.0
var falling := [] ## [node, seconds left, place, direction it comes from, kind]

func reset() -> void:
	for f in falling: f[0].queue_free()
	falling.clear()

func msg(kind: String, d: Variant) -> bool:
	if kind != "event_falls": return false
	var n: Node3D
	if d[0] == "meteor":
		n = SpotArt.node("shooting")
	else:
		n = SpotArt.node("crate")
		n.add_child(SpotArt.node("chute"))
	add_child(n)
	falling.append([n, FALL, d[1], float(d[2]), d[0]])
	return true

func step(dt: float) -> void:
	for f in falling.duplicate():
		f[1] -= dt
		if f[1] <= 0.0 or c.view.body < 0:
			f[0].queue_free()
			falling.erase(f)
			if c.view.body >= 0: _lands(f)
			continue
		var at: Vector3 = c.view.loc(f[2])
		var k: float = f[1] / FALL
		if f[4] == "meteor":
			var from := Vector3(cos(f[3]) * 150.0, 190.0, sin(f[3]) * 150.0)
			f[0].position = at + from * k
			f[0].basis = Basis.looking_at(from.normalized(), Vector3.UP) if k > 0 else Basis()
			f[0].scale = Vector3.ONE * SpotArt.BIG.shooting
		else:
			f[0].position = at + Vector3(sin(k * 7.0) * 1.2, k * 46.0, 0)
			f[0].rotation = Vector3(0, k * 2.0, sin(k * 7.0) * 0.12)

func _lands(f: Array) -> void:
	var at: Vector3 = c.view.loc(f[2])
	var far := at.distance_to(c.player.l)
	if f[4] == "meteor": c.sfx.play("boom", -4.0 - far * 0.09, 1.2)
	else: c.sfx.play("wood", -6.0 - far * 0.12, 0.7)
