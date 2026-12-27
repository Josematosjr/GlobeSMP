extends "res://scripts/client/models_home.gd"
## The war banner of a nation: a foot of stone, a high pole with a gilded top and an arm for the cloth. The cloth in the
## colours of the nation hangs from client/part_fort.gd, this is only what everybody's banner has.

const STONE := Color("6f7486")
const STONE2 := Color("8d93a6")
const POLE := Color("5a3c26")
const GILT := Color("e3b04b")

func war_banner(m: Models.Maker) -> void:
	m.block(-7, 0, -7, 7, 3, 7, STONE, 0.8)
	m.block(-5, 3, -5, 5, 6, 5, STONE2, 0.8)
	for a in 4:
		m.t = Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO)
		m.bar(-1.2, 6, 1.2, 1.2, 10, 3.4, GILT)
	m.t = Transform3D()
	m.post(0, 6, 0, 1.5, 46, POLE, 8)
	for y in [16, 30, 43]: m.post(0, y, 0, 2.0, 1.4, GILT, 8)
	m.bar(-13, 47, -0.9, 13, 48.8, 0.9, POLE) # the arm
	for x in [-13.6, 13.6]: m.bar(x - 1.1, 46.4, -1.4, x + 1.1, 49.4, 1.4, GILT)
	m.post(0, 52, 0, 2.2, 2, GILT, 8)
	m.post(0, 54, 0, 1.2, 4, GILT, 4)
