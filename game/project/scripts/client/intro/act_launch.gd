extends "res://scripts/client/intro/stage.gd"
## The last launch: out of the silo, then low over a burning T'vara. The land slides past; the pod stays near the origin.

const Props := preload("res://scripts/client/intro/props.gd")
const LONG := 640.0
var land: Node3D
var ground: ShaderMaterial
var lava: ShaderMaterial
var yard: Node3D
var yard_mat: ShaderMaterial
var pod: Node3D
var jets: Array[MeshInstance3D] = []
var jet_lamp: OmniLight3D
var plume: MultiMeshInstance3D
var ringdust: MultiMeshInstance3D
var clouds: MultiMeshInstance3D
var sparks: MultiMeshInstance3D
var fires: Array[Node3D] = []

func build() -> void:
	use_sky({"space": 0.0, "low": Color(0.68, 0.17, 0.2), "high": Color(0.2, 0.05, 0.19), "cloud": Color(0.44, 0.12, 0.25), "hot_dir": Vector3(-0.55, 0.06, -1), "hot": Color(0.85, 0.27, 0.12)})
	env.ambient_light_color = Color(0.45, 0.22, 0.42)
	env.ambient_light_energy = 0.6
	sun(Vector3(0.6, -0.5, 0.85), Color(1.0, 0.42, 0.25), 1.8, true, 80)
	ground = make("block", {"cell": 2.0, "up_col": Color(0.3, 0.07, 0.14), "low_col": Color(1.0, 0.3, 0.07), "low_h": 6.0, "power": 1.2, "lit": 0.28, "floor_y": -46.0})
	lava = make("block", {"cell": 1.5, "grain": 0.9, "power": 1.0})
	land = Node3D.new()
	add_child(land)
	var cols := [Color(0.25, 0.17, 0.24), Color(0.3, 0.19, 0.24), Color(0.2, 0.15, 0.22)]
	for z in range(0, int(LONG), 13):
		for x in range(-150, 151, 13):
			var h := noise(x, z)
			var river := absf(x - 34.0 * sin(z * TAU / LONG * 2.0) - 16.0 * sin(z * TAU / LONG * 5.0) + 18.0)
			if river < 9.0:
				brick(lava, Vector3(13, 1, 13), Vector3(x, -48.5, z), Color(1.0, 0.33, 0.06), 0, 0.0, rng.randf_range(1.3, 2.8))
				continue
			brick(ground, Vector3(12.7, 10 + h, 12.7), Vector3(x, -50 + h / 2, z), cols[rng.randi() % 3], 0, 0.0, 0.0, Vector3(rng.randf_range(-0.07, 0.07), 0, rng.randf_range(-0.07, 0.07)))
			if rng.randf() < 0.2: brick(lava, Vector3(rng.randf_range(0.4, 1.4), 0.6, 13), Vector3(x + rng.randf_range(-5, 5), -45 + h, z), Color(1.0, 0.25, 0.2 if rng.randf() < 0.6 else 0.7), 0, 0.0, 2.2, Vector3(0, rng.randf() * 3, 0))
			var town := rng.randf()
			if town < 0.44 and river > 14:
				var w := rng.randf_range(5, 10)
				var th := rng.randf_range(9, 24) * (1.5 if town < 0.07 else 1.0) * clampf(absf(x) / 45.0, 0.55, 1.35)
				var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12)) * (3.0 if town < 0.03 else 1.0)
				var o := Vector3(x, -45 + h, z)
				brick(ground, Vector3(w, th, w), o + Vector3(0, th / 2, 0), cols[1], 1, 0.0, 0.0, lean)
				var up := Basis.from_euler(lean) * Vector3.UP
				brick(ground, Vector3(w * 0.66, th * 0.5, w * 0.66), o + up * th * 1.2, cols[0], 1, 0.0, 0.0, lean)
				brick(ground, Vector3(w * 0.2, th * 0.5, w * 0.2), o + up * th * 1.6, cols[2], 0, 0.0, 0.0, lean)
	pack(ground).reparent(land, false)
	pack(lava, false).reparent(land, false)
	for i in 16: fires.append(fire(Vector3(rng.randf_range(-95, 95), -44, rng.randf_range(0, LONG)), Vector2(6, 6), 9, 60, Vector2(1.4, 4.0)))
	for n in fires: n.reparent(land, false)
	var places := []
	for i in 46: places.append([rng.randf_range(-120, 120), rng.randf_range(-27, -20), rng.randf_range(-420, 10), rng.randf_range(8, 22)])
	clouds = cloud_banks(places, 60, Vector2(0.8, 3.6), Color(0.4, 0.16, 0.31))
	sparks = bits(260, func(_i): return Vector3(rng.randf_range(-26, 26), rng.randf_range(-14, 16), rng.randf_range(-70, 0)), Vector2(0.05, 0.14), {"life": 1.1, "vel": Vector3(0, 3, 60), "spread": 4.0, "swirl": 0.5, "stretch": 0.018, "g0": 3.0, "g1": 2.6, "g2": 1.5})
	# the launch yard, seen from the ground
	yard = Node3D.new()
	add_child(yard)
	yard_mat = make("block", {"up_col": Color(0.4, 0.09, 0.12), "low_col": Color(1.0, 0.32, 0.08), "low_h": 9.0, "power": 1.2, "lit": 0.35})
	for x in range(-60, 61, 4): for z in range(-70, 24, 4): if Vector2(x, z + 26).length() > 5.0: brick(yard_mat, Vector3(3.92, 1, 3.92), Vector3(x, -0.5 + rng.randf_range(-0.05, 0.05), z), cols[rng.randi() % 3])
	for i in 14:
		var a := TAU * i / 14.0
		brick(yard_mat, Vector3(3.4, 1.7 + 0.8 * (i % 2), 1.4), Vector3(cos(a) * 7.4, 0.8, sin(a) * 7.4 - 26), Color(0.4, 0.37, 0.42), 0, 0.0, 0.0, Vector3(0, -a + PI / 2, 0))
		brick(yard_mat, Vector3(1.2, 0.2, 0.3), Vector3(cos(a) * 6.7, 1.55, sin(a) * 6.7 - 26), Color(1, 0.55, 0.16), 0, 0.0, 2.4, Vector3(0, -a + PI / 2, 0))
	for q in [[-15, -34, 6, 34], [16, -38, 7, 42], [-28, -58, 12, 52], [30, -62, 13, 60], [4, -86, 16, 74], [-46, -48, 11, 38], [48, -44, 10, 34], [-9, -70, 9, 46], [-66, -80, 16, 66], [66, -84, 16, 70]]:
		for k in 3:
			var w: float = q[2] * (1.0 - 0.24 * k)
			var h: float = q[3] * [0.55, 0.3, 0.15][k]
			var y: float = q[3] * [0.0, 0.55, 0.85][k]
			brick(yard_mat, Vector3(w, h, w), Vector3(q[0], y + h / 2, q[1]), cols[(k + int(q[0] + 60)) % 3], 1)
			brick(yard_mat, Vector3(w * 1.12, 0.8, w * 1.12), Vector3(q[0], y + h, q[1]), cols[2])
		brick(yard_mat, Vector3(0.8, q[3] * 0.3, 0.8), Vector3(q[0], q[3] * 1.12, q[1]), cols[0])
	pack(yard_mat).reparent(yard, false)
	for q in [[-19, -30, 5.0], [22, -32, 6.0], [-34, -50, 9.0], [10, -66, 9.0]]: fire(Vector3(q[0], 0, q[1]), Vector2(3, 3), q[2], 70, Vector2(0.6, 1.8)).reparent(yard, false)
	pod = Node3D.new()
	add_child(pod)
	var m := put(Props.pod(false), solid, Vector3(0, 0, 2.4), pod)
	m.basis = Basis(Vector3.RIGHT, -PI / 2)
	for s in [-1, 1]:
		jets.append(jet(Vector3(s * 0.72, 0, 2.75), 0.66, 11.0, Color(0.35, 0.65, 1.0), 2.8, pod))
		jets.append(glow(Vector3(s * 0.72, 0, 3.0), 4.2, Color(0.35, 0.65, 1.0), 1.7, 0, pod))
	lamp(Vector3(-4, 5, 3), Color(1.0, 0.75, 0.62), 2.6, 14, pod) # keeps the hull readable against the smoke
	jet_lamp = lamp(Vector3(0, 0, 5), Color(0.45, 0.72, 1.0), 6.0, 24, pod)
	plume = bits(1100, func(_i): return Vector3(rng.randf_range(-1.2, 1.2), 0.5, -26 + rng.randf_range(-1.2, 1.2)), Vector2(0.14, 0.5), {"start": 102.4, "stop": 107.4, "life": 2.4, "vel": Vector3(0, 1.0, 0), "spread": 6.0, "flat_k": 0.2, "swirl": 0.9, "size0": 0.5, "size1": 1.9, "g0": 2.3, "g1": 1.4, "g2": 1.0, "c0": Color(0.75, 0.85, 1.0), "c1": Color(0.72, 0.42, 0.5), "c2": Color(0.36, 0.13, 0.2), "shade": 0.5})
	ringdust = embers(AABB(Vector3(-24, 0, -60), Vector3(48, 22, 66)), 240)
	all({"fog_col": Color(0.42, 0.1, 0.2), "fog_hot": Color(0.8, 0.22, 0.14), "fog_dir": Vector3(-0.55, 0.05, -1), "fog_density": 0.0036})
	yard_mat.set_shader_parameter("fog_density", 0.006)
	solid.set_shader_parameter("rim", 1.2)
	solid.set_shader_parameter("rim_col", Color(1.0, 0.42, 0.18))

