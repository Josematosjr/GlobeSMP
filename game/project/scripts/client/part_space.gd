extends ClientPart
## The ship's blaster and what is left of shield and hull. The left button shoots, the right one looks around (chase.gd).
## The server decides everything (server/part_space.gd); the guns' heat is worked out here the same way, so the ring
## around the aim is right at once. Bolts are drawn by the combat part.

const FLASH := 0.06

var left := {} ## ship id -> [hull, shield] as shares, only of ships that were hit
var heat := 0.0
var stuck := false ## too hot, the guns wait
var next := 0.0
var count := 1000000 ## numbers of own shots, above those of weapons in the hand
var gun := 0
var ready_ := false ## the button was up since getting in
var flashes: Array[MeshInstance3D] = []
var bubble: MeshInstance3D
var _bubble := 0.0
var _bubble_id := ""
var shook := 0.0

func setup() -> void:
	c.ui.root.add_child(yard)
	c.ui.root.move_child(yard, 0) # it stays while the card is open, unlike the rest of the display
	yard.setup(c)
	add_child(trails)
	trails.setup(c)
	c.sfx.lib.ship_shot = c.sfx.make(0.26, func(t, r): return sin(t * (5200.0 * exp(-t * 11.0) + 500.0)) * exp(-t * 13.0) * 0.5 + r * exp(-t * 60.0) * 0.25)
	c.sfx.lib.ship_hot = c.sfx.make(0.5, func(t, r): return r * exp(-t * 6.0) * 0.35, 0.5)
	c.sfx.lib.ship_hit = c.sfx.make(0.5, func(t, r): return sin(t * 420.0 * exp(-t * 2.0)) * exp(-t * 9.0) * 0.6 + r * exp(-t * 14.0) * 0.4, 0.4)
	c.sfx.lib.ship_shield = c.sfx.make(0.45, func(t, _r): return (sin(t * 2600.0) + sin(t * 3940.0) * 0.6) * exp(-t * 9.0) * 0.3)
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = _flash_mesh()
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		flashes.append(m)
	bubble = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radial_segments = 24
	ball.rings = 12
	ball.radius = 1.0
	ball.height = 2.0
	bubble.mesh = ball
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shield.gdshader")
	bubble.material_override = sm
	bubble.visible = false
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bubble)

func reset() -> void:
	left.clear()
	heat = 0.0
	stuck = false
	ready_ = false
	for m in flashes: m.visible = false
	bubble.visible = false

## Two crossed flames and a star, seen from every side.
static func _flash_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var side := Vector3.RIGHT.rotated(Vector3.BACK, i * PI / 3)
		for q in [[Vector3(0, 0, -2.6), side * 0.3 + Vector3(0, 0, -0.5), side * -0.3 + Vector3(0, 0, -0.5)], [side * 0.3 + Vector3(0, 0, -0.5), Vector3(0, 0, 0.15), side * -0.3 + Vector3(0, 0, -0.5)]]:
			for v in q: st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.55, 1.6, 1.3)
	st.set_material(m)
	return st.commit()

func msg(kind: String, d: Variant) -> bool:
	if kind == "space_fit":
		c.sfx.play("craft", -3)
		if not mine().is_empty(): _built = {"id": mine().id, "what": str(d), "for": 0.7}
		return true
	if kind == "space_fuel":
		if c.ents.ships.has(d[0]): c.ents.ships[d[0]].fuel = float(d[1])
		return true
	if kind != "space_hull": return false
	var was: Array = left.get(d[0], [1.0, 1.0])
	if d[1] >= 1.0 and d[2] >= 1.0: left.erase(d[0])
	else: left[d[0]] = [d[1], d[2]]
	if d[3] > 0:
		var own: bool = d[0] == c.player.veh
		if own: Controls.rumble(0.7)
		c.sfx.play("ship_shield" if d[3] == 1 else "ship_hit", -4.0 if own else -14.0)
		if own: shook = 0.35 if d[3] == 1 else 0.6
		if d[3] == 1 or was[1] > 0.0:
			_bubble = 1.0
			_bubble_id = d[0]
	return true

# ------------------------------------------------------------------ the shipyard
var trails := Trails.new()
var yard := YardView.new() ## signs and cards at the ship
var lifts: Node3D ## the two platforms in the station's hangar
var free_lift := "" ## the empty lift the player stands at
var _built := {} ## sparks still to come: {"at", "for"}

