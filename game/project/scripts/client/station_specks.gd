class_name StationSpecks
extends MultiMeshInstance3D
## Petals, fireflies, steam, sparks, drops and butterflies of the station, in one draw call. Only places near the player get any.
## Where petals fall is worked out by tools/station/life.py. The movement is in station_specks.gdshader.

const MOST := [160, 420, 900, 1500] ## per graphics level
const SHARE := [0.4, 0.7, 1.0, 1.4]
const PETAL := 0
const FIREFLY := 1
const STEAM := 2
const SPARK := 3
const MOTE := 4
const DROP := 5
const BUTTERFLY := 6
const SHAPES := [ # one for each kind
	[".##..", "####.", "#####", ".####", "..##."], ["..#..", ".###.", "#####", ".###.", "..#.."], [".###.", "#####", "#####", "#####", ".###."],
	[".....", ".###.", ".###.", ".###.", "....."], [".....", ".###.", ".###.", ".###.", "....."], ["..#..", ".###.", ".###.", ".###.", "....."], ["##.##", "##.##", ".###.", "##.##", "#...#"]]

class Spring: ## a place where things come from
	var at: Vector3
	var area: Vector3
	var kind := 0
	var n := 1
	var high := 1.0
	var life := 4.0
	var size := 0.15
	var beat := 1.0
	var reach := 48.0
	var cols: Array

var springs: Array[Spring] = []
var _built := Vector3.INF
static var _places := {}

static func places() -> Dictionary:
	if _places.is_empty(): _places = JSON.parse_string(FileAccess.get_file_as_string("res://data/station_life.json"))
	return _places

func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4600)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/station_specks.gdshader")
	var bits := PackedInt32Array()
	for s in SHAPES:
		var k := 0
		for y in 5: for x in 5: if s[y][x] == "#": k |= 1 << (y * 5 + x)
		bits.append(k)
	bits.append(0)
	m.set_shader_parameter("shapes", bits)
	material_override = m
	_fill()

func _add(kind: int, at: Vector3, area: Vector3, n: int, high: float, life: float, size: float, cols: Array, reach := 48.0, beat := 1.0) -> void:
	var s := Spring.new()
	s.kind = kind; s.at = at; s.area = area; s.n = n; s.high = high; s.life = life; s.size = size; s.reach = reach; s.beat = beat
	for c in cols: s.cols.append(Color(c).srgb_to_linear())
	springs.append(s)

