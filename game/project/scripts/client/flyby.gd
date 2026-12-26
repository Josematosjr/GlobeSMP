class_name Flyby
extends Node3D
## What a ship that passes by leaves in the air: ribbons behind its wing tips, and a roar that rises as it comes and
## drops as it goes. Called ships (ents.gd) and passing traffic (part_traffic.gd) hand in what flies in this frame;
## the ribbons of all of them are one draw call.

const STEPS := 16
const VOICES := 3
const MOST := 8 ## ships with ribbons at a time, the closest ones
const ICE := Color(0.62, 0.86, 1.0)

var view: View
var sfx: Sfx
var _mesh := ImmediateMesh.new()
var _all := [] ## [distance, where, half, y, z, colour, strength, seconds, thin]
var _loud := {} ## who -> [loudness, pitch] of this frame
var _voices := [] ## [player, who, loudness, pitch]

func setup(v: View, s: Sfx) -> void:
	view = v
	sfx = s
	var i := MeshInstance3D.new()
	i.mesh = _mesh
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/trail.gdshader")
	i.material_override = m
	add_child(i)
	var roar := s.make(2.0, func(t: float, r: float) -> float: return r * 0.75 + sin(t * TAU * 62.0) * 0.16 + sin(t * TAU * 93.0) * 0.1, 0.12)
	for k in VOICES: _voices.append([s.loop(roar), "", 0.0, 1.0])

## `thin` 1 suits a ship, 0.2 a person. `where` gives the ship's place on the screen's own map (view.appear) some seconds ago, as a Transform3D.
func trail(where: Callable, half: float, y: float, z: float, col: Color, strength: float, sec: float, thin := 1.0) -> void:
	if strength > 0.02: _all.append([(where.call(0.0) as Transform3D).origin.distance_to(view.cam.position), where, half, y, z, col, strength, sec, thin])

## v: its speed against us, in blocks a second. size 1 is an interceptor.
func hear(who: String, at: Vector3, v: Vector3, size: float) -> void:
	var d := at - view.cam.position
	var far := d.length()
	var near := 1.0 / (1.0 + pow(far / (70.0 * size), 1.6))
	if near < 0.01: return
	var away := v.dot(d / maxf(far, 1.0))
	_loud[who] = [near * 0.9, clampf(340.0 / maxf(120.0, 340.0 + away), 0.62, 1.7) / lerpf(1.0, size, 0.35)]

## After everything has moved.
func step(dt: float) -> void:
	_mesh.clear_surfaces()
	if not _all.is_empty():
		_all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var st := false
		for e: Array in _all.slice(0, MOST):
			var way := []
			for i in STEPS: way.append((e[1] as Callable).call(e[7] * pow(float(i) / (STEPS - 1), 1.4)))
			for side in [-1.0, 1.0]:
				if not st:
					_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
					st = true
				_ribbon(way, Vector3(side * e[2], e[3], e[4]), e)
		if st: _mesh.surface_end()
	_all.clear()
	_sound(dt)

func _ribbon(way: Array, tip: Vector3, e: Array) -> void:
	var eye := view.cam.position
	var pts := PackedVector3Array()
	for t: Transform3D in way: pts.append(t * tip)
	var last := []
	for i in STEPS:
		var k := float(i) / (STEPS - 1)
		var along := pts[mini(i + 1, STEPS - 1)] - pts[maxi(i - 1, 0)]
		var out := along.cross(pts[i] - eye)
		var wide := maxf((0.16 + 0.6 * k) * e[8], pts[i].distance_to(eye) * 0.0018)
		out = out.normalized() * wide if out.length_squared() > 1e-6 else Vector3.ZERO
		var c: Color = e[5]
		c.a = e[6] * pow(1.0 - k, 1.5) * smoothstep(0.0, 0.05, k + 0.02)
		var now := [pts[i] - out, pts[i] + out, c]
		if i > 0:
			for q in [[last, 0], [last, 1], [now, 1], [last, 0], [now, 1], [now, 0]]:
				_mesh.surface_set_color(q[0][2])
				_mesh.surface_set_uv(Vector2(q[1] * 2.0 - 1.0, 0))
				_mesh.surface_add_vertex(q[0][q[1]])
		last = now

func _sound(dt: float) -> void:
	var k := 1.0 - exp(-7.0 * dt)
	for v: Array in _voices: # those who already have a voice keep it
		if v[1] != "" and not _loud.has(v[1]) and v[2] < 0.01: v[1] = ""
	var want := _loud.keys()
	want.sort_custom(func(a: String, b: String) -> bool: return _loud[a][0] > _loud[b][0])
	for who: String in want.slice(0, VOICES):
		if _voices.any(func(v: Array) -> bool: return v[1] == who): continue
		for v: Array in _voices: if v[1] == "":
			v[1] = who
			v[2] = 0.0
			v[3] = _loud[who][1]
			break
	for v: Array in _voices:
		var to: Array = _loud.get(v[1], [0.0, v[3]])
		v[2] = lerpf(v[2], to[0], k)
		v[3] = lerpf(v[3], to[1], k)
		v[0].volume_db = linear_to_db(v[2]) if v[2] > 0.003 else -80.0
		v[0].pitch_scale = v[3]
	_loud.clear()

func hush() -> void:
	_all.clear()
	_loud.clear()
	_mesh.clear_surfaces()
	for v: Array in _voices:
		v[1] = ""; v[2] = 0.0
		v[0].volume_db = -80.0
