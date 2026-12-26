class_name Avatar
extends Node3D
## A blocky person: six limbs, one 128x128 picture. The colour part uses the familiar 64x64 layout,
## so people can paint skins the way they already know.

const PARTS := { # size in 1/16 blocks (w, h, d), uv corner, joint height, x offset, box offset from joint
	"head": [Vector3(8, 8, 8), Vector2(0, 0), 24.0, 0.0, Vector3(0, 4, 0)],
	"torso": [Vector3(8, 12, 4), Vector2(16, 16), 12.0, 0.0, Vector3(0, 6, 0)],
	"arm_r": [Vector3(4, 12, 4), Vector2(40, 16), 22.0, -6.0, Vector3(0, -4, 0)],
	"arm_l": [Vector3(4, 12, 4), Vector2(32, 48), 22.0, 6.0, Vector3(0, -4, 0)],
	"leg_r": [Vector3(4, 12, 4), Vector2(0, 16), 12.0, -2.0, Vector3(0, -6, 0)],
	"leg_l": [Vector3(4, 12, 4), Vector2(16, 48), 12.0, 2.0, Vector3(0, -6, 0)],
}
const S := 1.8 / 32.0
var limb := {}
var mat: ShaderMaterial
var phase := 0.0
var swing := 0.0
var gear := {}
var hand: Node3D
var hand_id := "-"
static var meshes := {}

func _init() -> void:
	mat = ShaderMaterial.new()
	mat.shader = preload("res://shaders/skin.gdshader")
	for k in PARTS:
		var p: Array = PARTS[k]
		var j := Node3D.new()
		j.position = Vector3(p[3], p[2], 0) * S
		add_child(j)
		var m := MeshInstance3D.new()
		if not meshes.has(k): meshes[k] = box(p[0], p[1])
		m.mesh = meshes[k]
		m.material_override = mat
		m.position = p[4] * S
		j.add_child(m)
		limb[k] = j
	hand = Node3D.new()
	hand.position = Vector3(0, -9.5, -3) * S
	limb.arm_r.add_child(hand)
	set_skin(PackedByteArray())

