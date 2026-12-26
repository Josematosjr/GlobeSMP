class_name Critters
extends Node3D
## Birds that circle high up by day and small fish that dart away from whoever swims near. Only something to look at: every
## player sees their own, nothing is sent and nobody can touch them.

const BIRDS := [5, 8, 12, 16] ## per graphics level
const FISH := [6, 10, 14, 20]
const FISH_COLOURS := [Color("#ff9a3c"), Color("#5fb8ff"), Color("#ffd84a"), Color("#d6e6ee"), Color("#ff6f7d")]
const FISH_ORUNA := [Color("#7af0d8"), Color("#c890ff"), Color("#ffb35c"), Color("#8fe06a")]
var c
var birds := MultiMeshInstance3D.new()
var fish := MultiMeshInstance3D.new()
var _b := [] ## [place in blocks, heading, speed, turn, flap, size]
var _f := [] ## [place in blocks, velocity, colour, scared, size, alive]
var _look := 0.0
var _home := [0.0, 0.0, 0.0]

func setup(client) -> void:
	c = client
	add_to_group("quality")
	for n in [birds, fish]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/critter.gdshader")
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3.ONE * -4096.0, Vector3.ONE * 8192.0)
		add_child(n)
	apply_quality()

func apply_quality() -> void:
	for q in [[birds, BIRDS, _bird()], [fish, FISH, _fish()]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = q[2]
		mm.instance_count = q[1][Quality.level]
		mm.visible_instance_count = 0
		q[0].multimesh = mm
	_b.clear()
	_f.clear()

## A few boxes. UV: light or dark, how far out on a wing (up and down). UV2: how far back on a tail (left and right).
static func _boxes(list: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in list:
		var b := BoxMesh.new()
		b.size = q[1]
		var a := b.get_mesh_arrays()
		for i in a[Mesh.ARRAY_INDEX]:
			var v: Vector3 = a[Mesh.ARRAY_VERTEX][i] + q[0]
			st.set_uv(Vector2(q[2], absf(v.x) if q[3] == 1 else 0.0))
			st.set_uv2(Vector2(clampf(v.z + 0.2, 0.0, 1.0) if q[3] == 2 else 0.0, 0.0))
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(v)
	return st.commit()
static func _bird() -> ArrayMesh:
	return _boxes([[Vector3(0, 0, 0), Vector3(0.16, 0.15, 0.62), 0.9, 0], [Vector3(0, 0.05, -0.4), Vector3(0.15, 0.15, 0.22), 1.0, 0], [Vector3(0, 0.03, -0.55), Vector3(0.06, 0.06, 0.12), 0.0, 0],
		[Vector3(0, 0.0, 0.4), Vector3(0.26, 0.04, 0.24), 0.6, 0], [Vector3(0.34, 0.04, -0.03), Vector3(0.52, 0.05, 0.36), 0.95, 1], [Vector3(-0.34, 0.04, -0.03), Vector3(0.52, 0.05, 0.36), 0.95, 1],
		[Vector3(0.8, 0.04, 0.03), Vector3(0.4, 0.045, 0.25), 0.55, 1], [Vector3(-0.8, 0.04, 0.03), Vector3(0.4, 0.045, 0.25), 0.55, 1]])
static func _fish() -> ArrayMesh:
	return _boxes([[Vector3(0, 0, -0.08), Vector3(0.12, 0.26, 0.4), 1.0, 2], [Vector3(0, 0, -0.32), Vector3(0.1, 0.17, 0.12), 0.8, 2], [Vector3(0, 0, 0.17), Vector3(0.08, 0.14, 0.14), 0.85, 2],
		[Vector3(0, 0, 0.3), Vector3(0.04, 0.3, 0.14), 0.6, 2], [Vector3(0, 0.16, -0.04), Vector3(0.03, 0.1, 0.2), 0.6, 2], [Vector3(0.062, 0.04, -0.27), Vector3(0.02, 0.06, 0.06), 0.0, 2], [Vector3(-0.062, 0.04, -0.27), Vector3(0.02, 0.06, 0.06), 0.0, 2]])

func step(dt: float, on: bool) -> void:
	var v: View = c.view
	var pl: Dictionary = Data.planets[v.body] if v.body >= 0 else {}
	var alive: bool = on and not pl.is_empty() and pl.kind != "station" and pl.breathable
	_look -= dt
	_birds(v, pl, dt, alive and v.day > 0.18 and v.weather.rain < 0.4 and v.weather.snow < 0.4 and v.weather.dust < 0.3 and v.cave < 0.5 and not v.underwater)
	_school(v, pl, dt, alive)
	if _look <= 0.0: _look = 1.0

func _birds(v: View, pl: Dictionary, dt: float, fly: bool) -> void:
	var mm := birds.multimesh
	birds.visible = fly and v.bend_t < 0.02
	if not birds.visible: return
	var eye := v.cam.position
	if _b.is_empty() or Vector2(Space.wrap_dx(pl, _home[0] - v.ox) - eye.x, _home[2] - v.oz - eye.z).length() > 170.0: # a new flock, from far off
		_b.clear()
		var a := randf() * TAU
		var far := randf_range(50.0, 90.0)
		var at := eye + Vector3(cos(a), 0, sin(a)) * far
		_home = [v.ox + eye.x + randf_range(-25, 25), 0.0, v.oz + eye.z + randf_range(-25, 25)]
		var land: float = maxf(Space.SEA, maxf(v.here().height_at(floori(v.ox + at.x), floori(v.oz + at.z), eye.y), v.here().height_at(floori(v.ox + eye.x), floori(v.oz + eye.z), eye.y)))
		_home[1] = land + randf_range(30.0, 46.0)
		var yaw := randf() * TAU
		var turn := 1.0 if randf() < 0.5 else -1.0
		for i in mm.instance_count:
			var row := ceili(i / 2.0)
			var o := Basis(Vector3.UP, yaw) * Vector3((row if i % 2 else -row) * 2.6, randf_range(-0.8, 0.8), row * 2.4 + randf_range(-0.5, 0.5))
			_b.append([[v.ox + at.x + o.x, _home[1] + o.y, v.oz + at.z + o.z], yaw, randf_range(6.3, 7.0), turn * randf_range(0.9, 1.1), randf(), randf_range(1.0, 1.3)])
	var light: float = lerpf(0.35, 1.0, v.day)
	var base: Color = (Color("#f4f6f8") if pl.id == "earth" else Color("#ffd9b0")).srgb_to_linear() * light
	for i in _b.size():
		var b: Array = _b[i]
		var to := Vector2(Space.wrap_dx(pl, _home[0] - b[0][0]), _home[2] - b[0][2])
		var ahead := Vector2(-sin(b[1]), -cos(b[1]))
		var bank: float = b[3] * (0.16 if to.length() < 45.0 else 0.0)
		if to.length() >= 45.0: bank = clampf(-ahead.angle_to(to), -1.0, 1.0) * 0.4
		b[1] += bank * dt
		b[0][0] += ahead.x * b[2] * dt
		b[0][2] += ahead.y * b[2] * dt
		var glide := smoothstep(-0.2, 0.5, sin(v.clock * 0.5 + b[4] * 2.0)) # some beats, then a glide
		b[4] = fposmod(b[4] + dt * lerpf(2.3, 0.35, glide), 1.0)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, b[1]) * Basis(Vector3.BACK, bank * 1.6) * Basis.from_scale(Vector3.ONE * b[5]), v.loc([b[0][0], b[0][1] + sin(v.clock * 0.6 + i) * 0.6, b[0][2]])))
		mm.set_instance_color(i, base)
		mm.set_instance_custom_data(i, Color(b[4], lerpf(0.55, 0.12, glide), 0, 0))
	mm.visible_instance_count = _b.size()

