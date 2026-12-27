class_name ShotsView
extends Node3D
## Draws everything that flies and bursts. The server sends one message when a shot starts and one when it ends; the
## way between is worked out with Arms.at(), like there. Bolts, balls and speed lines are one draw for all of them,
## smoke clouds another. The player's own shot is shown at once and taken over by the server's message with the same
## number. Nothing flies: nothing runs.

const SEEN := [24, 60, 120, 200] ## shots drawn, per graphics level
const PUFFS := [18, 26, 34, 40] ## pieces of one cloud
const CLOUDS := 6 ## clouds drawn at a time

var c ## the client
var view: View
var air := {} ## number -> shot. Own shots that the server has not answered yet have negative numbers.
var smoke: Array = [] ## [{"b", "pos", "r", "born", "until"}]
var bolts := MultiMeshInstance3D.new()
var fog := MultiMeshInstance3D.new()
var lamp := OmniLight3D.new() ## one light for whatever flashed last
var way := MeshInstance3D.new() ## where a throw will go

func setup(client) -> void:
	c = client
	view = c.view
	var far := AABB(Vector3.ONE * -9999.0, Vector3.ONE * 19999.0)
	var box := BoxMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bolt.gdshader")
	box.material = mat
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 9
	ball.rings = 5
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/fog_bomb.gdshader")
	ball.material = fm
	for q in [[bolts, box, SEEN[-1] * 2], [fog, ball, PUFFS[-1] * CLOUDS]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = q[1]
		mm.instance_count = q[2]
		mm.visible_instance_count = 0
		q[0].multimesh = mm
		q[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q[0].custom_aabb = far
		q[0].visible = false
		add_child(q[0])
	lamp.light_energy = 0.0
	lamp.visible = false
	lamp.omni_range = 9.0
	add_child(lamp)
	way.mesh = ImmediateMesh.new()
	way.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.vertex_color_use_as_albedo = true
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	way.material_override = wm
	way.visible = false
	add_child(way)

func clear() -> void:
	for id in air.keys(): _drop(id)
	smoke.clear()

# ------------------------------------------------------------------ news
## [number, kind, body, from, speed, whose peer, their count, drift]
func shot(d: Array) -> void:
	if d[5] == c.me and air.has(-d[6]): # the own one, already on its way
		var q: Dictionary = air[-d[6]]
		air.erase(-d[6])
		air[d[0]] = q
		return
	var k := Arms.shot(d[1])
	if k.is_empty(): return
	var at := _place(d[2], d[3])
	var off := Vector3.ZERO
	var who: Dictionary = c.ents.people.get(d[5], {})
	if who and who.node.visible and k.look == "bolt": # it leaves the weapon in their hands
		off = who.node.muzzle() - at
		if off.length() > 3.0: off = Vector3.ZERO
		c.ents.pops.star(at + off, 0.16, Color(k.color), 3)
		_flash(at + off, Color(k.color), 1.4)
	_add(d[0], d[1], k, d[2], d[3], d[4], off, d[7] if d.size() > 7 else Vector3.ZERO)
	if d[5] != c.me: sound(at, _voice(d[1]), 0.0)

## Shows a shot of this player before the server knows of it. n is the count that goes with it to the server.
## muzzle: where it seems to come from, away from "from". drift: the speed of the ship it is shot from.
func own_shot(what: String, b: int, from: Array, v: Vector3, n: int, muzzle := Vector3.ZERO, drift := Vector3.ZERO) -> void:
	var k := Arms.shot(what)
	if k.is_empty(): return
	_add(-n, what, k, b, from, v, muzzle, drift)

func _add(id: int, what: String, k: Dictionary, b: int, from: Array, v: Vector3, off: Vector3, drift: Vector3) -> void:
	if air.size() >= SEEN[Quality.level]: return
	var q := {"what": what, "k": k, "b": b, "from": from, "v": v, "g": Arms.pull(k, b), "t": 0.0, "age": 0.0, "off": off, "drift": drift, "stop": INF, "held": false, "col": Color(k.get("color", "#ffffff")), "node": null, "last": Vector3.INF}
	if k.look in ["item", "arrow"]:
		var item: String = what if Data.items.has(what) else k.get("item", "arrow")
		q.node = Node3D.new()
		var m := Avatar.held_mesh(item, 0.26)
		m.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) if not k.has("spin") else Basis(), Vector3.ZERO).scaled_local(Vector3.ONE * (1.15 * float(k.get("size", 1.0)) if k.look == "arrow" else 1.0))
		q.node.add_child(m)
		add_child(q.node)
	air[id] = q
	_look_ahead(q)

