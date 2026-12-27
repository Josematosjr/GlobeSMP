class_name View
extends Node3D
## Draws the world around the player and joins planet and space views. Everything near the camera is
## placed relative to a moving origin, so 315,000-block planets and the space between them stay precise.

const FAR_CLAMP := 150000.0
const BELT_SEEN := 120000.0 ## how far away the rocks of an asteroid belt show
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
var time := 0.0 ## of the world, set by the server
var clock := 0.0 ## runs evenly and never jumps: for everything that moves by g_time
var radius := 12
const LOOM := 0.17 ## half the angle (radians) a world in the sky is made to fill, seen from the ground
var globes := {}
var clouds := MeshInstance3D.new()
var cloud_mat := ShaderMaterial.new()
var sea_mat := ShaderMaterial.new() ## for worlds whose clouds lie below, see cloudsea.gdshader
var soft := Vector3.ZERO ## the shade of this hour
var scene := {} ## a game on a stage may stand under the sky of a planet: {planet, up: how high the sun is in the sky's colours, sun: where the light comes from}. {}: space
var station_proxy: StationView
var near_r := 0.0
var most := 0 ## triangles of real blocks before the simpler far land takes over, 0: no limit
var near_gap := 0 ## every column nearer than this, in columns squared, is made of real blocks
var underwater := false
var aboard := false ## the eyes are in the room of a ship
var sea_now := "" ## the water colour of the planet we are on
var old_gpu := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var day := 1.0 ## 0 night to 1 day
var bend_t := 0.0
var anchor := Vector3.ZERO
var active := "" ## planet whose terrain is drawn
var shadows := true
var clouds_on := true
var low_tex := false
var simple := false
var detail: Dictionary = Quality.DETAIL[2]
const EXPOSURE := 1.16
const CLOUDS := [[12, 2.0], [20, 1.0], [30, 1.0], [40, 1.0]] ## per graphics level: cells a line of sight may cross, size of a cell
## Weather where the player stands, 0 to 1 each, see Weather. It changes a little at a time.
var weather := Weather.NONE.duplicate()
var forced := "" ## a sky chosen by an admin
var wish := {} ## weather set by hand, for pictures
var wet := 0.0 ## the ground, dries slowly
var biome := "" ## id of the land the player is in
var land := Air.land("") ## what that land does to the colour of the air, changes over a few seconds
var cave := 0.0 ## 1 deep in a cave, 0 under the sky
var cave_col := Color(0.1, 0.05, 0.03) ## of the air in there
var _cave_to := 0.0
var _cave_col := cave_col
var open_sky := true ## no roof overhead
var indoors := Indoors.new() ## in a house or a cave: weather stays outside
var _weather_to := Weather.NONE
var _weather_old := 0.0
var motes := Motes.new()
var storms := Storms.new()
var plumes := Plumes.new()
var gusts := Gusts.new()
var bits := Bits.new()
var sky_falls := SkyFalls.new()
var sky_life := SkyLife.new()
var flecks := Flecks.new() ## leaves, rings on water, bubbles, footprints, sparks
var _shore: ImageTexture ## how near the land is, for foam
var _shore_at := Vector2i(1 << 30, 0)
var _shore_old := 0.0
var _dim := 0.0 ## how much of its colour the water has lost in the dark
const SHORE := 128 ## blocks across
var shafts := MeshInstance3D.new() ## beams of light, from Medium up
const BEAMS := [0, 8, 12, 16] ## per graphics level: looks towards the sun for each pixel
const AURORA := [4, 6, 9, 9] ## per graphics level: slices of the northern lights
var pictures := {} ## of the sky, see Air.pictures

func _ready() -> void:
	add_child(cam)
	cam.near = 0.06
	cam.far = 420000.0
	cam.fov = 75
	cam.current = true
	add_child(sun)
	sun.shadow_enabled = true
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
	env.tonemap_mode = Environment.TONE_MAPPER_AGX # bright places roll off softly instead of turning into flat patches, see STYLE.md
	env.tonemap_agx_contrast = 1.34
	env.tonemap_exposure = EXPOSURE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.16
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for n in GROUND: mats.append(ShaderMaterial.new())
	Models.send()
	apply({"view": radius, "shadows": true, "clouds": true, "simple": false, "bloom": false, "lowtex": false}, detail)
	cloud_mat.shader = preload("res://shaders/clouds.gdshader")
	sea_mat.shader = preload("res://shaders/cloudsea.gdshader")
	clouds.mesh = disc()
	clouds.custom_aabb = AABB(Vector3(-2, -9000, -2), Vector3(4, 18000, 4))
	pictures = Air.pictures()
	RenderingServer.global_shader_parameter_set("g_puffs", pictures.puffs)
	sky_mat.set_shader_parameter("deep", pictures.deep)
	clouds.material_override = cloud_mat
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(clouds)
	shafts.mesh = QuadMesh.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/shafts.gdshader")
	sm.render_priority = 40
	shafts.material_override = sm
	shafts.extra_cull_margin = 16000.0
	shafts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shafts)
	add_child(motes)
	add_child(storms)
	add_child(plumes)
	add_child(sky_falls)
	add_child(sky_life)
	add_child(gusts)
	bits.view = self
	add_child(bits)
	flecks.view = self
	add_child(flecks)
	_make_globes()
	station_proxy = StationView.new()
	add_child(station_proxy)

## A flat round sheet of one block radius, rings closer together towards the middle, facing up.
static func disc() -> ArrayMesh:
	var v := PackedVector3Array([Vector3.ZERO])
	var ix := PackedInt32Array()
	for r in range(1, 21):
		for i in 48: v.append(Vector3(cos(TAU * i / 48), 0, sin(TAU * i / 48)) * pow(r / 20.0, 1.6))
	for i in 48: ix.append_array([0, 1 + i, 1 + (i + 1) % 48])
	for r in 19:
		for i in 48:
			var a := 1 + r * 48 + i
			var b := 1 + r * 48 + (i + 1) % 48
			ix.append_array([a, a + 48, b + 48, a, b + 48, b])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Columns of real blocks around the player. The station's light copy takes over further out.
