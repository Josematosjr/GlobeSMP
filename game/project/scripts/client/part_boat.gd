extends ClientPart
## Boats on the water: their wake and spray, and the harpoon gun on the bow. Left click shoots where the player looks. The
## server decides what is hit (server/part_space.gd). Driving is in player_drive.gd, the shape in boat_shape.gd.

const LAST := 3.4 ## seconds a wake is seen
const STEP := 0.9 ## blocks between two places of it
const SEEN := 130.0
const FAR := 90.0 ## how far one can aim
const FOAM := Color(0.93, 0.98, 1.0)

var turned := Vector2.ZERO ## the player's gun: turned to the left, and up
var reaches := true ## the gun can turn that far
var next := 0.0
var gap := 1.0
var ready_ := false ## the button was up since getting in
var count := 2000000
var ways := {} ## boat id -> [[x, y, z, time, strength, direction], ...], the newest first
var _mesh := ImmediateMesh.new()
var _look := ShaderMaterial.new()
var _spray := {}
var _kick := 0.0

func setup() -> void:
	var i := MeshInstance3D.new()
	i.mesh = _mesh
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	_look.shader = preload("res://shaders/wake.gdshader")
	_look.render_priority = 1 # on the water, not below it
	i.material_override = _look
	add_child(i)
	c.sfx.lib.harpoon = c.sfx.make(0.45, func(t, r): return r * exp(-t * 34.0) * 0.6 + sin(t * 190.0 * exp(-t * 5.0)) * exp(-t * 11.0) * 0.7)
	c.sfx.lib.boat_sunk = c.sfx.make(1.6, func(t, r): return r * exp(-t * 2.6) * 0.55 + sin(t * 260.0 * exp(-t * 1.4)) * exp(-t * 3.0) * 0.3, 0.3)

func reset() -> void:
	ways.clear()
	_mesh.clear_surfaces()
	ready_ = false

func msg(kind: String, d: Variant) -> bool:
	if kind != "boat_sunk": return false
	c.sfx.play("boat_sunk", 0.0)
	var nature: ClientPart = c.part("nature")
	var at: Vector3 = c.view.loc(d)
	for k in 9:
		var out := Vector3(cos(k * 0.7), 0, sin(k * 0.7))
		nature.drops(at + out * 1.4, at.y + BoatShape.DRAFT, 4, out * 2.5 + Vector3(0, 1.8, 0), 0.02 * k)
		nature.ring(at + out * randf_range(0.0, 2.5), at.y + BoatShape.DRAFT, randf_range(1.5, 3.0), 0.12 * k)
	return true

func _boat() -> Dictionary: return c.ents.ships.get(c.player.veh, {})
## At the wheel of a boat with a gun?
func armed() -> bool: return c.player.veh != "" and c.player.pilot and c.part("games").view == null and not _boat().is_empty() and not Refit.harpoon(_boat()).is_empty()
func loaded() -> float: return 1.0 - clampf(next / gap, 0.0, 1.0)

func step(dt: float) -> void:
	next = maxf(0.0, next - dt)
	_kick = maxf(0.0, _kick - dt * 3.0)
	if armed(): _gun(dt)
	else: ready_ = false
	_wakes(dt)

# ------------------------------------------------------------------ the gun
func _muzzle(at: Transform3D, turn: Vector2) -> Vector3: return at * (BoatShape.BOW + Basis(Vector3.UP, turn.x) * Basis(Vector3.RIGHT, turn.y) * Vector3(0, 0.24, -1.1))

## Where the player looks, as a point: what is there, or far out.
func _target() -> Vector3:
	var cam: Camera3D = c.view.cam
	var dir := -cam.basis.z
	var from := cam.position + dir * maxf(0.0, (c.player.l - cam.position).dot(dir)) # not what is between the camera and the boat
	var far := FAR
	var hit: Dictionary = c.player.world().raycast(c.view.ox, c.view.oz, from, dir, FAR, false)
	if hit.has("dist"): far = hit.dist
	for a in c.ents.beasts.values():
		if not a.node.visible or a.has("fall"): continue
		var size: Array = Data.animals[a.kind].size
		var r := maxf(0.6, minf(float(size[1]), float(size[2])) * 0.6)
		var to: Vector3 = a.node.position + Vector3(0, float(size[1]) * 0.5, 0) - from
		var along := to.dot(dir)
		if along > 2.0 and along < far and (to - dir * along).length() < r: far = along
	return from + dir * maxf(far, 6.0)

func _gun(dt: float) -> void:
	var p: Player = c.player
	var here := Transform3D(Basis(p.q), p.l)
	var pivot := here * (BoatShape.BOW + Vector3(0, 0.24, 0))
	var go := _target() - pivot
	var k := Arms.shot("harpoon")
	var sec := go.length() / float(k.speed)
	go.y += 0.5 * Arms.pull(k, c.view.body) * sec * sec # a little above, it falls on the way
	var own := here.basis.transposed() * go.normalized()
	var want := Vector2(atan2(-own.x, -own.z), asin(clampf(own.y, -1.0, 1.0)))
	var arc := deg_to_rad(float(Refit.boats().arc))
	reaches = absf(want.x) < arc and want.y > -0.75
	want = Vector2(clampf(want.x, -arc, arc), clampf(want.y, -0.55, 0.9))
	turned = Vector2(rotate_toward(turned.x, want.x, dt * 7.0), move_toward(turned.y, want.y, dt * 5.0))
	var down: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and c.playing()
	if Controls.pad: down = Controls.down(KEY_NONE) or down
	if not down: ready_ = true
	elif ready_ and next <= 0.0 and reaches and absf(angle_difference(turned.x, want.x)) < 0.25: _shoot(here, go)

