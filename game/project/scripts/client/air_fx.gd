class_name AirFx
extends Node3D
## What the air shows of somebody who falls or flies: lines of wind around the player, ribbons behind wings, hands and
## nozzles of everybody near, ropes of grappling hooks, and threads of warm air to circle in. Each is one draw call.
## A new way to fly gets a line in _ribbons() and one in _breeze().

const LINES := 110
const KEEP := 26 ## places remembered of each flyer
const EVERY := 0.04 ## seconds between them
const NEAR := 130.0 ## blocks within which others leave ribbons
const SHOWN := 280.0 ## and from which rising air can be seen
const ICE := Color(0.86, 0.95, 1.0)
const SMOKE := Color(0.93, 0.93, 0.95)

var c
var view: View
var ropes := {} ## peer -> {"b", "pos", "t"}: where the hooks of others hold on
var warm := [] ## columns of rising air around here: [[x, y, z] of the foot, ...]
var _lines: MeshInstance3D
var _wind: ShaderMaterial
var _came := Vector3.ZERO
var _power := 0.0
var _tracks := {} ## who -> [[time, place on the planet, turn], ...], the newest first
var _cords := ImmediateMesh.new()
var _claws: Array[MeshInstance3D] = []
var _columns: Array[MeshInstance3D] = []
var _warm_t := 0.0
var _reach_t := 0.0
var _reach := false

func setup(client) -> void:
	c = client
	view = c.view
	_wind = ShaderMaterial.new()
	_wind.shader = preload("res://shaders/windlines.gdshader")
	_lines = _node(_line_mesh(), _wind)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color("#2c323d")
	_node(_cords, m).visible = true
	for i in 2:
		var w := ShaderMaterial.new()
		w.shader = preload("res://shaders/warm.gdshader")
		w.set_shader_parameter("size", Gear.WARM)
		_columns.append(_node(_thread_mesh(), w))

