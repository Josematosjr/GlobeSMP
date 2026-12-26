class_name HeldLight
extends Node3D
## Torches, lanterns and everything else that glows light up the land around whoever carries them.
## The ground works it out in its shader (held.gdshaderinc) from up to four lights. People, animals and
## ships get the two nearest as small lamps without shadows.

const MOST := 4 ## the shader reads this many
const LAMPS := 2
const FAR := 90.0 ## other people's lights further away than this are left out
var c
var on_hand := 0.0 ## how bright our own light makes the thing we hold
var lamps: Array[OmniLight3D] = []
var spots: Array[Vector4] = []
var _on := false

func setup(client) -> void:
	c = client
	for i in LAMPS:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.86, 0.68)
		o.light_cull_mask = 1 # land is on layer 2, see render.cpp
		o.light_specular = 0.2
		o.omni_attenuation = 0.35 # even close by, or sleeves burn out to white
		o.visible = false
		add_child(o)
		lamps.append(o)

## From 0 to 1: the light level of the block this item places.
static func glow(id: String) -> float:
	var it: Dictionary = Data.item(id) if id != "" else {}
	return Data.blocks[it.block].light / 15.0 if it.has("block") else 0.0

func step() -> void:
	spots.clear()
	on_hand = 0.0
	if c.state == "play" and c.player.pos_ok and c.view.body >= 0:
		var p: Player = c.player
		var eye: Vector3 = c.view.cam.position
		if p.veh == "" and c.inv.size() > p.slot and c.inv[p.slot]:
			on_hand = glow(c.inv[p.slot][0])
			if on_hand > 0.0: _add(p.eye() + Vector3(cos(p.yaw), -0.6, -sin(p.yaw)) * 0.3, on_hand)
		for b in c.part("games").boards.values(): # the lantern on a table people play at
			if b.visible and spots.size() < MOST and b.position.distance_squared_to(eye) < 40.0 * 40.0: _add(b.position + Vector3(0, 1.25, 0), 0.75)
		var mine := spots.size()
		for id in c.ents.people:
			var q: Dictionary = c.ents.people[id]
			if q.hand == "" or not q.node.visible: continue
			var g := glow(q.hand)
			if g <= 0.0: continue
			var at: Vector3 = q.node.position + q.node.basis * Vector3(0.4, 1.2, -0.3)
			var d := at.distance_squared_to(eye)
			if d > FAR * FAR: continue
			var i := mine
			while i < spots.size() and _off(spots[i], eye) <= d: i += 1
			if i < MOST:
				spots.insert(i, Vector4(at.x, at.y, at.z, g))
				if spots.size() > MOST: spots.pop_back()
	if spots.is_empty() and not _on: return
	_on = not spots.is_empty()
	var m := Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)
	for i in spots.size(): m[i] = spots[i]
	RenderingServer.global_shader_parameter_set("g_held", m)
	for i in LAMPS:
		var o := lamps[i]
		o.visible = i < spots.size()
		if not o.visible: continue
		var s := spots[i]
		o.position = Vector3(s.x, s.y, s.z)
		o.omni_range = s.w * 15.0
		o.light_energy = (0.5 if c.view.old_gpu else 0.8) * s.w

func _add(at: Vector3, g: float) -> void: spots.append(Vector4(at.x, at.y, at.z, g))
static func _off(s: Vector4, eye: Vector3) -> float: return Vector3(s.x, s.y, s.z).distance_squared_to(eye)
