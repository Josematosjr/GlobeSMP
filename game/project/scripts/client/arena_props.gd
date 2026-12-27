class_name ArenaProps
extends Node3D
## What stands in the arena besides its blocks: the crowd, the banners, the fires, the ring of fire and the gifts.
## The place: scripts/arena.gd. Everything is a handful of draws; the shaders do the moving.

const CROWD := [280, 560, 860, 1300] ## people on the seats, for each graphics level
const CLOTH := ["#B4322C", "#D9A441", "#E8DCC4", "#4C6FA8", "#7A4E8C", "#5B8A5A", "#C66A3A", "#8C2F39", "#D8C49A"]
const FIRES := 64

var crowd: MultiMeshInstance3D
var folk := ShaderMaterial.new()
var ring := MultiMeshInstance3D.new()
var fires := MultiMeshInstance3D.new()
var gifts := {} ## number -> node
var joy := 0.0 ## how loud they are now; it calms down by itself
var wave := -1.0
var thrown := Vector2(27.0, 9.0) ## how far out and how high the hands are that throw something in

func _init() -> void:
	_people()
	_banners()
	_fires()

## Somebody did something they like.
func cheer(k: float) -> void: joy = minf(1.0, joy + k)

func step(dt: float, bored: float) -> void:
	joy = move_toward(joy, bored, dt * 0.22)
	if wave >= 0.0:
		wave += dt * 0.28
		if wave > 1.0: wave = -1.0
	folk.set_shader_parameter("joy", joy)
	folk.set_shader_parameter("wave", wave)

# ------------------------------------------------------------------ people
func _people() -> void:
	crowd = crowd_on(Arena.seats(), CROWD[Quality.level], folk, Arena.yaw)
	add_child(crowd)

## The people on these places [place, row, how far round], at most so many. turn: Callable(place) says where they look.
static func crowd_on(all: Array, most: int, folk: ShaderMaterial, turn: Callable) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(all.size() - 1, 0, -1): # the same people always, fewer of them on a weak computer
		var j := rng.randi() % (i + 1)
		var x = all[i]
		all[i] = all[j]
		all[j] = x
	var n := mini(all.size(), most)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _person()
	mm.instance_count = n
	for i in n:
		var at: Vector3 = all[i][0]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn.call(at)).scaled(Vector3.ONE * rng.randf_range(1.12, 1.32)), at))
		mm.set_instance_color(i, Color(CLOTH[rng.randi() % CLOTH.size()]).srgb_to_linear())
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), all[i][2] / TAU))
	folk.shader = preload("res://shaders/crowd.gdshader")
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.material_override = folk
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out

## A small seated person of a few boxes, looking to -z.
static func _person() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in [ # place, size, 0 clothes 1 skin 2 hair, is it an arm, height in the body
		[Vector3(0, 0.12, -0.18), Vector3(0.40, 0.22, 0.55), 0, 0.0, 0.0],
		[Vector3(0, 0.50, 0.06), Vector3(0.46, 0.62, 0.28), 0, 0.0, 0.6],
		[Vector3(0, 0.98, 0.04), Vector3(0.32, 0.32, 0.32), 1, 0.0, 1.0],
		[Vector3(0, 1.13, 0.08), Vector3(0.36, 0.12, 0.34), 2, 0.0, 1.0],
		[Vector3(-0.30, 0.72, 0.02), Vector3(0.13, 0.56, 0.15), 1, 1.0, 0.7],
		[Vector3(0.30, 0.72, 0.02), Vector3(0.13, 0.56, 0.15), 1, 1.0, 0.7]]:
		var h: Vector3 = b[1] * 0.5
		for f in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.FORWARD, Vector3.BACK]: # nobody sees them from below
			var u: Vector3 = Vector3.UP if absf(f.y) < 0.5 else Vector3.BACK
			var r: Vector3 = u.cross(f)
			for k in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]:
				st.set_normal(f)
				st.set_uv2(Vector2(b[2], 0))
				st.set_uv(Vector2(b[3], b[4]))
				st.add_vertex(b[0] + (f + r * k[0] + u * k[1]) * h)
	return st.commit()

