extends "res://scripts/client/intro/stage.gd"
## T'vara's capital on its last night: the collapse and the family's run to the evacuation bay.
## The street runs along Z. Everyone runs toward +Z, where the bay gate stands.

const STONE := [Color(0.27, 0.2, 0.26), Color(0.22, 0.17, 0.24), Color(0.32, 0.23, 0.27), Color(0.19, 0.155, 0.22)]
const GATE := 67.0
var town: ShaderMaterial
var vein: ShaderMaterial
var crowd := []
var family := {}
var witness
var meteors := []
var sign_: Node3D
var hits: OmniLight3D
var front: OmniLight3D
var wall_fire: OmniLight3D
var gate_lamp: OmniLight3D
var beam: MeshInstance3D

func build() -> void:
	use_sky({"space": 0.0, "low": Color(0.66, 0.15, 0.17), "high": Color(0.22, 0.035, 0.1), "cloud": Color(0.42, 0.09, 0.14), "hot_dir": Vector3(-0.25, 0.08, -1), "hot": Color(0.8, 0.22, 0.1)})
	env.ambient_light_color = Color(0.5, 0.22, 0.32)
	env.ambient_light_energy = 0.55
	sun(Vector3(0.45, -0.55, 0.9), Color(1.0, 0.36, 0.22), 1.7, true, 70)
	sun(Vector3(-0.7, -0.4, -0.5), Color(0.55, 0.3, 0.75), 0.45, false)
	town = make("block", {"up_col": Color(0.42, 0.09, 0.15), "low_col": Color(0.95, 0.3, 0.08), "low_h": 8.0, "power": 1.2, "lit": 0.34})
	vein = make("block", {"power": 1.0, "grain": 0.5})
	_ground()
	_towers()
	pack(town)
	pack(vein, false)
	_gate()
	# fires along the walls and behind the runners
	for i in 11:
		var s := -1 if i % 2 else 1
		var z := -44.0 + i * 9.0
		fire(Vector3(s * rng.randf_range(8.5, 10.5), 0, z), Vector2(1.6, 2.2), rng.randf_range(2.6, 4.8), 70)
	for q in [[-22, -60, 9.0], [25, -85, 12.0], [-34, -110, 14.0], [6, -120, 12.0]]: fire(Vector3(q[0], 0, q[1]), Vector2(5, 5), q[2], 90, Vector2(1.0, 2.6))
	for q in [[-18, -52], [24, -70], [-30, -100], [14, -130], [30, -20], [-26, 0]]: smoke(Vector3(q[0], 6, q[1]), Vector2(4, 4), 34, 40, Vector2(1.6, 4.2), Color(0.2, 0.07, 0.1))
	for i in 4: fire(Vector3(-8.0, 0, 22.0 + i * 8.0), Vector2(1.4, 4.0), 5.5, 130, Vector2(0.25, 0.8)) # the wall of flame they run past
	embers(AABB(Vector3(-14, 0, -45), Vector3(28, 12, 110)), 420)
	hits = lamp(Vector3(-14, 22, -40), Color(1, 0.5, 0.2), 0, 60)
	front = lamp(Vector3(0, 2, 4), Color(1.0, 0.62, 0.36), 0.0, 9)
	wall_fire = lamp(Vector3(-7, 2.5, 30), Color(1.0, 0.42, 0.12), 0.0, 22)
	sign_ = notice([["EVACUATION", 1.0, 1.75], ["FINAL PHASE", 1.0, 0.7], ["-", 0, 0.05], ["PLANETARY CORE", 0.72, -0.75], ["DESTABILIZING", 0.72, -1.65]], Vector2(8.6, 5.4))
	sign_.transform = Transform3D(Basis(Vector3.UP, -0.32) * Basis(Vector3.BACK, 0.06), Vector3(8.2, 9.2, -13))
	_meteors()
	beam = put(_beam(), solid, Vector3(-3, 12, 0))
	var Cast: GDScript = story.Cast
	for i in 22: crowd.append({"a": Cast.person(self, i % 6), "x": rng.randf_range(-6.2, 6.2), "z": rng.randf_range(0, 46), "v": rng.randf_range(4.0, 5.6)})
	witness = Cast.witness(self)
	family = {"father": Cast.father(self), "mother": Cast.mother(self), "child": Cast.child(self)}
	all({"fog_col": Color(0.4, 0.07, 0.12), "fog_hot": Color(0.7, 0.16, 0.12), "fog_dir": Vector3(-0.25, 0.1, -1), "fog_density": 0.0042, "fog_low": 5.0, "fog_low_k": 0.004})
	solid.set_shader_parameter("rim", 1.1)
	solid.set_shader_parameter("rim_col", Color(1.0, 0.4, 0.15))