## Something that flies straight ends at the first wall, so it never shows behind one.
func _look_ahead(q: Dictionary) -> void:
	q.stop = INF
	if q.g != 0.0 or q.b < 0 or q.b != view.body: return
	var far: float = q.v.length()
	var hit := Arms.wall(view.here(), view.ox, view.oz, view.loc(q.from), q.v / far, minf(far * float(q.k.life), 200.0))
	if hit: q.stop = hit.dist / far

## [number, where, speed]: it jumped off something, or a shield threw it back
func turn(d: Array) -> void:
	var q: Dictionary = air.get(d[0], {})
	if q.is_empty(): return
	var was := _at(q)
	q.from = d[1]
	q.v = d[2]
	q.t = 0.0
	q.held = false
	if (d[2] as Vector3).length() < 0.01: q.g = 0.0
	q.off = was - _place(q.b, d[1])
	if q.off.length() > 4.0: q.off = Vector3.ZERO
	_look_ahead(q)

## [number, where, how, away from what it met]. how: 0 it was over, 1 a block, 2 somebody, 3 somebody's shield
func ended(d: Array) -> void:
	var q: Dictionary = air.get(d[0], {})
	if q.is_empty(): return
	_drop(d[0])
	if d[2] == 0: return
	var at := _place(q.b, d[1]) + (d[3] as Vector3) * 0.08
	var near := at.distance_to(view.cam.position)
	if near > 90.0 or q.k.has("burst") or q.b < 0: return
	var pops: Pops = c.ents.pops
	match d[2]:
		1:
			if q.k.look in ["bolt", "ball"]:
				pops.star(at, 0.24 * float(q.k.get("size", 1.0)), q.col, 5)
				_flash(at, q.col, 1.2)
			else: pops.dust(at, Color("#d9cdb8"), 3, 0.11)
			sound(at, "stone" if q.k.look != "bolt" else "pop", -4.0, 0.8 if q.k.look == "bolt" else 1.2)
		2: pops.star(at, 0.34, q.col.lerp(Color.WHITE, 0.3) if q.k.get("glow", 0) else Color("#ffe25a"), 6)
		3: pops.star(at, 0.3, Color("#8fe8ff"), 5)

func _drop(id: int) -> void:
	if air[id].node: air[id].node.queue_free()
	air.erase(id)

# ------------------------------------------------------------------ bursts and smoke
## [body, where, how far, what, seconds]
func boom(d: Array) -> void:
	var at := _place(d[0], d[1])
	var near := at.distance_to(view.cam.position)
	var r: float = d[2]
	if d[3] == "smoke":
		smoke.append({"b": d[0], "pos": d[1], "r": r, "born": c.now, "until": c.now + float(d[4])})
		if smoke.size() > CLOUDS: smoke.pop_front()
		return sound(at, "splash", -4.0, 0.6)
	blast(at, r, {"fire": Color("#ff8a2a"), "plasma": Color("#ffc23d"), "pulse": Color("#9a7bff")}.get(d[3], Color("#ff8a2a")), d[3] == "fire")
	sound(at, "boom" if d[3] == "fire" else "zap", 4.0 if d[3] == "fire" else 0.0, 1.3 if d[3] == "fire" else 0.45)
	c.player.shake = maxf(c.player.shake, 0.35 * clampf(1.0 - near / (r * 5.0), 0.0, 1.0))

## A cartoon burst: a white star, a ring, flames that turn to soot, sparks.
func blast(at: Vector3, r: float, col: Color, soot := true) -> void:
	var p: Pops = c.ents.pops
	p._add(at, Vector3.ZERO, 0.24, r * 0.95, Color.WHITE, Pops.STAR, 1.0, randf(), 2.0)
	p._add(at, Vector3.ZERO, 0.34, r * 1.5, col.lightened(0.35), Pops.RING, 0.9)
	var n: int = [12, 18, 27, 33][Quality.level]
	for i in n:
		var a := TAU * i / n + randf() * 0.3
		var out := Vector3(cos(a), randf_range(-0.1, 0.9), sin(a))
		var kind := i % 3
		if kind == 0 and soot: p._add(at + out * r * 0.2, out * r * randf_range(0.9, 1.7) + Vector3(0, r * 0.4, 0), randf_range(0.7, 1.1), r * randf_range(0.18, 0.3), Color("#5b5560").lightened(randf() * 0.2), Pops.PUFF, 0.0, 0.0, 0.0, -r * 0.4)
		elif kind == 1: p._add(at + out * r * 0.1, out * r * randf_range(1.5, 2.8), randf_range(0.35, 0.6), r * randf_range(0.24, 0.4), col.lerp(Color("#ffd23a"), randf() * 0.5), Pops.PUFF, 0.3)
		else: p._add(at, out * r * randf_range(3.5, 5.0), randf_range(0.4, 0.6), r * 0.1, Color("#fff3c4"), Pops.SQUARE, 1.0, a, 8.0, 14.0)
	_flash(at, col, 5.0)

