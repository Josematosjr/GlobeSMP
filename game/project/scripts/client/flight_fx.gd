class_name FlightFx
extends Node3D
## What speed looks, feels and sounds like: lines in the air, the warp tunnel, burning air on entry, clouds,
## vapour on the wing tips, and dust under a ship that lifts off or lands. Everything here is a handful of draw calls.

const BOX := Vector3(90, 60, 150)
var p ## the player
var warp := 0.0 ## 0..1
var heat := 0.0 ## 0..1
var rush := 0.0 ## 0..1, speed compared with what is normal here
var _travel := Vector3.ZERO
var _run := 0.0
var _mist := 0.0
var _high := 0.0
var _boosted := 0.0
var _warped := false
var _lines: MeshInstance3D
var _tunnel: MeshInstance3D
var _shell: MeshInstance3D
var _tips: MeshInstance3D
var _screen: ColorRect
var _lamp := SpotLight3D.new() ## headlight of rover and submarine
var _puffs := {} ## ship id -> [node, power]
static var _dust: ArrayMesh

func setup(player) -> void:
	p = player
	_lines = _node(_line_mesh(), "streaks")
	_tunnel = _node(_tube(40.0, 0.4, 560.0, 10, 28), "warp")
	_shell = _node(_cone(), "plasma")
	_tips = _node(_tip_mesh(), "plume")
	_lamp.spot_range = 70.0
	_lamp.spot_angle = 40.0
	_lamp.spot_attenuation = 0.8
	_lamp.light_color = Color(1.0, 0.9, 0.7)
	_lamp.visible = false
	add_child(_lamp)
	_screen = ColorRect.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flight_screen.gdshader")
	_screen.material = m
	_screen.visible = false
	p.c.ui.root.add_child(_screen)
	p.c.ui.root.move_child(_screen, 0)

func _node(m: Mesh, shader: String) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/%s.gdshader" % shader)
	i.material_override = s
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.visible = false
	add_child(i)
	return i