# ------------------------------------------------------------------ banners
func _banners() -> void:
	var list := []
	for i in 24: # between the arches of the gallery, looking at the sand
		if i % 2 == 0: list.append([Arena.toward(TAU * (i + 0.5) / 24.0, 37.3, Arena.TOP - 5.2), Vector2(2.2, 6.4)])
	for i in 4: for k in [-1, 1]: list.append([Arena.toward(i * PI / 2 + k * 0.19, Arena.FLOOR - 0.12, 3.6), Vector2(1.5, 3.2)]) # beside the gates
	for e in list: e.append(Arena.yaw(e[0]) + PI)
	add_child(hang(list, cloth()))

## Banners: [[middle, size, where they look]], all in one draw.
static func hang(list: Array, picture: Image) -> MultiMeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/arena_banner.gdshader")
	m.set_shader_parameter("cloth", ImageTexture.create_from_image(picture))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.subdivide_depth = 9
	q.subdivide_width = 3
	mm.mesh = q
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, list[i][2]) * Basis.from_scale(Vector3(list[i][1].x, list[i][1].y, 1.0)), list[i][0]))
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.37, 1.0), 0, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 2.0
	return n

## Crimson with a gold edge, a sword over a round shield, and two tails.
static func cloth(red := Color("#A3202A")) -> Image:
	var im := Image.create(48, 128, false, Image.FORMAT_RGBA8)
	var gold := Color("#E8B54C")
	for y in 128: for x in 48:
		var u := absf(x - 23.5)
		var end := 127.0 - (23.5 - u) * 0.7
		var c := red.lightened(0.04 * float((x / 2 + y / 2) % 2)).darkened(0.16 * smoothstep(80.0, 127.0, float(y)))
		var e := minf(23.5 - u, minf(y, end - y))
		if e >= 2.0 and e < 4.5: c = gold.darkened(0.1 * float(y % 3 == 0))
		var p := Vector2(x - 23.5, y - 52.0)
		var r := p.length()
		if r < 16.0: c = gold if r > 13.4 or r < 4.2 or (r > 7.8 and r < 9.0) else red.darkened(0.25)
		var blade := u < 2.6 and y > 24 and y < 84 or u < 1.4 and y >= 84 and y < 90
		if blade: c = Color("#FFF1CC") if x < 24 else Color("#D9C28E")
		if y >= 30 and y < 34 and u < 9.0 or y > 17 and y <= 24 and u < 2.0 or absf(y - 16.0) + u < 4.0: c = gold.lightened(0.2)
		for s in [100.0, 108.0]: if absf(y - s) + u * 0.4 < 2.0: c = gold
		c.a = 0.0 if y > end else 1.0
		im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return im

# ------------------------------------------------------------------ fire
func _flames(n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = n
	return mm

func _bowls() -> Array: ## where fires burn all the time: [place, size]
	var out := []
	for i in 16: out.append([Arena.toward(TAU * (i + 0.5) / 16.0, Arena.FLOOR + 0.55, Arena.WALL + 3.0), 1.5]) # over the lamps on the wall
	for i in 8: out.append([Arena.toward(TAU * (i + 0.5) / 8.0, 37.9, Arena.TOP + 1.0), 3.0])
	return out

func _fires() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	var bowls := _bowls()
	fires.multimesh = _flames(bowls.size())
	for i in bowls.size():
		fires.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * bowls[i][1]), bowls[i][0]))
		fires.multimesh.set_instance_color(i, Color(fposmod(i * 0.37, 1.0), 0.75, 0))
	ring.multimesh = _flames(FIRES)
	for i in FIRES: ring.multimesh.set_instance_color(i, Color(fposmod(i * 0.61, 1.0), 0.9, 0))
	ring.visible = false
	for n in [fires, ring]:
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-45, -2, -45), Vector3(90, 40, 90))
		add_child(n)

