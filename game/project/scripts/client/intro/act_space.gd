extends "res://scripts/client/intro/stage.gd"
## Everything seen from space: T'vara before and after, the pod alone, the station, the title, and the fall to the new world.

const Props := preload("res://scripts/client/intro/props.gd")
const SUNWARD := Vector3(0.75, 0.55, 0.45)
var home: Node3D
var home_mat: ShaderMaterial
var home_air: ShaderMaterial
var moons: Array[Node3D] = []
var mist: Array[MultiMeshInstance3D] = []
var pod_mist: MultiMeshInstance3D
var ship: Node3D ## the pod, nose toward -Z
var jets: Array[MeshInstance3D] = []
var ship_light: OmniLight3D
var burst: Array[Node3D] = []
var core: MeshInstance3D
var streak: MeshInstance3D
var ring: MeshInstance3D
var after: Node3D ## drifting rubble
var cabin: Node3D
var cabin_lamp: OmniLight3D
var cabin_rim: OmniLight3D
var child: Node3D
var lounge: Node3D
var station: Node3D
var hull: ShaderMaterial
var earth: Node3D
var earth_mat: ShaderMaterial
var giant: Node3D
var star: MeshInstance3D
var star_halo: MeshInstance3D
var traffic: Array[Node3D] = []
var key: DirectionalLight3D
var back: DirectionalLight3D
var plasma: MultiMeshInstance3D
var plasma_glow: MeshInstance3D
const BOOM := 127.6

func build() -> void:
	use_sky({"space": 1.0})
	env.ambient_light_color = Color(0.22, 0.2, 0.42)
	env.ambient_light_energy = 0.35
	key = sun(-SUNWARD, Color(1.0, 0.93, 0.85), 1.6, true, 90)
	back = sun(Vector3(0.6, 0.1, 0.8), Color(0.4, 0.5, 1.0), 0.5, false)
	home = planet(100, {"kind": 0, "cells": 120.0, "light_dir": Vector3(-0.55, 0.75, 0.55), "rim_col": Color(0.35, 0.45, 1.0), "rim": 1.2}, Vector3.ZERO, Color(0.32, 0.5, 1.0), 1.0)
	home_mat = home.get_node("Ground").material_override
	home_air = home.get_node("Air").material_override
	for q in [[9.0, Color(0.33, 0.27, 0.3), Color(0.55, 0.47, 0.5)], [3.4, Color(0.4, 0.38, 0.42), Color(0.6, 0.58, 0.6)]]:
		moons.append(planet(q[0], {"kind": 3, "cells": 30.0, "a_col": q[1], "b_col": q[2], "light_dir": Vector3(-0.55, 0.75, 0.55), "rim": 0.25}))
	var places := []
	for i in 26:
		var x := -60.0 + i * 4.8 + rng.randf_range(-3, 3)
		places.append([x, -17.0 + absf(x) * 0.13 + rng.randf_range(-1.5, 1.5), rng.randf_range(-66, -46), rng.randf_range(5, 11)])
	mist.append(cloud_banks(places, 90, Vector2(0.4, 1.9), Color(0.33, 0.24, 0.43)))
	places = []
	for i in 34: places.append([-52.0 + i * 3.2, -15.0 + rng.randf_range(-2.0, 0.6), rng.randf_range(-44, -34), rng.randf_range(5, 9)])
	mist.append(cloud_banks(places, 70, Vector2(0.4, 1.6), Color(0.26, 0.19, 0.36)))
	var low := []
	for i in 34: low.append([(-1.0 if i % 2 else 1.0) * rng.randf_range(22, 75), -21.0 + rng.randf_range(-4, 3), rng.randf_range(-80, -30), rng.randf_range(5, 10)])
	pod_mist = cloud_banks(low, 45, Vector2(0.4, 1.9), Color(0.42, 0.29, 0.48))
	_ship()
	_burst()
	_cabin()
	_station()
	_new_worlds()
	all({"fog_density": 0.0})
	solid.set_shader_parameter("rim", 0.5)
	solid.set_shader_parameter("rim_col", Color(0.5, 0.6, 1.0))
	(cabin.get_child(0).material_override as ShaderMaterial).set_shader_parameter("rim", 0.0)

