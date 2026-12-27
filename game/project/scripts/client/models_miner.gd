extends RefCounted
## The miner's bench and the minerals out of geodes, each on a little stand. Same language as models_home.gd. How to draw
## a shape: Models.Maker. Data: design/tools/miner.py.

const OAK := Color("a87a4e")
const OAK2 := Color("7d5638")
const IRON := Color("5d5b69")
const IRON2 := Color("8f8d9e")
const STONE := Color("9a97a4")
const BRASS := Color("d8a84e")
const BASE := Color("4a3a35")

func miners_bench(m: Models.Maker) -> void:
	for x in [-6.4, 4.4]: for z in [-5.6, 3.6]: m.block(x, 0, z, x + 2.0, 9.4, z + 2.0, OAK2, 0.3)
	m.block(-6, 2.4, -5, 6, 3.4, 5, OAK2, 0.2)
	m.block(-7.4, 9.0, -6.6, 7.4, 11.0, 6.6, OAK, 0.6)
	m.bar(-7.5, 9.6, -6.7, 7.5, 10.2, 6.7, IRON)
	# the cradle that holds a stone, and the wheel that closes it
	m.block(-5.4, 11.0, -3.4, 0.6, 12.2, 3.4, IRON, 0.4)
	for x in [-5.4, -0.6]: m.block(x, 12.2, -2.4, x + 1.2, 15.0, 2.4, IRON2, 0.4)
	m.drum(Vector3(1.6, 13.4, 0), Vector3.RIGHT, 1.9, 0.7, 10, BRASS)
	m.drum(Vector3(1.0, 13.4, 0), Vector3.RIGHT, 0.6, 1.4, 6, IRON)
	# a hammer that lies ready, and a pan with bits of ore
	m.bar(4.4, 11.0, -5.0, 5.2, 11.8, 1.4, OAK2)
	m.block(3.2, 11.0, 0.6, 6.4, 12.6, 2.6, IRON2, 0.35)
	m.post(4.4, 11.0, 4.4, 1.9, 0.8, IRON, 9, 2.3)
	m.bar(3.6, 11.6, 3.7, 4.6, 12.4, 4.7, BRASS)
	m.bar(4.7, 11.6, 4.4, 5.5, 12.2, 5.2, Color("e0ab84"))
	for q in [[-4.6, -3.0, STONE], [-1.6, 1.0, Color("8b8494")], [2.2, -2.4, STONE]]: m.soft(q[0], 3.4, q[1], q[0] + 3.0, 5.8, q[1] + 2.8, q[2], 0.8)

func _stand(m: Models.Maker) -> void:
	m.block(-3.4, 0, -2.8, 3.4, 1.0, 2.8, BASE, 0.4)
	m.bar(-1.6, 0.3, 2.8, 1.6, 0.8, 3.0, BRASS)

## A crystal that stands on the stand and leans: a six-sided post with a point.
func _spike(m: Models.Maker, x: float, z: float, r: float, h: float, lean: Vector3, col: Color) -> void:
	var up := (Vector3.UP + lean).normalized()
	var foot := Vector3(x, 0.9, z)
	m.drum(foot + up * h * 0.5, up, r, h, 6, col)
	m.drum(foot + up * (h + r * 0.6), up, r, r * 1.2, 6, col.lightened(0.22), 0.05)

func _group(m: Models.Maker, col: Color, tall: float) -> void:
	_spike(m, 0.1, 0.0, 1.25, tall, Vector3(0.05, 0, 0), col)
	_spike(m, -1.5, 0.6, 0.85, tall * 0.62, Vector3(-0.35, 0, 0.2), col.darkened(0.1))
	_spike(m, 1.6, 0.5, 0.9, tall * 0.7, Vector3(0.32, 0, 0.15), col.lightened(0.08))
	_spike(m, 0.3, -1.4, 0.8, tall * 0.55, Vector3(0.05, 0, -0.35), col.darkened(0.16))
	_spike(m, -0.4, 1.6, 0.6, tall * 0.36, Vector3(-0.1, 0, 0.5), col.lightened(0.14))

func agate(m: Models.Maker) -> void: # a slice with rings
	_stand(m)
	var at := Vector3(0, 4.7, 0)
	var rings := ["8a4a3a", "d9825a", "f6e6cc", "e8a06a", "fff6e6"]
	for i in rings.size(): m.drum(at + Vector3(0, -0.1 * i, 0), Vector3.BACK, 3.8 - i * 0.78, 1.5 + i * 0.16, 12, Color(rings[i]))
	for x in [-1.7, 1.7]: m.bar(x - 0.4, 0.9, -1.2, x + 0.4, 2.2, 1.2, BRASS)

