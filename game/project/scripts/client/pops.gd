class_name Pops
extends MultiMeshInstance3D
## Cartoon pieces around animals and people: dust from feet, stars on a hit, a puff when somebody is gone. Few, large, flat
## and made of dots: they pop up fast, overshoot and shrink away. One draw for all of them, nothing at all while there are none.

const MOST := 128
enum {SQUARE, PUFF, STAR, RING}
const SHAPES := [["11111111", "11111111", "11111111", "11111111", "11111111", "11111111", "11111111", "11111111"],
	["00111100", "01111110", "11111111", "11111111", "11111111", "11111111", "01111110", "00111100"],
	["00011000", "00011000", "00111100", "11111111", "11111111", "00111100", "00011000", "00011000"],
	["00111100", "01100110", "11000011", "10000001", "10000001", "11000011", "01100110", "00111100"]]
var _all: Array = [] ## [place, speed, age, life, size, colour, shape, glow, turn, spin, fall]

func _init() -> void:
	var im := Image.create(32, 8, false, Image.FORMAT_R8)
	for i in 4: for y in 8: for x in 8: im.set_pixel(i * 8 + x, y, Color.WHITE if SHAPES[i][y][x] == "1" else Color.BLACK)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/pops.gdshader")
	mat.set_shader_parameter("shapes", ImageTexture.create_from_image(im))
	var q := QuadMesh.new()
	q.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = q
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -9999.0, Vector3.ONE * 19999.0)
	visible = false

func _add(at: Vector3, v: Vector3, life: float, size: float, col: Color, shape: int, glow := 0.0, turn := 0.0, spin := 0.0, fall := 0.0) -> void:
	if _all.size() >= MOST: _all.pop_front()
	_all.append([at, v, 0.0, life, size, col, shape, glow, turn, spin, fall])
	visible = true

static func _r(a: float, b: float) -> float: return randf_range(a, b)

## Feet: k is how hard they land, size how big the animal or person is.
func dust(at: Vector3, col: Color, n := 2, size := 0.12, back := Vector3.ZERO) -> void:
	for i in n: _add(at + Vector3(_r(-0.5, 0.5), 0.0, _r(-0.5, 0.5)) * size * 1.4, back + Vector3(_r(-1, 1), _r(0.6, 1.3), _r(-1, 1)) * size * 4.0, _r(0.32, 0.5), size * _r(0.7, 1.15), col.lightened(_r(0.0, 0.14)), PUFF, 0.0, 0.0, 0.0, size * 5.0)

## A hit: one big star and a few squares that fly off.
func star(at: Vector3, size := 0.5, col := Color("#ffe25a"), n := 6) -> void:
	_add(at, Vector3.ZERO, 0.26, size * 1.5, Color.WHITE, STAR, 0.9, _r(0.0, 0.8), 2.5)
	_add(at, Vector3.ZERO, 0.2, size * 1.9, col, RING, 0.7)
	var a := _r(0.0, TAU)
	for i in n:
		var b := a + TAU * i / n
		_add(at, Vector3(cos(b), _r(0.2, 1.1), sin(b)) * size * _r(4.5, 7.0), _r(0.3, 0.45), size * _r(0.22, 0.34), col if i % 2 else Color.WHITE, SQUARE, 0.6, b, 6.0, size * 16.0)

## Small pieces that fly off whoever is hit, and fall.
func chips(at: Vector3, col: Color, n: int, size: float) -> void:
	for i in n: _add(at, Vector3(_r(-1, 1), _r(0.5, 1.6), _r(-1, 1)) * 2.4, _r(0.4, 0.65), size * _r(0.7, 1.2), col.lightened(_r(0.0, 0.3)), SQUARE, 0.0, _r(0, 6), _r(-9, 9), 11.0)

## Somebody has seen you: a sign above the head that jumps up.
func alarm(at: Vector3, size := 0.4) -> void:
	for i in 3: _add(at + Vector3(0, size * (0.55 + i * 0.42), 0), Vector3(0, size * 2.2, 0), 0.75, size * 0.5, Color("#ff5a3c"), SQUARE, 0.8, 0.0, 0.0, size * 5.0)
	_add(at, Vector3(0, size * 2.2, 0), 0.75, size * 0.5, Color("#ff5a3c"), SQUARE, 0.8, 0.0, 0.0, size * 5.0)

## The ground shakes in a circle: how far a blow reaches.
func wave(at: Vector3, r: float, col: Color, wet := false) -> void:
	for i in 22:
		var a := TAU * i / 22.0
		var way := Vector3(cos(a), 0, sin(a))
		if wet: # bubbles, on all heights
			_add(at + way * r * _r(0.2, 0.5) + Vector3(0, _r(-0.3, 0.3) * r, 0), way * r * 1.6, 0.6, 0.12 + r * 0.02, col, SQUARE, 0.0, 0.0, 0.0, 3.0)
			continue
		_add(at + way * r * 0.3, way * r * 2.0 + Vector3(0, 2.2, 0), 0.42, 0.34 + r * 0.04, col.lightened(_r(0.0, 0.15)), PUFF, 0.0, 0.0, 0.0, 8.0)

## Somebody is gone, or appears.
func poof(at: Vector3, size := 1.0, col := Color("#f7f2ee")) -> void:
	for i in 12:
		var a := TAU * i / 12.0 + _r(-0.2, 0.2)
		var up := _r(-0.1, 1.0)
		_add(at + Vector3(cos(a), up, sin(a)) * size * 0.25, Vector3(cos(a), up, sin(a)) * size * _r(1.6, 2.6), _r(0.45, 0.8), size * _r(0.22, 0.42), col.darkened(_r(0.0, 0.08)), PUFF, 0.0, 0.0, 0.0, -size * 0.6)

func shift(s: Vector3) -> void: for q in _all: q[0] -= s

func step(dt: float) -> void:
	if _all.is_empty(): return
	var n := 0
	for i in range(_all.size() - 1, -1, -1):
		var q: Array = _all[i]
		q[2] += dt
		if q[2] >= q[3]:
			_all.remove_at(i)
			continue
		q[1] *= exp(-3.0 * dt)
		q[1].y -= q[10] * dt
		q[0] += q[1] * dt
	for q in _all:
		var t: float = q[2] / q[3]
		var k := 1.0 - pow(1.0 - minf(t / 0.28, 1.0), 3.0) # up fast ...
		k = k * 1.18 if t < 0.28 else lerpf(1.18, 1.0, minf((t - 0.28) / 0.12, 1.0)) # ... a little too far ...
		if t > 0.4: k = 1.0 - pow((t - 0.4) / 0.6, 2.0) # ... and shrinking away
		multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * maxf(q[4] * k, 0.001)), q[0]))
		multimesh.set_instance_color(n, q[5])
		multimesh.set_instance_custom_data(n, Color(q[6], q[7], q[8] + q[9] * q[2], 0.0))
		n += 1
	multimesh.visible_instance_count = n
	visible = n > 0