func _beam() -> ArrayMesh:
	var f := Forge.new()
	f.box(Vector3(1.1, 1.1, 9), Vector3.ZERO, STONE[2], {"b": 0.12})
	for z in [-3.4, 0.0, 3.4]: f.box(Vector3(1.4, 1.4, 0.7), Vector3(0, 0, z), STONE[0], {"b": 0.1})
	return f.mesh()

func _ground() -> void:
	for z in range(-170, 84, 4):
		for x in range(-14, 15, 4): brick(town, Vector3(3.9, 1.0, 3.9), Vector3(x, -0.5 + rng.randf_range(-0.05, 0.04), z), STONE[rng.randi() % 4].darkened(0.1))
	brick(town, Vector3(400, 1, 420), Vector3(0, -1.2, -100), STONE[1])
	# the ground tears open along a jagged line
	var p := Vector2(3.5, -90.0)
	while p.y < 60.0:
		var q := p + Vector2(rng.randf_range(-2.6, 2.6), rng.randf_range(1.6, 3.4))
		q.x = clampf(q.x, -4.5, 6.0)
		var d := q - p
		brick(vein, Vector3(rng.randf_range(0.14, 0.5), 0.12, d.length() + 0.2), Vector3((p.x + q.x) / 2, 0.0, (p.y + q.y) / 2), Color(1.0, 0.36, 0.1) if rng.randf() < 0.6 else Color(1.0, 0.2, 0.6), 0, 0.0, 2.6, Vector3(0, atan2(d.x, d.y), 0))
		if rng.randf() < 0.45:
			var a := rng.randf_range(-1.4, 1.4)
			brick(vein, Vector3(0.12, 0.1, 3.0), Vector3(p.x + sin(a) * 1.4, 0.0, p.y + cos(a) * 1.4), Color(1.0, 0.3, 0.1), 0, 0.0, 2.0, Vector3(0, a, 0))
		p = q
	for i in 160: # rubble
		var s := rng.randf_range(0.15, 0.7)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		brick(town, Vector3(s, s * 0.8, s), Vector3(side * rng.randf_range(4.5, 11), s * 0.3, rng.randf_range(-60, 64)), STONE[rng.randi() % 4], 0, 0.0, 0.0, Vector3(rng.randf() * 0.5, rng.randf() * 3, 0))

func _tower(x: float, z: float, w: float, h: float, lit: int) -> void:
	var y := 0.0
	var col: Color = STONE[rng.randi() % 4]
	var tiers := rng.randi_range(3, 5)
	for i in tiers:
		var th: float = h * [0.42, 0.26, 0.16, 0.1, 0.06][i] * (1.0 if tiers > 3 else 1.15)
		var tw := w * (1.0 - 0.19 * i)
		brick(town, Vector3(tw, th, tw), Vector3(x, y + th / 2, z), col, lit)
		for s in 4:
			var o := Vector3(1 if s & 1 else -1, 0, 1 if s & 2 else -1) * tw * 0.5
			brick(town, Vector3(tw * 0.17, th * 1.12, tw * 0.17), Vector3(x, y + th * 0.56, z) + o, col.lightened(0.05))
		brick(town, Vector3(tw * 1.1, 0.7, tw * 1.1), Vector3(x, y + th, z), col.darkened(0.2))
		if i == 1 and rng.randf() < 0.4: # a red banner with the old empire's mark
			var bz := z + tw * 0.5 + 0.12
			brick(town, Vector3(tw * 0.34, th * 0.5, 0.12), Vector3(x, y + th * 0.55, bz), Color(0.55, 0.04, 0.05), 0, 0.0, 0.6)
			for r in [0.75, -0.75]: brick(town, Vector3(tw * 0.05, th * 0.26, 0.1), Vector3(x, y + th * 0.57, bz + 0.08), Color(1.0, 0.45, 0.15), 0, 0.0, 2.2, Vector3(0, 0, r))
		y += th
	brick(town, Vector3(w * 0.13, h * 0.3, w * 0.13), Vector3(x, y + h * 0.13, z), col.darkened(0.1))
	brick(town, Vector3(w * 0.04, h * 0.2, w * 0.04), Vector3(x, y + h * 0.34, z), Color(1.0, 0.2, 0.12), 0, 0.0, 0.9)

