class_name StationView
extends Node3D
## Everything of the station that is not blocks: the simple shape seen from open space, and furniture,
## banners, signs, force fields and the hologram globe near the player. Children use station coordinates.

const INSIDE := 130.0 ## furniture is hidden beyond this
const FAR_LOD := 3000.0
static var shared_mats: Array = [] ## solid, cutout, water, lod for the station's blocks
static var lit: Array = [] ## materials that need to know where the frame's zero point is

var far_near := MeshInstance3D.new()
var far_far := MeshInstance3D.new()
var inside: Node3D
var life: StationLife ## everything that moves
var globe: MeshInstance3D
var far_mats: Array = []
var boards: Array = [] ## departure boards
var cellar: Node3D ## the black market's furniture
var upstairs: Array = [] ## and everybody else's: from one nobody sees the other, except on the stair
var board_t := 0.0
var holo_map: Texture2D

## Block materials with the station's own light.
static func materials(base: Array) -> Array:
	if not shared_mats.is_empty(): return shared_mats
	for n in ["solid", "cutout"]: shared_mats.append(_mat("station_" + n, {"tex": Tex.blocks()}))
	shared_mats.append_array(base.slice(2))
	return shared_mats

## Graphics settings for those materials.
static func apply(simple: bool, low: bool) -> void:
	for i in mini(2, shared_mats.size()):
		shared_mats[i].shader = View.ground_shader("station_" + ["solid", "cutout"][i], simple)
		shared_mats[i].set_shader_parameter("tex", Tex.blocks(low))

## Its blocks stand in the open air of a planet instead of space, see View.scene.
static var _open := Vector3.ZERO
static func open_air(light: Vector3) -> void:
	if _open.is_equal_approx(light): return
	_open = light
	for m in lit: m.set_shader_parameter("open_air", light)

static func _mat(shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in params: m.set_shader_parameter(k, params[k])
	lit.append(m)
	return m

func _init() -> void:
	var raw := Station.unpack("station_far.map")
	var at := _far(raw, 0, far_near)
	_far(raw, at, far_far)
	far_far.visible = false
	add_child(Rocks.new())

## One version of the shape: counts, positions, picture coordinates, triangles, picture.
func _far(raw: PackedByteArray, at: int, node: MeshInstance3D) -> int:
	var n := raw.decode_u32(at); var ni := raw.decode_u32(at + 4)
	var w := raw.decode_u32(at + 8); var h := raw.decode_u32(at + 12)
	at += 16
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array(); at += n * 12
	arr[Mesh.ARRAY_TEX_UV] = raw.slice(at, at + n * 8).to_vector2_array(); at += n * 8
	var ix := raw.slice(at, at + ni * 4).to_int32_array(); at += ni * 4
	arr[Mesh.ARRAY_INDEX] = ix
	var nor := PackedVector3Array()
	nor.resize(n)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in range(0, n, 4):
		var d := (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).normalized()
		for k in 4: nor[i + k] = d
	arr[Mesh.ARRAY_NORMAL] = nor
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var im := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw.slice(at, at + w * h * 4))
	im.generate_mipmaps()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/station_far.gdshader")
	mat.set_shader_parameter("paint", ImageTexture.create_from_image(im))
	far_mats.append(mat)
	node.mesh = m
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return at + w * h * 4

# ------------------------------------------------------------------ every frame
## Places everything for this frame. rel: from the eye to the station's middle, in the frame's axes.
func follow(v: View, here: bool, rel: Vector3, dt: float) -> void:
	var d := rel.length()
	visible = here or d < 60000.0
	if not visible: return
	if here:
		transform = Transform3D(Basis(), Vector3(-v.ox, 0, -v.oz))
		for m in lit: m.set_shader_parameter("origin", Vector3(v.ox, 0, v.oz))
		if inside == null: _furnish(v)
	else: transform = Transform3D(v.to_local.basis, v.anchor + rel) * Transform3D(Basis(), Vector3(-256, -100, -256))
	far_far.visible = d >= FAR_LOD
	far_near.visible = not far_far.visible and not (here and v.near_r > Vector2(rel.x, rel.z).length() + 262.0) # all of it is there for real
	# exactly the columns of blocks that are drawn for real
	far_mats[0].set_shader_parameter("near", Vector3(floorf((v.anchor.x + v.ox) / 32.0), floorf((v.anchor.z + v.oz) / 32.0), v.near_gap - 0.5 if here else -1.0))
	if inside:
		inside.visible = here
		if here:
			globe.rotate_y(dt * 0.12)
			life.step(v, dt)
			var eye := v.cam.position + Vector3(v.ox, 0, v.oz)
			var way: Array = Station.data().black.way_in
			var deep := dusk(eye)
			cellar.visible = deep > 0.0 or eye.distance_to(Vector3(way[0], way[1], way[2])) < 26.0
			for i in upstairs: i.visible = deep < 1.0
			if holo_map == null:
				var im := v.want_map("earth")
				globe.visible = im != null
				if im:
					holo_map = ImageTexture.create_from_image(im)
					globe.material_override.set_shader_parameter("map", holo_map)
			board_t -= dt
			if board_t < 0.0:
				board_t = 5.0
				for b in boards: b.text = departures()

## 0 in the station, 1 down in the black market. p: station coordinates.
static func dusk(p: Vector3) -> float:
	var h: Array = Station.data().black.hall
	if p.x < h[0] or p.x > h[3] or p.z < h[2] or p.z > h[5] or p.y < h[1]: return 0.0
	return smoothstep(105.0, 99.0, p.y)

