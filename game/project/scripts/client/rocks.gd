class_name Rocks
extends Node3D
## Belts of asteroids and old wreckage around the station: only to look at, they shrink away before a ship reaches them.
## Boulders made of blocks in three sizes, thick in some places and thin in others, some with glowing ore in their sides.
## Lives in the station's own frame. Six draw calls at most, all movement is in the shader.

const COUNT := [0.25, 0.5, 0.75, 1.0] ## per graphics level: share of what is drawn
const MIDDLE := Vector3(256, 100, 256)
## what is drawn: number at most, blocks across half of it, seed of its shape, size from and to
const KINDS := [[16, 6.0, 3, 90.0, 170.0], [16, 6.0, 8, 70.0, 130.0], [90, 3.6, 5, 26.0, 62.0], [90, 3.6, 12, 20.0, 50.0], [420, 1.7, 7, 5.0, 17.0], [50, 0.0, 0, 7.0, 15.0]]
const CLUMPS := 9
var _all: Array[MultiMeshInstance3D] = []

func _ready() -> void:
	add_to_group("quality")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/rock.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var clumps := []
	for i in CLUMPS:
		var a := TAU * i / CLUMPS + rng.randf_range(-0.25, 0.25)
		var r := rng.randf_range(1500.0, 4300.0)
		clumps.append([a, r, sin(a * 2.0) * 420.0 - 150.0 + rng.randf_range(-250, 250), rng.randf_range(0.6, 1.2)])
	for k in KINDS:
		var n := MultiMeshInstance3D.new()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.material_override = mat
		n.visibility_range_end = 16000.0 # not from the ground
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = boulder(k[1], k[2]) if k[1] > 0.0 else _wreck()
		mm.instance_count = k[0]
		for i in k[0]:
			# most of them drift in clumps, stretched along the way around the station, small ones between and around the big ones
			var c: Array = clumps[rng.randi() % CLUMPS]
			var loose := rng.randf() < 0.22
			var a: float = rng.randf() * TAU if loose else c[0] + rng.randfn() * 0.17 * c[3]
			var r: float = rng.randf_range(1100, 5000) if loose else c[1] + rng.randfn() * 330.0 * c[3]
			var y: float = rng.randf_range(-420, 300) if loose else c[2] + rng.randfn() * 130.0 * c[3]
			var s: float = lerpf(k[3], k[4], pow(rng.randf(), 2.0))
			r = maxf(r, 900.0 + s * 4.0)
			var shape := Vector3(1, rng.randf_range(0.62, 1.0), rng.randf_range(0.7, 1.0))
			if k[1] == 0.0: shape = Vector3.ONE
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(shape * s), MIDDLE + Vector3(cos(a) * r, y, sin(a) * r)))
			var warm := rng.randf()
			var tone := Color("#7a5c50").lerp(Color("#6b6474"), warm).srgb_to_linear() * rng.randf_range(0.8, 1.25)
			mm.set_instance_color(i, Color(1, 1, 1) if k[1] == 0.0 else tone)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), [0.0, 0.33, 0.66, 1.0][rng.randi() % 4] if rng.randf() < 0.4 else -1.0, s))
		n.multimesh = mm
		_all.append(n)
		add_child(n)
	apply_quality()

func apply_quality() -> void:
	for n in _all: n.multimesh.visible_instance_count = ceili(COUNT[Quality.level] * n.multimesh.instance_count)

## A boulder of blocks with r blocks from its middle to its side, one unit across half of it. Colours: every face its own close
## tone, darker in hollows. UV.x 1: ore that may glow.
static func boulder(r: float, seed_: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.62 / r
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var bites := [] # craters
	for i in int(r): bites.append([Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * r * 1.02, r * rng.randf_range(0.22, 0.42)])
	var solid := {}
	var m := ceili(r * 1.4)
	for x in range(-m, m + 1): for y in range(-m, m + 1): for z in range(-m, m + 1):
		var p := Vector3(x, y, z)
		if p.length() > r * (0.92 + 0.62 * noise.get_noise_3dv(p)): continue
		if bites.any(func(b: Array) -> bool: return p.distance_to(b[0]) < b[1]): continue
		solid[Vector3i(x, y, z)] = true
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var col := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for q in solid:
		var ore: bool = rng.randf() < 0.045
		for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if solid.has(q + d): continue
			var n := Vector3(d)
			var a := Vector3(n.y, n.z, n.x); var b := n.cross(a)
			var mid := Vector3(q) + n * 0.5
			var at := v.size()
			var tone: float = [0.82, 0.95, 1.0, 1.08, 1.22][rng.randi() % 5]
			for k in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				# a corner is dark when blocks stand next to it
				var side: Vector3i = q + d
				var s1: bool = solid.has(side + Vector3i(a * k.x)); var s2: bool = solid.has(side + Vector3i(b * k.y)); var s3: bool = solid.has(side + Vector3i(a * k.x + b * k.y))
				var open := 1.0 - 0.17 * (3.0 if s1 and s2 else float(int(s1) + int(s2) + int(s3)))
				v.append((mid + (a * k.x + b * k.y) * 0.5) / r)
				nn.append(n)
				col.append(Color(tone * open, tone * open, tone * open))
				uv.append(Vector2(float(ore), open))
			ix.append_array([at, at + 2, at + 1, at, at + 3, at + 2])
	return _mesh(v, nn, col, uv, ix)

## A torn piece of hull: plates, a beam sticking out, one orange stripe.
static func _wreck() -> ArrayMesh:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var col := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for q in [[Vector3(0, 0, 0), Vector3(1.6, 0.14, 1.0), "#8d93a4"], [Vector3(0.5, 0.16, 0.1), Vector3(0.7, 0.2, 0.6), "#6c7284"], [Vector3(-0.55, 0.1, -0.3), Vector3(0.4, 0.1, 0.3), "#d8792c"], [Vector3(1.0, 0, 0.3), Vector3(0.9, 0.1, 0.12), "#4c5162"], [Vector3(-0.2, -0.16, 0.2), Vector3(0.9, 0.18, 0.3), "#565c6e"], [Vector3(-0.95, 0.02, 0.35), Vector3(0.4, 0.1, 0.2), "#4c5162"]]:
		var bm := BoxMesh.new()
		bm.size = q[1]
		var arr := bm.get_mesh_arrays()
		var at := v.size()
		var c := Color(q[2]).srgb_to_linear()
		for i in arr[0].size():
			v.append(arr[0][i] + q[0]); nn.append(arr[1][i]); col.append(c); uv.append(Vector2(0, 1))
		for i in arr[12]: ix.append(at + i)
	return _mesh(v, nn, col, uv, ix)

static func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, ix: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