func noise(x: float, z: float) -> float: return 4.0 * sin(x * 0.05) * cos(z * TAU / LONG * 4.0) + rng.randf_range(0, 3.5)

func _step(flying: bool) -> void:
	yard.visible = not flying
	plume.visible = not flying
	ringdust.visible = not flying
	land.visible = flying
	clouds.visible = flying
	sparks.visible = flying

func _pulse(k: float) -> void:
	for i in jets.size():
		jets[i].visible = k > 0.01
		(jets[i].material_override as ShaderMaterial).set_shader_parameter("power", (2.8 if i % 2 == 0 else 1.7) * k * (0.9 + 0.1 * sin(t * 43.0 + i)))
	jet_lamp.light_energy = 6.0 * k

func rise(u: float, _dt: float, cam: Camera3D) -> void:
	_step(false)
	var k := maxf(0.0, u - 0.7)
	var y := -5.0 + k * k * 2.5
	pod.position = Vector3(0, y, -26)
	pod.basis = Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.BACK, k * 0.25)
	_pulse(clampf(u * 2.0, 0, 1.25))
	var from := Vector3(4.6, 1.3, -6.5 + u * 0.4)
	look(cam, from, Vector3(0, clampf(y * 0.97 + 1.5, 4.5, 90), -26), 54, 0.02)
	shake(cam, 0.4 + 2.2 * exp(-absf(u - 1.8) * 0.9), 1.7)

func flight(u: float, _dt: float, cam: Camera3D) -> void:
	_step(true)
	land.position.z = -520.0 + fmod(u * 52.0, LONG) * 1.0
	clouds.position.z = u * 40.0
	clouds.visible = true
	pod.position = Vector3(sin(u * 0.55) * 2.0, -2.0 + u * 0.55 + sin(u * 1.2) * 0.4, -9.0 - u * 0.9)
	pod.basis = Basis.looking_at(Vector3(0.34, 0.2 + u * 0.028, -1.0), Vector3.UP) * Basis(Vector3.BACK, -0.3 + 0.42 * sin(u * 0.7))
	_pulse(1.0)
	var k := soft(u / 9.0)
	look(cam, Vector3(-3.5 - k * 3.0, 4.6 - k * 1.0, 5.6 - k * 1.5), Vector3(4.0 - k * 2.0, -4.0 + k * 4.8, -24), 50, 0.09 - 0.05 * k)
	shake(cam, 0.55, 1.6)