static func box(d: Vector3, uv: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := d * 0.5 * S
	var w := d.x; var h := d.y; var z := d.z
	# faces: normal, top-left, top-right, bottom-right, bottom-left as seen from outside, uv rect. Front is -Z.
	var f := [
		[Vector3(0, 0, -1), Vector3(e.x, e.y, -e.z), Vector3(-e.x, e.y, -e.z), Vector3(-e.x, -e.y, -e.z), Vector3(e.x, -e.y, -e.z), Rect2(uv.x + z, uv.y + z, w, h)],
		[Vector3(0, 0, 1), Vector3(-e.x, e.y, e.z), Vector3(e.x, e.y, e.z), Vector3(e.x, -e.y, e.z), Vector3(-e.x, -e.y, e.z), Rect2(uv.x + z * 2 + w, uv.y + z, w, h)],
		[Vector3(1, 0, 0), Vector3(e.x, e.y, e.z), Vector3(e.x, e.y, -e.z), Vector3(e.x, -e.y, -e.z), Vector3(e.x, -e.y, e.z), Rect2(uv.x, uv.y + z, z, h)],
		[Vector3(-1, 0, 0), Vector3(-e.x, e.y, -e.z), Vector3(-e.x, e.y, e.z), Vector3(-e.x, -e.y, e.z), Vector3(-e.x, -e.y, -e.z), Rect2(uv.x + z + w, uv.y + z, z, h)],
		[Vector3(0, 1, 0), Vector3(e.x, e.y, e.z), Vector3(-e.x, e.y, e.z), Vector3(-e.x, e.y, -e.z), Vector3(e.x, e.y, -e.z), Rect2(uv.x + z, uv.y, w, z)],
		[Vector3(0, -1, 0), Vector3(e.x, -e.y, -e.z), Vector3(-e.x, -e.y, -e.z), Vector3(-e.x, -e.y, e.z), Vector3(e.x, -e.y, e.z), Rect2(uv.x + z + w, uv.y, w, z)],
	]
	for q in f:
		var r: Rect2 = q[5]
		var uvs := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(q[0])
			st.set_uv(uvs[i] / 64.0)
			st.add_vertex(q[1 + i])
	st.generate_tangents()
	return st.commit()

func set_skin(png: PackedByteArray) -> void:
	var im := Image.new()
	if png.is_empty() or im.load_png_from_buffer(png) != OK or im.get_width() != 128 or im.get_height() != 128: im = SkinArt.paint(SkinArt.random_look(7))
	var t := ImageTexture.create_from_image(im)
	mat.set_shader_parameter("skin", t)
	mat.set_shader_parameter("skin_raw", t)

func set_gear(head: String, body: String, back: String) -> void:
	for k in gear: gear[k].queue_free()
	gear.clear()
	var solid := func(c: Color, rough := 0.5, alpha := 1.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c, alpha)
		m.roughness = rough
		if alpha < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		return m
	if head == "space_helmet":
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 7.4 * S; s.height = 14.4 * S; s.radial_segments = 20; s.rings = 12
		m.mesh = s
		m.material_override = solid.call(Color(0.65, 0.85, 1.0), 0.05, 0.28)
		m.position = Vector3(0, 4, 0) * S
		var ring := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 4.6 * S; t.outer_radius = 6.6 * S
		ring.mesh = t
		ring.material_override = solid.call(Color(0.85, 0.87, 0.9))
		ring.position.y = -4.4 * S
		m.add_child(ring)
		limb.head.add_child(m)
		gear.head = m
	elif head == "straw_hat":
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 7.5 * S; c.bottom_radius = 8 * S; c.height = 1.0 * S
		m.mesh = c
		m.material_override = solid.call(Color(0.86, 0.72, 0.38), 1.0)
		m.position.y = 8.2 * S
		var top := MeshInstance3D.new()
		var c2 := CylinderMesh.new()
		c2.top_radius = 3.6 * S; c2.bottom_radius = 4.6 * S; c2.height = 4 * S
		top.mesh = c2
		top.material_override = m.material_override
		top.position.y = 2 * S
		m.add_child(top)
		limb.head.add_child(m)
		gear.head = m
	if body == "space_suit":
		var i := 0
		for k in ["torso", "arm_r", "arm_l", "leg_r", "leg_l"]:
			var m := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = (PARTS[k][0] + Vector3(0.9, 0.2, 0.9)) * S
			m.mesh = b
			m.material_override = solid.call(Color(0.74, 0.77, 0.82) if i else Color(0.66, 0.69, 0.75), 0.7)
			m.position = PARTS[k][4] * S
			limb[k].add_child(m)
			gear[k] = m
			i += 1
	if back == "oxygen_tank":
		var m := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = 2.4 * S; c.height = 10 * S
		m.mesh = c
		m.material_override = solid.call(Color(0.95, 0.6, 0.2), 0.35)
		m.position = Vector3(0, 6, 4.4) * S
		limb.torso.add_child(m)
		gear.back = m

func hold(id: String) -> void:
	if id == hand_id: return
	hand_id = id
	for c in hand.get_children(): c.queue_free()
	if id != "": hand.add_child(held_mesh(id, 0.26))

static func held_mesh(id: String, size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var it: Dictionary = Data.item(id)
	var mt := StandardMaterial3D.new()
	mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mt.roughness = 0.9
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # tinted to the light around it instead
	mt.albedo_color = Color(0.85, 0.85, 0.85)
	if it.has("block") and Data.blocks[it.block].shape == "cube":
		Tex.blocks()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * size
		m.mesh = b
		var im: Image = Image.create(48, 32, false, Image.FORMAT_RGBA8)
		var bl: Dictionary = Data.blocks[it.block]
		for y in 2: for x in 3: im.blit_rect(Tex.faces[bl.layer_top if y == 1 and x < 2 else bl.layer_side], Rect2i(0, 0, 16, 16), Vector2i(x * 16, y * 16))
		mt.albedo_texture = ImageTexture.create_from_image(im)
		if bl.get("transparent", false): mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	else:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * size * 1.9
		m.mesh = q
		mt.albedo_texture = Tex.icon(id)
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.rotation = Vector3(0, PI * 0.5, 0.0)
		m.position = Vector3(0, 0.1, -0.12)
	m.material_override = mt
	return m

## anim: 0 stand, 1 walk, 2 run, 3 swim, 4 sit
func animate(dt: float, anim: int, pitch: float) -> void:
	var sp: float = [0.0, 8.5, 12.0, 6.0, 0.0][clampi(anim, 0, 4)]
	phase += dt * sp
	swing = maxf(0.0, swing - dt * 4.0)
	var k := minf(1.0, dt * 12.0)
	var a := sin(phase) * (0.65 if anim == 1 else (0.95 if anim == 2 else 0.4)) if sp > 0 else 0.0
	var idle := sin(Time.get_ticks_msec() * 0.0015) * 0.03
	var t := {"leg_r": a, "leg_l": -a, "arm_r": -a + idle, "arm_l": a - idle}
	if anim == 4: t = {"leg_r": 1.45, "leg_l": 1.45, "arm_r": 0.9, "arm_l": 0.9}
	elif hand_id not in ["", "-"]: t.arm_r = t.arm_r * 0.5 + 0.35
	if swing > 0: t.arm_r += sin(swing * PI) * 1.5
	for n in t: limb[n].rotation.x = lerp_angle(limb[n].rotation.x, t[n], k)
	limb.arm_r.rotation.z = -0.04 - absf(idle)
	limb.arm_l.rotation.z = 0.04 + absf(idle)
	limb.head.rotation.x = lerpf(limb.head.rotation.x, clampf(pitch, -1.2, 1.2), k)
