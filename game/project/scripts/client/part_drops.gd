extends ClientPart
## Things that lie on the ground, as everybody near sees them. Rules: server/part_drops.gd.

const FAR := 40.0 ## not drawn beyond this
const LIVELY := 18.0 ## turning and bobbing up to here
const FLY := 0.32

var there := {} ## id -> {"node", "pos", "from", "t"}
var flying := [] ## [node, from where, peer, time] on the way into somebody's bag
var looks := {} ## item -> MeshInstance3D to copy

func reset() -> void:
	for id in there: there[id].node.queue_free()
	for f in flying: f[0].queue_free()
	there.clear()
	flying.clear()

func msg(kind: String, data: Variant) -> bool:
	if kind != "drops": return false
	for e in data[0]:
		if not there.has(e[0]): there[e[0]] = {"node": _node(e[4], e[5]), "t": 0.0 if not e[6].is_empty() else 9.0, "from": e[6], "n": e[5]}
		var o: Dictionary = there[e[0]]
		if o.n != e[5]:
			o.node.queue_free()
			o.node = _node(e[4], e[5])
			o.n = e[5]
		o.pos = [e[1], e[2], e[3]]
		o.turn = fmod(float(e[0]) * 2.4, TAU)
	for e in data[1]:
		if not there.has(e[0]): continue
		var o: Dictionary = there[e[0]]
		there.erase(e[0])
		if e[1] != 0 and o.node.visible: flying.append([o.node, o.pos, e[1], 0.0])
		else: o.node.queue_free()
	return true

## Materials that the sun doesn't light get a copy of their own, to be tinted. What glows stays as it is.
static func tint(m: MeshInstance3D) -> bool:
	var mat := m.material_override as StandardMaterial3D
	if mat == null or mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED: return false
	m.material_override = mat.duplicate()
	m.set_meta("tint", true)
	return true

## A small copy of the item, two or three when there are more. Mesh and material are shared by all of a kind.
func _node(item: String, n: int) -> Node3D:
	if not looks.has(item):
		var m := Avatar.held_mesh(item, 0.27)
		tint(m)
		m.visibility_range_end = FAR
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3.ZERO
		if m.mesh is ArrayMesh: m.position = -(m.transform * m.mesh.get_aabb()).get_center()
		looks[item] = m
	var root := Node3D.new()
	for i in (1 if n < 2 else 2 if n < 17 else 3):
		var m: MeshInstance3D = looks[item].duplicate()
		m.position += [Vector3.ZERO, Vector3(0.09, 0.07, 0.07), Vector3(-0.08, 0.12, -0.06)][i]
		root.add_child(m)
	add_child(root)
	return root

func step(dt: float) -> void:
	if there.is_empty() and flying.is_empty(): return
	var v: View = c.view
	var light := Color.WHITE * clampf(maxf(0.28 + v.day * 0.66, c.held_light.on_hand), 0, 1)
	light.a = 1.0
	for m in looks.values(): if m.has_meta("tint"): m.material_override.albedo_color = light
	for o in there.values():
		var at: Vector3 = v.loc(o.pos)
		o.node.visible = at.distance_to(c.player.l) < FAR + 4.0 and v.body >= 0
		if not o.node.visible: continue
		if o.t < FLY: # thrown: a small arc
			o.t += dt
			if o.t >= FLY: c.ents.nature.plunge(at, 0.6)
			var k: float = minf(o.t / FLY, 1.0)
			at = v.loc(o.from).lerp(at, k) + Vector3(0, sin(k * PI) * 0.35, 0)
		elif at.distance_to(c.player.l) < LIVELY: o.turn += dt * 1.3
		o.node.position = at + Vector3(0, 0.27 + sin(o.turn * 1.7) * 0.05, 0)
		o.node.rotation.y = o.turn
	for i in range(flying.size() - 1, -1, -1):
		var f: Array = flying[i]
		f[3] += dt / 0.16
		if f[3] >= 1.0:
			c.ents.nature.twinkle(f[0].position, Color("#ffe9a0"), 3, 0.25)
			f[0].queue_free()
			flying.remove_at(i)
			continue
		var to: Vector3 = c.player.l if f[2] == c.me else c.ents.people[f[2]].node.position if c.ents.people.has(f[2]) else v.loc(f[1])
		f[0].position = v.loc(f[1]).lerp(to + Vector3(0, 0.9, 0), f[3])
		f[0].scale = Vector3.ONE * (1.0 - f[3] * 0.6)

func _exit_tree() -> void: for m in looks.values(): m.free()

# ------------------------------------------------------------------ Q
func _drop(i: int, all: bool) -> void:
	var it = c.ui.slot_item(i)
	if it == null: return
	Net.act("drop", [i, it[1] if all else 1])
	c.sfx.play("pop", -10, 0.8)

func key(k: Key) -> bool:
	if k != KEY_Q or c.player.veh != "": return false
	_drop(c.player.slot, Input.is_key_pressed(KEY_CTRL))
	c.player.hand_swing = 1.0
	return true

func _input(e: InputEvent) -> void: # Q over an item in the open bag
	if not e is InputEventKey or not e.pressed or e.echo or c.ui.name_ != "bag" or (e.physical_keycode if e.physical_keycode else e.keycode) != KEY_Q: return
	if get_viewport().gui_get_focus_owner() is LineEdit: return
	var q := get_viewport().gui_get_hovered_control()
	if not q is Slot: return
	c.ui.carry = {}
	_drop(q.index, e.ctrl_pressed)
	get_viewport().set_input_as_handled()