func _ship() -> void:
	ship = Node3D.new()
	add_child(ship)
	var m := put(Props.pod(false), solid, Vector3.ZERO, ship)
	m.basis = Basis(Vector3.RIGHT, -PI / 2)
	m.position.z = 2.4
	for s in [-1, 1]:
		jets.append(jet(Vector3(s * 0.72, 0, 2.75), 0.6, 9.0, Color(0.35, 0.65, 1.0), 2.6, ship))
		jets.append(glow(Vector3(s * 0.72, 0, 2.9), 3.6, Color(0.35, 0.65, 1.0), 1.5, 0, ship))
	ship_light = lamp(Vector3(0, 0, 4.2), Color(0.4, 0.7, 1.0), 3.0, 9, ship)
	plasma = bits(240, func(_i): return Vector3(rng.randf_range(-1.7, 1.7), rng.randf_range(-1.7, 1.7), rng.randf_range(-2.6, 0.5)), Vector2(0.08, 0.3), {"life": 0.7, "vel": Vector3(0, 0, 30), "spread": 2.0, "swirl": 0.2, "stretch": 0.05, "g0": 3.2, "g1": 2.6, "g2": 1.2, "c2": Color(0.7, 0.12, 0.05)}, ship)
	plasma_glow = glow(Vector3(0, 0, -2.4), 11, Color(1.0, 0.45, 0.15), 1.6, 0, ship)

func _pulse(k: float) -> void:
	for i in jets.size():
		jets[i].visible = k > 0.01
		(jets[i].material_override as ShaderMaterial).set_shader_parameter("power", (2.6 if i % 2 == 0 else 1.5) * k * (0.92 + 0.08 * sin(t * 40.0 + i)))
	ship_light.light_energy = 3.0 * k

func _burst() -> void:
	# pieces of the crust fly out along their own direction
	for q in [[1500, 0.78, 1.0, 24.0, Vector2(1.6, 7.5), Color(0.2, 0.09, 0.09), 1.0, 28.0], [1500, 0.15, 0.95, 8.0, Vector2(2.0, 7.0), Color(1.0, 0.3, 0.05), 1.5, 15.0], [900, 0.3, 0.9, 44.0, Vector2(0.5, 1.8), Color(1.0, 0.36, 0.08), 1.7, 20.0], [420, 0.05, 0.4, 85.0, Vector2(0.35, 0.9), Color(1.0, 0.6, 0.25), 2.4, 14.0]]:
		var list := []
		for i in q[0]:
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var side := d.cross(Vector3(0.1, 0.9, 0.3)).normalized()
			var fast := rng.randf_range(0.35, 1.5)
			list.append([Transform3D(Basis(side * fast, d * fast, side.cross(d) * fast), d * 100.0 * rng.randf_range(q[1], q[2])), Color.WHITE, Color(rng.randf(), rng.randf_range(q[4].x, q[4].y), rng.randf(), rng.randf_range(0.8, 1.3))])
		var hot: Color = q[5]
		var n := _multi(unit(), make("bits", {"once": true, "start": BOOM, "life": q[7], "vel": Vector3(0, q[3], 0), "spread": 1.5, "swirl": 0.0, "grow": 0.004, "size0": 1.0, "size1": 0.55, "c0": Color(1.0, 0.62, 0.22) if q[6] > 1.0 else Color(0.7, 0.2, 0.08), "c1": hot, "c2": hot.darkened(0.6), "g0": 2.4 if q[6] > 1.0 else 1.2, "g1": q[6], "g2": q[6] * 0.5, "shade": 0.4, "core_col": Color(1.0, 0.36, 0.08) * (1.0 if q[6] > 1.0 else 1.0), "stretch": 0.02 if q[3] > 40 else 0.0}), list, false)
		n.custom_aabb = AABB(Vector3.ONE * -3000, Vector3.ONE * 6000)
		burst.append(n)
	core = glow(Vector3.ZERO, 300, Color(1.0, 0.48, 0.14), 0.0)
	streak = glow(Vector3.ZERO, 1, Color(1.0, 0.5, 0.18), 0.0, 2)
	ring = glow(Vector3.ZERO, 1, Color(1.0, 0.55, 0.25), 0.0, 3)
	after = Node3D.new()
	add_child(after)
	for i in 34:
		var f := Forge.new()
		var s := rng.randf_range(0.5, 2.6)
		f.rock(s, Vector3.ZERO, Color(0.6, 0.43, 0.42), rng)
		for k in 3: f.box(Vector3(s * 0.9, s * 0.07, s * 0.07), Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) * s, Color(1.0, 0.36, 0.12), {"glow": 1.6, "b": 0.0, "rot": Vector3(rng.randf() * 3, rng.randf() * 3, 0)})
		var m := put(f.mesh(), solid, Vector3(rng.randf_range(-34, 34), rng.randf_range(-13, 15), rng.randf_range(-75, -16)), after)
		m.set_meta("spin", Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.2, 0.2)))
		m.set_meta("at", m.position)