func _fill() -> void:
	var P := StationLife.polar
	var violet := ["C58BFF", "E3B4FF", "FF9AD8"]
	for p in places().petals: _add(PETAL, Vector3(p[0] + 0.5, p[1], p[2] + 0.5), Vector3(4, 0, 4), 7, p[3], 3.0 + p[3] / 1.5, 0.2, violet, 55.0)
	for a in range(28, 68, 5): _add(PETAL, P.call(a, 168.0, 121.0), Vector3(13, 0, 15), 9, 12.8, 13.0, 0.2, ["FF9AD8", "FFD27A", "8BE9FF", "C58BFF"], 75.0) # festive market
	for a in range(278, 358, 7): _add(PETAL, P.call(a, 168.0, 121.0), Vector3(17, 0, 15), 7, 12.8, 14.0, 0.2, ["FFB066", "FFD27A", "FF8E6E"], 75.0)
	var bugs := ["FFE36E", "D8FF7A"]
	for i in 12: _add(FIREFLY, P.call(i * 30.0 + 15.0, 31.0, 153.0), Vector3(12, 3.5, 12), 7, 0, 1, 0.12, bugs)
	for i in 8: _add(BUTTERFLY, P.call(i * 45.0 + 10.0, 28.0, 152.6), Vector3(9, 2, 9), 2, 0, 1, 0.34, ["6FE6FF", "FF9AD8", "FFD27A"])
	for i in 8: # the pool in the atrium
		var from: Vector3 = P.call(i * 45.0 + 22.5, 14.2, 150.1)
		_add(DROP, from, (P.call(i * 45.0 + 22.5, 9.0, 150.1) - from), 14, 3.2, 1.5, 0.2, ["BFF1FF", "7FDCFF"], 60.0)
	_add(MOTE, Vector3(256, 109.5, 256), Vector3(13, 0, 13), 70, 9.0, 4.5, 0.13, ["6FE6FF", "BFF4FF", "FFFFFF"], 70.0)
	for s in StationLife.stalls():
		var top: Vector3 = P.call(s[0], s[1] + (1.4 if s[2] == 0 else -1.4), 109.2)
		if int(s[3]) % 4 == 0: _add(STEAM, top, Vector3(1.6, 0, 0.6), 6, 2.6, 2.6, 0.34, ["F4EEFF", "DCD3F5"], 40.0)
		elif int(s[3]) % 4 == 1: _add(MOTE, top, Vector3(4.5, 0, 1), 9, 1.9, 2.4, 0.1, ["8BE9FF", "B99BFF", "FF9AD8"], 40.0)
	for s in Station.data().shops: _add(MOTE, Vector3(s.x - sin(s.yaw) * 1.5, 109.0, s.z - cos(s.yaw) * 1.5), Vector3(7, 0, 2), 9, 2.8, 3.0, 0.1, ["FFE070", "FFFFFF", "FF9AD8"], 40.0)
	for a in range(100, 178, 8): _add(FIREFLY, P.call(a, 164.0, 113.0), Vector3(10, 7, 14), 12, 0, 1, 0.13, ["D8FF7A", "9CFFB0"], 65.0)
	for a in range(278, 356, 9): _add(FIREFLY, P.call(a, 168.0, 111.0), Vector3(12, 3, 12), 5, 0, 1, 0.11, ["FFD27A", "FFB066"])
	for a in range(192, 260, 8): _add(MOTE, P.call(a, 168.0, 108.2), Vector3(14, 0, 14), 20, 9.0, 6.0, 0.18, ["6FE6FF", "8FB7FF"], 65.0)
	for a in range(-8, 9, 4): _add(MOTE, P.call(a, 188.0, 108.2), Vector3(12, 0, 22), 14, 8.0, 9.0, 0.13, ["BFD8FF", "FFFFFF"])
	for a in [150, 180, 210, 330, 0, 30]: _add(STEAM, P.call(a, 38.6, 67.4), Vector3(0.8, 0, 0.8), 7, 4.5, 3.0, 0.5, ["EDE6FF", "CFC6E8"], 55.0)
	for i in 4: _add(SPARK, Vector3(256 + [-30.2, 30.2, -1.8, 14.2][i], 69.5, 256 + [-22, 22, 22, -22][i]), Vector3.ZERO, 12, i * 0.29, 1, 0.11, ["FFE070", "FFB03A", "FFFFFF"], 60.0, 2.6 + 0.7 * i)
	for i in 12: for s in [-1, 1]: # on the piers
		_add(STEAM, P.call(15.0 + 30.0 * i, 203.0, 108.0) + P.call(105.0 + 30.0 * i, 5.4 * s, 0.0) - StationLife.MIDDLE, Vector3(0.6, 0, 0.6), 6, 3.6, 2.6, 0.42, ["F4F0FF", "D5D0EA"], 60.0)

func apply_level() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = MOST[Quality.level]
	_built = Vector3.INF

func step(eye: Vector3) -> void:
	if eye.distance_squared_to(_built) < 64.0: return
	_built = eye
	var near: Array[Spring] = springs.filter(func(s): return s.at.distance_to(eye) < s.reach + 8.0)
	near.sort_custom(func(a, b): return a.at.distance_squared_to(eye) < b.at.distance_squared_to(eye))
	var i := 0
	var rng := RandomNumberGenerator.new()
	for s in near:
		rng.seed = int(s.at.x * 31.0 + s.at.z * 977.0 + s.at.y * 7.0) # the same ones each time, so nothing jumps
		for k in maxi(1, roundi(s.n * SHARE[Quality.level])):
			if i >= multimesh.instance_count: break
			multimesh.set_instance_transform(i, Transform3D(s.area, Vector3(s.kind, s.high, s.life), Vector3(s.size, s.beat, s.reach), s.at))
			multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
			multimesh.set_instance_color(i, s.cols[k % s.cols.size()])
			i += 1
	multimesh.visible_instance_count = i
	visible = i > 0
