extends ClientPart
## Draws the things of server/part_spots.gd and lets the player use the nearest one with F. Shapes: spot_art.gd.

const FAR := {"board": 90.0} ## others are drawn as far as the server tells about them
var there := {} ## id -> what the server said, with "node"
var near := {}
var look_at := 0.0

func reset() -> void:
	for id in there: there[id].node.queue_free()
	there.clear()
	near = {}

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"spot":
			if there.has(d.id): there[d.id].node.queue_free()
			d.node = SpotArt.node(d.kind)
			d.node.visible = false
			if d.get("look", {}).get("smoke", false) and not d.has("space"):
				var up := _smoke()
				up.scale = Vector3.ONE / d.node.scale.x
				d.node.add_child(up)
			if d.has("sign"):
				var t := Label3D.new()
				t.text = d.name
				t.font_size = 48
				t.pixel_size = 0.0027 * (float(d.sign[2]) if d.sign.size() > 2 else 1.0)
				t.outline_size = 0
				t.modulate = Color("#1b2140")
				t.position = Vector3(0, d.sign[0], d.sign[1]) / 16.0
				t.visibility_range_end = 40.0
				d.node.add_child(t)
			add_child(d.node)
			there[d.id] = d
		"spot_gone":
			if there.has(d): there[d].node.queue_free()
			if near.get("id", "") == d: near = {}
			there.erase(d)
		"spot_took":
			c.sfx.play("chime", -8, 1.3)
			c.ui.tip("Found: " + (str(d[1]) if d[1] else "something"))
		_: return false
	return true

## One of this shape that is there now, or {}. For films and parts that want to point at something.
func one(kind: String) -> Dictionary:
	for d in there.values(): if d.kind == kind: return d
	return {}

func step(dt: float) -> void:
	if there.is_empty(): return
	look_at -= dt
	var best := 1e9
	if look_at <= 0: near = {}
	for d in there.values():
		var at: Vector3
		if d.has("space"):
			d.node.visible = c.view.body < 0
			at = c.view.loc(d.space) if c.view.body < 0 else Vector3.ZERO
		else:
			d.node.visible = c.view.body == int(d.b)
			at = c.view.loc([d.x, d.y, d.z]) if d.node.visible else Vector3.ZERO
		if not d.node.visible: continue
		var far: float = at.distance_to(c.player.l)
		if d.kind in FAR and far > FAR[d.kind]: d.node.visible = false
		d.node.position = at
		d.node.rotation.y = d.get("yaw", 0.0)
		if d.has("solid") and far < 4.0 and c.player.veh == "" and absf(at.y - c.player.l.y) < 2.0:
			var out := Vector2(c.player.l.x - at.x, c.player.l.z - at.z)
			var gap: float = float(d.solid) - out.length()
			if gap > 0.0 and out.length() > 0.01:
				c.player.l.x += out.normalized().x * gap
				c.player.l.z += out.normalized().y * gap
		if look_at <= 0 and d.has("hint") and far < minf(best, float(d.get("reach", 3.6))):
			best = far
			near = d
	if look_at <= 0: look_at = 0.12

## A column that can be seen from far away. One draw, moved by the shader only.
static var puffs: MultiMesh
static func _smoke() -> MultiMeshInstance3D:
	if puffs == null:
		puffs = MultiMesh.new()
		puffs.transform_format = MultiMesh.TRANSFORM_3D
		puffs.use_colors = true
		puffs.mesh = BoxMesh.new()
		puffs.mesh.material = ShaderMaterial.new()
		puffs.mesh.material.shader = preload("res://shaders/smoke.gdshader")
		puffs.instance_count = 26
		for i in 26: puffs.set_instance_color(i, Color(i / 26.0, fposmod(i * 0.618, 1.0), fposmod(i * 0.755, 1.0)))
		for i in 26: puffs.set_instance_transform(i, Transform3D())
	var n := MultiMeshInstance3D.new()
	n.multimesh = puffs
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-14, -1, -14), Vector3(28, 40, 28))
	n.position.y = 0.8
	return n

func says(_t: Dictionary, _i: Dictionary) -> String: return "[key:F] " + near.hint if near.has("hint") else ""

func key(k: Key) -> bool:
	if k != KEY_F or near.is_empty() or (c.player.veh != "" and not near.has("space")): return false
	Net.act("spots_use", [near.id])
	c.player.hand_swing = 0.7
	return true
