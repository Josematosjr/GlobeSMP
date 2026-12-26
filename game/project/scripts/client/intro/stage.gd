extends Node3D
## One film set: its materials, sky, lights and helpers for filling it. A set only shows while one of its shots runs.

const Forge := preload("res://scripts/client/intro/forge.gd")
var env := Environment.new()
var sky: ShaderMaterial
var mats: Array[ShaderMaterial] = [] ## everything that reads the clock and the haze
var solid: ShaderMaterial
var rng := RandomNumberGenerator.new()
var blocks := {} ## material -> [[transform, colour, custom], ...] waiting to be packed
var story ## the film that owns this set
var t := 0.0

static var plain := false ## the lowest graphics level: no bloom, no shadows

func _init() -> void:
	rng.seed = 7
	add_to_group("quality")
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.glow_enabled = not plain
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 0.85
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	solid = make("solid")
	visible = false

## Called when the graphics level changes.
func apply_quality() -> void:
	plain = low()
	env.glow_enabled = not plain
	for l in find_children("*", "DirectionalLight3D", false, false): l.shadow_enabled = l.get_meta("shadow", false) and not plain

static func low() -> bool:
	const LEVELS := "res://scripts/client/quality.gd" # comes with the graphics settings
	return ResourceLoader.exists(LEVELS) and int(load(LEVELS).get("level")) == 0

func make(shader: String, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/intro/%s.gdshader" % shader)
	for k in values: m.set_shader_parameter(k, values[k])
	mats.append(m)
	return m

func all(values: Dictionary) -> void:
	for m in mats: for k in values: m.set_shader_parameter(k, values[k])

func clock(sec: float) -> void:
	t = sec
	for m in mats: m.set_shader_parameter("t", sec)
	if sky: sky.set_shader_parameter("t", sec)

func use_sky(values: Dictionary) -> void:
	sky = ShaderMaterial.new()
	sky.shader = load("res://shaders/intro/sky.gdshader")
	for k in values: sky.set_shader_parameter(k, values[k])
	var s := Sky.new()
	s.sky_material = sky
	s.radiance_size = Sky.RADIANCE_SIZE_32
	s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = s

func put(mesh: Mesh, mat: Material, pos := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m

func sun(dir: Vector3, col: Color, energy: float, shadow := true, reach := 60.0) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.basis = Basis.looking_at(dir, Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.RIGHT)
	l.light_color = col
	l.light_energy = energy
	l.set_meta("shadow", shadow)
	l.shadow_enabled = shadow and not plain
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.directional_shadow_max_distance = reach
	l.shadow_bias = 0.04
	add_child(l)
	return l

func lamp(pos: Vector3, col: Color, energy: float, reach: float, parent: Node3D = self) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	parent.add_child(l)
	return l

# ------------------------------------------------------------------ many boxes in one draw
static var cube: ArrayMesh
static func unit() -> ArrayMesh:
	if not cube:
		var f := Forge.new()
		f.box(Vector3.ONE, Vector3.ZERO, Color.WHITE, {"b": 0.0})
		cube = f.mesh()
	return cube

## windows: 0 none, 1 amber, 2 red, 3 violet. falls: the second it breaks off, 0 for never.
func brick(m: ShaderMaterial, size: Vector3, pos: Vector3, col: Color, windows := 0, falls := 0.0, glow := 0.0, rot := Vector3.ZERO) -> void:
	if not blocks.has(m): blocks[m] = []
	blocks[m].append([Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), pos), col, Color(windows, rng.randf(), falls, glow)])

func pack(m: ShaderMaterial, shadow := true) -> MultiMeshInstance3D:
	var q: Array = blocks.get(m, [])
	blocks.erase(m)
	return _multi(unit(), m, q, shadow)