func pyrite(m: Models.Maker) -> void: # cubes grown into each other
	_stand(m)
	for q in [[-2.4, 1.0, -1.7, 3.4, "e0be58"], [0.1, 1.0, -0.9, 2.7, "cda648"], [-1.0, 3.3, -0.9, 2.5, "f0d47a"], [-1.9, 1.0, 0.9, 1.6, "d6b250"], [1.2, 3.2, -0.2, 1.4, "f6e09a"]]:
		m.block(q[0], q[1], q[2], q[0] + q[3], q[1] + q[3], q[2] + q[3], Color(q[4]), 0.22)

func garnet(m: Models.Maker) -> void: # round many-sided stones in grey rock
	_stand(m)
	m.soft(-2.9, 0.9, -2.2, 2.9, 3.0, 2.2, Color("8a8590"), 0.8)
	for q in [[-0.8, 3.7, 0.2, 1.8], [1.6, 3.1, 0.7, 1.1], [-2.0, 2.9, 1.0, 0.9], [0.9, 3.4, -1.1, 1.0]]:
		m.drum(Vector3(q[0], q[1] + q[3] * 0.4, q[2]), Vector3.UP, q[3], q[3] * 0.8, 8, Color("d84a62"), q[3] * 0.45)
		m.drum(Vector3(q[0], q[1] - q[3] * 0.4, q[2]), Vector3.DOWN, q[3], q[3] * 0.8, 8, Color("8f2238"), q[3] * 0.45)

func azurite(m: Models.Maker) -> void:
	_stand(m)
	m.soft(-2.6, 0.9, -2.0, 2.6, 2.4, 2.0, Color("9a8f88"), 0.6)
	_group(m, Color("3f66d8"), 4.4)
func celestite(m: Models.Maker) -> void:
	_stand(m)
	_group(m, Color("a9d2f0"), 6.0)
func dioptase(m: Models.Maker) -> void:
	_stand(m)
	m.soft(-2.6, 0.9, -2.0, 2.6, 2.2, 2.0, Color("d8cfc2"), 0.6)
	_group(m, Color("1fae88"), 5.4)

func pallasite(m: Models.Maker) -> void: # polished iron with green glass in it
	_stand(m)
	m.block(-2.9, 0.9, -1.0, 2.9, 6.8, 1.0, Color("a8a6b4"), 0.7)
	for q in [[-1.7, 5.2, 0.7], [0.3, 5.5, 0.7], [1.9, 4.4, 0.9], [-0.4, 3.7, 1.0], [-1.9, 2.9, 0.6], [1.5, 2.3, 0.8], [-0.6, 1.9, 0.6]]:
		m.drum(Vector3(q[0], q[1], 0), Vector3.BACK, q[2], 2.3, 6, Color("c4cf52"))

func moldavite(m: Models.Maker) -> void: # a drop of green glass, pulled long
	_stand(m)
	var g := Color("5f9c4a")
	m.drum(Vector3(0, 2.4, 0), Vector3.DOWN, 2.0, 2.6, 8, g.darkened(0.15), 1.1)
	m.drum(Vector3(0.1, 5.0, 0), Vector3(0.05, 1, 0), 2.0, 2.8, 8, g, 1.3)
	m.drum(Vector3(0.35, 7.4, 0), Vector3(0.2, 1, 0), 1.3, 2.2, 8, g.lightened(0.18), 0.25)
	for x in [-1.8, 1.8]: m.bar(x - 0.35, 0.9, -0.8, x + 0.35, 3.0, 0.8, BRASS)

func star_opal(m: Models.Maker) -> void: # a dark round stone with lights of every color
	_stand(m)
	m.soft(-3.0, 0.9, -2.2, 3.0, 6.6, 2.2, Color("3b3560"), 1.7)
	var i := 0
	for q in [[-1.0, 4.7], [0.5, 4.9], [1.3, 3.7], [-0.2, 3.5], [-1.4, 3.0], [0.8, 2.4]]:
		var r: float = [0.42, 0.3, 0.38, 0.5, 0.3, 0.36][i]
		m.drum(Vector3(q[0], q[1], 2.15), Vector3.BACK, r, 0.3, 5, Color(["ff8fb8", "7de8ff", "a4ff9c", "ffd36a", "c59cff", "ff9c7a"][i]), -1.0, Models.Maker.GLOW)
		m.drum(Vector3(-q[0], q[1], -2.15), Vector3.FORWARD, r, 0.3, 5, Color(["7de8ff", "ffd36a", "c59cff", "ff8fb8", "a4ff9c", "7de8ff"][i]), -1.0, Models.Maker.GLOW)
		i += 1
