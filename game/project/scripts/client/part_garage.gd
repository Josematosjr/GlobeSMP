extends ClientPart
## Draws vehicle pads, docks and landing pads, and offers what can be done at them. The rules are in server/part_garage.gd.

const Pads := preload("res://scripts/pads.gd")
const SEEN := 420.0
static var made := {} ## item -> mesh

var pads := {} ## id -> what the server knows, plus node
var near := "" ## the pad within reach
var hint: Control
var _hint := ""
var _wait := 0.0

func setup() -> void:
	reset()

func reset() -> void:
	for id in pads: if pads[id].get("node"): pads[id].node.queue_free()
	pads.clear()
	near = ""
	_say("")

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"pads":
			reset()
			for id in d: pads[id] = d[id]
		"pad":
			_drop(d.id)
			pads[d.id] = d
		"pad_gone":
			_drop(d)
			pads.erase(d)
		"garage_new":
			_wave(str(d[0]))
			c.sfx.play("place", 0, 0.7)
			if d[1] == "landing_pad": c.ui.tip("Call your ship from anywhere near this pad and it lands here.")
			else: c.ui.tip("This is the %s of your %s. You can always bring it back here." % ["dock" if Pads.WET.has(d[1]) else "pad", Data.item_name(d[1])])
		"garage_home":
			_wave(str(d))
		_: return false
	return true

func _drop(id: String) -> void:
	if pads.has(id) and pads[id].get("node"): pads[id].node.queue_free()

func step(dt: float) -> void:
	var v: View = c.view
	_wait -= dt
	var look := _wait <= 0
	if look: _wait = 0.25
	for id in pads:
		var q: Dictionary = pads[id]
		var on: bool = q.b == v.body and (v.loc(q.pos) - v.cam.position).length() < SEEN
		if on and not q.get("node"):
			q.node = MeshInstance3D.new()
			q.node.mesh = mesh(q.item)
			q.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(q.node)
		if q.get("node"):
			q.node.visible = on
			if on: q.node.transform = v.appear(q.b, q.pos) * Transform3D(Basis(Vector3.UP, q.yaw), Vector3(0, 0.012 if q.cells.size() else 0.0, 0))
	if look: _reach()

## What the player can do where they stand.
func _reach() -> void:
	near = ""
	var p: Player = c.player
	if p.veh != "" or c.view.body < 0 or c.ui.name_ != "":
		_say("")
		return
	var least := INF
	for id in pads:
		var q: Dictionary = pads[id]
		if q.b != c.view.body or q.owner != c.my_id: continue
		var d: Vector3 = c.view.loc(q.pos) - p.l
		var h := Pads.half(q.item)
		var off := Vector2(d.x, d.z).length() - h.y - (3.5 if q.cells.size() else 6.5)
		if off < 0 and absf(d.y) < 4.0 and off < least:
			least = off
			near = id
	if near == "" or c.ents.nearest_ship(p.l, 8.0) != "":
		near = ""
		_say("")
	elif pads[near].veh == "": _say("[key:P] Pick up the landing pad")
	else: _say("[key:F] Bring the %s here    [key:P] Pack up" % Data.item_name(pads[near].item))

func _say(t: String) -> void:
	if t == _hint: return
	_hint = t
	if hint:
		hint.queue_free()
		hint = null
	if t == "": return
	hint = CenterContainer.new()
	hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	hint.anchor_top = 0.62
	hint.anchor_bottom = 0.62
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_child(Kit.keys(t))
	c.ui.hud.add_child(hint)

func key(k: Key) -> bool:
	if near == "" or c.player.veh != "": return false
	if k == KEY_F and pads[near].veh != "": Net.act("garage_call", [near])
	elif k == KEY_P: Net.act("garage_pack", [near])
	else: return false
	return true