func _cabin() -> void:
	cabin = Node3D.new()
	add_child(cabin)
	put(Props.cabin(1.12), make("solid", {"grain": 0.12}), Vector3.ZERO, cabin)
	lounge = Node3D.new() # the same cabin without seat and side lamps, for the title
	add_child(lounge)
	put(Props.cabin(1.12, false), make("solid", {"grain": 0.12}), Vector3.ZERO, lounge)
	cabin_lamp = lamp(Vector3(-0.75, 1.75, -0.35), Color(1.0, 0.58, 0.28), 1.0, 4.5)
	cabin_rim = lamp(Vector3(0.3, 1.5, -1.9), Color(0.5, 0.45, 1.0), 1.2, 4.0)
	child = story.Cast.child(self)

func _station() -> void:
	station = Node3D.new()
	add_child(station)
	_traffic()
	var real := StationView.new() # the game's own station
	if "far_far" in real:
		const SIZE := 0.31
		real.transform = Transform3D(Basis().scaled(Vector3.ONE * SIZE), Vector3(-256, -100, -256) * SIZE)
		station.add_child(real)
		return
	real.free()
	hull = make("block", {"up_col": Color(0.1, 0.12, 0.3), "cell": 1.6, "lit": 0.42, "power": 1.0, "grain": 0.12, "pane": Vector2(1.5, 1.9)})
	var c := [Color(0.5, 0.47, 0.51), Color(0.4, 0.38, 0.44), Color(0.58, 0.55, 0.57), Color(0.28, 0.265, 0.33)]
	const R := 62.0
	for i in 64: # the great ring
		var a := TAU * i / 64.0
		var p := Vector3(cos(a) * R, 0, sin(a) * R)
		var r := Vector3(0, -a, 0)
		brick(hull, Vector3(7.5, 6.2, 6.4), p, c[i % 2], 1, 0.0, 0.0, r)
		brick(hull, Vector3(9.0, 1.2, 6.5), p + Vector3(0, 3.5, 0), c[2], 0, 0.0, 0.0, r)
		brick(hull, Vector3(8.6, 1.0, 6.5), p + Vector3(0, -3.4, 0), c[3], 0, 0.0, 0.0, r)
		if i % 2 == 0: brick(hull, Vector3(5.0, 1.4, 3.6), p + Vector3(0, 4.7, 0), c[1], 0, 0.0, 0.0, r)
		if i % 4 == 2: brick(hull, Vector3(1.0, rng.randf_range(5, 14), 1.0), p + Vector3(0, -7, 0), c[3], 0, 0.0, 0.0, r)
		if i % 8 == 0:
			var h := rng.randf_range(10, 17)
			brick(hull, Vector3(9.5, h, 9.5), p + Vector3(0, h * 0.35, 0), c[1], 1, 0.0, 0.0, r)
			brick(hull, Vector3(6.5, h * 0.5, 6.5), p + Vector3(0, h * 0.95, 0), c[2], 1, 0.0, 0.0, r)
			brick(hull, Vector3(0.9, 13, 0.9), p + Vector3(0, h * 1.2 + 4, 0), c[3])
			brick(hull, Vector3(6, 9, 6), p + Vector3(0, -7, 0), c[1], 1, 0.0, 0.0, r)
	for i in 4: # spokes
		var a := TAU * (i + 0.5) / 4.0
		for k in 7: brick(hull, Vector3(7.0, 4.0 if k % 2 else 4.8, 5.5), Vector3(cos(a), 0, sin(a)) * (21 + k * 6.0), c[k % 2], 1, 0.0, 0.0, Vector3(0, -a, 0))
	# hub: stacked drums, then spires above and below
	for q in [[25, -2, 5, 1], [27, 1.5, 1.4, 0], [22, 5.5, 6, 1], [23.5, 9, 1.0, 0], [17.5, 12, 5, 1], [18.8, 15, 0.9, 0], [12.5, 18, 5.5, 1], [13.5, 21, 0.9, 0], [8.5, 24, 6, 1], [21, -6.5, 4, 1], [15, -11, 5, 1], [16, -14, 0.9, 0], [10, -17.5, 6, 1], [6, -24, 7, 1]]:
		for i in 12:
			var a := TAU * i / 12.0
			brick(hull, Vector3(q[0] * 0.62, q[2], q[0] * 0.56), Vector3(cos(a) * q[0] * 0.7, q[1], sin(a) * q[0] * 0.7), c[2] if q[3] == 0 else c[i % 2], q[3], 0.0, 0.0, Vector3(0, -a, 0))
	for i in 12:
		var a := TAU * i / 12.0
		brick(hull, Vector3(0.7, 0.9, 7.6), Vector3(cos(a) * 26.6, 3.0, sin(a) * 26.6) * Vector3(1.02, 1, 1.02), Color(0.35, 0.5, 1.0), 0, 0.0, 2.4, Vector3(0, -a, 0))
	for q in [[0, 0, 5.0, 46], [4.6, 2.5, 3.0, 32], [-4.4, 3.0, 3.2, 37], [1.5, -5.0, 2.8, 27], [-3.0, -3.8, 2.4, 22], [6.5, -2.4, 1.8, 18]]:
		brick(hull, Vector3(q[2], q[3], q[2]), Vector3(q[0], 26 + q[3] * 0.5 - 4, q[1]), c[2], 1)
		brick(hull, Vector3(q[2] * 0.2, q[3] * 0.8, 0.2), Vector3(q[0], 26 + q[3] * 0.45, q[1] + q[2] * 0.5 + 0.05), Color(0.35, 0.65, 1.0), 0, 0.0, 2.6)
		brick(hull, Vector3(0.5, 9, 0.5), Vector3(q[0], 26 + q[3], q[1]), c[3])
		brick(hull, Vector3(q[2] * 0.8, q[3] * 0.9, q[2] * 0.8), Vector3(q[0] * 0.8, -26 - q[3] * 0.4, q[1] * 0.8), c[1], 1)
	for i in 3: # banners in navy and gold
		var a := PI * 0.5 + (i - 1) * 0.5
		var p := Vector3(cos(a) * (R + 4.4), -8.5, sin(a) * (R + 4.4))
		brick(hull, Vector3(0.3, 16, 8), p, Color(0.89, 0.69, 0.29), 0, 0.0, 0.1, Vector3(0, -a, 0))
		brick(hull, Vector3(0.5, 15, 6.8), p, Color(0.13, 0.16, 0.45), 0, 0.0, 0.15, Vector3(0, -a, 0))
	var n := pack(hull)
	n.reparent(station, false)