func near_radius() -> int: return mini(radius, 10) if body == Station.body() else radius

const GROUND := ["solid", "cutout", "water", "lod", "models"]
static var plain := {} ## the ground shaders with SIMPLE defined: light worked out per corner, no shadows
static func ground_shader(n: String, simple_: bool) -> Shader:
	var s: Shader = load("res://shaders/%s.gdshader" % n)
	if not simple_: return s
	if not plain.has(n):
		plain[n] = Shader.new()
		plain[n].code = s.code.replace("shader_type spatial;", "shader_type spatial;\n#define SIMPLE").replace("#include \"", "#include \"res://shaders/")
	return plain[n]

## Graphics settings. opt: the player's settings, d: the level's own numbers (see Quality).
func apply(opt: Dictionary, d: Dictionary) -> void:
	detail = d
	radius = int(opt.view)
	most = d.most if Quality.is_level(opt.get("quality", "")) else 0 # whoever picks a view distance gets it, whatever it costs
	shadows = opt.shadows and not opt.simple
	clouds_on = opt.clouds
	simple = opt.simple
	motes.on = opt.get("motes", true)
	storms.on = motes.on
	plumes.on = motes.on
	gusts.on = motes.on
	flecks.on = motes.on
	storms.flashes = opt.get("flashes", true)
	env.glow_enabled = opt.bloom
	for i in GROUND.size():
		mats[i].shader = ground_shader(GROUND[i], simple)
		if i < 3: mats[i].set_shader_parameter("tex", Tex.blocks(opt.lowtex))
		if i < 2:
			mats[i].set_shader_parameter("loose", Tex.loose_bits())
			mats[i].set_shader_parameter("stout", Tex.stout_bits())
		if i == 0: mats[i].set_shader_parameter("turf", Tex.loose_bits(true))
		if i == 0: mats[i].set_shader_parameter("glass", Tex.glass_bits())
	mats[4].set_shader_parameter("grain", Models.grain())
	low_tex = opt.lowtex
	StationView.apply(simple, low_tex)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if d.shadow_far > 80.0 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = d.shadow_far
	RenderingServer.directional_shadow_atlas_set_size(d.shadow_size, true)

func core(id: String) -> GlobeWorld:
	if not cores.has(id):
		var w := Data.make_world(id)
		var own := StationView.materials(mats) if Data.planets[Data.planet_index[id]].kind == "station" else mats
		StationView.apply(simple, low_tex)
		w.set_render(get_world_3d().scenario, own.map(func(m): return m.get_rid()))
		cores[id] = w
	return cores[id]
func here() -> GlobeWorld: return core(Data.planets[body].id) if body >= 0 else null

## A ball of A by A / 2 flat pieces.
static func globe_mesh(A: int) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	var B := A / 2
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

## How many pieces a planet needs to look round, by the share of its distance that its radius is.
const GLOBES := [[0.35, 160], [0.04, 64], [0.0, 24]]
var globe_meshes := []
func _make_globes() -> void:
	for g in GLOBES: globe_meshes.append(globe_mesh(g[1]))
	for p in Data.planets:
		if Space.flat(p): continue
		var root := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = globe_meshes[0]
		var mt := ShaderMaterial.new()
		mt.shader = preload("res://shaders/globe.gdshader")
		mt.set_shader_parameter("glow", Color(Air.MOODS[p.id].hor[4]))
		mt.set_shader_parameter("haze", 1.0 if p.breathable else 0.15)
		mt.set_shader_parameter("cloudy", 1.0 if p.get("floating", false) else 0.0)
		m.material_override = mt
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
		var am: ShaderMaterial = null
		var shm: ShaderMaterial = null
		if p.breathable:
			var a := MeshInstance3D.new()
			a.mesh = globe_meshes[0]
			a.scale = Vector3.ONE * 1.035
			am = ShaderMaterial.new()
			am.shader = preload("res://shaders/atmo.gdshader")
			am.set_shader_parameter("glow", Color(Air.MOODS[p.id].zen[4]).lerp(Color(Air.MOODS[p.id].hor[4]), 0.45))
			am.set_shader_parameter("dusk", Color(Air.MOODS[p.id].side[2]))
			a.material_override = am
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(a)
			var sh := MeshInstance3D.new()
			sh.mesh = globe_meshes[0]
			sh.scale = Vector3.ONE * 1.008
			shm = ShaderMaterial.new()
			shm.shader = preload("res://shaders/shell.gdshader")
			shm.set_shader_parameter("puffs", pictures.puffs)
			shm.set_shader_parameter("clouds", pictures[p.id])
			shm.set_shader_parameter("glow", Color(Air.MOODS[p.id].zen[4]).lerp(Color(Air.MOODS[p.id].hor[4]), 0.4))
			shm.set_shader_parameter("dusk", Color(Air.MOODS[p.id].side[2]))
			shm.set_shader_parameter("tone", Color(Air.MOODS[p.id].white[4]))
			sh.material_override = shm
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(sh)
		add_child(root)
		globes[p.id] = {"shell": shm, "node": root, "mat": mt, "atmo": am, "map": null, "sky": PackedByteArray(), "lights": null, "job": -1, "stale": false, "at": -100.0}