func _towers() -> void:
	for z in range(-165, 74, 15):
		for s in [-1, 1]:
			if s < 0 and z == -45: continue # the one that comes down
			_tower(s * rng.randf_range(17.5, 19.5), z + rng.randf_range(-1.5, 1.5), rng.randf_range(11, 13.5), rng.randf_range(20, 40) * (1.0 if z > -70 else 1.4), 1)
			if z < 0: _tower(s * rng.randf_range(36, 60), z + rng.randf_range(-4, 4), rng.randf_range(12, 18), rng.randf_range(45, 85), 1)
	for q in [[-9, -190, 26, 150], [22, -215, 24, 118], [-44, -205, 24, 104], [56, -190, 22, 92], [-78, -180, 24, 86]]: _tower(q[0], q[1], q[2], q[3], 1)
	# the collapsing tower is a shell of loose pieces
	for level in 15:
		for i in 4: for k in 4:
			if i in [1, 2] and k in [1, 2]: continue
			brick(town, Vector3(3.2, 3.3, 3.2), Vector3(-22.6 + i * 3.2, 1.65 + level * 3.3, -50 + k * 3.2), STONE[(i + level) % 4], 1, 30.6 + (15 - level) * 0.09 + rng.randf() * 0.9)

func _gate() -> void:
	var f := Forge.new()
	var g := Color(0.34, 0.31, 0.36)
	f.box(Vector3(9, 16, 5), Vector3(-9.5, 8, GATE + 2), g, {"b": 0.25, "top": Vector2(0.85, 0.9)})
	f.box(Vector3(9, 16, 5), Vector3(9.5, 8, GATE + 2), g, {"b": 0.25, "top": Vector2(0.85, 0.9)})
	f.box(Vector3(14, 5.5, 5.5), Vector3(0, 10.2, GATE + 2), g.lightened(0.05), {"b": 0.25})
	for s in [-1, 1]:
		f.box(Vector3(0.3, 7, 0.3), Vector3(s * 4.7, 3.6, GATE - 0.6), Color(1.0, 0.2, 0.15), {"glow": 2.6, "b": 0.0})
		f.box(Vector3(1.0, 7.4, 0.8), Vector3(s * 5.4, 3.7, GATE - 0.4), Color(0.2, 0.19, 0.23), {"b": 0.1})
	for i in 5: f.box(Vector3(9.2, 0.12, 0.25), Vector3(0, 7.2, GATE + 2 + i * 3), Color(0.75, 0.88, 1.0), {"glow": 2.4, "b": 0.0})
	f.box(Vector3(11, 8, 0.4), Vector3(0, 3.8, GATE + 18), Color(0.32, 0.4, 0.55), {"glow": 1.2, "b": 0.0})
	for s in [-1, 1]: f.box(Vector3(0.4, 8, 18), Vector3(s * 5, 3.8, GATE + 9), Color(0.25, 0.26, 0.33), {"b": 0.0, "glow": 0.25})
	put(f.mesh(), solid)
	var l := words("B7", 4.2, Color(2.6, 0.45, 0.35), Vector3(0, 10.4, GATE - 0.9))
	l.rotation.y = PI
	l = words("EVACUATION", 1.0, Color(2.2, 0.5, 0.4), Vector3(0, 8.15, GATE - 0.9))
	l.rotation.y = PI
	gate_lamp = lamp(Vector3(0, 4, GATE + 3), Color(0.7, 0.85, 1.0), 5.0, 20)