func _traffic() -> void:
	for i in 5:
		var s := Node3D.new()
		add_child(s)
		put(Props.ship(i + 3), solid, Vector3.ZERO, s)
		for k in [-1, 1]: jet(Vector3(k * 1.6, -0.1, 4.0), 0.45, 11, Color(0.35, 0.65, 1.0), 2.0, s)
		traffic.append(s)

func _new_worlds() -> void:
	earth = planet(100, {"kind": 1, "cells": 84.0, "clouds": 1.0, "cities": 0.0, "light_dir": SUNWARD, "rim_col": Color(0.3, 0.6, 1.0), "rim": 1.3}, Vector3.ZERO, Color(0.3, 0.6, 1.0), 1.25)
	earth_mat = earth.get_node("Ground").material_override
	giant = planet(16, {"kind": 2, "cells": 46.0, "a_col": Color(0.55, 0.38, 0.36), "b_col": Color(0.78, 0.62, 0.52), "light_dir": SUNWARD, "rim": 0.3})
	var t2 := TorusMesh.new()
	t2.inner_radius = 21.0; t2.outer_radius = 31.0; t2.rings = 80; t2.ring_segments = 4
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.36, 0.28, 0.27)
	var r := put(t2, rm, Vector3.ZERO, giant)
	r.scale = Vector3(1, 0.02, 1)
	r.rotation = Vector3(0.25, 0, -0.32)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	star = glow(Vector3.ZERO, 1, Color(1.0, 0.75, 0.5), 3.0)
	star_halo = glow(Vector3.ZERO, 1, Color(1.0, 0.45, 0.2), 0.8)