## Planet pictures are made from the same generator as the ground, off the main thread.
var map_jobs := {}
func want_map(id: String) -> Image:
	var g: Dictionary = globes[id]
	if g.map: return g.map
	if not map_jobs.has(id):
		var w := core(id)
		var box := []
		map_jobs[id] = [WorkerThreadPool.add_task(func(): box.append(w.sky_image(NightLights.W, NightLights.H))), box]
	elif WorkerThreadPool.is_task_completed(map_jobs[id][0]):
		WorkerThreadPool.wait_for_task_completion(map_jobs[id][0])
		var raw: PackedByteArray = map_jobs[id][1][0]
		map_jobs[id][1].clear()
		var im := Image.create_from_data(NightLights.W, NightLights.H, false, Image.FORMAT_RGB8, raw.slice(0, NightLights.W * NightLights.H * 3))
		g.map = im
		var n := NightLights.W * NightLights.H
		var lit := PackedByteArray() # only what shines is kept, packed to a few kilobytes
		lit.resize(n * 4)
		lit.append_array(raw.slice(n * 4))
		g.sky = lit.compress(FileAccess.COMPRESSION_ZSTD)
		g.stale = true
		var mip: Image = im.duplicate()
		mip.generate_mipmaps()
		g.mat.set_shader_parameter("map", ImageTexture.create_from_image(mip))
	return g.map

# ------------------------------------------------------------------ lights on the night side
var placed := {} ## planet id -> {cell: brightness}, what players built
## The server tells which cells of a planet shine, all of them at first and later the ones that changed.
func more_lights(d: Dictionary) -> void:
	for b in d:
		var id: String = Data.planets[b].id
		if not placed.has(id): placed[id] = {}
		for v in d[b]: placed[id][v & 0x1fffff] = v
		globes[id].stale = true

## Lamps and what shines in nature, one picture per planet. Made on another thread, at most every few seconds.
func _night_map(id: String, g: Dictionary) -> void:
	if g.job >= 0:
		if not WorkerThreadPool.is_task_completed(g.job): return
		WorkerThreadPool.wait_for_task_completion(g.job)
		g.job = -1
		if g.lights: g.lights.update(g.made)
		else: g.lights = ImageTexture.create_from_image(g.made)
		g.made = null
		g.mat.set_shader_parameter("lights", g.lights)
	if not g.stale or not g.map or time - g.at < 4.0 and time > g.at: return
	g.stale = false
	g.at = time
	var list := PackedInt32Array(placed.get(id, {}).values())
	g.job = WorkerThreadPool.add_task(func():
		var sky: PackedByteArray = g.sky.decompress(NightLights.W * NightLights.H * 6, FileAccess.COMPRESSION_ZSTD)
		var im := Image.create_from_data(NightLights.W, NightLights.H, false, Image.FORMAT_RG8, GlobeWorld.sky_pixels(sky, list, "night"))
		im.generate_mipmaps()
		g.made = im)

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

var _ground_of: GlobeWorld ## the world whose ground picture the shaders have
var to_local := Transform3D() ## space offset from the eye -> local frame
var eye_space := [0.0, 0.0, 0.0]

func clear_far(keep: String) -> void:
	for id in cores: if id != keep: cores[id].clear_render()

# ------------------------------------------------------------------ every frame
func render(dt: float, eye: Vector3) -> void:
	time += dt
	clock += dt
	var pl: Dictionary = Data.planets[body] if body >= 0 else {}
	var space := body < 0
	var station: bool = not space and pl.kind == "station"
	var belt: bool = not space and pl.kind == "belt"
	cam.near = 0.15 if space else 0.06 # finer depth far away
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
			var f := Space.lat(pl, oz + eye.z) if not belt else 0.0
			_ground_lights(pl, ox + eye.x, oz + eye.z)
			_bend(here(), Vector4(pl.radius, sin(f), cos(f), bend_t), eye, Transform3D(Basis(), Vector3(eye.x, 0, eye.z)))
		var near := eye.y < 620.0
		here().poll()
		here().set_most(most)
		here().set_camera(cam.get_frustum(), detail.lod, detail.deep, detail.fine)
		near_r = here().update_view(eye, near_radius(), clampf(detail.far + maxf(0, alt) * 5.0, detail.far, 30000) if not belt else 12000.0, near, 2500)
		if not near: near_r = 0.0
		near_gap = here().near_columns() if near else 0
	else:
		var p := {}
		var bd := INF
		for q in Data.planets:
			if q.kind == "station": continue
			var d := Space.altitude(q, eye_space)
			if q.kind == "belt": d = d * 32000.0 / BELT_SEEN if d > 0.0 else d
			if d < bd: bd = d; p = q
		if bd < 32000.0:
			belt = p.kind == "belt"
			show = p.id
			var fl := Space.to_flat(p, eye_space, time)
			var w := core(p.id)
			var fx := int(floor(fl[0])); var fz := int(floor(fl[2]))
			w.set_origin(fx, fz)
			var an := Vector3(fl[0] - fx, fl[1], fl[2] - fz)
			var f := Space.lat(p, fl[2]) if not belt else 0.0
			var foot := Space.to_space(p, fl[0], 0.0, fl[2], time)
			_ground_lights(p, fl[0], fl[2])
			_bend(w, Vector4(p.radius, sin(f), cos(f), 0.0 if belt else 1.0), an, Transform3D(Space.basis(p, fl[0], fl[2], time), Space.diff(foot, so)))
			w.set_camera(cam.get_frustum(), detail.lod, detail.deep, detail.fine)
			w.poll()
			w.update_view(an, radius, 30000.0 if not belt else BELT_SEEN * 1.1, false, 2500)
			near_r = 0.0
		near_gap = 0
	if show != active:
		active = show
		clear_far(show)
	# the blocks around the player as a picture, for the ragged borders between two kinds of ground
	var on_land: bool = not space and not station and near_r > 0.0
	if on_land and here() != _ground_of:
		_ground_of = here()
		rs.global_shader_parameter_set("g_ground", _ground_of.ground_picture())
	rs.global_shader_parameter_set("g_ground_at", Vector4(posmod(ox, 1024), posmod(oz, 1024), (22.0 if simple else 46.0) if on_land else 0.0, 0.0))
	rs.global_shader_parameter_set("g_near", Vector3(fposmod(eye.x + ox, 32.0), fposmod(eye.z + oz, 32.0), near_gap))
	rs.global_shader_parameter_set("g_time", fposmod(clock, 3600.0))
	# round planets. From the ground small ones look up to twice as large, as the moon does near the horizon; the higher you
	# fly, the closer they come to their true size
	var on_ground := 0.0 if space or station or belt else 1.0 - smoothstep(900.0, 5200.0, eye.y)
	var seen := [] ## [how large, direction, id] for the glow around them
	for id in globes:
		var g: Dictionary = globes[id]
		var p := Space.planet(id)
		var rel := Space.diff(Space.POS[id], eye_space)
		var d := rel.length()
		var k := 1.0
		if d - p.radius * 1.2 > FAR_CLAMP: k = FAR_CLAMP / (d - p.radius * 1.2)
		var own: bool = not space and pl.id == id
		g.node.visible = (not own or bend_t >= 0.999) and not (underwater or bend_t <= 0.0 and not space and (to_local.basis * rel).y < -d * 0.12 - p.radius) # not through the ground or the sea
		if not g.node.visible: continue
		want_map(id)
		var size := 0
		while p.radius < d * GLOBES[size][0]: size += 1
		for m in g.node.get_children(): m.mesh = globe_meshes[size]
		var r: float = p.radius - (45.0 + maxf(0.0, d - p.radius) * 0.006 if id == active else 0.0)
		if not own:
			r *= lerpf(1.0, clampf(LOOM * d / p.radius, 1.0, 2.0), on_ground)
			if r > d * 0.01: seen.append([r / d, to_local.basis * rel / d, id])
		var bs := to_local.basis * Basis(Vector3.UP, Space.spin(p, time)) * Basis.from_scale(Vector3.ONE * r * k)
		g.node.transform = Transform3D(bs, eye + to_local.basis * rel * k)
		_night_map(id, g)
		g.mat.set_shader_parameter("sun", sun_dir)
		if g.atmo: g.atmo.set_shader_parameter("sun", sun_dir)
		if g.shell: g.shell.set_shader_parameter("sun", sun_dir)
	var srel := Space.diff(Space.POS.meridian, eye_space)
	station_proxy.follow(self, station, to_local.basis * srel, dt)
	if station and scene:
		for id in globes: globes[id].node.visible = false
		seen.clear()
		_light(scene.planet, false, false, Vector3(scene.sun.x, scene.up, scene.sun.z).normalized(), Vector3(eye.x, 180.0, eye.z), dt)
	else: _light(pl, space or belt, station, sun_dir, eye, dt)
	StationView.open_air(soft if station and scene else Vector3.ZERO)
	_halos(seen, sun_dir, on_ground)