func _shoot(here: Transform3D, go: Vector3) -> void:
	gap = Refit.harpoon(_boat()).gap
	next = gap
	_kick = 1.0
	count += 1
	var from := _muzzle(here, turned)
	var dir := go.normalized()
	Net.act("boat_fire", [count, c.view.absolute(from), dir])
	c.sfx.play("harpoon", -4.0, randf_range(0.95, 1.05))
	Controls.rumble(0.4, 0.09)
	c.part("combat").own_shot("harpoon", c.view.body, c.view.absolute(from), dir * float(Arms.shot("harpoon").speed), count)

## Where the shot would go, on the screen.
func aim_on_screen() -> Vector2:
	var cam: Camera3D = c.view.cam
	return cam.get_viewport().get_visible_rect().size * 0.5 if c.player.veh != "" else Vector2.INF

# ------------------------------------------------------------------ wake and spray
func _wakes(dt: float) -> void:
	_mesh.clear_surfaces()
	var on := false
	var now: float = c.now
	for id in c.ents.ships:
		var s: Dictionary = c.ents.ships[id]
		if s.item != "gull": continue
		var node: Vehicle = s.node
		var own: bool = id == c.player.veh and c.player.pilot
		if node.bow:
			var t: Vector2 = turned if own else (Vector2(float(s.q[6]) * PI, float(s.q[7])) if s.q.size() > 7 and s.pilot != 0 else Vector2.ZERO)
			node.bow.basis = Basis(Vector3.UP, t.x) * Basis(Vector3.RIGHT, t.y)
			node.bow.position = BoatShape.BOW + (node.bow.basis.z * 0.12 * _kick * _kick if own else Vector3.ZERO)
		if s.b != c.view.body or not node.visible or node.position.distance_to(c.view.cam.position) > SEEN:
			ways.erase(id)
			continue
		var way: Array = ways.get_or_add(id, [])
		_leave(way, id, s, node, now, dt)
		while way and now - float(way[-1][3]) > LAST: way.pop_back()
		if way.size() < 2: continue
		if not on:
			on = true
			_look.set_shader_parameter("origin", Vector2(fposmod(c.view.ox, 1024.0), fposmod(c.view.oz, 1024.0)))
			_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_foam(way, now)
	if on: _mesh.surface_end()
	for id in ways.keys(): if not c.ents.ships.has(id): ways.erase(id)

## A new place at the end of the wake, and spray at the bow.
func _leave(way: Array, id: String, s: Dictionary, node: Vehicle, now: float, dt: float) -> void:
	var at: Vector3 = node.transform * Vector3(0, 0, 2.6)
	var ahead := -node.basis.z
	var was: Vector3 = _spray.get(id, [node.position])[0]
	var v := (node.position - was) / maxf(dt, 0.001)
	var fast := lerpf(float(_spray.get(id, [0, 0.0])[1]), Vector2(v.x, v.z).length() if v.length() < 80.0 else 0.0, 1.0 - exp(-6.0 * dt))
	_spray[id] = [node.position, fast]
	var top := _top(node.position)
	if top == INF or fast < 1.2: return
	var strong := clampf(fast / 13.0, 0.15, 1.0)
	var a: Array = c.view.absolute(Vector3(at.x, top, at.z))
	if way.is_empty() or (c.view.loc([way[0][0], way[0][1], way[0][2]]) as Vector3).distance_to(Vector3(at.x, top, at.z)) > STEP: way.push_front([a[0], a[1], a[2], now, strong, atan2(ahead.x, ahead.z)])
	if fast > 7.0 and randf() < dt * fast * 1.3:
		var side := 1.0 if randf() < 0.5 else -1.0
		var bow: Vector3 = node.transform * Vector3(side * 0.95, 0.4, -1.9 + randf() * 0.8)
		c.part("nature").drops(bow, top, 2, node.basis.x * side * fast * 0.16 + ahead * fast * 0.45)

## The surface of the water under a point, or INF.
func _top(at: Vector3) -> float:
	var hit: Dictionary = c.player.world().raycast(c.view.ox, c.view.oz, at + Vector3(0, 1.7, 0), Vector3.DOWN, 4.0, true)
	return hit.y + 0.9 if hit.has("y") and Data.watery(hit.id) else INF

## Two lines that spread from the stern, and what the motors churn up between them.
func _foam(way: Array, now: float) -> void:
	var rows := []
	for i in way.size():
		var w: Array = way[i]
		var at: Vector3 = c.view.loc([w[0], w[1], w[2]]) + Vector3(0, 0.09, 0)
		var old := (now - float(w[3])) / LAST
		rows.append([at, Vector3(cos(w[5]), 0, -sin(w[5])), old, w[4]])
	for k in 3:
		var last := []
		for r: Array in rows:
			var old: float = r[2]
			var mid: float = [-1.0, 1.0, 0.0][k] * (0.95 + old * 3.6)
			var half: float = lerpf(0.28, 0.95, old) if k < 2 else lerpf(0.75, 1.3, old)
			var a: float = float(r[3]) * (pow(1.0 - old, 1.3) if k < 2 else clampf(1.0 - old * 1.7, 0.0, 1.0)) * (0.8 if k < 2 else 0.95)
			var one := [(r[0] as Vector3) + (r[1] as Vector3) * (mid - half), (r[0] as Vector3) + (r[1] as Vector3) * (mid + half), a]
			if last:
				for q in [[last, 0], [last, 1], [one, 1], [last, 0], [one, 1], [one, 0]]:
					_mesh.surface_set_color(Color(FOAM, q[0][2]))
					_mesh.surface_set_uv(Vector2(q[1] * 2.0 - 1.0, 0.0))
					_mesh.surface_add_vertex(q[0][q[1]])
			last = one
