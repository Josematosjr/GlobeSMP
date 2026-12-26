class_name View
extends Node3D
## Draws the world around the player and joins planet and space views. Everything near the camera is
## placed relative to a moving origin, so 315,000-block planets and the space between them stay precise.

const FAR_CLAMP := 150000.0
var cam := Camera3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky_mat := ShaderMaterial.new()
var mats: Array = []
var cores := {} ## planet id -> GlobeWorld
var body := -1 ## planet index, -1 in space
var ox := 0 ## flat origin in blocks
var oz := 0
var so := [0.0, 0.0, 0.0] ## space origin in metres
var time := 0.0
var radius := 12
var globes := {}
var clouds := MeshInstance3D.new()
var cloud_mat := ShaderMaterial.new()
var station_proxy: Node3D
var near_r := 0.0
var underwater := false
var old_gpu := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var day := 1.0 ## 0 night to 1 day
var bend_t := 0.0
var anchor := Vector3.ZERO
var active := "" ## planet whose terrain is drawn
var shadows := true

func _ready() -> void:
	add_child(cam)
	cam.near = 0.06
	cam.far = 420000.0
	cam.fov = 75
	cam.current = true
	add_child(sun)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110
	sun.directional_shadow_split_1 = 0.22
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.4
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var tex := Tex.blocks()
	for n in ["solid", "cutout", "water", "lod"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % n)
		if n != "lod": m.set_shader_parameter("tex", tex)
		mats.append(m)
	cloud_mat.shader = preload("res://shaders/clouds.gdshader")
	var pm := PlaneMesh.new()
	pm.size = Vector2(7000, 7000)
	clouds.mesh = pm
	clouds.material_override = cloud_mat
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	_make_globes()
	_make_station()

func core(id: String) -> GlobeWorld:
	if not cores.has(id):
		var w := Data.make_world(id)
		w.set_render(get_world_3d().scenario, mats.map(func(m): return m.get_rid()))
		cores[id] = w
	return cores[id]
func here() -> GlobeWorld: return core(Data.planets[body].id) if body >= 0 else null