func earth_picture(raw: PackedByteArray) -> void:
	var im := Image.create_from_data(1536, 768, false, Image.FORMAT_RGB8, raw)
	im.generate_mipmaps()
	earth_mat.set_shader_parameter("map", ImageTexture.create_from_image(im))

func _step(show: Array) -> void:
	for n in [home, moons[0], moons[1], ship, core, streak, ring, after, cabin, lounge, child, station, earth, giant, star, star_halo]: n.visible = n in show
	for n in mist: n.visible = "mist" in show
	pod_mist.visible = "low mist" in show
	for n in burst: n.visible = "burst" in show
	for n in traffic: n.visible = station in show
	plasma.visible = false
	plasma_glow.visible = false
	cabin_lamp.light_energy = 0.0
	cabin_rim.light_energy = 0.0
	ship_light.visible = ship in show
	key.light_energy = 1.6
	back.light_energy = 0.5
	env.ambient_light_energy = 0.35

func _debris(sec: float, drift: Vector3) -> void:
	for m: Node3D in after.get_children():
		m.position = m.get_meta("at") + drift * sec
		m.rotation = m.get_meta("spin") * (sec + 7.0) * 1.4

func prologue(u: float, _dt: float, cam: Camera3D) -> void:
	_step([home, moons[0], moons[1], "mist"])
	var k := u / 18.0
	home.position = Vector3(0, -58, -205)
	home.rotation = Vector3(0.55, 0.35 + u * 0.006, 0.1)
	home_mat.set_shader_parameter("crack", 0.3 + 0.16 * k)
	home_mat.set_shader_parameter("heat", 0.75 + 0.5 * k)
	home_mat.set_shader_parameter("swell", 0.0)
	home_mat.set_shader_parameter("rim", 1.2)
	home_air.set_shader_parameter("power", 1.0)
	moons[0].position = Vector3(74, 49, -210)
	moons[1].position = Vector3(97, 38, -215)
	look(cam, Vector3(-5 + k * 6, 3.0 - k * 5.0, 14 - k * 34), Vector3(-1 + k * 2, 8.5 - k * 9.0, -150), 46, 0.02 - k * 0.03)

func leave(u: float, _dt: float, cam: Camera3D) -> void: # the pod climbs out with its home burning below
	_step([home, moons[0], ship, "low mist"])
	home.position = Vector3(0, -118, -70)
	home.rotation = Vector3(1.0, 0.8 + u * 0.01, 0.3)
	home_mat.set_shader_parameter("crack", 0.62 + u * 0.03)
	home_mat.set_shader_parameter("heat", 1.4)
	home_mat.set_shader_parameter("swell", 0.0)
	moons[0].position = Vector3(-95, 60, -260)
	var p := Vector3(-9, -20, -52).lerp(Vector3(5.0, 1.6, -9), pow(u / 7.0, 0.8))
	ship.position = p + Vector3(sin(t * 1.3) * 0.2, cos(t * 1.7) * 0.15, 0)
	ship.basis = Basis.looking_at(Vector3(0.42, 0.5, 1.0), Vector3.UP) * Basis(Vector3.BACK, u * 0.12)
	_pulse(1.0)
	back.light_energy = 1.0
	look(cam, Vector3(1.5, 1.5, 6), Vector3(0.6 - u * 0.05, -5.0 + u * 0.5, -30), 50)
	shake(cam, 0.25)