## The glow around the largest worlds in the sky: as bright as the part of them that is lit, and only while the sky is dark.
func _halos(seen: Array, sun_dir: Vector3, ground: float) -> void:
	seen.sort_custom(func(a, b): return a[0] > b[0])
	var at := PackedVector4Array()
	var tone := PackedVector4Array()
	for i in 3:
		var big: bool = i < seen.size()
		var dir: Vector3 = seen[i][1] if big else Vector3.UP
		var full: float = 0.5 - 0.5 * dir.dot(sun_dir) # 1 is a full moon
		var c: Color = Color(Air.MOODS[seen[i][2]].hor[4]).lerp(Color.WHITE, 0.35).srgb_to_linear() if big else Color.BLACK
		at.append(Vector4(dir.x, dir.y, dir.z, seen[i][0] if big else 0.0))
		tone.append(Vector4(c.r, c.g, c.b, full * (1.0 - 0.94 * day) * ground * (1.0 - clampf(weather.rain + weather.snow + weather.dust, 0.0, 1.0)) if big and not underwater else 0.0))
	sky_mat.set_shader_parameter("worlds", at)
	sky_mat.set_shader_parameter("halos", tone)

## Where distant land finds its lights: the place of the view on the planet's picture.
func _ground_lights(p: Dictionary, x: float, z: float) -> void:
	mats[3].set_shader_parameter("lights", globes[p.id].lights if globes.has(p.id) else null)
	mats[3].set_shader_parameter("steep", 1.0 if p.kind == "belt" else 0.0)
	for i in [0, 3]: mats[i].set_shader_parameter("here", Vector4(x / p.width, z / p.depth, 1.0 / p.width, 1.0 / p.depth))
## How distant land curves, told to the shaders and to the code that skips what is out of view.
func _bend(w: GlobeWorld, b: Vector4, at: Vector3, out: Transform3D) -> void:
	var rs := RenderingServer
	rs.global_shader_parameter_set("g_bend", b)
	rs.global_shader_parameter_set("g_anchor", at)
	rs.global_shader_parameter_set("g_to_render", Projection(out))
	w.set_bend(b, at, out)

## Pictures of fixed places choose their own weather; without a choice it is calm.
func vista_set(o: Dictionary) -> void:
	wish = Weather.NONE.duplicate()
	wish.wind = 0.35
	for k in o: if wish.has(k) or k == "aurora": wish[k] = float(o[k])
	wet = wish.rain
	sky_life.posed = o
	if o.has("strike"): # lightning that many blocks ahead of a camera looking north
		storms.strike(self, [ox + cam.position.x + 60.0, oz + cam.position.z - float(o.strike), time], cam.position)

func dust_colour(pl: Dictionary) -> Color:
	return (Color(0.95, 0.56, 0.2) if pl.get("id", "") == "earth" else Color(0.95, 0.38, 0.16)) * (0.07 + 0.93 * day)