static func globe_mesh() -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	const A := 160
	const B := 80
	for j in B + 1:
		var f := PI * (0.5 - float(j) / B)
		for i in A + 1:
			var l := TAU * i / A
			var d := Vector3(cos(f) * cos(l), sin(f), -cos(f) * sin(l))
			v.append(d); n.append(d); u.append(Vector2(float(i) / A, float(j) / B))
	for j in B:
		for i in A:
			var a := j * (A + 1) + i
			ix.append_array([a, a + 1, a + A + 2, a, a + A + 2, a + A + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func _make_globes() -> void:
	var mesh := globe_mesh()
	for p in Data.planets:
		if p.kind == "station": continue
		var root := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = mesh
		var mt := ShaderMaterial.new()
		mt.shader = preload("res://shaders/globe.gdshader")
		var glow := Color(p.sky.horizon)
		mt.set_shader_parameter("glow", glow)
		mt.set_shader_parameter("haze", 1.0 if p.breathable else 0.15)
		m.material_override = mt
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		var am: ShaderMaterial = null
		if p.breathable:
			var a := MeshInstance3D.new()
			a.mesh = mesh
			a.scale = Vector3.ONE * 1.035
			am = ShaderMaterial.new()
			am.shader = preload("res://shaders/atmo.gdshader")
			am.set_shader_parameter("glow", Color(p.sky.day))
			a.material_override = am
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(a)
		add_child(root)
		globes[p.id] = {"node": root, "mat": mt, "atmo": am, "map": null}

## Planet pictures are made from the same generator as the ground, off the main thread.
var map_jobs := {}
func want_map(id: String) -> Image:
	var g: Dictionary = globes[id]
	if g.map: return g.map
	if not map_jobs.has(id):
		var w := core(id)
		var box := []
		map_jobs[id] = [WorkerThreadPool.add_task(func(): box.append(w.map_image(1536, 768))), box]
	elif WorkerThreadPool.is_task_completed(map_jobs[id][0]):
		WorkerThreadPool.wait_for_task_completion(map_jobs[id][0])
		var im := Image.create_from_data(1536, 768, false, Image.FORMAT_RGB8, map_jobs[id][1][0])
		g.map = im
		var mip: Image = im.duplicate()
		mip.generate_mipmaps()
		g.mat.set_shader_parameter("map", ImageTexture.create_from_image(mip))
	return g.map

func _make_station() -> void:
	station_proxy = Node3D.new()
	var wall := Vehicle.mat(Color(0.85, 0.87, 0.9), 0.3, 0.5)
	var floor_ := Vehicle.mat(Color(0.36, 0.38, 0.43), 0.5, 0.5)
	var trim := Vehicle.mat(Color(0.94, 0.5, 0.18), 0.2, 0.5)
	var add := func(mesh: Mesh, m: Material, pos: Vector3) -> void:
		var i := MeshInstance3D.new()
		i.mesh = mesh; i.material_override = m; i.position = pos
		station_proxy.add_child(i)
	for m in [[wall, 0.12], [floor_, 0.1], [trim, 0.9]]:
		m[0].emission_enabled = true
		m[0].emission = m[0].albedo_color * m[1]
	add.call(Vehicle.cyl(44, 40, 3), floor_, Vector3(0, -0.6, 0))
	add.call(Vehicle.cyl(38, 10, 6), wall, Vector3(0, -4.5, 0))
	var dome := SphereMesh.new()
	dome.radius = 44; dome.height = 58; dome.is_hemisphere = true
	dome.height = 29.5
	var lit := Vehicle.glass()
	lit.emission_enabled = true
	lit.emission = Color(0.12, 0.3, 0.34)
	add.call(dome, lit, Vector3(0, 1, 0))
	for r in [Vector3(184, 2, 13), Vector3(13, 2, 184)]:
		var b := BoxMesh.new()
		b.size = r
		add.call(b, floor_, Vector3(0, -0.2, 0))
	for a in 4:
		var d := Vector3(92, 0, 0).rotated(Vector3.UP, a * PI / 2)
		add.call(Vehicle.cyl(18.5, 18.5, 2), floor_, d + Vector3(0, -0.1, 0))
		add.call(Vehicle.cyl(18.8, 18.8, 1), trim, d + Vector3(0, -0.2, 0))
	add_child(station_proxy)

# ------------------------------------------------------------------ frames
## Point the view at a body (or -1 for space) near a position [x, y, z].
func set_frame(b: int, pos: Array) -> void:
	if b != body:
		for id in cores:
			if b < 0 or Data.planets[b].id != id: pass
	body = b
	if b >= 0:
		ox = int(floor(pos[0]))
		oz = int(floor(pos[2]))
	else: so = pos.duplicate()
	_sync_origin()

func _sync_origin() -> void:
	if body >= 0: here().set_origin(ox, oz)

## Local coordinates of an absolute position in the current frame.
func loc(pos: Array) -> Vector3:
	if body < 0: return Space.diff(pos, so)
	return Vector3(Space.wrap_dx(Data.planets[body], pos[0] - ox), pos[1], pos[2] - oz)
func absolute(l: Vector3) -> Array:
	if body < 0: return [so[0] + l.x, so[1] + l.y, so[2] + l.z]
	return [float(ox) + l.x, float(l.y), float(oz) + l.z]

## Re-centres when the player has moved far. Returns the shift to subtract from local positions.
func recentre(l: Vector3) -> Vector3:
	var lim := 1024.0 if body >= 0 else 4000.0
	if absf(l.x) < lim and absf(l.z) < lim and (body >= 0 or absf(l.y) < lim): return Vector3.ZERO
	var s := Vector3(floorf(l.x), 0, floorf(l.z)) if body >= 0 else l
	if body >= 0:
		ox += int(s.x)
		oz += int(s.z)
		_sync_origin()
	else: so = [so[0] + s.x, so[1] + s.y, so[2] + s.z]
	return s

## Where something at (body b, pos) appears in the current frame, plus the turn between frames.
func appear(b: int, pos: Array) -> Transform3D:
	if b == body:
		var l := loc(pos)
		if b >= 0 and bend_t > 0: l = Space.bend(Data.planets[b], oz + anchor.z, l - Vector3(anchor.x, 0, anchor.z), bend_t) + Vector3(anchor.x, 0, anchor.z)
		return Transform3D(Basis(), l)
	var s := pos
	var r := Basis()
	if b >= 0:
		s = Space.to_space(Data.planets[b], pos[0], pos[1], pos[2], time)
		r = Space.basis(Data.planets[b], pos[0], pos[2], time)
	return to_local * Transform3D(r, Space.diff(s, eye_space))

var to_local := Transform3D() ## space offset from the eye -> local frame
var eye_space := [0.0, 0.0, 0.0]

func clear_far(keep: String) -> void:
	for id in cores: if id != keep: cores[id].clear_render()

# ------------------------------------------------------------------ every frame
func render(dt: float, eye: Vector3) -> void:
	time += dt
	var pl: Dictionary = Data.planets[body] if body >= 0 else {}
	var space := body < 0
	var station: bool = not space and pl.kind == "station"
	var show := ""
	bend_t = 0.0
	anchor = eye
	var sun_dir := Space.SUN
	var alt := 0.0
	if space:
		eye_space = absolute(eye)
		to_local = Transform3D(Basis(), eye)
	else:
		var a := absolute(eye)
		eye_space = Space.to_space(pl, a[0], a[1], a[2], time)
		var b := Space.basis(pl, a[0], a[2], time)
		to_local = Transform3D(b.transposed(), eye)
		alt = eye.y - Space.SEA
	sun_dir = (to_local.basis * Space.SUN).normalized()
	# terrain
	var rs := RenderingServer
	if not space:
		show = pl.id
		bend_t = Space.bend_amount(pl, eye.y)
		if not station:
			var f := Space.lat(pl, oz + eye.z)
			rs.global_shader_parameter_set("g_bend", Vector4(pl.radius, sin(f), cos(f), bend_t))
			rs.global_shader_parameter_set("g_anchor", eye)
			rs.global_shader_parameter_set("g_to_render", Projection(Transform3D(Basis(), Vector3(eye.x, 0, eye.z))))
		var near := eye.y < 620.0
		here().poll()
		near_r = here().update_view(eye, radius, clampf(7000.0 + maxf(0, alt) * 5.0, 7000, 30000), near, 2500)
		if not near: near_r = 0.0
	else:
		var p := {}
		var bd := INF
		for q in Data.planets:
			if q.kind == "station": continue
			var d := Space.altitude(q, eye_space)
			if d < bd: bd = d; p = q
		if bd < 32000.0:
			show = p.id
			var fl := Space.to_flat(p, eye_space, time)
			var w := core(p.id)
			var fx := int(floor(fl[0])); var fz := int(floor(fl[2]))
			w.set_origin(fx, fz)
			var an := Vector3(fl[0] - fx, fl[1], fl[2] - fz)
			w.poll()
			w.update_view(an, radius, 30000.0, false, 2500)
			var f := Space.lat(p, fl[2])
			var foot := Space.to_space(p, fl[0], 0.0, fl[2], time)
			rs.global_shader_parameter_set("g_bend", Vector4(p.radius, sin(f), cos(f), 1.0))
			rs.global_shader_parameter_set("g_anchor", an)
			rs.global_shader_parameter_set("g_to_render", Projection(Transform3D(Space.basis(p, fl[0], fl[2], time), Space.diff(foot, so))))
			near_r = 0.0
	if show != active:
		active = show
		clear_far(show)
	rs.global_shader_parameter_set("g_near", maxf(0.0, near_r - 4.0))
	rs.global_shader_parameter_set("g_time", fposmod(time, 3600.0))
	# round planets
	for id in globes:
		var g: Dictionary = globes[id]
		var p := Space.planet(id)
		var rel := Space.diff(Space.POS[id], eye_space)
		var d := rel.length()
		var k := 1.0
		if d - p.radius * 1.2 > FAR_CLAMP: k = FAR_CLAMP / (d - p.radius * 1.2)
		var own: bool = not space and pl.id == id
		g.node.visible = not own or bend_t >= 0.999
		if not g.node.visible: continue
		want_map(id)
		var r: float = p.radius - (45.0 + maxf(0.0, d - p.radius) * 0.006 if id == active else 0.0)
		var bs := to_local.basis * Basis(Vector3.UP, Space.spin(p, time)) * Basis.from_scale(Vector3.ONE * r * k)
		g.node.transform = Transform3D(bs, eye + to_local.basis * rel * k)
		if g.atmo: g.atmo.set_shader_parameter("sun", sun_dir)
	var srel := Space.diff(Space.POS.meridian, eye_space)
	station_proxy.visible = not station and srel.length() < 60000
	station_proxy.transform = Transform3D(to_local.basis, eye + to_local.basis * srel)
	_light(pl, space, station, sun_dir, eye, dt)

func _light(pl: Dictionary, space: bool, station: bool, sd: Vector3, eye: Vector3, dt: float) -> void:
	var outer := space or station
	var vac := 1.0 if outer else smoothstep(900.0, 5200.0, eye.y)
	var air := 0.0 if outer else (1.0 if pl.breathable else 0.35)
	var up := sd.y
	day = 1.0 if outer else smoothstep(-0.12, 0.2, up)
	var c := {"day": Color(0.03, 0.04, 0.08), "horizon": Color(0.03, 0.04, 0.08), "sunset": Color(0, 0, 0), "night": Color(0.005, 0.007, 0.015)}
	if not outer: for k in c: c[k] = Color(pl.sky[k])
	sky_mat.set_shader_parameter("sun", sd)
	sky_mat.set_shader_parameter("space", vac)
	sky_mat.set_shader_parameter("air", air)
	for k in c: sky_mat.set_shader_parameter(k, c[k])
	var vk := (1.0 - vac) * air
	var vc: Color = (c.night as Color).lerp((c.day as Color).lerp(c.horizon, 0.25), day).srgb_to_linear()
	for id in globes:
		globes[id].mat.set_shader_parameter("veil", Vector3(vc.r, vc.g, vc.b))
		globes[id].mat.set_shader_parameter("veil_k", vk)
		if globes[id].atmo: globes[id].atmo.set_shader_parameter("dim", 1.0 - vk)
	sky_mat.set_shader_parameter("stars_basis", to_local.basis.transposed())
	# the light itself
	var vis := 1.0 if outer else lerpf(smoothstep(-0.05, 0.14, up), 1.0, vac)
	var warm: Color = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.62, 0.36), (1.0 - smoothstep(0.05, 0.42, up)) * air * (1.0 - vac))
	var moon := vis < 0.02
	sun.light_color = Color(0.55, 0.65, 1.0) if moon else warm
	sun.light_energy = 0.16 if moon else 1.3 * vis
	if old_gpu: sun.light_energy *= 0.62 # the fallback for old graphics cards draws brighter
	var dir := Vector3(0.35, 0.85, 0.25).normalized() if moon else sd
	if absf(dir.y) > 0.999: dir = Vector3(0.05, dir.y, 0).normalized()
	sun.transform.basis = Basis.looking_at(-dir, Vector3.UP)
	sun.shadow_enabled = shadows and vis > 0.02 and not space
	var dl: Color = c.day.lerp(c.horizon, 0.5).srgb_to_linear()
	var amb := Vector3(dl.r, dl.g, dl.b) * 0.56 * air * day + Vector3(0.05, 0.06, 0.11) * (1.0 - day) + Vector3(0.05, 0.05, 0.055)
	if outer: amb = Vector3(0.42, 0.44, 0.5) if station else Vector3(0.035, 0.04, 0.055)
	elif vac > 0: amb = amb.lerp(Vector3(0.1, 0.11, 0.14), vac * 0.8)
	RenderingServer.global_shader_parameter_set("g_ambient", amb)
	RenderingServer.global_shader_parameter_set("g_sun_vis", vis)
	env.ambient_light_color = Color(amb.x, amb.y, amb.z).linear_to_srgb()
	env.ambient_light_energy = 1.0
	# haze
	env.fog_enabled = underwater or (not outer and vac < 0.9)
	if underwater:
		var wc := Color(pl.get("water_color", "#3f76d6"))
		env.fog_light_color = wc.darkened(0.3 + 0.55 * (1.0 - day))
		env.fog_depth_begin = 0.0
		env.fog_depth_end = 64.0
		env.fog_density = 1.0
		env.fog_sky_affect = 1.0
	elif env.fog_enabled:
		var hz: Color = (c.night as Color).lerp(c.horizon, day)
		hz = hz.lerp(c.sunset, exp(-pow(up * 4.6, 2.0)) * 0.45)
		env.fog_light_color = hz
		env.fog_sky_affect = 0.0
		env.fog_density = (1.0 if air > 0.5 else 0.6) * (1.0 - smoothstep(0.3, 0.9, vac))
		env.fog_depth_begin = 60.0 + eye.y * 1.5
		env.fog_depth_end = 6500.0 + maxf(0.0, eye.y - 100.0) * 9.0
		env.fog_depth_curve = 0.9
	clouds.visible = not outer and pl.breathable and vac < 0.98 and not underwater
	if clouds.visible:
		clouds.position = Vector3(eye.x, 262.0, eye.z)
		cloud_mat.set_shader_parameter("offset", Vector2(fposmod(ox, 65536), fposmod(oz, 65536)))
		cloud_mat.set_shader_parameter("sunlight", vis)
		cloud_mat.set_shader_parameter("tint", Color(1, 1, 1).lerp(c.sunset, exp(-pow(up * 4.6, 2.0)) * 0.6))

func _exit_tree() -> void:
	for id in cores: cores[id].clear_render()
	cores.clear()