func destruction(u: float, _dt: float, cam: Camera3D) -> void:
	var s := t - BOOM
	_step([home, moons[1], core, streak, ring, "burst"])
	home.visible = s < 0.16
	home.position = Vector3.ZERO
	home.rotation = Vector3(0.3, 1.9, 0.1)
	var pre := clampf(u / 2.6, 0, 1)
	home_mat.set_shader_parameter("crack", 0.72 + 0.28 * pre)
	home_mat.set_shader_parameter("heat", 1.5 + pre * pre * 4.0)
	home_mat.set_shader_parameter("swell", 0.07 * pre * pre)
	home_air.set_shader_parameter("power", 1.0 - pre * 0.7)
	moons[1].position = Vector3(-150, 70, -40)
	var hot := exp(-maxf(0, s) * 0.22)
	(core.material_override as ShaderMaterial).set_shader_parameter("power", (0.2 * pre * pre) if s < 0 else 3.0 * hot * (0.9 + 0.1 * sin(t * 13.0)))
	core.scale = Vector3.ONE * (300.0 if s < 0 else 210.0 + 260.0 * (1.0 - exp(-s * 1.6)))
	streak.basis = cam.basis * Basis(Vector3.BACK, 0.24) * Basis.from_scale(Vector3(900.0 * (1.0 - exp(-maxf(0, s) * 4.0)) + 1.0, 26, 1))
	(streak.material_override as ShaderMaterial).set_shader_parameter("power", 2.2 * hot if s > 0 else 0.0)
	ring.basis = Basis(Vector3.RIGHT, -1.25) * Basis(Vector3.UP, 0.25) * Basis.from_scale(Vector3.ONE * (1.0 + 330.0 * maxf(0, s)))
	(ring.material_override as ShaderMaterial).set_shader_parameter("power", 1.5 * exp(-maxf(0, s) * 0.75) if s > 0 else 0.0)
	ring.visible = s > 0 and s < 5
	key.light_energy = 0.4
	env.ambient_light_color = Color(0.22, 0.2, 0.42)
	look(cam, Vector3(18 + u * 0.8, 14, 330 - u * 1.6 + 26.0 * (1.0 - exp(-maxf(0, s) * 1.2))), Vector3(0, 2, 0), 44, 0.02)
	shake(cam, 0.15 + 4.0 * (exp(-s * 0.9) if s > 0 else 0.4 * pre), 1.5)

func alone(u: float, dt: float, cam: Camera3D) -> void:
	_step([cabin, child, after])
	key.light_energy = 0.15
	back.light_energy = 0.25
	env.ambient_light_energy = 0.3
	cabin.position = Vector3.ZERO
	child.position = Vector3(0, 0.12, -0.12)
	child.rotation = Vector3(0, -0.95, 0)
	var down := ramp(u, 5.4, 7.2) - ramp(u, 9.6, 11.0)
	story.Cast.move(child, dt, 4, 0, {"face": "sad", "pitch": 0.14 - down * 0.5 + sin(t * 1.6) * 0.015, "head": -0.35 + down * 0.15})
	cabin_lamp.position = Vector3(0.9, 1.75, 0.55)
	cabin_lamp.light_energy = 0.55 + 0.05 * sin(t * 2.2)
	cabin_rim.position = Vector3(-0.35, 1.5, -1.0)
	cabin_rim.light_energy = 1.6
	_debris(u, Vector3(-0.42, 0.05, 0.25))
	var k := soft(u / 12.0)
	look(cam, Vector3(0.86 - k * 0.07, 1.02, 0.28 + k * 0.05), Vector3(-0.2, 0.98, -0.62), 48)
	cam.position.y += sin(t * 0.7) * 0.012

func road(u: float, _dt: float, cam: Camera3D) -> void:
	_step([ship, station, earth, giant, star])
	key.light_energy = 2.6
	var k := soft(u / 10.0)
	station.position = Vector3(30, 2, -170)
	station.rotation = Vector3(0.24, u * 0.016, 0.05)
	earth.position = Vector3(196, 4, -290)
	earth.scale = Vector3.ONE * 1.3
	earth.rotation = Vector3(0.3, 2.4 + u * 0.004, 0.2)
	giant.position = Vector3(-190, 88, -520)
	star.position = Vector3(-330, 150, -700)
	star.scale = Vector3.ONE * 60
	earth_mat.set_shader_parameter("light_dir", Vector3(-0.7, 0.55, 0.65))
	(earth.get_node("Air").material_override as ShaderMaterial).set_shader_parameter("light_dir", Vector3(-0.7, 0.55, 0.65))
	key.basis = Basis.looking_at(Vector3(0.7, -0.55, -0.65), Vector3.UP)
	var p := Vector3(-10.5, -4.2, -12).lerp(Vector3(9.0, 0.5, -120), pow(k, 1.5))
	ship.position = p + Vector3(sin(t * 0.8) * 0.2, cos(t * 1.1) * 0.2, 0)
	ship.basis = Basis.looking_at(Vector3(0.36, 0.05, -1.0), Vector3.UP) * Basis(Vector3.BACK, -0.12 + 0.1 * sin(t * 0.6))
	_pulse(1.0)
	for i in traffic.size():
		var s := traffic[i]
		var a := i * 1.31
		s.position = station.position + Vector3(cos(a) * 95 + sin(a) * (u - 5) * 6, 14 - i * 9, sin(a) * 60 + 45 + cos(a) * (u - 5) * 6)
		s.basis = Basis.looking_at(Vector3(sin(a), 0.02, cos(a)), Vector3.UP)
	look(cam, Vector3(-3.0 + k * 5.0, 1.4 + k * 1.5, 8 - k * 26), Vector3(10 + k * 14, 0.8, -100), 48)