func _weather(pl: Dictionary, outer: bool, eye: Vector3, dt: float) -> void:
	_weather_old -= dt
	if _weather_old <= 0.0:
		_weather_old = 0.5
		var x := int(ox + eye.x)
		var z := int(oz + eye.z)
		biome = "" if outer else Data.biome_info(pl.id, here().biome_at(x, z, eye.y)).get("id", "")
		open_sky = outer or here().sky_open(x, int(eye.y), z)
		_cave_to = 1.0 if not open_sky and not underwater and eye.y < here().height_at(x, z, eye.y) - 4.0 else 0.0
		if _cave_to > 0.0: _cave_col = _cave_colour(pl, here().cave_at(x, int(eye.y), z))
		_weather_to = Weather.NONE if outer else Weather.at(pl, biome, ox + eye.x, eye.y, oz + eye.z, time, forced)
	indoors.look(self, eye, outer, _cave_to, dt)
	var to: Array = Air.land(biome)
	var step := 1.0 if wish else minf(1.0, dt * 0.5)
	if to[2] == 0.0: to[0] = land[0]; to[1] = land[1]
	elif land[2] < 0.01: land[0] = to[0]; land[1] = to[1]
	for i in 4: land[i] = lerp(land[i], to[i], step)
	cave = lerpf(cave, _cave_to * (1.0 - indoors.home), step if wish else minf(1.0, dt * 1.6))
	cave_col = cave_col.lerp(_cave_col, step)
	if wish: _weather_to = wish if not outer else Weather.NONE
	for k in Weather.NONE: weather[k] = _weather_to[k] if wish else move_toward(weather[k], _weather_to[k], dt * 0.12)
	wet = weather.rain if wish else (minf(1.0, wet + dt * weather.rain * 0.08) if weather.rain > 0.05 else maxf(0.0, wet - dt / 90.0))
	if outer: wet = 0.0

## The air of a cave takes the colour of what grows there. Plain rock has the warm brown of its world.
func _cave_colour(pl: Dictionary, block: int) -> Color:
	var plain := {"earth": "#a06a44", "oruna": "#8a5cc0", "luna": "#5c6ca8", "ashka": "#d0502c", "mirel": "#4c94d8", "aeris": "#8a78c0"}
	var c := Color(plain.get(pl.id, "#a06a44"))
	if block > 0:
		var b := Color(Data.blocks[block].color)
		if b.s > 0.18: c = c.lerp(Color.from_hsv(b.h, clampf(b.s, 0.2, 0.36), 0.66), 0.4)
	return c.srgb_to_linear() * 0.42

## Northern lights near the poles of Earth, everywhere on the frozen moon.
func _aurora(pl: Dictionary, eye: Vector3) -> float:
	if wish.has("aurora"): return wish.aurora
	if pl.id == "mirel": return 1.0
	return smoothstep(0.88, 1.02, absf(Space.lat(pl, oz + eye.z))) if pl.id == "earth" else 0.0

