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
			if d.get("look", {}).get("smoke", false) and not d.has("space"): d.node.add_child(_smoke())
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
		if look_at <= 0 and d.has("hint") and far < minf(best, float(d.get("reach", 3.6))):
			best = far
			near = d
	if look_at <= 0: look_at = 0.12

## A thin column that can be seen from far away. One draw, nothing on the processor.
func _smoke() -> GPUParticles3D:
	var n := GPUParticles3D.new()
	var how := ParticleProcessMaterial.new()
	how.direction = Vector3(0.12, 1, 0.05)
	how.spread = 5.0
	how.initial_velocity_min = 2.2
	how.initial_velocity_max = 3.2
	how.gravity = Vector3(0.25, 0.1, 0.1)
	how.angular_velocity_min = -40.0
	how.angular_velocity_max = 40.0
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	grow.curve.add_point(Vector2(0, 0.25))
	grow.curve.add_point(Vector2(0.7, 1.0))
	grow.curve.add_point(Vector2(1, 0.0))
	how.scale_curve = grow
	n.process_material = how
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 1.3
	var look := StandardMaterial3D.new()
	look.albedo_color = Color("#6d6a75")
	look.roughness = 1.0
	cube.material = look
	n.draw_pass_1 = cube
	n.amount = [9, 13, 16, 16][Quality.level]
	n.lifetime = 8.0
	n.visibility_aabb = AABB(Vector3(-8, -1, -8), Vector3(16, 34, 16))
	n.position = Vector3(0, 1.0, 0)
	return n

func says(_t: Dictionary, _i: Dictionary) -> String: return "[key:F] " + near.hint if near.has("hint") else ""

func key(k: Key) -> bool:
	if k != KEY_F or near.is_empty() or (c.player.veh != "" and not near.has("space")): return false
	Net.act("spots_use", [near.id])
	c.player.hand_swing = 0.7
	return true
