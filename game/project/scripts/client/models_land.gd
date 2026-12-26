extends "res://scripts/client/models_home.gd"
## Territorial defense: a turret on its tower, a wall of light, a beacon with a sensor. Words of a block and numbers: data/blocks.land.json, scripts/defense.gd.

const HULL := Color("747c90") ## the same dark metal and blue light as in the ships
const HULL2 := Color("98a1b4")
const DEEP := Color("3d4252")
const RAY := Color("3fa9ff")
const HOT := Color("ff4a3a")

# ---------------------------------------------------------------- the turret
func auto_turret(m: Models.Maker) -> void:
	auto_turret_base(m)
	_head(m, AMBER)
func auto_turret_base(m: Models.Maker) -> void:
	m.block(-7, 0, -7, 7, 2.4, 7, DEEP, 0.6)
	m.block(-5.6, 2.4, -5.6, 5.6, 12, 5.6, HULL, 1.4)
	for a in 4: # feet that lean on the tower
		m.t = Transform3D(Basis(Vector3.UP, a * PI / 2 + PI / 4), Vector3.ZERO)
		m.bar(-1.4, 0, 6, 1.4, 7.6, 8.4, HULL2)
	for a in 4:
		m.t = Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO)
		m.bar(-2.8, 4.4, 5.5, 2.8, 9.6, 5.8, DEEP)
		m.light(-1.8, 6.2, 5.7, 1.8, 7.8, 6.0, RAY)
	m.t = Transform3D()
	m.post(0, 12, 0, 5.4, 1.8, HULL2, 8)
	m.post(0, 13.8, 0, 4.2, 2.2, DEEP, 8)
func turret_head(m: Models.Maker) -> void: _head(m, AMBER)
func turret_head_hot(m: Models.Maker) -> void: _head(m, HOT)
func turret_head_off(m: Models.Maker) -> void: _head(m, Color.TRANSPARENT)
## The part that turns, looking to the front, around (0, 22, 0). eye: the colour of its light.
func _head(m: Models.Maker, eye: Color) -> void:
	var on := eye.a > 0.0
	m.post(0, 16, 0, 2.6, 2.6, HULL2, 6)
	m.block(-4.4, 18.2, -6.2, 4.4, 26, 4.4, HULL, 1.3, Hull.BODY, true)
	m.bar(-3.2, 26, -5, 3.2, 27, 2.2, HULL2)
	for s in [-1, 1]:
		m.bar(s * 4.4, 18.8, -4.4, s * 6.2, 24.6, 3, HULL2) # cheeks
		m.bar(s * 6.2, 20.8, -3.2, s * 6.5, 21.8, 1.8, ORANGE)
		m.drum(Vector3(s * 2.1, 20.8, 9), Vector3.BACK, 1.25, 10, 6, DEEP) # barrels
		m.drum(Vector3(s * 2.1, 20.8, 13), Vector3.BACK, 1.8, 2.4, 6, HULL2)
		if on: m.light(s * 2.1 - 0.7, 20.1, 14, s * 2.1 + 0.7, 21.5, 14.4, eye)
	m.bar(-3, 23, 4.2, 3, 25.4, 5, DEEP)
	if on: m.light(-2.2, 23.6, 4.9, 2.2, 24.8, 5.3, eye)
	m.bar(-2.8, 20, -7, 2.8, 25, -6.2, DEEP)
	for y in [21, 23]:
		if on: m.light(-1.8, y, -7.2, 1.8, y + 0.8, -6.9, RAY)
	m.bar(2.2, 27.2, -3.4, 2.7, 31, -2.9, DEEP) # antenna
	if on: m.light(2.0, 31, -3.6, 2.9, 31.7, -2.7, eye)

# ---------------------------------------------------------------- the barrier
func energy_barrier(m: Models.Maker) -> void: _barrier(m, true)
func energy_barrier_open(m: Models.Maker) -> void: _barrier(m, false)
func _barrier(m: Models.Maker, on: bool) -> void:
	for q in [["left", "right"], ["right", "left"], ["", "left right front"], ["front", "left right back"], ["back", "left right front"]]: # a pole where it ends or turns
		m.part(q[0], q[1])
		m.t = Transform3D()
		m.bar(-2, 0, -2, 2, 16, 2, HULL)
		for a in 4:
			m.t = Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO)
			m.light(-0.6, 2, 1.9, 0.6, 14, 2.2, RAY if on else Color("2f5f86"))
		m.t = Transform3D()
	for end in [["", "down", 0.0, 1.8], ["", "up", 14.2, 16.0]]:
		for s in SIDES:
			m.part(s[0], end[1])
			m.t = Transform3D(Basis(Vector3.UP, s[1]), Vector3.ZERO)
			m.bar(0, end[2], -1.3, 8, end[3], 1.3, HULL)
			m.light(1, end[2] + 0.5, -1.45, 7, end[3] - 0.5, 1.45, RAY if on else Color("2f5f86"))
	if on:
		for s in SIDES:
			m.part(s[0])
			m.t = Transform3D(Basis(Vector3.UP, s[1]), Vector3.ZERO)
			for x in [2.0, 6.0]:
				m.light(x - 0.4, 0, -0.4, x + 0.4, 16, 0.4, RAY)
			for y in [3.6, 11.6]: m.light(0, y, -0.25, 8, y + 0.8, 0.25, RAY.darkened(0.15))
	m.t = Transform3D()

# ---------------------------------------------------------------- the sensor
func sensor_beacon(m: Models.Maker) -> void: _beacon(m, RAY)
func sensor_beacon_alarm(m: Models.Maker) -> void: _beacon(m, HOT)
func _beacon(m: Models.Maker, eye: Color) -> void:
	m.block(-4.4, 0, -4.4, 4.4, 2, 4.4, DEEP, 0.6)
	m.block(-3.2, 2, -3.2, 3.2, 5, 3.2, HULL, 1.0)
	for a in 4:
		m.t = Transform3D(Basis(Vector3.UP, a * PI / 2), Vector3.ZERO)
		m.light(-1.4, 3, 3.1, 1.4, 4, 3.4, eye)
	m.t = Transform3D()
	m.post(0, 5, 0, 1.3, 11.5, HULL2, 8)
	for y in [8, 12]: m.post(0, y, 0, 1.9, 0.9, DEEP, 8)
	m.post(0, 16.5, 0, 3.4, 1.2, HULL, 10)
	m.post(0, 17.7, 0, 2.5, 4.2, eye, 10, -1.0, Hull.GLOW)
	for a in 4:
		m.t = Transform3D(Basis(Vector3.UP, a * PI / 2 + PI / 4), Vector3.ZERO)
		m.bar(-0.4, 17.7, 2.5, 0.4, 21.9, 3.1, DEEP)
	m.t = Transform3D()
	m.post(0, 21.9, 0, 3.4, 1.2, HULL, 10, 2.2)
	m.bar(-0.3, 23.1, -0.3, 0.3, 26, 0.3, DEEP)