func _school(v: View, pl: Dictionary, dt: float, alive: bool) -> void:
	var mm := fish.multimesh
	if not alive or pl.get("liquid") == null:
		fish.visible = false
		return
	var w := v.here()
	var eye := v.cam.position
	if _look <= 0.0: # the ones that are far away come back as a new school somewhere near
		_f = _f.filter(func(q: Array) -> bool: return v.loc(q[0]).distance_squared_to(eye) < 26.0 * 26.0)
		if _f.size() < mm.instance_count - 2:
			var a := randf() * TAU
			var r := randf_range(6.0, 15.0)
			var x := floori(v.ox + eye.x + cos(a) * r)
			var z := floori(v.oz + eye.z + sin(a) * r)
			var y := mini(floori(eye.y) + 2, 250)
			while y > eye.y - 12 and not Data.watery(w.get_block(x, y, z)): y -= 1
			var deep := 0
			while deep < 9 and Data.watery(w.get_block(x, y - deep, z)): deep += 1
			if deep >= 2:
				var list: Array = FISH_COLOURS if pl.id == "earth" else FISH_ORUNA
				var col: Color = list[randi() % list.size()]
				var size := randf_range(0.8, 1.25)
				var go := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
				for i in mini(randi_range(3, 7), mm.instance_count - _f.size()):
					_f.append([[x + randf(), y - randf_range(0.7, deep - 0.6), z + randf()], go, col.lightened(randf() * 0.2), 0.0, size * randf_range(0.85, 1.15), randf()])
	fish.visible = not _f.is_empty()
	var light: float = lerpf(0.3, 1.0, v.day)
	var n := 0
	for q in _f:
		var at: Vector3 = v.loc(q[0])
		var from: Vector3 = at - (c.player.l + Vector3(0, 0.9, 0))
		for p in c.ents.people.values(): if p.node.visible and at.distance_squared_to(p.node.position) < from.length_squared(): from = at - p.node.position
		var want: Vector3 = q[1].normalized() * 0.9 + Vector3(sin(v.clock * 0.7 + q[5] * 6.0), 0, cos(v.clock * 0.6 + q[5] * 9.0)) * 0.35
		if from.length() < 3.6: # away, fast, then calm down again
			q[3] = 1.0
			q[1] = (Vector3(from.x, from.y * 0.3, from.z).normalized() + Vector3(randf() - 0.5, 0, randf() - 0.5) * 0.4) * 7.0
		q[3] = maxf(0.0, q[3] - dt * 0.9)
		var go: Vector3 = q[1].lerp(want, 1.0 - exp(-dt * (1.5 if q[3] > 0.0 else 2.5)))
		var next := [q[0][0] + go.x * dt * 3.0, q[0][1] + go.y * dt * 3.0, q[0][2] + go.z * dt * 3.0]
		var ok := func(a: Array) -> bool: return Data.watery(w.get_block(floori(a[0]), floori(a[1]), floori(a[2])))
		if not ok.call([q[0][0] + go.x * 0.4, q[0][1], q[0][2] + go.z * 0.4]): go = go.rotated(Vector3.UP, 2.0 + q[5])
		if not ok.call([q[0][0], q[0][1] + 0.5, q[0][2]]): go.y = -absf(go.y) - 0.3
		elif not ok.call([q[0][0], q[0][1] - 0.4, q[0][2]]): go.y = absf(go.y) + 0.2
		else: go.y *= 1.0 - minf(1.0, dt * 2.0)
		q[1] = go
		for i in 3: next[i] = q[0][i] + go[i] * dt
		if ok.call(next): q[0] = next
		q[5] = fposmod(q[5] + dt * (1.2 + go.length() * 1.1), 1000.0)
		var flat := Vector3(go.x, clampf(go.y, -0.5, 0.5), go.z)
		if flat.length() < 0.01: flat = Vector3.FORWARD
		mm.set_instance_transform(n, Transform3D(Basis.looking_at(flat.normalized()) * Basis.from_scale(Vector3.ONE * q[4]), v.loc(q[0])))
		mm.set_instance_color(n, q[2].srgb_to_linear() * light)
		mm.set_instance_custom_data(n, Color(fposmod(q[5], 1.0), 0, 0.22 + q[3] * 0.2, 0))
		n += 1
	mm.visible_instance_count = n