## At a mechanic's counter. The work is done at the ship, not here.
func service(_stand: Trade.Stand, what: String) -> bool:
	if what not in ["refit", "paint"]: return false
	c.show_menu(null)
	if Data.planets[c.view.body].kind == "station": Net.act("space_yard", ["bring"])
	elif mine().is_empty(): c.ui.tip("Land your ship in this town, then walk up to it. The mechanic works on it right there.")
	else: c.ui.tip("Your ship stands ready. Walk up to it and look at the part you want to change.")
	return true

## The player's own ship that stands in a yard on this world.
func mine() -> Dictionary:
	for q in c.ents.ships.values(): if q.owner == c.my_id and q.b == c.view.body and not q.has("lent") and not Refit.yard(q).is_empty(): return q
	return {}

func marks() -> Array:
	if c.view.body < 0 or c.player.veh != "" or Data.planets[c.view.body].kind != "station": return []
	for q in c.ents.ships.values(): if q.owner == c.my_id and q.get("yard", "") != "":
		var at: Vector3 = c.view.loc(q.pos) + Vector3.UP * 6.0
		var far := at.distance_to(c.player.l)
		if far > YardView.FAR: return [{"name": "Your ship, " + Refit.lift(q.yard).name, "at": at, "dist": far, "color": Kit.WARM, "main": false, "sign": Badge.of_ride(q.item)}]
	return []

func says(_target: Dictionary, _item: Dictionary) -> String:
	return "[key:F] Bring your ship onto " + Refit.lift(free_lift).name if free_lift != "" else ""

func key(k: Key) -> bool:
	if yard.key(k): return true
	if k != KEY_F or free_lift == "": return false
	Net.act("space_yard", ["bring", free_lift])
	return true

func _lifts() -> void:
	var here: bool = c.view.body >= 0 and Data.planets[c.view.body].kind == "station"
	if here and lifts == null:
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.mesh = _platform()
		m.instance_count = Refit.lifts().size()
		for i in m.instance_count:
			var to: Array = Refit.lifts()[i].pos
			var from: Array = Refit.lifts()[0].pos
			m.set_instance_transform(i, Transform3D(Basis(), Vector3(to[0] - from[0], to[1] - from[1], to[2] - from[2])))
		lifts = MultiMeshInstance3D.new()
		lifts.multimesh = m
		lifts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lifts)
	free_lift = ""
	if lifts == null: return
	lifts.visible = here
	if not here: return
	lifts.position = c.view.loc(Refit.lifts()[0].pos)
	lifts.visible = lifts.position.distance_to(c.player.l) < 130.0
	if c.player.veh != "": return
	for q in Refit.lifts():
		if (c.view.loc(q.pos) as Vector3).distance_to(c.player.l) > 12.0: continue
		var own := false
		var taken := false
		for e in c.ents.ships.values():
			taken = taken or e.get("yard", "") == q.id
			own = own or e.owner == c.my_id and e.get("yard", "") == "" and Ships.is_ship(e.item) and not e.has("lent") and e.pilot == 0
		if own and not taken and mine().is_empty(): free_lift = q.id

## A flat round platform with a lit ring, low enough to walk over.
static func _platform() -> ArrayMesh:
	var h := Curved.new()
	h.t = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO) # turned parts lie along z
	h.turn(Vector3.ZERO, [[-0.16, 0.0, Curved.NIGHT], [-0.16, 5.2, Curved.NIGHT], [-0.16, 5.2, Curved.STEEL], [-0.16, 7.3, Curved.STEEL], [-0.17, 7.32, Color(0.45, 0.85, 1.0), Hull.GLOW], [-0.17, 7.68, Color(0.45, 0.85, 1.0), Hull.GLOW], [-0.16, 7.7, Curved.STEEL], [-0.15, 8.2, Curved.STEEL], [0.0, 8.5, Curved.NIGHT]], 40)
	return h.mesh()