# ------------------------------------------------------------------ for pilots
## The closest free landing pad or yard of a town around a flying ship: {} or the pad.
func landing(p: Player, reach: float) -> Dictionary:
	var best := {}
	if p.view.body < 0: return best
	for q in pads.values() + Pads.yards(p.view.body):
		if q.item != "landing_pad" or q.b != p.view.body: continue
		var d: Vector3 = p.view.loc(q.pos) - p.l
		var off := Vector2(d.x, d.z).length()
		if off > reach: continue
		var free := true
		for s in c.ents.ships.values(): if s.b == q.b and s.id != p.veh and p.view.loc(s.pos).distance_to(p.view.loc(q.pos)) < 12.0: free = false
		if free:
			reach = off
			best = q
	return best

# ------------------------------------------------------------------ looks
func _wave(id: String) -> void:
	if not pads.has(id) or pads[id].b != c.view.body: return
	var q: Dictionary = pads[id]
	var h := Pads.half(q.item)
	var m := MeshInstance3D.new()
	var s := BoxMesh.new()
	s.size = Vector3(h.x * 2 + 1, 0.08, h.y * 2 + 1)
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.36, 0.88, 1.0, 0.8)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.position = c.view.loc(q.pos) + Vector3(0, 0.1, 0)
	m.rotation.y = q.yaw
	var t := m.create_tween().set_parallel()
	t.tween_property(m, "position:y", m.position.y + 3.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.9)
	t.chain().tween_callback(m.queue_free)

static func mesh(item: String) -> ArrayMesh:
	if not made.has(item): made[item] = (_landing() if item == "landing_pad" else (_dock() if item == "otter" else (_dock(Curved.WHITE, Hull.ORANGE, Hull.DARK) if Pads.WET.has(item) else _bay()))).mesh()
	return made[item]

static func _post(h: Hull, at: Vector3, tall: float) -> void:
	h.box(at + Vector3(0, 0.12, 0), Vector3(0.42, 0.24, 0.42), Hull.DARK, 0.05)
	h.box(at + Vector3(0, tall * 0.5, 0), Vector3(0.2, tall, 0.2), Hull.LIGHT, 0.04)
	h.box(at + Vector3(0, tall * 0.55, 0), Vector3(0.24, 0.14, 0.24), Hull.ORANGE, 0.02)
	h.lamp(at + Vector3(0, tall + 0.09, 0), Vector3(0.26, 0.18, 0.26))

## Where a rover or a hovercraft stands: tracks, a frame, lamps at the corners and a small console.
static func _bay() -> Hull:
	var h := Hull.new()
	h.pair(func() -> void:
		h.box(Vector3(2.28, 0.02, 0), Vector3(0.14, 0.05, 5.9), Hull.ORANGE, 0.0)
		h.box(Vector3(1.25, 0.015, 0.2), Vector3(0.8, 0.04, 5.2), Hull.LIGHT, 0.0)
		for i in 9: h.box(Vector3(1.25, 0.035, -2.2 + i * 0.6), Vector3(0.8, 0.03, 0.12), Hull.DARK, 0.0)
		h.slab(Vector3(0, 0.02, -2.95), Vector3(0, 0.02, -2.6), 0.03, Vector3(0.55, 0.02, -2.4), Vector3(0.55, 0.02, -2.05), 0.03, Hull.AMBER, Vector3.UP, Hull.GLOW)
		_post(h, Vector3(2.2, 0, -3.2), 0.55)
		_post(h, Vector3(2.2, 0, 3.2), 0.55))
	h.box(Vector3(0, 0.02, 3.2), Vector3(3.9, 0.05, 0.14), Hull.ORANGE, 0.0)
	# the console
	h.box(Vector3(2.2, 0.42, 2.3), Vector3(0.3, 0.84, 0.5), Hull.MID, 0.06)
	h.box(Vector3(2.2, 0.96, 2.3), Vector3(0.42, 0.34, 0.7), Hull.LIGHT, 0.06)
	h.box(Vector3(2.42, 0.98, 2.3), Vector3(0.04, 0.22, 0.54), Color(0.36, 0.88, 1.0), 0.0, Hull.GLOW)
	h.box(Vector3(1.98, 0.98, 2.3), Vector3(0.04, 0.22, 0.54), Color(0.36, 0.88, 1.0), 0.0, Hull.GLOW)
	return h