func _flash(at: Vector3, col: Color, strong: float) -> void:
	if Quality.level == 0 or strong < lamp.light_energy: return
	lamp.position = at
	lamp.light_color = col
	lamp.light_energy = strong
	lamp.visible = true

## Smoke around the eyes hides everything, others' eyes too.
func inside(at: Vector3) -> bool:
	for m in smoke: if m.b == view.body and _place(m.b, m.pos).distance_to(at) < m.r * 0.8: return true
	return false

## Is there smoke between the eyes and this place?
func clouded(at: Vector3) -> bool:
	var from := view.cam.position
	for m in smoke:
		if m.b != view.body: continue
		var mid: Vector3 = _place(m.b, m.pos)
		if Geometry3D.get_closest_point_to_segment(mid, from, at).distance_to(mid) < m.r * 0.8: return true
	return false

func sound(at: Vector3, what: String, vol: float, pitch := 1.0) -> void:
	var near := at.distance_to(view.cam.position)
	if near < 70.0: c.sfx.play(what, vol - near * 0.42 - 3.0, pitch * randf_range(0.95, 1.06))
static func _voice(what: String) -> String:
	var k := Arms.shot(what)
	return {"arrow": "twang", "item": "swish", "ball": "thump"}.get(k.look, "zap")

# ------------------------------------------------------------------ every frame
func _place(b: int, pos: Array) -> Vector3: return view.loc(pos) if b == view.body else view.appear(b, pos).origin
func _at(q: Dictionary) -> Vector3: return Arms.at(_place(q.b, q.from), q.v, q.g, minf(q.t, q.stop)) + q.off * exp(-q.t * 14.0)

func step(dt: float) -> void:
	if lamp.visible:
		lamp.light_energy = maxf(0.0, lamp.light_energy - dt * 26.0)
		lamp.visible = lamp.light_energy > 0.0
	_smoke()
	bolts.visible = not air.is_empty()
	if air.is_empty(): return
	var n := 0
	var eye := view.cam.position
	var mm := bolts.multimesh
	for id in air.keys():
		var q: Dictionary = air[id]
		var k: Dictionary = q.k
		var from := _at(q)
		if not q.held: q.t += dt
		q.age += dt
		if q.age > float(k.get("fuse", k.life)) + 0.6 or (id < 0 and q.age > 1.5):
			_drop(id)
			continue
		var at := _at(q)
		if q.g != 0.0 and not q.held and q.b == view.body and q.b >= 0:
			var step_ := at - from
			var far := step_.length()
			var hit := Arms.wall(view.here(), view.ox, view.oz, from, step_ / far, far) if far > 0.001 and from.y < 300 else {}
			if hit:
				at = from + step_ / far * hit.dist
				if k.has("fuse"): # jumps on; the server says the same a moment later
					q.from = view.absolute(at + (hit.normal as Vector3) * 0.05)
					q.v = Arms.bounce(q.v - Vector3(0, q.g * q.t, 0), hit.normal)
					q.t = 0.0
					q.off = Vector3.ZERO
					if q.v.length() < 2.2: q.held = true
				else: q.held = true
		var go: Vector3 = q.v - Vector3(0, q.g * q.t, 0) - q.drift
		var dir := go.normalized() if go.length() > 0.01 else Vector3.FORWARD
		var dist := at.distance_to(eye)
		var size: float = k.get("size", 1.0)
		if q.node:
			q.node.position = at
			var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
			if k.has("spin") and not q.held: b = b * Basis(Vector3.RIGHT, -q.age * float(k.spin))
			q.node.basis = b
			if k.has("spin") or go.length() < 6.0: continue
		# bolts, balls and the line behind an arrow
		var wide: float = {"bolt": 0.075, "ball": 0.3}.get(k.look, 0.035) * size
		wide = maxf(wide, dist * 0.0028)
		var long: float = {"bolt": 1.15 * size, "ball": wide}.get(k.look, float(k.get("line", 1.5))) # a harpoon pulls its whole line behind it
		long = minf(long, maxf(q.t * go.length(), 0.05)) if k.look != "ball" else wide
		var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
		var turned := Basis.looking_at(dir, up)
		if k.look == "ball": turned = turned * Basis(Vector3.BACK, q.age * 7.0) * Basis(Vector3.RIGHT, q.age * 5.0)
		if n >= mm.instance_count - 1: break
		mm.set_instance_transform(n, Transform3D(turned.scaled_local(Vector3(wide, wide, long)), at - (dir * long * 0.5 if k.look != "ball" else Vector3.ZERO) - (dir * 0.4 if k.look == "arrow" else Vector3.ZERO)))
		mm.set_instance_color(n, Color(q.col, 1.0 if k.get("glow", 0) else 0.0))
		n += 1
		if k.look == "ball": # a tail of two smaller ones
			mm.set_instance_transform(n, Transform3D(turned.scaled_local(Vector3.ONE * wide * 0.6), at - dir * wide * 1.3))
			mm.set_instance_color(n, Color(q.col.darkened(0.15), 1.0))
			n += 1
	mm.visible_instance_count = n
	bolts.visible = n > 0