## Sunlight comes in a little from above near the station, so decks and rings catch it.
static func sunlight(dir: Vector3, up: Vector3, d: float) -> Vector3:
	return (dir + up * 0.42 * smoothstep(9000.0, 2500.0, d)).normalized()

# ------------------------------------------------------------------ furniture
func _furnish(v: View) -> void:
	inside = Node3D.new()
	add_child(inside)
	var info := Station.data()
	var raw := Station.unpack("station_decor.map")
	var mat := _mat("station_decor")
	var at := 0
	for p in info.parts:
		var n := int(p[1]); var ni := int(p[2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = raw.slice(at, at + n * 12).to_vector3_array(); at += n * 12
		var col := PackedColorArray()
		col.resize(n)
		for i in n: col[i] = Color8(raw[at + i * 4], raw[at + i * 4 + 1], raw[at + i * 4 + 2], raw[at + i * 4 + 3])
		arr[Mesh.ARRAY_COLOR] = col; at += n * 4
		arr[Mesh.ARRAY_CUSTOM0] = raw.slice(at, at + n * 4); at += n * 4
		arr[Mesh.ARRAY_INDEX] = raw.slice(at, at + ni * 4).to_int32_array(); at += ni * 4
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var i := _put(m, mat, 0.0 if p[0] == "out" else INSIDE)
		if p[0] == "black": cellar = i
		elif p[0] != "out": upstairs.append(i)
	_banners(info.banners)
	_fields(info.fields)
	for s in info.signs: _sign(s)
	var h: Array = info.hologram
	var sp := SphereMesh.new()
	sp.radius = h[3]; sp.height = h[3] * 2.0; sp.radial_segments = 40; sp.rings = 20
	globe = _put(sp, _mat("station_holo"), INSIDE)
	globe.position = Vector3(h[0], h[1], h[2])
	life = StationLife.new()
	inside.add_child(life)

func _put(m: Mesh, mat: Material, reach: float) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.visibility_range_end = reach
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inside.add_child(i)
	return i

func _many(mesh: Mesh, mat: Material, list: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i][0])
		mm.set_instance_custom_data(i, list[i][1])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inside.add_child(n)

func _banners(list: Array) -> void:
	var q := QuadMesh.new()
	q.subdivide_depth = 5
	q.center_offset = Vector3(0, -0.5, 0)
	var out := []
	for b in list: out.append([Transform3D(Basis(Vector3.UP, b[3]) * Basis.from_scale(Vector3(b[4], b[5], 1)), Vector3(b[0], b[1], b[2]) + Vector3(sin(b[3]), 0, cos(b[3])) * 0.2), Color(b[6], b[7], 0, 0)])
	_many(q, _mat("station_banner", {"cloth": ImageTexture.create_from_image(cloth())}), out)

func _fields(list: Array) -> void:
	var out := []
	for f in list: out.append([Transform3D(Basis(Vector3.UP, f[3]) * Basis.from_scale(Vector3(f[4], f[5], 1)), Vector3(f[0], f[1], f[2])), Color(f[6], f[4], f[5], 0)])
	_many(QuadMesh.new(), _mat("station_field"), out)

func _sign(s: Dictionary) -> void:
	var l := Label3D.new()
	var board: bool = s.t == "@departures"
	l.text = departures() if board else String(s.t)
	l.font_size = 64
	l.pixel_size = float(s.size) / 64.0 * 0.0145
	l.modulate = Color(s.c)
	l.outline_size = 0
	l.shaded = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.position = Vector3(s.p[0], s.p[1], s.p[2])
	l.rotation.y = s.yaw
	l.visibility_range_end = clampf(float(s.size) * 1.1, 34.0, 90.0)
	if board: boards.append(l)
	inside.add_child(l)

## The places one can fly to, as on the boards of the transit hall.
static func departures() -> String:
	var out := "DEPARTURES\n"
	for p in Data.planets:
		if p.kind != "station": out += "%s\n" % String(p.name).to_upper()
	return out.strip_edges()

## Navy cloth with a gold edge and the ringed planet, ending in two tails.
static func cloth() -> Image:
	var im := Image.create(48, 128, false, Image.FORMAT_RGBA8)
	var navy := Color("1D2463")
	var gold := Color("E3B04B")
	for y in 128:
		for x in 48:
			var u := absf(x - 23.5)
			var end := 127.0 - (23.5 - u) * 0.62 # tails at the sides
			var c := navy.lightened(0.05 * float((x + y) % 2) + 0.05 * Tex.h(x / 3, y / 5, 4))
			var e := minf(23.5 - u, minf(y, end - y))
			if e >= 2.0 and e < 4.0: c = gold.darkened(0.12 * Tex.h(x, y, 2))
			var p := Vector2(x - 23.5, y - 46.0)
			var q := p.rotated(-0.42)
			var ring := Vector2(q.x / 17.5, q.y / 5.2).length()
			var ball := p.length()
			if ring > 0.8 and ring < 1.08 and (ball > 9.5 or q.y > 0.0): c = gold
			elif ball < 9.0: c = gold if not (q.y > 0.0 and ring < 1.25 and ring >= 1.08) else navy
			for s in [Vector2(23.5, 20), Vector2(12, 76), Vector2(35, 76), Vector2(23.5, 88)]:
				var k := absf(x - s.x) * absf(y - s.y)
				if maxf(absf(x - s.x), absf(y - s.y)) < 4.5 and k < 1.6: c = gold.lightened(0.25)
			c.a = 0.0 if y > end else 1.0
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return im
