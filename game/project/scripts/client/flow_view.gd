class_name FlowView
extends MultiMeshInstance3D
## Shows where water is going: short foam streaks on the surface and bubbles below, drifting with the current.

const N := 56
const R := 18.0
var c
var bits := [] ## [position in blocks as [x, y, z], velocity, age, life]
var turn := 0

func setup(client) -> void:
	c = client
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var q := BoxMesh.new()
	q.size = Vector3.ONE
	multimesh.mesh = q
	multimesh.instance_count = N
	multimesh.visible_instance_count = 0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 60
	for i in N: bits.append([[0.0, -99.0, 0.0], Vector3.ZERO, 9.0, 0.0])

func step(dt: float) -> void:
	var p: Player = c.player
	var pl := p.planet()
	visible = not pl.is_empty() and pl.get("liquid") != null and pl.kind != "station" and p.l.y < Space.SEA + 24 and p.l.y > 40
	if not visible: return
	var w := p.world()
	var me := p.pos()
	var under: bool = c.view.underwater
	# a few new ones each frame, where the water really moves
	for k in 3:
		turn = (turn + 1) % N
		var b: Array = bits[turn]
		if b[2] < b[3]: continue
		var a := randf() * TAU
		var r := sqrt(randf()) * R
		var y: float = Space.SEA
		if under: y = clampf(me[1] + randf_range(-3, 5), 2, Space.SEA - 1)
		var at := [me[0] + cos(a) * r, y, me[2] + sin(a) * r]
		var bx := int(floor(at[0]))
		var bz := int(floor(at[2]))
		if not under:
			# the surface: natural sea level, or water a player let run
			var top := int(clampf(me[1] + 3, 2, 250))
			while top > me[1] - 8 and not Data.watery(w.get_block(bx, top, bz)): top -= 1
			if not Data.watery(w.get_block(bx, top, bz)): top = int(Space.SEA)
			if w.get_block(bx, top + 1, bz) != 0 or not Data.watery(w.get_block(bx, top, bz)): continue
			at[1] = top + 0.9
		var v := w.current(bx, int(floor(at[1])), bz)
		if v.length() < 0.45: continue
		b[0] = at
		b[1] = v
		b[2] = 0.0
		b[3] = randf_range(1.4, 3.0)
	var n := 0
	var light: float = clampf(0.3 + c.view.day * 0.7, 0, 1)
	for b in bits:
		b[2] += dt
		if b[2] >= b[3]: continue
		for i in 3: b[0][i] += b[1][i] * dt
		var sp: float = b[1].length()
		var k := sin(PI * b[2] / b[3])
		var dir: Vector3 = b[1] / maxf(sp, 0.01)
		var basis_ := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT)
		var size := Vector3(0.07, 0.07, 0.07) if under else Vector3(0.07, 0.02, 0.25 + sp * 0.35)
		multimesh.set_instance_transform(n, Transform3D(basis_.scaled_local(size), c.view.loc(b[0])))
		multimesh.set_instance_color(n, Color(Color(0.85, 0.95, 1.0) * light, k * clampf(sp * 0.45, 0.2, 0.75)))
		n += 1
	multimesh.visible_instance_count = n