## Sparks at a part that was just built in.
func _sparks(dt: float) -> void:
	if _built.is_empty(): return
	_built.for -= dt
	var q: Dictionary = c.ents.ships.get(_built.id, {})
	if _built.for <= 0.0 or q.is_empty():
		_built = {}
		return
	_built.next = _built.get("next", 0.0) - dt
	if _built.next > 0.0: return
	_built.next = 0.09
	var at: Vector3 = ShipKit.spot(q.item, _built.what)
	for side in [1.0, -1.0]: c.ents.pops.star(q.node.transform * (at * Vector3(side, 1, 1)), 0.32, Color("#ffd27a"), 4)

## Is the player at the controls of a ship that can shoot now?
func armed() -> bool:
	var p: Player = c.player
	return p.veh != "" and p.pilot and not p.on_deck and c.part("games").view == null and p.veh_info().get("kind", "") == "ship" and p.flight.mode == Flight.FLY and c.ents.ships.has(p.veh)

func step(dt: float) -> void:
	var p: Player = c.player
	for m in flashes: if m.visible:
		m.set_meta("t", m.get_meta("t") - dt)
		m.visible = m.get_meta("t") > 0.0
	_shine(dt)
	_lifts()
	_sparks(dt)
	yard.step(dt)
	trails.step(dt)
	shook = maxf(0.0, shook - dt)
	var ship: Dictionary = c.ents.ships.get(p.veh, {})
	if not armed():
		heat = maxf(0.0, heat - dt * float(Refit.book().blaster.cool))
		ready_ = false
		return
	var g := Refit.guns(ship)
	next -= dt
	heat = maxf(0.0, heat - g.cool * dt)
	if stuck and heat < g.again: stuck = false
	var down: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and c.playing()
	if not down: ready_ = true
	elif ready_ and next <= 0.0 and not stuck: _shoot(ship, g)
	next = maxf(next, 0.0)

func _shoot(ship: Dictionary, g: Dictionary) -> void:
	var p: Player = c.player
	next += g.gap
	if Refit.quiet(c.view.body, p.pos()):
		next = 1.0
		Net.act("space_fire", _shot())
		return
	heat += g.heat
	if heat >= 1.0:
		heat = 1.0
		stuck = true
		c.sfx.play("ship_hot", -6)
	count += 1
	var a := _shot()
	Net.act("space_fire", a)
	var guns: Array = Vehicle.guns(ship.item)
	gun = (gun + 1) % maxi(1, guns.size())
	var at: Vector3 = guns[gun]
	var f := flashes[gun % 2]
	f.set_meta("t", FLASH)
	f.set_meta("at", at)
	f.visible = true
	_place(f)
	Controls.rumble(0.25, 0.06)
	c.sfx.play("ship_shot", -9.0, randf_range(0.94, 1.06))
	var combat: ClientPart = c.part("combat")
	if combat and combat.has_method("own_shot"):
		var kind := Refit.shot(c.view.body)
		combat.own_shot(kind, c.view.body, a[1], a[2] * float(Arms.shot(kind).speed) + a[3], count, Basis(p.q) * at - Refit.middle(ship, p.q), a[3])

func _shot() -> Array:
	var p: Player = c.player
	var from: Vector3 = p.l + Refit.middle(c.ents.ships[p.veh], p.q)
	return [count, c.view.absolute(from), Basis(p.flight.aim) * Vector3.FORWARD, p.vel]

func _place(f: MeshInstance3D) -> void:
	var p: Player = c.player
	f.transform = Transform3D(Basis(p.q) * Basis(Vector3.BACK, randf() * TAU).scaled(Vector3.ONE * randf_range(0.8, 1.2)), p.l + Basis(p.q) * f.get_meta("at"))

## The shield shows for a moment around a ship that was hit.
func _shine(dt: float) -> void:
	_bubble = maxf(0.0, _bubble - dt * 2.2)
	var ship: Dictionary = c.ents.ships.get(_bubble_id, {})
	bubble.visible = _bubble > 0.0 and not ship.is_empty() and (_bubble_id != c.player.veh or c.player.third > 0)
	if not bubble.visible: return
	var o := Ships.spec(ship.item)
	var node: Node3D = ship.node
	bubble.transform = node.transform * Transform3D(Basis().scaled(Vector3(o.half, o.high * 0.72, o.long) * 1.12), Vector3(0, o.high * 0.45, 0))
	bubble.material_override.set_shader_parameter("power", _bubble)
