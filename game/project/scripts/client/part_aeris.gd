extends ClientPart
## Aeris on foot: wind that rises from vents and carries people up, clouds that catch whoever falls, and lightning that the
## server sends to one place (server/part_aeris.gd). Wind vents that people build work on every world with air.

const RISE := 11.0 ## blocks a second in the wind of a vent
const SOFT := 9.0 ## and down, for somebody whom the clouds have caught
const REACH := 40 ## blocks above a vent that somebody built
const FAR := 420.0 ## how far away the wind of the great vents shows
const LINES := [5, 8, 12, 16] ## per graphics level, for each vent
const MOST := [2, 3, 4, 5] ## vents at once

var vents := [] ## [x, y of the block, z, how high it carries, how wide], in blocks
var caught := false ## the clouds have caught this fall
var _look := 0.0
var _kinds := PackedByteArray()
var _vent := -1
var _under := 0.0 ## seconds below the clouds
var _told := {}
var _lines := MultiMeshInstance3D.new()
var _ring := MeshInstance3D.new() ## where lightning is about to strike
var _aim := {}

func setup() -> void:
	_vent = Data.block_id.get("wind_vent", -1)
	_kinds.resize(Data.blocks.size())
	if _vent >= 0: _kinds[_vent] = 1
	add_to_group("quality")
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/updraft.gdshader")
	_lines.material_override = m
	var rm := ShaderMaterial.new()
	rm.shader = preload("res://shaders/aim.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(7, 7)
	_ring.mesh = q
	_ring.material_override = rm
	for n in [_lines, _ring]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
		n.visible = false
		c.view.add_child(n)
	apply_quality()

func apply_quality() -> void:
	var n := 14
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for i in n + 1: for k in 2:
		v.append(Vector3.ZERO)
		u.append(Vector2(float(i) / n, k))
	for i in n: ix.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = LINES[Quality.level] * MOST[Quality.level]
	mm.visible_instance_count = 0
	_lines.multimesh = mm
	_look = 0.0

func reset() -> void:
	vents.clear()
	caught = false
	_under = 0.0
	_aim = {}
	_lines.visible = false
	_ring.visible = false

func _world() -> Dictionary: return Data.planets[c.view.body] if c.view.body >= 0 else {}

## Falling through the clouds, or in the wind of a vent.
func push(p: Player, dt: float) -> void:
	var pl := _world()
	if pl.is_empty() or pl.kind == "station" or not pl.breathable: return
	if p.ground or p.in_water: caught = false
	elif pl.get("floating", false) and p.vel.y < 0.0 and Space.sunk(pl, p.l.y - 8.0): caught = true
	if caught:
		p.vel.y = maxf(p.vel.y, minf(-SOFT, p.vel.y + dt * 170.0))
		p.peak = p.l.y
	if vents.is_empty() or p.aloft != "": return # gear on the back asks wind() by itself
	for q in vents:
		var d: Vector3 = p.l - c.view.loc([q[0] + 0.5, q[1] + 1.0, q[2] + 0.5])
		if d.y < -0.5 or d.y > q[3] or Vector2(d.x, d.z).length() > q[4]: continue
		if q[4] < 3.0 and d.y > 1.2 and p.world().raycast(c.view.ox, c.view.oz, p.l + Vector3(0, 0.2, 0), -d + Vector3(0, 0.2, 0), d.length() - 0.8, false).has("dist"): continue # something is in between
		var up := RISE * clampf((q[3] - d.y) / 5.0 - 0.15, -0.15, 1.0)
		if p.down(KEY_SHIFT) > 0: up = -5.0
		p.vel.y = lerpf(p.vel.y + PlayerCore.GRAVITY * float(pl.gravity) * dt, up, 1.0 - exp(-3.5 * dt))
		p.peak = p.l.y
		if up > 0.0 and p.ground: p.vel.y = maxf(p.vel.y, 3.0)
		_tell("vent", "The wind carries you. Hold [key:Shift] to sink, and steer off at the top.")
		return

func deck(p: Player) -> Dictionary:
	var d: Dictionary = c.view.sky_life.deck(c.view, p.l)
	if d and p.ground: _tell("whale", "You are riding a sky whale. It carries you wherever it goes.")
	return d

## The same wind for whoever flies with something on the back, see part_gear.gd.
func wind(at: Vector3) -> Vector3:
	for q in vents:
		var d: Vector3 = at - c.view.loc([q[0] + 0.5, q[1] + 1.0, q[2] + 0.5])
		if d.y > -0.5 and d.y < q[3] and Vector2(d.x, d.z).length() < q[4] + 2.0: return Vector3(0, RISE * clampf((q[3] - d.y) / 8.0, 0.0, 1.0), 0)
	return Vector3.ZERO

func step(dt: float) -> void:
	var v: View = c.view
	var pl := _world()
	var on: bool = not pl.is_empty() and pl.kind != "station" and pl.breathable and v.bend_t <= 0.0
	_look -= dt
	if _look <= 0.0:
		_look = 1.5
		_find(v, pl, on)
	_lines.visible = on and not vents.is_empty() and not v.underwater
	if _lines.visible:
		_lines.position = Vector3(-v.ox, 0, -v.oz)
		_lines.material_override.set_shader_parameter("colour", Vector3(0.75, 0.95, 0.95) * lerpf(0.5, 1.0, maxf(v.day, float(Space.sunk(pl, v.cam.position.y)))))
	var low: bool = on and Space.sunk(pl, c.player.l.y) and c.player.veh == ""
	_under = _under + dt if low else 0.0
	if _under > 4.0: _tell("under", "You are below the clouds. Look for the rising wind, it carries you back up.")
	if _aim:
		_aim.left -= dt
		_ring.visible = _aim.left > 0.0 and _aim.b == v.body
		_ring.position = v.loc(_aim.at) + Vector3(0, 0.12, 0)
		_ring.material_override.set_shader_parameter("k", 1.0 - clampf(_aim.left / _aim.sec, 0.0, 1.0))
		if _aim.left <= 0.0: _aim = {}

func _find(v: View, pl: Dictionary, on: bool) -> void:
	vents.clear()
	if on:
		var x: float = v.ox + v.cam.position.x
		var z: float = v.oz + v.cam.position.z
		var y: float = v.cam.position.y
		if y < 300.0:
			var near: PackedInt32Array = v.here().spots(int(x), int(y), int(z), 14, 88, _kinds, 0)
			for i in range(0, near.size(), 5): if near[i + 1] == _vent: vents.append([near[i + 2], near[i + 3], near[i + 4], REACH, 1.5])
		if pl.get("floating", false):
			var raw: PackedFloat32Array = v.here().sky_vents(x, z, FAR)
			var great := []
			for i in range(0, raw.size(), 4):
				var at := [x + Space.wrap_dx(pl, raw[i] - x), int(raw[i + 1]), raw[i + 2]]
				var id: int = v.here().get_block(int(at[0]), at[1], int(at[2]))
				if id >= 0 and id != _vent: continue # somebody took it
				great.append([floorf(at[0]), at[1], floorf(at[2]), raw[i + 3] - raw[i + 1], 4.6])
			vents = great + vents.filter(func(q: Array) -> bool: return not great.any(func(g: Array) -> bool: return absf(g[0] - q[0]) < 5 and absf(g[2] - q[2]) < 5 and absf(g[1] - q[1]) < 3))
			vents.sort_custom(func(a: Array, b: Array) -> bool: return Vector2(a[0] - x, a[2] - z).length_squared() < Vector2(b[0] - x, b[2] - z).length_squared())
	var n := 0
	for q in vents.slice(0, MOST[Quality.level]):
		for i in LINES[Quality.level]:
			_lines.multimesh.set_instance_transform(n, Transform3D(Basis(), Vector3(q[0] + 0.5, q[1] + 1.0, q[2] + 0.5)))
			_lines.multimesh.set_instance_custom_data(n, Color(q[3] / 256.0, q[4] * 0.8 / 16.0, fposmod(i * 0.618 + q[0] * 0.013, 1.0), 1.0 if q[4] > 3.0 else 0.55))
			n += 1
	_lines.multimesh.visible_instance_count = n

func _tell(what: String, text: String) -> void:
	if _told.has(what): return
	_told[what] = true
	c.ui.tip(text)

## The way back up, for whoever fell.
func marks() -> Array:
	if _under < 4.0: return []
	for q in vents:
		if q[4] < 3.0: continue
		var at: Vector3 = c.view.loc([q[0] + 0.5, q[1] + 3.0, q[2] + 0.5])
		var far: float = at.distance_to(c.player.l)
		return [{"name": "Rising wind", "at": at, "dist": far, "color": Color("#9fe8dc"), "sign": "wind"}] if far > 5.0 else []
	return []

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"aeris_aim": # [body, x, y, z, seconds]
			_aim = {"b": int(d[0]), "at": [d[1], d[2], d[3]], "left": float(d[4]), "sec": float(d[4])}
			c.sfx.play("swish", -4, 0.5)
			_tell("bolt", "Lightning is about to strike where the ground glows. Move, or let stormglass take it.")
		"aeris_bolt": # [body, x, y, z]
			if int(d[0]) == c.view.body and c.view.bend_t <= 0.0: c.view.storms.strike(c.view, [d[1], d[3], c.view.time, d[2]], c.view.cam.position)
		_: return false
	return true