func close_in(r: float) -> void: ## the ring of fire at this distance, 0: none
	ring.visible = r > 0.0
	if ring.visible: for i in FIRES: ring.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (1.9 + 0.5 * fposmod(i * 0.37, 1.0))), Arena.toward(TAU * i / FIRES, r)))

# ------------------------------------------------------------------ gifts
const GIFT := {"health": ["#E5484D", "Health"], "strength": ["#58C6FF", "Strength"], "grenade": ["#7BC86C", "A grenade"], "smoke": ["#C9CEDA", "A smoke bomb"]}
func about(what: String) -> Array: return GIFT[what] ## colour, name
func gift(n: int, g: Array) -> void:
	if gifts.has(n): return
	var box := MeshInstance3D.new()
	var col := Color(about(g[1])[0])
	box.mesh = StowawayProps._mesh([
		[StowawayProps.mat(Color("#8A5A34")), [[Vector3(0, 0.26, 0), Vector3(0.72, 0.5, 0.56)]]],
		[StowawayProps.mat(Color("#E3B04B")), [[Vector3(0, 0.53, 0), Vector3(0.8, 0.1, 0.64)], [Vector3(0, 0.05, 0), Vector3(0.8, 0.1, 0.64)], [Vector3(-0.3, 0.3, 0), Vector3(0.08, 0.5, 0.62)], [Vector3(0.3, 0.3, 0), Vector3(0.08, 0.5, 0.62)]]],
		[StowawayProps.mat(col, true), [[Vector3(0, 0.34, 0.3), Vector3(0.22, 0.22, 0.06)], [Vector3(0, 0.34, -0.3), Vector3(0.22, 0.22, 0.06)]]]])
	box.add_child(_beam(col, 7.0))
	box.set_meta("g", g)
	add_child(box)
	gifts[n] = box

func _beam(col: Color, high: float) -> MeshInstance3D: # seen from everywhere
	var beam := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.16
	c.bottom_radius = 0.16
	c.height = high
	c.radial_segments = 8
	c.cap_top = false
	c.cap_bottom = false
	c.material = StowawayProps.mat(Color(col, 0.28), true)
	beam.mesh = c
	beam.position.y = high * 0.5 + 0.1
	beam.name = "beam"
	return beam

func taken(n: int) -> void:
	if gifts.has(n): gifts[n].queue_free()
	gifts.erase(n)

func fly(time: float) -> void: ## from the seats down to the sand
	for n in gifts:
		var g: Array = gifts[n].get_meta("g")
		var k := clampf((time - (float(g[2]) - 14.0)) / 1.2, 0.0, 1.0)
		var from := (g[0] as Vector3 - Vector3(0.5, 0, 0.5)).normalized() * thrown.x + Vector3(0.5, thrown.y, 0.5)
		gifts[n].position = from.lerp(g[0], k) + Vector3(0, sin(k * PI) * 5.0, 0)
		gifts[n].rotation = Vector3((1.0 - k) * 9.0, time * 0.8, 0)
		gifts[n].get_node("beam").visible = k >= 1.0

## Red and gold leaves for the one who won.
func petals(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.13, 0.13)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	p.amount = 90
	p.lifetime = 5.0
	p.one_shot = true
	p.explosiveness = 0.35
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5, 0.5, 5)
	p.direction = Vector3.DOWN
	p.spread = 40.0
	p.gravity = Vector3(0, -0.7, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.particle_flag_rotate_y = true
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	var g := Gradient.new()
	g.set_color(0, Color("#C8352F"))
	g.set_color(1, Color("#F0C050"))
	p.color_initial_ramp = g
	p.position = at + Vector3(0, 7.5, 0)
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