func _multi(mesh: Mesh, m: Material, q: Array, shadow: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = q.size()
	for i in q.size():
		mm.set_instance_transform(i, q[i][0])
		mm.set_instance_color(i, q[i][1])
		mm.set_instance_custom_data(i, q[i][2])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

## Voxel particles from a list of places. The shader moves them; `box` is how far they can travel.
func bits(count: int, place: Callable, size: Vector2, values: Dictionary, parent: Node3D = self) -> MultiMeshInstance3D:
	var q := []
	for i in count: q.append([Transform3D(Basis(), place.call(i)), Color.WHITE, Color(rng.randf(), rng.randf_range(size.x, size.y), rng.randf(), rng.randf_range(0.7, 1.3))])
	var n := _multi(unit(), make("bits", values), q, false)
	n.custom_aabb = AABB(Vector3.ONE * -900, Vector3.ONE * 1800)
	if parent != self: n.reparent(parent, false)
	return n

func fire(at: Vector3, wide: Vector2, height: float, count: int, size := Vector2(0.14, 0.46)) -> MultiMeshInstance3D:
	return bits(count * 2, func(_i): return at + Vector3(rng.randf_range(-wide.x, wide.x), 0, rng.randf_range(-wide.y, wide.y)), size,
		{"life": 1.3, "vel": Vector3(0, height, 0), "spread": 0.45, "swirl": 0.5, "size0": 1.2, "size1": 0.12, "c0": Color(1.0, 0.52, 0.13), "c1": Color(1.0, 0.27, 0.04), "g0": 1.75, "g1": 1.45, "shade": 0.42, "c2": Color(0.24, 0.04, 0.03)})

func smoke(at: Vector3, wide: Vector2, height: float, count: int, size: Vector2, col := Color(0.12, 0.06, 0.08)) -> MultiMeshInstance3D:
	return bits(count, func(_i): return at + Vector3(rng.randf_range(-wide.x, wide.x), 0, rng.randf_range(-wide.y, wide.y)), size,
		{"shade": 0.5, "life": 7.0, "vel": Vector3(0, height / 7.0, 0), "spread": 0.7, "swirl": 1.5, "size0": 0.6, "size1": 1.5, "grow": 0.25, "g0": 1.0, "g1": 1.0, "c0": col * 1.4, "c1": col, "c2": col * 0.7})

func embers(box: AABB, count: int, up := 1.6, size := Vector2(0.03, 0.09)) -> MultiMeshInstance3D:
	return bits(count, func(_i): return box.position + Vector3(rng.randf(), rng.randf(), rng.randf()) * box.size, size,
		{"life": 4.0, "vel": Vector3(0.8, up, 0.3), "spread": 0.8, "swirl": 1.4, "size0": 1.0, "size1": 0.4, "g0": 3.0, "g1": 2.6, "g2": 0.7, "c0": Color(1, 0.7, 0.3), "c1": Color(1, 0.4, 0.1), "c2": Color(0.7, 0.1, 0.05)})

func glow(pos: Vector3, size: float, col: Color, power: float, mode := 0, parent: Node3D = self) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := put(q, make("light", {"mode": mode, "col": col, "power": power}), pos, parent)
	m.scale = Vector3.ONE * size
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -1, Vector3.ONE * 2)
	return m

## Banks of chunky cloud: each is a flat heap of cubes that hardly moves.
func cloud_banks(places: Array, per: int, size: Vector2, col: Color) -> MultiMeshInstance3D:
	return bits(places.size() * per, func(i):
		var q: Array = places[i / per] # x, y, z, width
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		return Vector3(q[0] + cos(a) * r * q[3], q[1] + absf(rng.randfn(0, 0.5)) * q[3] * 0.24 * (1.2 - r), q[2] + sin(a) * r * q[3] * 0.4), size,
		{"life": 90.0, "vel": Vector3(0.05, 0, 0), "spread": 0.02, "swirl": size.y * 0.15, "size0": 1.0, "size1": 1.0, "grow": 0.01, "g0": 1.7, "g1": 1.7, "g2": 1.7, "c0": col, "c1": col.lightened(0.06), "c2": col.darkened(0.08), "shade": 0.5})