# ------------------------------------------------------------------ shapes
static func _mesh(v: PackedVector3Array, u: PackedVector2Array, x: PackedInt32Array, n := PackedVector3Array(), u2 := PackedVector2Array(), c := PackedColorArray()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = x
	if n.size(): a[Mesh.ARRAY_NORMAL] = n
	if u2.size(): a[Mesh.ARRAY_TEX_UV2] = u2
	if c.size(): a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func _line_mesh() -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedInt32Array(); var c := PackedColorArray()
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 260:
		var at := Vector3(r.randf(), r.randf(), r.randf()) * BOX
		var k := r.randf_range(0.25, 1.0)
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(at)
			u.append(q)
			c.append(Color(k, k, k))
		for q in [0, 1, 2, 0, 2, 3]: x.append(i * 4 + q)
	var m := _mesh(v, u, x, PackedVector3Array(), PackedVector2Array(), c)
	m.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	return m

## Open tube along -Z, seen from inside. It narrows so that the light meets ahead.
static func _tube(r0: float, r1: float, l: float, rows: int, sides: int) -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedInt32Array()
	for j in rows + 1:
		var k := float(j) / rows
		var r := lerpf(r0, r1, pow(k, 1.25))
		for i in sides + 1:
			var a := TAU * i / sides
			v.append(Vector3(cos(a) * r, sin(a) * r, 50.0 - k * l))
			u.append(Vector2(float(i) / sides, k))
	for j in rows: for i in sides:
		var a := j * (sides + 1) + i
		x.append_array([a, a + 1, a + sides + 2, a, a + sides + 2, a + sides + 1])
	var m := _mesh(v, u, x)
	m.custom_aabb = AABB(Vector3.ONE * -600, Vector3.ONE * 1200)
	return m

## Bow wave: a rounded nose that opens to the back. One unit is the size of the ship.
static func _cone() -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedInt32Array(); var n := PackedVector3Array()
	const S := 28
	const R := [[-1.25, 0.03], [-1.2, 0.28], [-1.05, 0.52], [-0.75, 0.78], [-0.2, 0.98], [0.5, 1.08], [1.2, 1.1], [1.9, 1.02]]
	for j in R.size():
		for i in S + 1:
			var a := TAU * i / S
			v.append(Vector3(cos(a) * R[j][1], sin(a) * R[j][1] * 0.72, R[j][0]))
			n.append(Vector3(cos(a), sin(a), -1.6 if j < 3 else -0.2).normalized())
			u.append(Vector2(float(i) / S, float(j) / (R.size() - 1)))
	for j in R.size() - 1: for i in S:
		var a := j * (S + 1) + i
		x.append_array([a, a + 1, a + S + 2, a, a + S + 2, a + S + 1])
	return _mesh(v, u, x, n)

static func _tip_mesh() -> ArrayMesh:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedInt32Array(); var n := PackedVector3Array(); var u2 := PackedVector2Array()
	for s in [-1.0, 1.0]: for l in 2:
		for i in 7:
			var a := TAU * i / 6.0
			v.append(Vector3(s + cos(a) * 0.012, sin(a) * 0.012, 0))
			n.append(Vector3(cos(a), sin(a), 0))
			u.append(Vector2(l, 1.0))
			u2.append(Vector2.ZERO)
		if l == 1:
			var o := v.size() - 14
			for i in 6: x.append_array([o + i, o + i + 1, o + i + 8, o + i, o + i + 8, o + i + 7])
	return _mesh(v, u, x, n, u2)

static func _dust_mesh() -> ArrayMesh:
	if _dust: return _dust
	var v := PackedVector3Array(); var u := PackedVector2Array(); var x := PackedInt32Array(); var n := PackedVector3Array(); var u2 := PackedVector2Array()
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for k in 54:
		var id := Vector2(r.randf(), (k + 0.5) / 54.0)
		var rnd := Vector2(r.randf(), r.randf())
		for f in 6:
			var d := Vector3.ZERO
			d[f / 2] = 1.0 if f % 2 else -1.0
			var a := Vector3.ZERO
			a[(f / 2 + 1) % 3] = 0.5
			var b := Vector3.ZERO
			b[(f / 2 + 2) % 3] = 0.5 * d[f / 2]
			var o := v.size()
			for q in [-a - b, a - b, a + b, -a + b]:
				v.append(d * 0.5 + q)
				n.append(d)
				u.append(id)
				u2.append(rnd)
			x.append_array([o, o + 2, o + 1, o, o + 3, o + 2])
	_dust = _mesh(v, u, x, n, u2)
	_dust.custom_aabb = AABB(Vector3(-20, -1, -20), Vector3(40, 8, 40))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/dust.gdshader")
	_dust.surface_set_material(0, m)
	return _dust

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	_settle(dt)
	var on: bool = p.veh != "" and p.c.state == "play"
	if not on:
		if warp + heat + rush > 0 or _lines.visible: _off()
		return
	var v: Vector3 = p.vel
	var sp := v.length()
	var dir := v / sp if sp > 1 else Basis(p.q) * Vector3.FORWARD
	var info: Dictionary = p.veh_info()
	var ship: bool = info.get("kind", "") == "ship"
	var space: bool = p.view.body < 0
	var hi := float(info.get("speed_high", 1500))
	var pl: Dictionary = p.planet()
	var station: bool = not space and Space.flat(pl)
	var alt: float = p.l.y - Space.SEA
	# ---- how strong everything is
	var w := smoothstep(hi * 1.5, hi * 9.0, sp) if space else 0.0
	warp = lerpf(warp, w, 1.0 - exp(-2.2 * dt))
	var air := 0.0 if space or station else clampf(float(pl.get("breathable", false)) + 0.35 * float(pl.kind == "planet"), 0.0, 1.0)
	var burn := Flight.drag(alt) * smoothstep(260.0, 640.0, sp) * air * (1.0 if v.y < -40 else 0.4) if ship and air > 0 else 0.0
	heat = lerpf(heat, burn, 1.0 - exp(-2.6 * dt))
	rush = lerpf(rush, smoothstep(30.0, 170.0, sp) if not space else smoothstep(20.0, 300.0, sp), 1.0 - exp(-4 * dt))
	# ---- moments
	if ship and p.pilot:
		if _boosted < 0.3 and p.flight.boost >= 0.3:
			p.c.sfx.play("boom", -7, 1.35)
			p.shake = maxf(p.shake, 0.14)
		_boosted = p.flight.boost
	if warp > 0.35 and not _warped:
		p.c.sfx.play("boom", -3, 0.8)
		p.shake = maxf(p.shake, 0.3)
		_mist = maxf(_mist, 0.35)
	if (warp > 0.35) != _warped and _warped: # falls out of the tunnel
		p.c.sfx.play("boom", -4, 1.6)
		p.shake = maxf(p.shake, 0.25)
	_warped = warp > 0.35 if not _warped else warp > 0.12
	if air > 0 and _high != 0.0 and (_high - 340.0) * (p.l.y - 340.0) < 0 and sp > 25 and pl.breathable: _mist = maxf(_mist, 0.62) # through the clouds
	_high = p.l.y if not space else 0.0
	_mist = move_toward(_mist, 0.0, dt * 1.7)
	p.shake = maxf(p.shake, heat * 0.13 + warp * 0.035 + (p.flight.boost * 0.02 if ship else 0.0))
	# ---- lines
	var show := rush * (0.32 if not space else 0.6)
	var seen: float = minf(sp, 260.0)
	_travel += dir * seen * dt
	_travel = Vector3(fposmod(_travel.x, BOX.x), fposmod(_travel.y, BOX.y), fposmod(_travel.z, BOX.z))
	_lines.visible = show > 0.02 and not p.view.underwater and warp < 0.95
	if _lines.visible:
		var m: ShaderMaterial = _lines.material_override
		m.set_shader_parameter("travel", _travel)
		m.set_shader_parameter("dir", dir)
		m.set_shader_parameter("len", clampf(seen * 0.03, 0.1, 6.5) * (1.0 + warp * 3.0))
		m.set_shader_parameter("strength", show * (1.0 - warp) * (1.0 + maxf(0.0, p.felt) * 0.7))
		m.set_shader_parameter("tint", Vector3(0.75, 0.88, 1.0).lerp(Vector3(1.0, 0.55, 0.2), heat) if not space else Vector3(0.6, 0.78, 1.0))
	_run += dt * (0.8 + warp * 1.6)
	if _run > 4000.0: _run = 0.0
	# ---- warp tunnel
	_tunnel.visible = warp > 0.02
	if _tunnel.visible:
		_tunnel.transform = Transform3D(_facing(dir), p.l)
		_tunnel.material_override.set_shader_parameter("power", warp * 0.95)
		_tunnel.material_override.set_shader_parameter("run", _run)
	# ---- burning air
	_shell.visible = heat > 0.02
	var s: Dictionary = Ships.spec(p.c.ents.ships[p.veh].item) if p.c.ents.ships.has(p.veh) else Ships.SPEC.ship_wren
	if _shell.visible:
		_shell.transform = Transform3D(_facing(dir) * Basis.from_scale(Vector3(s.half * 1.12, s.half * 1.0, s.long)), p.l + Basis(p.q).y * s.high * 0.45)
		_shell.material_override.set_shader_parameter("power", heat * 1.25)
		_shell.material_override.set_shader_parameter("run", _run)
	# ---- vapour on the wing tips
	var bend := clampf(absf(p.flight.rates.y) * 1.1 + absf(p.flight.rates.x) - 0.25, 0.0, 1.0) * smoothstep(50.0, 110.0, sp) * air if ship else 0.0
	_tips.visible = bend > 0.03 and p.third > 0 and alt < 2500
	if _tips.visible:
		_tips.transform = Transform3D(Basis(p.q) * Basis.from_scale(Vector3(s.half * 0.95, s.half * 0.95, 1.0)), p.l + Basis(p.q) * Vector3(0, s.high * 0.4, s.long * 0.45))
		_tips.set_instance_shader_parameter("size", 16.0 + sp * 0.12)
		_tips.set_instance_shader_parameter("power", bend * 0.55)
	# ---- headlight, in the dark and under water
	_lamp.visible = not ship and (p.view.underwater or p.view.day < 0.55)
	if _lamp.visible:
		_lamp.transform = Transform3D(Basis(p.q) * Basis(Vector3.RIGHT, -0.1), p.l + Basis(p.q) * Vector3(0, s.high * 0.4, -s.long - 0.2))
		_lamp.light_energy = 5.0
	# ---- the whole picture
	_screen.visible = heat + _mist + warp > 0.02
	if _screen.visible:
		var m: ShaderMaterial = _screen.material
		m.set_shader_parameter("heat", heat)
		m.set_shader_parameter("mist", _mist)
		m.set_shader_parameter("rush", warp)
	if ship: dust(p.veh, p.view.body, p.pos(), p.flight.up if p.flight.mode != Flight.GROUND or p.flight.up > 0.1 else 0.0, dt)

static func _facing(d: Vector3) -> Basis: return Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT)