func title(u: float, _dt: float, cam: Camera3D) -> void: # from inside the pod: the new system through the window
	_step([lounge, earth, giant, moons[0], moons[1], star, star_halo])
	cabin.position = Vector3.ZERO
	cabin_lamp.position = Vector3(-1.2, 1.7, 0.1)
	cabin_lamp.light_energy = 0.55
	cabin_rim.position = Vector3(0.7, 1.4, -1.5)
	cabin_rim.light_energy = 0.7
	key.light_energy = 0.3
	env.ambient_light_energy = 0.3
	earth.position = Vector3(-34, -94, -232)
	earth.scale = Vector3.ONE * 1.08
	earth.rotation = Vector3(0.5, 3.4 + u * 0.007, 0.1)
	var ld := Vector3(0.5, 0.8, 0.35)
	earth_mat.set_shader_parameter("light_dir", ld)
	(earth.get_node("Air").material_override as ShaderMaterial).set_shader_parameter("light_dir", ld)
	giant.position = Vector3(-10, 96, -430)
	giant.scale = Vector3.ONE * 0.9
	moons[0].position = Vector3(18, 34, -270)
	moons[1].position = Vector3(-30, 42, -300)
	star.position = Vector3(-88, 104, -440)
	star.scale = Vector3.ONE * 70
	star_halo.position = star.position
	star_halo.scale = Vector3.ONE * 230
	var k := soft(u / 11.0)
	look(cam, Vector3(0.42 - k * 0.06, 1.4, 0.95 - k * 0.14), Vector3(-1.02 - k * 0.04, 1.36, -1.1), 52)

func dive(u: float, _dt: float, cam: Camera3D, id: String, map: Texture2D, tint: Color) -> void: # the pod hits the air of the chosen world
	_step([ship, earth])
	if map: earth_mat.set_shader_parameter("map", map)
	earth_mat.set_shader_parameter("clouds", 1.0 if id == "earth" else 0.35)
	earth_mat.set_shader_parameter("rim_col", tint)
	(earth.get_node("Air").material_override as ShaderMaterial).set_shader_parameter("col", tint)
	earth_mat.set_shader_parameter("light_dir", Vector3(-0.4, 0.8, 0.4))
	(earth.get_node("Air").material_override as ShaderMaterial).set_shader_parameter("light_dir", Vector3(-0.4, 0.8, 0.4))
	earth.scale = Vector3.ONE * 4.0
	earth.position = Vector3(40, -440 + u * 3.0, -190)
	earth.rotation = Vector3(0.6, 1.2 + u * 0.004, 0)
	key.light_energy = 1.2
	ship.position = Vector3(2.0 - u * 0.6, 1.4 - u * 0.5, -13 - u * 1.4)
	ship.basis = Basis.looking_at(Vector3(0.35, -0.5, -1.0), Vector3.UP) * Basis(Vector3.BACK, u * 0.35)
	_pulse(0.0)
	ship_light.position.z = -3.5
	ship_light.light_color = Color(1.0, 0.5, 0.2)
	ship_light.light_energy = 5.0 * ramp(u, 0.6, 1.8)
	plasma.visible = u > 0.5
	(plasma.material_override as ShaderMaterial).set_shader_parameter("amount", ramp(u, 0.5, 2.4))
	plasma_glow.visible = true
	(plasma_glow.material_override as ShaderMaterial).set_shader_parameter("power", 2.0 * ramp(u, 0.6, 2.2) * (0.9 + 0.1 * sin(t * 31.0)))
	look(cam, Vector3(-3.5, 4.4, 1.0 - u * 0.8), ship.position + Vector3(1.2, -0.8, -3), 46, -0.06)
	shake(cam, 0.3 + 1.5 * ramp(u, 0.6, 2.6), 1.7)
