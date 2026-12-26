class_name Storms
extends Node3D
## Weather that is bigger than the player: rain seen from afar, lightning, thunder and the sound of rain.

const R := 620.0 ## blocks to the ring that carries distant rain
const FLASH := 0.32 ## how much a near flash brightens the land, kept soft on purpose
var on := true
var flashes := true ## the land lights up with the lightning
var flash := 0.0
var sfx: Sfx
var _ring := MeshInstance3D.new()
var _ring_mat := ShaderMaterial.new()
var _bolt := MultiMeshInstance3D.new()
var _bolt_age := 9.0
var _slot := -1
var _due := [] ## [x, z, moment] of flashes still to come
var _heard := [] ## [moment, loudness, pitch] of thunder still to come
var _look := 0.0
var _falls := PackedFloat32Array()

func _ready() -> void:
	_falls.resize(24)
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for i in 25:
		var a := TAU * i / 24.0
		for y in 2:
			v.append(Vector3(sin(a) * R, 70.0 + 235.0 * y, -cos(a) * R))
			u.append(Vector2(i / 24.0, y))
	for i in 24: ix.append_array([i * 2, i * 2 + 1, i * 2 + 3, i * 2, i * 2 + 3, i * 2 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_ring.mesh = m
	_ring_mat.shader = preload("res://shaders/curtain.gdshader")
	_ring.material_override = _ring_mat
	_ring.sorting_offset = -2000
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(0.86, 0.92, 1.0)
	bm.emission_enabled = true
	bm.emission = Color(0.8, 0.88, 1.0)
	bm.emission_energy_multiplier = 3.0
	bm.disable_fog = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = 22
	_bolt.multimesh = mm
	_bolt.material_override = bm
	for n in [_ring, _bolt]:
		n.visible = false
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)

func follow(v: View, pl: Dictionary, m: Dictionary, eye: Vector3, outer: bool, dt: float) -> void:
	var out := not on or outer or v.bend_t > 0.0 or pl.is_empty()
	flash = maxf(0.0, flash - flash * minf(1.0, dt * 9.0) - dt * 0.05)
	_bolt_age += dt
	_bolt.visible = _bolt_age < 0.26 and not out
	if sfx: # quieter and duller indoors, hardly heard in a cave, silent under water
		var room: Indoors = v.indoors
		var here: float = 0.0 if out or v.underwater else v.weather.rain * lerpf(1.0 if v.open_sky else 0.6, 0.7, room.inside) * (1.0 - 0.8 * v.cave)
		sfx.muffle(room.inside)
		var fire: float = 0.0 if out or v.underwater else room.fire * lerpf(0.5, 1.0, room.home)
		sfx.hearth.volume_db = linear_to_db(fire * 0.4) if fire > 0.02 else -80.0
		sfx.rain.volume_db = linear_to_db(maxf(0.0001, here * 0.22)) if here > 0.01 else -80.0
		for h in _heard.duplicate():
			if v.time < h[0]: continue
			_heard.erase(h)
			if v.time - h[0] < 2.0 and not outer: sfx.play("boom", h[1], h[2], &"Outside")
	if out:
		_ring.visible = false
		return
	var x := v.ox + eye.x
	var z := v.oz + eye.z
	# lightning
	var slot := floori(v.time / Weather.SLOT)
	if slot != _slot:
		_slot = slot
		_due = Weather.strikes(pl, x, z, v.time, v.forced, v.weather.storm if pl.get("floating", false) else -1.0) if pl.breathable else []
	for s in _due.duplicate():
		if v.time < s[2]: continue
		_due.erase(s)
		if v.time - s[2] < 1.0: strike(v, s, eye)
	# rain that falls somewhere else
	_look -= dt
	if _look <= 0.0:
		_look = 0.7
		var any := 0.0
		if Quality.level > 0:
			for i in 24:
				var a := TAU * i / 24.0
				var w := Weather.at(pl, v.biome, x + sin(a) * R * 1.4, 100.0, z - cos(a) * R * 1.4, v.time, v.forced)
				_falls[i] = maxf(w.rain, maxf(w.snow * 0.7, w.dust * 0.8))
				any = maxf(any, _falls[i])
		_ring_mat.set_shader_parameter("falls", _falls)
		_ring.set_meta("any", any)
	var inside: float = maxf(v.weather.rain, maxf(v.weather.snow, v.weather.dust))
	_ring.visible = _ring.get_meta("any", 0.0) > 0.02 and inside < 0.85 and eye.y < 290.0 and not v.underwater
	if _ring.visible:
		var low := Space.sunk(pl, eye.y) # under a sea of clouds there is less room for it
		_ring.position = Vector3(eye.x, -14.0 if low else 0.0, eye.z)
		_ring.scale = Vector3(1.0, 0.28, 1.0) if low else Vector3.ONE
		var c: Color = (m.shade as Color).lerp(m.hor, 0.45) * lerpf(0.62, 1.0, inside)
		if v.weather.dust > 0.1: c = c.lerp(v.dust_colour(pl), 0.7)
		_ring_mat.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))

## A bolt made of blocks from the clouds to the ground, the same one for everybody. Thunder follows with the distance.
## s: x, z, moment, and the height where it is known.
func strike(v: View, s: Array, eye: Vector3) -> void:
	var pl: Dictionary = Data.planets[v.body]
	var foot := Vector3(Space.wrap_dx(pl, s[0] - (v.ox + eye.x)) + eye.x, 0.0, s[1] - v.oz)
	if s.size() > 3: foot.y = s[3]
	else: foot.y = maxf(v.here().height_at(int(floorf(s[0])), int(floorf(s[1])), eye.y), Space.SEA if not pl.get("floating", false) else 0.0)
	var from := 80.0 if Space.sunk(pl, foot.y) else 305.0
	var wild := clampf((from - foot.y) / 200.0, 0.3, 1.0) # a short one stays slim
	var far := Vector2(foot.x - eye.x, foot.z - eye.z).length()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(s[2] * 10.0) * 31 + int(s[0])
	var p := foot + Vector3(rng.randf_range(-40, 40) * wild, from - foot.y, rng.randf_range(-40, 40) * wild)
	var mm := _bolt.multimesh
	var trunk := 15
	var fork := Vector3.ZERO
	for i in mm.instance_count:
		if i == trunk: p = fork
		var left := float(trunk - i) if i < trunk else 3.0
		var to := p + (foot - p) / left + Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9)) * wild * float(i != trunk - 1)
		if i >= trunk: to = p + Vector3(rng.randf_range(4, 13), -rng.randf_range(6, 12), rng.randf_range(-10, 10)) * wild
		if i == 6: fork = p
		var thick := lerpf(1.7, 0.8, i / float(trunk)) if i < trunk else 0.5
		thick *= lerpf(0.6, 1.0, wild)
		var d := to - p
		mm.set_instance_transform(i, Transform3D(Basis.looking_at(d, Vector3.RIGHT) * Basis.from_scale(Vector3(thick, thick, d.length() + thick * 0.5)), (p + to) * 0.5))
		p = to
	_bolt.custom_aabb = AABB(foot - Vector3(80, 40, 80), Vector3(160, 360, 160))
	_bolt_age = 0.0
	if flashes: flash = FLASH * clampf(1.2 - far / 1100.0, 0.15, 1.0)
	_heard.append([v.time + far / 340.0, -6.0 - 18.0 * clampf(far / 1100.0, 0.0, 1.0), lerpf(0.75, 0.4, clampf(far / 900.0, 0.0, 1.0))])
