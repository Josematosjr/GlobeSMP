class_name DriftersView
extends Node3D
## Draws the loose rocks (scripts/drifters.gd) of the swarm the player is close to, and the pieces when one breaks.
## One draw call for each of two shapes and one for the pieces, none anywhere else.

const DETAIL := [2.6, 3.6, 3.6, 4.6] ## blocks from the middle of a rock to its side, per graphics level
const PIECES := 72
const LIFE := 1.9
static var _shapes := {}

var swarm := -1
var gone := {} ## rock -> true
var flash := {} ## rock -> how much longer it shakes after a hit
var name_at := "" ## the rock in the aim, for the display of the ship
var share := {} ## rock -> health left, of those the player hit
var _far := -1 ## asked for, so it isn't looked for every frame
var _look := 0.0
var _at: Array = [] ## the middle of the swarm in space
var _mm: Array[MultiMeshInstance3D] = []
var _slot := [] ## rock -> [which of the two, number in it]
var _bits: MultiMeshInstance3D
var _fly: Array = [] ## [place from the middle, speed, age, size, luck, stone, ore]

func _ready() -> void:
	add_to_group("quality")
	for i in 3:
		var n := MultiMeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/rock.gdshader")
		m.set_shader_parameter("loose", 1.0)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
		n.visible = false
		n.multimesh = MultiMesh.new()
		n.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		n.multimesh.use_colors = true
		n.multimesh.use_custom_data = true
		add_child(n)
		if i < 2: _mm.append(n)
		else: _bits = n
	_bits.multimesh.mesh = _shape(1.7, 7)
	_bits.multimesh.instance_count = PIECES

func apply_quality() -> void: if swarm >= 0: _build(swarm)
static func _shape(r: float, seed_: int) -> ArrayMesh:
	var k := "%.1f %d" % [r, seed_]
	if not _shapes.has(k): _shapes[k] = Rocks.boulder(r, seed_)
	return _shapes[k]
static func _pack(c: Color) -> float: return floorf(c.r * 63.0) * 4096.0 + floorf(c.g * 63.0) * 64.0 + floorf(c.b * 63.0)

func clear() -> void:
	swarm = -1
	gone.clear()
	share.clear()
	flash.clear()
	_fly.clear()
	for n in _mm: n.visible = false
	_bits.visible = false

func _build(i: int) -> void:
	swarm = i
	_at = Drifters.all()[i].at
	var l := Drifters.rocks(i)
	_slot.clear()
	var count := [0, 0]
	for n in l.size():
		var which := n & 1
		_slot.append([which, count[which]])
		count[which] += 1
	for w in 2:
		var mm := _mm[w].multimesh
		mm.instance_count = 0
		mm.mesh = _shape(DETAIL[Quality.level], [5, 12][w])
		mm.instance_count = count[w]
	for n in l.size():
		var k := Drifters.kind(i, n)
		var luck: float = l[n][3]
		var mm := _mm[_slot[n][0]].multimesh
		mm.set_instance_color(_slot[n][1], Drifters.stone(k).srgb_to_linear() * (0.95 + 0.45 * luck))
		mm.set_instance_custom_data(_slot[n][1], Color(luck, fposmod(luck * 7.0, 1.0), _pack(Drifters.glow(k, luck)), l[n][1]))
		_put(n)

func _put(n: int, k := 1.0) -> void:
	var r: Array = Drifters.rocks(swarm)[n]
	var luck: float = r[3]
	var size: float = 0.0001 if gone.has(n) else r[1] * k
	_mm[_slot[n][0]].multimesh.set_instance_transform(_slot[n][1], Transform3D(Basis.from_scale(Vector3(1.0, 0.8 + 0.2 * fposmod(luck * 5.0, 1.0), 0.85 + 0.15 * fposmod(luck * 11.0, 1.0)) * size), r[0]))

func missing(i: int, list: Array, on: bool) -> void:
	if i != swarm:
		clear()
		_build(i)
	if on: gone.clear()
	for n in list:
		if on: gone[n] = true
		else: gone.erase(n)
		share.erase(n)
	for n in _slot.size(): _put(n)

func hit(i: int, n: int, left: float) -> void:
	if i != swarm: return
	share[n] = left
	flash[n] = 0.18

func shatter(i: int, n: int) -> void:
	if i != swarm or gone.has(n): return
	gone[n] = true
	share.erase(n)
	flash.erase(n)
	_put(n)
	var r: Array = Drifters.rocks(i)[n]
	var k := Drifters.kind(i, n)
	var stone := Drifters.stone(k).srgb_to_linear()
	for j in 24:
		var d := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		if _fly.size() >= PIECES: _fly.pop_front()
		_fly.append([r[0] + d * r[1] * randf_range(0.2, 0.7), d * r[1] * randf_range(0.7, 2.2), randf() * 0.25, r[1] * randf_range(0.1, 0.34), randf(), stone * randf_range(0.9, 1.6), _pack(Drifters.glow(k, randf()))])

## The rock along a line from a place in space: its number or -1.
func aimed(from: Array, dir: Vector3, far: float) -> int:
	if swarm < 0: return -1
	var h := Drifters.hit(swarm, Space.diff(from, _at), dir, far, 6.0, gone)
	return h.n if h else -1

func step(dt: float, c) -> void:
	var v = c.view
	var here: Array = []
	if v.body < 0: here = c.player.pos()
	elif Space.flat(Data.planets[v.body]): here = Space.to_space(Data.planets[v.body], c.player.pos()[0], c.player.pos()[1], c.player.pos()[2], v.time)
	_look -= dt
	if _look <= 0.0:
		_look = 0.5
		var i := Drifters.near(here, Drifters.FAR + 3000.0) if here else -1
		if i != swarm:
			clear()
			if i >= 0: _build(i)
	var on: bool = swarm >= 0 and not here.is_empty()
	for n in _mm: n.visible = on
	if not on:
		_bits.visible = false
		return
	var mid: Vector3 = v.loc(_at if v.body < 0 else Space.to_flat(Data.planets[v.body], _at, v.time))
	position = mid
	for n in flash.keys():
		flash[n] -= dt
		_put(n, 1.0 + maxf(0.0, flash[n]) * 0.5 * sin(flash[n] * 90.0))
		if flash[n] <= 0.0: flash.erase(n)
	_bits.visible = not _fly.is_empty()
	if not _bits.visible: return
	var keep: Array = []
	for q in _fly:
		q[2] += dt / LIFE
		if q[2] >= 1.0: continue
		q[0] += q[1] * dt
		q[1] *= exp(-dt * 0.9)
		var m := keep.size()
		_bits.multimesh.set_instance_transform(m, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.001, q[3] * (1.0 - pow(q[2], 3.0)))), q[0]))
		_bits.multimesh.set_instance_color(m, q[5])
		_bits.multimesh.set_instance_custom_data(m, Color(q[4], fposmod(q[4] * 9.0, 1.0), q[6], 1.0))
		keep.append(q)
	_fly = keep
	_bits.multimesh.visible_instance_count = keep.size()