func _off() -> void:
	warp = 0.0
	heat = 0.0
	rush = 0.0
	_mist = 0.0
	_high = 0.0
	for n in [_lines, _tunnel, _shell, _tips, _screen, _lamp]: n.visible = false

## Dust under the lifters of any ship close to the ground. up is how hard they push.
func dust(id: String, b: int, at: Array, up: float, dt: float) -> void:
	var k := 0.0
	var y := 0.0
	if b >= 0 and b == p.view.body and up > 0.05 and at[1] < 260:
		var l: Vector3 = p.view.loc(at)
		if l.distance_to(p.view.cam.position) < 220:
			y = p.surface(l + Vector3(0, 0.3, 0))
			k = up * (1.0 - smoothstep(3.0, 17.0, l.y - y))
	if k <= 0.02 and not _puffs.has(id): return
	if not _puffs.has(id):
		var n := MeshInstance3D.new()
		n.mesh = _dust_mesh()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_puffs[id] = [n, 0.0, at.duplicate(), b, Vector2i(-9, -9)]
		n.set_instance_shader_parameter("wide", Ships.radius(p.c.ents.ships.get(id, {}).get("item", "ship_wren")))
	var q: Array = _puffs[id]
	if k > 0.02: q[2] = [at[0], y, at[2]]
	q[1] = move_toward(q[1], k, dt * 1.6)
	if k > 0.02 and Vector2i(int(at[0]), int(at[2])) / 6 != q[4]: # the colour of what it blows up
		q[4] = Vector2i(int(at[0]), int(at[2])) / 6
		var w: GlobeWorld = p.world()
		var x := int(floor(at[0]))
		var z := int(floor(at[2]))
		var bl: Dictionary = Data.blocks[maxi(0, w.get_block(x, int(y - 0.5), z))]
		var col := Color(bl.get("color", "#a59c8a")).lerp(Color(0.72, 0.68, 0.6), 0.45)
		if Data.watery(w.get_block(x, int(y - 0.5), z)) or Data.watery(w.get_block(x, int(y - 1.4), z)): col = Color(0.85, 0.93, 1.0)
		q[0].set_instance_shader_parameter("tint", col)