func _light(pl: Dictionary, space: bool, station: bool, sd: Vector3, eye: Vector3, dt: float) -> void:
	var rs := RenderingServer
	var outer := space or station
	var vac := 1.0 if outer else smoothstep(900.0, 5200.0, eye.y)
	var air := 0.0 if outer else 1.0 - vac
	var up := sd.y
	var covered: bool = not outer and pictures.has(pl.id)
	covered = covered and not pl.get("floating", false)
	cloud_mat.set_shader_parameter("weather", pictures[pl.id if covered else "puffs"])
	cloud_mat.set_shader_parameter("here", Vector4(fposmod((ox + eye.x) / float(pl.width), 1.0), (oz + eye.z) / float(pl.depth), 1.0 / pl.width, 1.0 / pl.depth) if covered else Vector4())
	day = 1.0 if outer else smoothstep(-0.12, 0.2, up)
	var m := Air.mood("luna", up) if outer else Air.at(pl, up, eye.y)
	var sunk := 0.0 if outer else Air.sunk(pl, eye.y) # under a sea of clouds
	var sea_of_clouds: bool = not outer and pl.get("floating", false)
	var vis := 1.0 if outer else lerpf(smoothstep(-0.05, 0.14, up), 1.0, vac)
	var moon := vis < 0.02
	var power: float = 1.3 if outer else lerpf(m.light, 1.4, vac)
	var sun_col: Color = m.sun if not outer else Color(1.0, 0.96, 0.9)
	if vac > 0.0 and not outer: sun_col = sun_col.lerp(Color(1.0, 0.95, 0.86), vac)
	if underwater: # the sea is an air of its own: bright above, dark and dense around
		var wc := Color(pl.get("water_color", "#3f76d6")).srgb_to_linear()
		var depth := clampf((Space.SEA - eye.y) / 60.0, 0.0, 1.0)
		var k: float = (0.1 + 0.9 * day) * (1.0 - 0.7 * depth)
		var sea := Color(wc.r * 0.12, wc.g * 0.62 + 0.03, wc.b * 0.62) * k
		m.hor = sea
		m.anti = sea * 0.75
		m.side = sea * 1.25
		m.zen = Color(0.16, 0.6, 0.72) * k
		m.glow = Color(0.4, 0.95, 1.0)
		m.shine = 0.25 * k
	_weather(pl, outer or not scene.is_empty(), eye, dt)
	if scene: for k in weather: weather[k] = 0.0 # always a clear evening
	if not outer and not underwater: Air.tint(m, land, up)
	storms.follow(self, pl, m, eye, outer, dt)
	# clouds overhead take the colour out of the light and the sky, but not for somebody above them
	var under: float = air * (1.0 - smoothstep(300.0, 430.0, eye.y))
	if sea_of_clouds: vis = lerpf(vis, 1.0, sunk) # the clouds glow there, day and night
	var gloom: float = clampf(weather.storm * 0.28 + weather.rain * 0.6 + weather.snow * 0.3 + weather.fog * 0.15, 0.0, 0.85) * under * lerpf(1.0, 0.4, sunk) # it is dark enough below
	var dusty: float = weather.dust * under
	env.tonemap_exposure = EXPOSURE * (1.0 - (0.14 * weather.rain + 0.2 * weather.storm) * under * (1.0 - 0.6 * indoors.home)) # eyes get used to the room
	if gloom > 0.0 or dusty > 0.0:
		var grey: Color = m.shade
		var dull: Color = grey.lerp(Color(1, 1, 1) * grey.get_luminance(), 0.2) * lerpf(0.9, 0.27 - 0.13 * weather.storm, clampf(weather.rain * 1.4, 0.0, 1.0))
		var sand := dust_colour(pl)
		for k in ["zen", "hor", "side", "anti", "white", "under"]: m[k] = (m[k] as Color).lerp(dull, gloom * (0.85 if k == "zen" else 0.7)).lerp(sand, dusty * 0.8)
		power *= 1.0 - 0.75 * gloom - 0.45 * dusty
	if storms.flash > 0.0:
		for k in ["zen", "hor", "side", "anti"]: m[k] = m[k] + Color(0.55, 0.62, 0.8) * storms.flash * under * lerpf(1.0, 0.45, sunk)
	var v3 := func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
	for k in ["zen", "hor", "side", "anti"]: rs.global_shader_parameter_set("g_" + k, v3.call(m[k]))
	rs.global_shader_parameter_set("g_glow", Vector4(m.glow.r, m.glow.g, m.glow.b, m.shine * (1.0 - 0.8 * gloom) * (air if not underwater else 1.0)))
	rs.global_shader_parameter_set("g_sun", sd)
	rs.global_shader_parameter_set("g_under", (1.0 - 0.7 * gloom) * vis if underwater else 0.0)
	var thick: float = m.haze * (1.0 + 7.0 * weather.rain * (1.0 - 0.8 * sunk) + 14.0 * weather.snow + 60.0 * weather.dust + 26.0 * weather.fog + 2.0 * maxf(0.0, weather.ash - 0.45)) / 10000.0
	if sea_of_clouds: thick += 0.16 * smoothstep(0.0, 0.5, sunk) * smoothstep(1.0, 0.5, sunk) # inside the clouds nobody sees far
	if sunk > 0.5: thick = maxf(thick, 2.6 / (near_radius() * 32.0)) # nothing is drawn beyond the last blocks there
	if underwater:
		rs.global_shader_parameter_set("g_haze", Vector4(0.019, 0.0001, 96.0, 1.0))
		rs.global_shader_parameter_set("g_mist", Vector4(0, 0.1, 96.0, 0))
	else:
		rs.global_shader_parameter_set("g_haze", Vector4(thick * air, 1.0 / float(m.haze_top), 96.0, 0.985))
		rs.global_shader_parameter_set("g_mist", Vector4((m.mist * 0.0035 + weather.fog * 0.02) * air, 1.0 / (13.0 + 22.0 * weather.fog), 97.0 if not sea_of_clouds else (92.0 if sunk < 0.5 else 30.0), Indoors.CLEAR * indoors.inside))
	sky_mat.set_shader_parameter("sun", sd)
	mats[3].set_shader_parameter("sun", sd)
	sky_mat.set_shader_parameter("air", 1.0 if underwater else air)
	var starry := 1.0 if outer or not pl.breathable and pl.id == "luna" else maxf(1.0 - smoothstep(-0.2, 0.02, up), vac)
	var hidden := clampf(gloom * 1.7 + dusty * 1.5 + sunk, 0.0, 1.0) # clouds and sand cover stars, moons and planets
	sky_mat.set_shader_parameter("starry", 0.0 if underwater else starry * (1.0 - hidden))
	sky_mat.set_shader_parameter("cirrus", 0.0 if underwater or outer else m.cirrus * air * (1.0 - gloom) if clouds_on else 0.0)
	var lights: float = 0.0 if outer or underwater else _aurora(pl, eye) * (1.0 - smoothstep(-0.18, -0.02, up)) * air * (1.0 - gloom)
	sky_mat.set_shader_parameter("aurora", lights)
	sky_mat.set_shader_parameter("slices", AURORA[Quality.level])
	sky_mat.set_shader_parameter("disc_color", Color(1.0, 0.93, 0.78).lerp(m.sun.linear_to_srgb(), 0.5 * air) * (0.0 if underwater else 1.0 - maxf(maxf(gloom, sunk), dusty * 0.85)))
	sky_mat.set_shader_parameter("stars_basis", to_local.basis.transposed())
	var veil: Color = (m.zen as Color).lerp(m.hor, 0.3) * air
	for id in globes:
		var g: Dictionary = globes[id]
		g.mat.set_shader_parameter("hidden", hidden)
		g.mat.set_shader_parameter("sunlight", Vector3(1.3, 1.25, 1.17) if outer else Vector3(1.45, 1.36, 1.22) * lerpf(1.7, 1.0, day))
		g.mat.set_shader_parameter("veil", Vector3(veil.r, veil.g, veil.b))
		g.mat.set_shader_parameter("veil_k", air if not outer and (pl.breathable or pl.id != "luna") else 0.0)
		if g.shell:
			var own: bool = not outer and pl.id == id
			g.shell.set_shader_parameter("fade", smoothstep(0.55, 0.95, vac) if own else (1.0 - 0.45 * air) * (1.0 - hidden))
			g.shell.set_shader_parameter("amount", 1.0 if clouds_on else 0.0)
		if g.atmo: g.atmo.set_shader_parameter("dim", (1.0 - air * day) * (1.0 - hidden))
	if not outer and pl.get("water_color", "") != sea_now:
		sea_now = pl.get("water_color", "")
		_dim = 0.0
		for i in [2, 3]: mats[i].set_shader_parameter("water_color", Color(sea_now) if sea_now else Color("#2b62ae"))
	# the light itself
	sun.light_color = (Color(0.56, 0.7, 1.0) if moon else sun_col.linear_to_srgb())
	sun.light_energy = 0.42 * (1.0 - gloom) * (1.0 - smoothstep(-0.12, -0.04, up)) if moon else power * vis
	var dir := Vector3(0.35, 0.85, 0.25).normalized() if moon else sd
	if scene and not outer and body >= 0 and Data.planets[body].kind == "station": dir = scene.sun
	var by_rocks := 0.0 # the sun stands over a belt a little, so that the ground one lands on is not in the dark
	if outer:
		dir = StationView.sunlight(sd, to_local.basis.y, Space.dist(Space.POS.meridian, eye_space))
		if active != "" and Space.planet(active).kind == "belt": by_rocks = smoothstep(12000.0, 3000.0, Space.dist(Space.POS[active], eye_space))
		if by_rocks > 0.0:
			dir = (sd + to_local.basis.y * 0.62 * by_rocks).normalized()
			mats[3].set_shader_parameter("sun", dir)
	if absf(dir.y) > 0.999: dir = Vector3(0.05, dir.y, 0).normalized()
	sun.transform.basis = Basis.looking_at(-dir, Vector3.UP)
	sun.shadow_enabled = shadows and (vis > 0.02 or up < -0.06) and body >= 0 and gloom < 0.7 and sunk < 0.5
	if old_gpu: # see screen.gdshaderinc
		var full := sun.light_color.srgb_to_linear() * sun.light_energy
		rs.global_shader_parameter_set("g_screen", Vector4(full.r, full.g, full.b, 1.0 if sun.shadow_enabled else 0.0))
		if sun.shadow_enabled: sun.light_energy *= 0.62 # added on top in screen colours it looks brighter, for everything else that stands in the sun
	var amb: Vector3 = v3.call(m.shade) * lerpf(0.6, 0.62, day) * (1.0 - 0.4 * gloom) + Vector3(0.5, 0.58, 0.75) * storms.flash * under
	if outer: amb = Vector3(0.42, 0.44, 0.5) if station else Vector3(0.035, 0.04, 0.055).lerp(Vector3(0.17, 0.18, 0.24), by_rocks)
	elif vac > 0: amb = amb.lerp(Vector3(0.1, 0.11, 0.14), vac * 0.8)
	if station: # down in the black market no sun comes in
		var dusk := StationView.dusk(eye + Vector3(ox, 0, oz))
		amb = amb.lerp(Vector3(0.50, 0.17, 0.42), dusk)
		sun.light_energy *= 1.0 - 0.9 * dusk
	if underwater: amb = amb * 0.45 + v3.call(m.zen) * 0.75
	soft = amb
	rs.global_shader_parameter_set("g_ambient", amb)
	if sea_now: # water loses its colour in the dark, like everything
		var dim := smoothstep(0.1, -0.16, sd.y) * (1.0 - vac) if sunk < 0.5 else 2.0
		if absf(dim - _dim) > 0.01:
			_dim = dim
			for i in [2, 3]: mats[i].set_shader_parameter("water_color", Color(sea_now).lerp(Color(0.13, 0.2, 0.29), dim * 0.8) if dim < 1.5 else Color("#0e1a30"))
	var deep_sea := Color(sea_now if sea_now else "#000000").srgb_to_linear()
	sky_mat.set_shader_parameter("under", Vector4(deep_sea.r * amb.x, deep_sea.g * amb.y, deep_sea.b * amb.z, 0.0 if outer or underwater or sea_now == "" else 1.0 - vac))
	if sea_of_clouds:
		var low: Color = (m.white as Color).lerp(m.under, 0.35)
		sky_mat.set_shader_parameter("under", Vector4(low.r, low.g, low.b, 1.0 - vac))
	rs.global_shader_parameter_set("g_cave", Vector4(cave_col.r, cave_col.g, cave_col.b, cave))
	rs.global_shader_parameter_set("g_deep", Vector3(0.045, 0.05, 0.075).lerp(v3.call(cave_col) * 0.45 + Vector3(0.25, 0.255, 0.285), cave) + Vector3(0.085, 0.052, 0.022) * indoors.home)
	rs.global_shader_parameter_set("g_white", v3.call(m.white))
	rs.global_shader_parameter_set("g_sun_vis", vis)
	if simple:
		rs.global_shader_parameter_set("g_sun_dir", dir)
		var lit := sun.light_color.srgb_to_linear() * sun.light_energy
		rs.global_shader_parameter_set("g_sun_light", Vector3(lit.r, lit.g, lit.b))
	var soft := indoors.soft(amb)
	env.ambient_light_color = Color(soft.x, soft.y, soft.z).linear_to_srgb()
	env.ambient_light_energy = 1.0
	# the engine's own haze is only for things that don't use air.gdshaderinc: people, animals, ships
	env.fog_enabled = underwater or (not outer and vac < 0.9)
	if env.fog_enabled:
		env.fog_light_color = (m.hor as Color).lerp(cave_col, cave).linear_to_srgb()
		env.fog_sky_affect = 0.0
		env.fog_depth_begin = 0.0 if underwater else Indoors.CLEAR * indoors.inside
		env.fog_depth_end = 90.0 if underwater else lerpf(2.2 / maxf(0.00002, thick), 130.0, cave)
		env.fog_depth_curve = 0.8
		env.fog_density = 1.0 if underwater else air
	# clouds
	var cover: float = 0.0 if outer else float(m.cover)
	var heavy: float = maxf(weather.rain, weather.snow) if cover > 0.0 else 0.0
	cover = lerpf(cover, 1.0, heavy)
	cloud_mat.set_shader_parameter("rainy", heavy)
	var tile := 14.0 * 128.0 # the pattern of the clouds, see air.gdshaderinc
	var base := 300.0
	var tall := 52.0
	if sea_of_clouds:
		base = Air.SEA_LOW + 2.0
		tall = Air.BILLOW - base
		if clouds.material_override != sea_mat: clouds.material_override = sea_mat
	elif clouds.material_override != cloud_mat: clouds.material_override = cloud_mat
	clouds.visible = (clouds_on or sea_of_clouds) and not outer and cover > 0.0 and vac < 0.98 and not underwater
	rs.global_shader_parameter_set("g_cloud", Vector4(fposmod(ox + time * 2.2, tile), fposmod(oz, tile), base, tall))
	rs.global_shader_parameter_set("g_cloud2", Vector4(cover, 0.55 * vis * (1.0 - 0.8 * gloom) * smoothstep(0.02, 0.2, up) if clouds.visible and not sea_of_clouds else 0.0, wet, 0.0 if outer or pl.id == "luna" else maxf(0.3, weather.wind)))
	if clouds.visible:
		var inside: bool = eye.y > base - 14.0 and eye.y < base + tall + 2.0
		var over: bool = eye.y > base + tall
		var cm: ShaderMaterial = clouds.material_override
		cm.set_shader_parameter("inside", int(inside))
		if sea_of_clouds: cm.set_shader_parameter("warm", (m.hor as Color).lerp(m.side, 0.35 * (1.0 - sunk)).linear_to_srgb())
		clouds.position = Vector3(eye.x, base + tall if over else base - 12.0, eye.z)
		clouds.scale = Vector3(1, 1, 1) if inside else Vector3(1, 0, 1) * (11000.0 + 4.0 * maxf(0.0, eye.y - base)) + Vector3(0, 1, 0)
		cm.set_shader_parameter("fade", 1.0 - (smoothstep(0.86, 0.96, vac) if sea_of_clouds else smoothstep(0.55, 0.95, vac)))
		cm.set_shader_parameter("lit", (m.white as Color).linear_to_srgb())
		cm.set_shader_parameter("dark", (m.under as Color).linear_to_srgb())
		cm.set_shader_parameter("steps", CLOUDS[Quality.level][0])
		cm.set_shader_parameter("cell", CLOUDS[Quality.level][1])
	# beams of light: towards the sun between leaves and towers, or down through the sea
	var beam := 0.0
	var ahead := -cam.global_basis.z.dot(sd)
	if underwater: beam = 0.55 * day * (1.0 - 0.8 * gloom)
	elif not outer: beam = float(m.shine) * 0.55 * smoothstep(-0.02, 0.06, up) * smoothstep(0.15, 0.5, ahead) * air * (1.0 - gloom)
	shafts.visible = beam > 0.01 and BEAMS[Quality.level] > 0 and not simple and not old_gpu
	if shafts.visible:
		var size := get_viewport().get_visible_rect().size
		var sm: ShaderMaterial = shafts.material_override
		shafts.position = eye - cam.global_basis.z
		sm.set_shader_parameter("steps", BEAMS[Quality.level])
		sm.set_shader_parameter("under", int(underwater))
		sm.set_shader_parameter("strength", beam)
		sm.set_shader_parameter("at", cam.unproject_position(eye + sd * 1000.0) / size if ahead > 0.05 else Vector2(0.5, 0.5))
		sm.set_shader_parameter("colour", Vector3(0.35, 0.85, 0.95) if underwater else v3.call(m.side.lerp(m.sun, 0.5)))
		sm.set_shader_parameter("home", Vector3(fposmod(ox, 2542.0) + eye.x, eye.y, fposmod(oz, 2542.0) + eye.z))
	motes.follow(self, pl, m, eye, outer)
	gusts.follow(self, pl, m, eye, outer)
	bits.follow()
	flecks.follow()
	var plain_light: Vector3 = amb * 1.1 + v3.call(m.sun) * (power * vis * 0.32)
	plumes.follow(self, pl, eye, outer, plain_light, dt)
	sky_falls.follow(self, pl, eye, sea_of_clouds and sunk < 0.5, plain_light)
	sky_life.follow(self, pl if not outer else {}, dt)
	if not simple: _foam(pl, eye, outer, dt)
	if not outer and pl.get("liquid") != null and eye.y < 400.0: _depth(eye, dt)