func _meteors() -> void:
	# start, end, second it lands, seconds in the air, size
	for q in [[Vector3(70, 130, -190), Vector3(-16, 26, -44), 26.4, 2.2, 1.6], [Vector3(120, 150, -160), Vector3(30, 0, -92), 21.3, 2.4, 1.6], [Vector3(20, 160, -260), Vector3(-60, 10, -150), 22.8, 2.6, 2.4], [Vector3(130, 110, -210), Vector3(48, 30, -120), 24.6, 2.0, 1.8],
			[Vector3(60, 140, -230), Vector3(-4, 60, -190), 32.6, 2.2, 2.4], [Vector3(100, 120, -150), Vector3(26, 16, -58), 34.4, 1.8, 1.6], [Vector3(-10, 150, -230), Vector3(-70, 20, -120), 36.0, 2.2, 2.0], [Vector3(60, 100, -120), Vector3(-9, 0, -30), 39.2, 2.0, 1.4], [Vector3(80, 120, -140), Vector3(14, 12, -40), 41.4, 2.0, 1.5]]:
		var n := Node3D.new()
		add_child(n)
		var d: Vector3 = q[1] - q[0]
		n.basis = Basis.looking_at(d, Vector3.UP)
		var f := Forge.new()
		f.rock(q[4], Vector3.ZERO, Color(1.0, 0.45, 0.15), rng, {"glow": 2.4})
		put(f.mesh(), solid, Vector3.ZERO, n)
		jet(Vector3(0, 0, 0), q[4] * 0.9, 34, Color(1.0, 0.4, 0.12), 2.2, n)
		glow(Vector3.ZERO, q[4] * 9, Color(1.0, 0.45, 0.15), 1.2, 0, n)
		bits(90, func(_i): return q[1], Vector2(0.4, 1.7), {"once": true, "start": q[2], "life": 1.9, "vel": Vector3(0, 9, 3), "spread": 13.0, "gravity": Vector3(0, -13, 0), "size0": 1.3, "size1": 0.2, "g0": 3.2, "g1": 2.0, "c2": Color(0.16, 0.05, 0.06)})
		meteors.append({"n": n, "from": q[0], "to": q[1], "hit": q[2], "air": q[3], "blast": glow(q[1], 40, Color(1.0, 0.5, 0.2), 0.0)})

func _sky_fall() -> void:
	var e := 0.0
	for m in meteors:
		var k: float = 1.0 - (m.hit - t) / m.air
		m.n.visible = k > 0 and k < 1
		m.n.position = m.from.lerp(m.to, clampf(k, 0, 1))
		var since: float = t - m.hit
		var b: float = exp(-since * 3.0) if since > 0 else 0.0
		(m.blast.material_override as ShaderMaterial).set_shader_parameter("power", b * 2.6)
		m.blast.visible = b > 0.01
		if b > e:
			e = b
			hits.position = m.to + Vector3(0, 3, 6)
	hits.light_energy = e * 9.0

func jolt() -> float: ## camera shake from whatever just landed or fell
	var k := 0.0
	for m in meteors: if t > m.hit: k = maxf(k, 2.6 * exp(-(t - m.hit) * 2.4))
	return maxf(k, 1.6 * exp(-absf(t - 32.2) * 1.3))

func _run_crowd(dt: float, from: float, start: float, show: int) -> void:
	for i in crowd.size():
		var q: Dictionary = crowd[i]
		var a: Node3D = q.a
		a.visible = i < show
		if not a.visible: continue
		a.position = Vector3(q.x + sin(t * 0.7 + i) * 0.4, 0, from - q.z + (t - start) * q.v)
		a.rotation.y = PI + sin(t * 0.9 + i * 2.0) * 0.12
		story.Cast.move(a, dt, 2, q.v, {"face": "shocked" if i % 2 else "worried", "head": sin(t * 1.3 + i * 1.7) * 0.7 if i % 3 == 0 else 0.0})

func _step(dt: float) -> void:
	_sky_fall()
	sign_.visible = t < 37.0 and hash(int(t * 13.0)) % 23 != 0
	witness.visible = false
	beam.visible = false
	for k in family: family[k].visible = false
	front.light_energy = 0.0
	wall_fire.light_energy = 0.0
	gate_lamp.light_energy = 0.0

func fall_wide(u: float, dt: float, cam: Camera3D) -> void:
	_step(dt)
	_run_crowd(dt, -18, 18.0, 22)
	var k := soft(u / 5.7)
	look(cam, Vector3(-7, 27, 24).lerp(Vector3(-3.5, 6.5, 17), k), Vector3(1, 46, -170).lerp(Vector3(2.4, 9.5, -60), k), 50, lerpf(-0.03, 0.0, k))
	shake(cam, 0.3 + jolt() * 0.4)

func fall_street(u: float, dt: float, cam: Camera3D) -> void:
	_step(dt)
	_run_crowd(dt, -7, 23.5, 20)
	witness.visible = true
	var turn := ramp(u, 0.5, 1.2) - ramp(u, 3.5, 4.0) # looks back at the falling sky, then runs
	var go := maxf(0.0, u - 3.9)
	witness.position = Vector3(-0.78 - go * go * 1.6, -0.12, 5.7 + go * go * 0.9)
	witness.rotation.y = PI + 0.3 + turn * 0.25 - ramp(go, 0.0, 0.4) * 1.2
	story.Cast.move(witness, dt, 2 if go > 0 else 0, go * 3.4, {"face": "worried" if u < 1.0 else "shocked", "head": 0.1 + turn * 0.35, "pitch": 0.05 + turn * 0.12})
	front.position = Vector3(0.9, 2.3, 7.5)
	front.light_energy = 2.4
	look(cam, Vector3(0.35 - u * 0.06, 1.62, 8.1), Vector3(0.9, 3.9 - ramp(u, 3.0, 5.0) * 0.6, -8), 44)
	shake(cam, 0.45 + jolt())