func _smoke() -> void:
	while smoke and smoke[0].until < c.now: smoke.pop_front()
	fog.visible = not smoke.is_empty()
	if smoke.is_empty(): return
	var n := 0
	var each: int = PUFFS[Quality.level]
	for m in smoke:
		if m.until < c.now or m.b != view.body: continue
		var at := _place(m.b, m.pos)
		if at.distance_to(view.cam.position) > 160.0: continue
		var age: float = c.now - m.born
		for i in each: # spread evenly over a flat ball, the first ones in the middle
			var h := (i + 0.5) / each
			var a := i * 2.39996
			var y := 1.0 - 2.0 * fposmod(i * 0.618, 1.0)
			var ring := sqrt(1.0 - y * y)
			var out: Vector3 = Vector3(cos(a) * ring, maxf(y, -0.25) * 0.62, sin(a) * ring) * pow(h, 0.4) * m.r * 0.84
			var grow := clampf((age - h * 0.25) / 0.45, 0.0, 1.0)
			grow = 1.0 - pow(1.0 - grow, 3.0) + 0.12 * sin(grow * PI)
			var gone := clampf((m.until - c.now - (1.0 - h) * 0.8) / 0.9, 0.0, 1.0)
			var size: float = m.r * (0.26 + 0.16 * fposmod(i * 0.37, 1.0)) * grow * gone * (1.0 + 0.05 * sin(c.now * 1.4 + i))
			if size < 0.02: continue
			fog.multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP, a + age * 0.12).scaled(Vector3.ONE * size), at + out * (0.4 + 0.6 * grow) + Vector3(0, m.r * 0.22 + 0.07 * sin(c.now * 0.9 + i * 1.7), 0)))
			fog.multimesh.set_instance_color(n, Color("#f2f3fb").darkened(0.1 * fposmod(i * 0.77, 1.0)))
			n += 1
	fog.multimesh.visible_instance_count = n
	fog.visible = n > 0

## Shows where a throw will go: a row of dots until it meets something. v = ZERO hides it.
func path(from: Vector3, v: Vector3, g: float, col := Color("#fff3c4")) -> void:
	way.visible = v != Vector3.ZERO
	if not way.visible: return
	var im: ImmediateMesh = way.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var right := view.cam.basis.x
	var up := view.cam.basis.y
	var last := from
	for i in range(1, 40):
		var at := Arms.at(from, v, g, i * 0.045)
		var step_ := at - last
		var hit := Arms.wall(view.here(), view.ox, view.oz, last, step_.normalized(), step_.length())
		if hit: at = last + step_.normalized() * hit.dist
		var s := (0.16 if hit else 0.035) + at.distance_to(from) * 0.0022
		if i > 2 or hit:
			im.surface_set_color(Color("#ff8a5a") if hit else col)
			for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]: im.surface_add_vertex(at + right * s * q[0] + up * s * q[1])
		if hit: break
		last = at
	im.surface_end()