## How deep the water is around here, so the shader knows where a look through it would find no floor any more.
var _deep_old := 0.0
var _deep_to := 14.0
var _deep := 0.0
func _depth(eye: Vector3, dt: float) -> void:
	_deep_old -= dt
	if _deep_old <= 0.0:
		_deep_old = 0.7
		var sum := 0.0
		for o: Vector2i in [Vector2i.ZERO, Vector2i(20, 0), Vector2i(-20, 0), Vector2i(0, 20), Vector2i(0, -20)]: sum += here().height(ox + int(eye.x) + o.x, oz + int(eye.z) + o.y)
		_deep_to = clampf(Space.SEA - sum / 5.0, 6.0, 90.0)
	if absf(_deep - _deep_to) < 0.05: return
	_deep = _deep_to if _deep <= 0.0 else lerpf(_deep, _deep_to, 1.0 - exp(-dt * 2.0))
	mats[2].set_shader_parameter("deep", _deep)

## Foam where the sea meets land, piers and boats: a small picture of the coast around the player for the water shader.
func _foam(pl: Dictionary, eye: Vector3, outer: bool, dt: float) -> void:
	var near: bool = not outer and pl.get("liquid") != null and eye.y < 170.0 and bend_t <= 0.0
	_shore_old -= dt
	if near and (_shore_old <= 0.0 or absi(ox + int(eye.x) - _shore_at.x) > 16 or absi(oz + int(eye.z) - _shore_at.y) > 16):
		_shore_old = 3.0
		_shore_at = Vector2i(ox + int(eye.x), oz + int(eye.z))
		var im := Image.create_from_data(SHORE, SHORE, false, Image.FORMAT_R8, here().shore(_shore_at.x - SHORE / 2, _shore_at.y - SHORE / 2, SHORE))
		if _shore: _shore.update(im)
		else: _shore = ImageTexture.create_from_image(im)
		mats[2].set_shader_parameter("shore", _shore)
	mats[2].set_shader_parameter("shore_at", Vector4(_shore_at.x - SHORE / 2 - ox, _shore_at.y - SHORE / 2 - oz, 1.0 / SHORE, float(near)))

func _exit_tree() -> void:
	for id in cores: cores[id].clear_render()
	cores.clear()