## An engine jet along +Z of its parent.
func jet(pos: Vector3, r: float, length: float, col: Color, power: float, parent: Node3D) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 0.55
	c.height = 1.0
	c.radial_segments = 14
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var m := put(c, make("light", {"mode": 1, "col": col, "power": power}), pos + Vector3(0, 0, length * 0.5), parent)
	m.basis = Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3(1, length, 1))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func planet(r: float, values: Dictionary, pos := Vector3.ZERO, air := Color.BLACK, air_power := 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var s := SphereMesh.new()
	s.radius = 1.0; s.height = 2.0; s.radial_segments = 128; s.rings = 64
	var m := put(s, make("planet", values), Vector3.ZERO, root)
	m.scale = Vector3.ONE * r
	m.name = "Ground"
	if air != Color.BLACK:
		var k := 1.045
		var a := put(s, make("air", {"col": air, "power": air_power, "edge": sqrt(1.0 - 1.0 / (k * k)), "light_dir": values.get("light_dir", Vector3(1, 1, 1))}), Vector3.ZERO, root)
		a.scale = Vector3.ONE * r * k
		a.name = "Air"
	return root

func words(text: String, size: float, col: Color, pos: Vector3, parent: Node3D = self, weight := 1) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = story.fonts[weight]
	l.font_size = 96
	l.pixel_size = size / 96.0
	l.modulate = col
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.render_priority = 3
	l.position = pos
	parent.add_child(l)
	return l

## A floating red notice with a frame, as in the storyboard.
func notice(rows: Array, size: Vector2, parent: Node3D = self) -> Node3D:
	var r := Node3D.new()
	parent.add_child(r)
	var f := Forge.new()
	var red := Color(1.0, 0.16, 0.14)
	for s in [-1, 1]:
		f.box(Vector3(size.x, 0.05, 0.05), Vector3(0, s * size.y / 2, 0), red, {"glow": 2.2, "b": 0.0})
		f.box(Vector3(0.05, size.y, 0.05), Vector3(s * size.x / 2, 0, 0), red, {"glow": 2.2, "b": 0.0})
		for q in [-1, 1]: f.box(Vector3(0.3, 0.12, 0.08), Vector3(s * (size.x / 2 - 0.1), q * size.y / 2, 0), red, {"glow": 2.6, "b": 0.0})
	put(f.mesh(), make("solid", {"grain": 0.0}), Vector3.ZERO, r).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back := StandardMaterial3D.new()
	back.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	back.albedo_color = Color(0.13, 0.008, 0.016, 0.9)
	back.render_priority = 1
	var q := QuadMesh.new()
	q.size = size
	put(q, back, Vector3(0, 0, -0.04), r).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for w in rows:
		if w[0] == "-": 
			var line := Forge.new()
			line.box(Vector3(size.x * 0.82, 0.02, 0.02), Vector3(0, w[2], 0.02), red, {"glow": 1.6, "b": 0.0})
			put(line.mesh(), solid, Vector3.ZERO, r)
		else: words(w[0], w[1], Color(1.5, 0.36, 0.3), Vector3(0, w[2], 0.03), r)
	return r

# ------------------------------------------------------------------ camera helpers
static func soft(u: float) -> float: return smoothstep(0.0, 1.0, clampf(u, 0.0, 1.0))
static func ramp(x: float, a: float, b: float) -> float: return soft((x - a) / (b - a))

func look(cam: Camera3D, from: Vector3, to: Vector3, fov := 45.0, roll := 0.0) -> void:
	cam.position = from
	cam.basis = Basis.looking_at(to - from, Vector3.UP) * Basis(Vector3.BACK, roll)
	cam.fov = fov

## Handheld or rumbling camera. Smooth noise, so it reads as weight and not as jitter.
func shake(cam: Camera3D, k: float, speed := 1.0) -> void:
	var s := t * speed
	var a := func(f: float, p: float) -> float: return sin(s * f + p) * 0.6 + sin(s * f * 2.3 + p * 1.7) * 0.4
	cam.rotate_object_local(Vector3.RIGHT, a.call(9.1, 0.3) * 0.012 * k)
	cam.rotate_object_local(Vector3.UP, a.call(7.7, 2.1) * 0.012 * k)
	cam.rotate_object_local(Vector3.BACK, a.call(6.3, 4.4) * 0.008 * k)
	cam.position += cam.basis * Vector3(a.call(8.3, 1.0), a.call(10.9, 3.0), 0) * 0.05 * k