func _settle(dt: float) -> void:
	for id in _puffs.keys():
		var q: Array = _puffs[id]
		q[1] = maxf(0.0, q[1] - dt * 0.35)
		if q[1] <= 0.01 or q[3] != p.view.body:
			q[0].queue_free()
			_puffs.erase(id)
			continue
		q[0].position = p.view.loc(q[2])
		q[0].set_instance_shader_parameter("power", q[1])

# ------------------------------------------------------------------ sound
## Engine and wind loops. Also used on foot, where the wind is only falling.
func sound(_dt: float, on: bool) -> void:
	var s: Sfx = p.c.sfx
	var e := 0.0
	var pitch := 0.8
	var w := 0.0
	var wp := 1.0
	if on and p.veh != "":
		if p.veh_info().get("kind", "") == "ship":
			var f: Flight = p.flight
			e = 0.03 + f.push * 0.11 + f.up * 0.09 + f.boost * 0.1 + warp * 0.08
			pitch = 0.55 + rush * 0.35 + f.boost * 0.35 + maxf(0.0, p.felt) * 0.2 + warp * 0.5
			if p.view.body >= 0: w = rush * 0.16 + heat * 0.75
			wp = 0.8 + rush * 0.5 - heat * 0.45
		else:
			var k := clampf(absf(p.speed) / 14.0, 0, 1)
			e = 0.04 + k * 0.1
			pitch = 0.5 + k * 0.6
			if p.veh_info().get("kind", "") == "boat": # lower, and the water along the hull
				pitch = 0.42 + clampf(absf(p.speed) / 32.0, 0.0, 1.0) * 0.5
				w = k * 0.22
				wp = 0.7
	elif on and p.view.body >= 0: w = clampf(p.vel.length() / 45.0, 0, 1) * 0.3
	s.engine.volume_db = linear_to_db(maxf(0.0001, e)) if e > 0 else -80.0
	s.engine.pitch_scale = pitch
	s.wind.volume_db = linear_to_db(maxf(0.0001, w))
	s.wind.pitch_scale = wp