func _node(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	i.visible = false
	add_child(i)
	return i

## Flat strips: a place and a colour for each, UV.x across from -1 to 1, UV.y along.
static func _strips(n: int, parts: int, from: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var v := PackedVector3Array(); var u := PackedVector2Array(); var k := PackedColorArray(); var x := PackedInt32Array()
	for i in n:
		var at := Vector3(rng.randf(), rng.randf(), rng.randf())
		var light := Color(rng.randf_range(0.35, 1.0), 0, 0)
		for j in parts + 1:
			if j < parts: x.append_array([v.size(), v.size() + 1, v.size() + 3, v.size(), v.size() + 3, v.size() + 2])
			for side in [-1.0, 1.0]:
				v.append(at)
				u.append(Vector2(side, lerpf(from, 1.0, float(j) / parts)))
				k.append(light)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_COLOR] = k; a[Mesh.ARRAY_INDEX] = x
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
static func _line_mesh() -> ArrayMesh: return _strips(LINES, 1, -1.0)
static func _thread_mesh() -> ArrayMesh: return _strips(30, 10, 0.0)

func reset() -> void:
	ropes.clear()
	warm.clear()
	_tracks.clear()
	_cords.clear_surfaces()
	_lines.visible = false
	for q in _columns + _claws: q.visible = false

func step(dt: float) -> void:
	_breeze(dt)
	_ribbons()
	_hooks(dt)
	_rising(dt)

# ------------------------------------------------------------------ wind around the player
func _breeze(dt: float) -> void:
	var p: Player = c.player
	var way: Vector3 = p.vel - p._wind
	var fast := way.length()
	var want := 0.0
	if p.veh == "" and not p.fly and not p.ground and not p.head_wet and Gear.airy(p.planet()):
		match p.aloft:
			"": want = smoothstep(13.0, 42.0, fast) * 0.95
			"glider": want = 0.16 + smoothstep(11.0, 26.0, fast) * 0.5
			"jet": want = smoothstep(5.0, 16.0, fast) * 0.2
			"hook": want = smoothstep(4.0, 13.0, fast) * 0.3
	_power = lerpf(_power, want, 1.0 - exp(-5.0 * dt))
	_lines.visible = _power > 0.01
	if not _lines.visible: return
	var box := 22.0
	_came += way * dt
	_came = Vector3(fposmod(_came.x, box), fposmod(_came.y, box), fposmod(_came.z, box))
	_wind.set_shader_parameter("travel", _came)
	_wind.set_shader_parameter("dir", way / maxf(fast, 0.01))
	_wind.set_shader_parameter("len", clampf(fast * 0.04, 0.25, 2.4))
	_wind.set_shader_parameter("strength", _power)

# ------------------------------------------------------------------ ribbons
func _ribbons() -> void:
	var here := {}
	var p: Player = c.player
	if p.third > 0 and p.veh == "": here[-1] = [p.avatar, p.anim(), view.body, p.pos(), p.vel, p.push]
	for id in c.ents.people:
		var q: Dictionary = c.ents.people[id]
		if q.anim >= Avatar.GLIDE and q.anim <= Avatar.FLIP and q.node.visible and q.node.distance < NEAR: here[id] = [q.node, q.anim, q.b, q.pos, q.v, 1.0]
	for id in _tracks.keys(): if not here.has(id): _tracks.erase(id)
	for id in here:
		var h: Array = here[id]
		if h[1] < Avatar.GLIDE or h[1] > Avatar.FLIP or h[1] in [Avatar.CHUTE, Avatar.HOOK]:
			_tracks.erase(id)
			continue
		var a: Avatar = h[0]
		var turn := Basis(Vector3.UP, a.rotation.y) * Basis(Vector3.BACK, a._bend)
		var t: Array = _tracks.get_or_add(id, [])
		if t.is_empty() or c.now - t[0][0] >= EVERY:
			t.push_front([c.now, h[3].duplicate(), turn])
			if t.size() > KEEP: t.pop_back()
		var where := _where.bind(t, h[2], h[3], turn)
		var fast: float = h[4].length()
		match h[1]:
			Avatar.GLIDE: c.ents.flyby.trail(where, 2.9, 1.3, 0.85, ICE, 0.3 + smoothstep(11.0, 24.0, fast) * 0.4 + absf(a._bend) * 0.4, 0.95, 0.42)
			Avatar.JET: c.ents.flyby.trail(where, 0.155, -0.9, 0.33, SMOKE, 0.42 * h[5], 0.55, 0.42)
			_: c.ents.flyby.trail(where, lerpf(0.8, 0.2, a._dives), 0.1, 0.0, ICE, smoothstep(18.0, 45.0, fast) * 0.6, 0.2, 0.2)

## Where somebody was some seconds ago, as it looks from here now. The origin is the middle of their body.
func _where(ago: float, t: Array, b: int, now_at: Array, now_turn: Basis) -> Transform3D:
	var up := Vector3(0, Avatar.PIVOT.y, 0)
	var last := view.appear(b, now_at).origin
	var last_t: float = c.now
	var turn := now_turn
	for q in t:
		var at := view.appear(b, q[1]).origin
		if c.now - q[0] >= ago:
			var k := clampf((c.now - ago - q[0]) / maxf(last_t - q[0], 0.001), 0.0, 1.0)
			return Transform3D(q[2].slerp(turn, k), at.lerp(last, k) + up)
		last = at
		last_t = q[0]
		turn = q[2]
	return Transform3D(turn, last + up)

# ------------------------------------------------------------------ ropes
func _hooks(dt: float) -> void:
	var all := []
	var p: Player = c.player
	if p.aloft == "hook" and p.rope:
		all.append([view.cam.global_transform * Vector3(0.3, -0.24, -0.9) if p.third == 0 else p.avatar.hand.global_position, p.rope_end(), p.rope_t])
	for id in ropes.keys():
		var r: Dictionary = ropes[id]
		r.t += dt
		var q: Dictionary = c.ents.people.get(id, {})
		if q.is_empty() or r.b != view.body or (q.anim != Avatar.HOOK and r.t > 0.7):
			ropes.erase(id)
			continue
		if q.node.visible: all.append([q.node.hand.global_position, view.appear(r.b, r.pos).origin, r.t])
	_cords.clear_surfaces()
	while _claws.size() < all.size():
		var made := GearView.get_shape("claw")
		_claws.append(_node(made[0], made[1]))
		_claws[-1].custom_aabb = AABB()
	for i in _claws.size(): _claws[i].visible = i < all.size()
	if all.is_empty(): return
	_cords.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in all.size():
		var from: Vector3 = all[i][0]
		var to: Vector3 = all[i][1]
		var far := from.distance_to(to)
		var out := clampf(all[i][2] * Gear.FLIES / maxf(far, 0.1), 0.0, 1.0)
		var end := from.lerp(to, out)
		var way := (to - from).normalized()
		_claws[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis(Vector3.RIGHT, PI), end)
		_cord(from, end - way * 0.12, (1.0 - out) * 0.35 + 0.03)
	_cords.surface_end()

func _cord(from: Vector3, to: Vector3, slack: float) -> void:
	var last := []
	for i in 13:
		var k := i / 12.0
		var at := from.lerp(to, k) + Vector3.DOWN * sin(k * PI) * slack + Vector3.RIGHT * sin(k * 9.0) * slack * 0.3 * sin(k * PI)
		var eye := at - view.cam.global_position
		var side := (to - from).cross(eye).normalized() * (0.008 + eye.length() * 0.0012)
		var now := [at - side, at + side]
		if last: for v in [last[0], last[1], now[1], last[0], now[1], now[0]]: _cords.surface_add_vertex(v)
		last = now

## Is there something the hook in the hand could hold on to? Looked up a few times a second.
func in_reach() -> bool:
	if c.now > _reach_t:
		_reach_t = c.now + 0.15
		var p: Player = c.player
		var hit := p.world().raycast(view.ox, view.oz, p.eye(), p.look(), Gear.ROPE, false)
		_reach = hit.has("x") and hit.dist > 4.0 and Gear.holds(hit.id)
	return _reach

# ------------------------------------------------------------------ warm air
## How many blocks beside the nearest column of rising air this place is.
func warm_off(at: Vector3) -> float:
	var best := 1e9
	for q in warm:
		var d := view.loc(q) - at
		best = minf(best, Vector2(d.x, d.z).length())
	return best

func _rising(dt: float) -> void:
	var p: Player = c.player
	var uses: bool = Gear.kind_of(p.worn()) == "glider" or p.aloft in ["glider", "chute"]
	if not uses or p.veh != "" or p.planet().get("id", "") not in Gear.WARM_ON: warm.clear()
	else:
		_warm_t -= dt
		if _warm_t <= 0.0:
			_warm_t = 1.0
			_find_warm()
	for i in _columns.size():
		_columns[i].visible = i < warm.size()
		if not _columns[i].visible: continue
		_columns[i].position = view.loc(warm[i])
		var off := _columns[i].position - p.l
		(_columns[i].material_override as ShaderMaterial).set_shader_parameter("strength", 1.0 - smoothstep(SHOWN * 0.6, SHOWN, Vector2(off.x, off.z).length()))

func _find_warm() -> void:
	var pl: Dictionary = c.player.planet()
	var at: Array = c.player.pos()
	var w: GlobeWorld = view.here()
	var found := []
	for i in range(-2, 3): for j in range(-2, 3):
		var sx := posmod(int(floorf(at[0] / Gear.EVERY)) + i, int(pl.width) / Gear.EVERY)
		var spot := Gear.warm_spot(view.body, sx, int(floorf(at[2] / Gear.EVERY)) + j)
		var far := Vector2(Space.wrap_dx(pl, spot.x - at[0]), spot.y - at[2]).length()
		if far > SHOWN or spot.y < 64.0 or spot.y > float(pl.depth) - 64.0: continue
		var y := w.height(int(spot.x), int(spot.y))
		if y > Space.SEA + 1.0: found.append([far, [spot.x, y, spot.y]])
	found.sort_custom(func(a, b): return a[0] < b[0])
	warm = found.slice(0, _columns.size()).map(func(q): return q[1])