## A floating frame, open at the front. y 0 is the surface of the water.
static func _dock(float_ := Color("3f86a6"), gold := Color("d9952a"), deep := Color("24506b")) -> Hull:
	var h := Hull.new()
	h.pair(func() -> void:
		for i in 3: h.loft([[-4.2 + i * 2.9, 0.7, 0.5, -0.08, 2.3, 0.12], [-3.95 + i * 2.9, 0.95, 0.66, -0.08, 2.3, 0.16], [-1.75 + i * 2.9, 0.95, 0.66, -0.08, 2.3, 0.16], [-1.5 + i * 2.9, 0.7, 0.5, -0.08, 2.3, 0.12]], float_ if i != 1 else gold)
		h.box(Vector3(2.3, 0.3, 0.05), Vector3(0.7, 0.1, 8.2), Hull.MID, 0.03)
		h.box(Vector3(1.9, 0.3, 0.05), Vector3(0.08, 0.14, 8.2), gold, 0.0)
		_post(h, Vector3(2.35, 0.3, -3.8), 0.9)
		_post(h, Vector3(2.35, 0.3, 4.0), 0.9))
	h.loft([[4.1, 5.2, 0.5, -0.08, 0, 0.12], [4.35, 5.5, 0.66, -0.08, 0, 0.16], [4.9, 5.5, 0.66, -0.08, 0, 0.16], [5.1, 5.2, 0.5, -0.08, 0, 0.12]], deep)
	h.box(Vector3(0, 0.3, 4.6), Vector3(5.3, 0.1, 0.7), Hull.MID, 0.03)
	return h

## Rings and marks for ships, with a mast at every corner.
static func _landing() -> Hull:
	var h := Hull.new()
	for q in [[6.9, 0.42, 40, Hull.ORANGE], [4.4, 0.16, 32, Hull.LIGHT]]:
		for i in q[2]:
			if q[2] == 40 and i % 10 == 0: continue # gaps on the four sides
			h.t = Transform3D(Basis(Vector3.UP, TAU * i / q[2]), Vector3.ZERO)
			h.box(Vector3(0, 0.02, -q[0]), Vector3(TAU * q[0] / q[2] * 0.97, 0.05, q[1]), q[3], 0.0)
	for i in 4:
		h.t = Transform3D(Basis(Vector3.UP, TAU * i / 4.0), Vector3.ZERO)
		h.pair(func() -> void: h.slab(Vector3(0, 0.02, -6.2), Vector3(0, 0.02, -5.7), 0.035, Vector3(0.8, 0.02, -7.0), Vector3(0.8, 0.02, -6.5), 0.035, Hull.AMBER, Vector3.UP, Hull.GLOW))
		h.box(Vector3(0, 0.02, -7.9), Vector3(12.6, 0.05, 0.12), Hull.ORANGE, 0.0)
		# a mast at the corner
		h.box(Vector3(8.0, 0.3, 8.0), Vector3(0.9, 0.6, 0.9), Hull.DARK, 0.1)
		h.box(Vector3(8.0, 1.5, 8.0), Vector3(0.34, 1.9, 0.34), Hull.LIGHT, 0.06)
		h.box(Vector3(8.0, 1.6, 8.0), Vector3(0.42, 0.24, 0.42), Hull.ORANGE, 0.03)
		h.box(Vector3(8.0, 2.5, 8.0), Vector3(0.6, 0.16, 0.6), Hull.DARK, 0.04)
		h.lamp(Vector3(8.0, 2.72, 8.0), Vector3(0.4, 0.3, 0.4))
	h.t = Transform3D()
	# the landing mark in the middle
	h.pair(func() -> void: h.box(Vector3(1.25, 0.02, 0), Vector3(0.55, 0.05, 3.6), Hull.LIGHT, 0.0))
	h.box(Vector3(0, 0.02, 0), Vector3(1.95, 0.05, 0.55), Hull.LIGHT, 0.0)
	h.drum(Vector3(0, 0.02, 0), Vector3.UP, 3.1, 0.03, 24, Hull.BLACK)
	return h