func fall_sign(u: float, dt: float, cam: Camera3D) -> void:
	_step(dt)
	_run_crowd(dt, -30, 29.0, 22)
	if u < 3.6:
		look(cam, Vector3(3.6 - u * 0.35, 5.6, 4.0 - u * 0.5), Vector3(3.6 - u * 0.9, 9.8, -14), 46, 0.03)
	else:
		var k := soft((u - 3.6) / 4.4)
		look(cam, Vector3(4.2, 2.2 - k * 1.1, 5.0 + k * 3.4), Vector3(-1.8, 6.5 - k * 3.2, -24), 46, -0.02)
	shake(cam, 0.5 + jolt())

func family_z() -> float: return -10.0 + (t - 37.0) * 4.6

func _family(dt: float) -> void:
	var z := family_z()
	var f: Node3D = family.father
	var m: Node3D = family.mother
	var c: Node3D = family.child
	for a in [f, m, c]:
		a.visible = true
		a.rotation.y = PI
	f.position = Vector3(-0.52, 0, z - 0.12)
	m.position = Vector3(0.56, 0, z - 0.3)
	c.position = Vector3(0.02, 0, z + 0.28)
	f.rotation.y = PI + 0.12
	m.rotation.y = PI - 0.1
	var back := ramp(fmod(t, 5.2), 2.2, 2.6) - ramp(fmod(t, 5.2), 3.5, 3.9)
	story.Cast.move(f, dt, 2, 4.6, {"face": "worried", "head": -0.2, "arm_l": Vector3(0.75, 0, -0.5), "fore_l": Vector3(0.6, 0, 0)})
	story.Cast.move(m, dt, 2, 4.6, {"face": "shocked" if back > 0.3 else "worried", "head": back * 1.1 + 0.1, "arm_r": Vector3(0.7, 0, 0.45), "fore_r": Vector3(0.5, 0, 0)})
	story.Cast.move(c, dt, 2, 4.6, {"face": "shocked", "head": sin(t * 1.1) * 0.25, "pitch": 0.12})

func escape_front(u: float, dt: float, cam: Camera3D) -> void:
	_step(dt)
	_run_crowd(dt, -16, 37.0, 9)
	_family(dt)
	var z := family_z()
	front.position = Vector3(1.6, 2.3, z + 2.6)
	front.light_energy = 1.7
	var k := soft(u / 6.0)
	look(cam, Vector3(0.65 - k * 1.05, 1.22, z + 2.75 - k * 0.6), Vector3(0.02, 1.4, z), 38)
	shake(cam, 0.9 + jolt() * 0.7, 1.25)

func escape_side(u: float, dt: float, cam: Camera3D) -> void:
	_step(dt)
	_run_crowd(dt, 14, 43.0, 7)
	_family(dt)
	var z := family_z()
	wall_fire.position = Vector3(-5.5, 2.2, z)
	wall_fire.light_energy = 6.0
	front.position = Vector3(2.6, 2.0, z + 2.4)
	front.light_energy = 1.4
	beam.visible = true
	var ft := maxf(0.0, u - 1.7)
	beam.position = Vector3(-1.2, maxf(0.55, 13.0 - 4.9 * ft * ft), 26.5)
	beam.rotation = Vector3(0.12 if beam.position.y > 0.6 else 0.02, 1.2, minf(ft, 1.6) * 0.5)
	look(cam, Vector3(3.9 - u * 0.2, 1.05, z + 2.1 - u * 0.25), Vector3(0, 1.3, z + 0.25), 36, 0.015)
	shake(cam, 0.8 + 2.4 * exp(-absf(u - 3.3) * 3.0) + jolt() * 0.6, 1.2)

func escape_gate(u: float, dt: float, cam: Camera3D) -> void:
	_step(dt)
	_run_crowd(dt, 58, 48.5, 6)
	_family(dt)
	gate_lamp.light_energy = 5.0
	var z := family_z()
	look(cam, Vector3(1.0 - u * 0.12, 1.5 + u * 0.06, z - 4.4 - u * 0.75), Vector3(0, 3.2 + u * 0.12, z + 14), 46)
	shake(cam, 0.7 + jolt() * 0.5, 1.15)
