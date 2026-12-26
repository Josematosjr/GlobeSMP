class_name PlayerHands
extends PlayerDrive
## Hands: aiming, mining, building, using things, and the item held in front of the eyes.

var dig := 0.0
var dig_at := Vector3i(0, -99, 0)
var wait := 0.0
var use_wait := 0.0
var hit_wait := 0.0
var target := {}
var aim_ent := {}
var struck := -9.0 ## when the last hit landed
var armed := "?" ## what the marker is getting ready
var down_now := false ## the left mouse button, now and in the frame before
var was_down := false
var swing_time := 0.22 ## seconds for one swing of what is in the hand
var hand: Node3D
var hand_id := "?"
var hand_swing := 0.0
var _hand_look := Vector2.ZERO
var _sway := Vector2.ZERO
var _raise := 0.0
var outline: MeshInstance3D
var crack: MeshInstance3D
var cracks: Array = []
var dig_sound := 0.0

func _setup_hands() -> void:
	hand = Node3D.new()
	view.cam.add_child(hand)
	outline = MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 12:
		var a := i % 4
		var u := Vector2(a & 1, a >> 1)
		var p := [Vector3(0, u.x, u.y), Vector3(u.x, 0, u.y), Vector3(u.x, u.y, 0)][i / 4] as Vector3
		var d := [Vector3.RIGHT, Vector3.UP, Vector3.BACK][i / 4] as Vector3
		im.surface_add_vertex(p)
		im.surface_add_vertex(p + d)
	im.surface_end()
	outline.mesh = im
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.albedo_color = Color(0, 0, 0, 0.55)
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outline.material_override = om
	add_child(outline)
	crack = MeshInstance3D.new()
	crack.mesh = BoxMesh.new()
	for t in Tex.cracks():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = t
		m.uv1_scale = Vector3(3, 2, 1)
		cracks.append(m)
	add_child(crack)
	outline.visible = false
	crack.visible = false

func _hand(dt: float) -> void:
	hand.visible = veh == "" and third == 0 and not c.hide_ui
	var id: String = c.inv[slot][0] if c.inv.size() and c.inv[slot] else ""
	if id != hand_id:
		hand_id = id
		_raise = 1.0
		for ch in hand.get_children(): ch.queue_free()
		if id == "":
			var m := avatar.arm()
			m.rotation = Vector3(1.95, 0.3, 0.1)
			m.scale = Vector3.ONE * 0.42
			m.position = Vector3(0.1, -0.06, 0.08)
			hand.add_child(m)
		else:
			var m := Avatar.held_mesh(id, 0.24)
			if not m.mesh is BoxMesh: m.rotation = Vector3(0.05, 0.75, 0.15)
			else: m.rotation = Vector3(0.1, 0.6, 0)
			hand.add_child(m)
	for ch in hand.get_children():
		if ch.material_override is StandardMaterial3D: ch.material_override.albedo_color = Color.WHITE * clampf(maxf(0.28 + view.day * 0.66, c.held_light.on_hand), 0, 1)
	var s := sin((1.0 - hand_swing) * PI) if hand_swing > 0 else 0.0
	# the hand lags a little behind the eyes, walks along with the steps and dips when the item changes
	var turn := Vector2(angle_difference(_hand_look.x, yaw), pitch - _hand_look.y) / maxf(dt, 0.004)
	_hand_look = Vector2(yaw, pitch)
	_sway = _sway.lerp((turn * 0.012).limit_length(0.06), 1.0 - exp(-10.0 * dt))
	_raise = lerpf(_raise, 0.0, 1.0 - exp(-11.0 * dt))
	var a := _amp * (1.0 if c.opt.bob else 0.0)
	hand.position = Vector3(0.34 + sin(bob * 1.75) * 0.014 * a - s * 0.14 + _sway.x, -0.3 - absf(cos(bob * 1.75)) * 0.016 * a + s * 0.06 - _sway.y - _raise * 0.35 + clampf(_dip, -0.1, 0.05) * 0.4 + sin(c.now * 1.6) * 0.003, -0.55 - s * 0.16)
	hand.rotation = Vector3(-s * 0.9 - _sway.y * 0.8, s * 0.4 + _sway.x * 1.2, 0)
	if in_water and not ground and id == "" and vel.length() > 1.0: # a swimming stroke
		var t: float = c.now * 3.4
		hand.position += Vector3(-0.1 + sin(t) * 0.16, cos(t) * 0.05, -0.12 * cos(t))
		hand.rotation += Vector3(0, sin(t) * 0.5, 0)

## How ready the next hit is, 0 to 1. The server works out the same and decides the damage.
func charge() -> float: return Game.charge(held(), c.now - struck)

func _aim(dt: float) -> void:
	was_down = down_now
	down_now = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var id: String = c.inv[slot][0] if c.inv.size() > slot and c.inv[slot] else ""
	if id != armed:
		armed = id
		struck = c.now
		swing_time = 0.3 if held().get("tool") == "axe" else 0.22
	wait -= dt
	use_wait -= dt
	hit_wait -= dt
	hand_swing = maxf(0, hand_swing - dt / swing_time)
	target = {}
	aim_ent = {}
	outline.visible = false
	crack.visible = false
	if veh != "" or view.body < 0 or not c.playing(): return
	var from := eye()
	var d := look()
	target = world().raycast(view.ox, view.oz, from, d, Game.REACH - 1.0, false)
	var td: float = target.dist if target.has("dist") else Game.REACH - 1.0
	aim_ent = c.ents.pick(from, d, td)
	if not aim_ent.is_empty():
		_use_entity()
		return
	if target.has("x"):
		var o := Vector3(Space.wrap_dx(planet(), float(target.x) - view.ox), target.y, float(target.z) - view.oz)
		outline.visible = not c.hide_ui
		outline.position = o - Vector3.ONE * 0.002
		outline.scale = Vector3.ONE * 1.004
		target.at = o
	_mine(dt)
	_use()

func _mine(dt: float) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dig = 0.0
		dig_at.y = -99
		return
	if hand_swing <= 0 and (target.has("x") or hit_wait <= 0):
		hand_swing = 1.0
		avatar.swing = 1.0
		hit_wait = 0.3
	if not target.has("x"): return
	var at := Vector3i(target.x, target.y, target.z)
	if at != dig_at:
		dig_at = at
		dig = 0.0
	if wait > 0: return
	var no: String = c.guarded(target)
	if no != "":
		wait = 1.5
		c.ui.tip(no)
		return
	var bl: Dictionary = Data.blocks[target.id]
	var t := Game.break_time(bl, held(), c.creative())
	if t == INF: return
	dig += dt / maxf(t, 0.001)
	dig_sound -= dt
	if dig_sound <= 0:
		dig_sound = 0.22
		c.sfx.play(Sfx.block_sound(bl), -12, 0.75)
	if dig < 1.0:
		crack.visible = true
		crack.position = target.at + Vector3.ONE * 0.5
		crack.scale = Vector3.ONE * 1.006
		crack.material_override = cracks[clampi(int(dig * 6), 0, 5)]
		return
	dig = 0.0
	wait = 0.2 if c.creative() else 0.06
	c.sfx.play(Sfx.block_sound(bl), -3)
	c.ents.burst(target.at + Vector3.ONE * 0.5, Color(bl.get("color_top", bl.color)))
	world().set_block(target.x, target.y, target.z, Data.after(maxi(0, world().get_block(target.x, target.y, target.z))))
	Net.act("break", [target.x, target.y, target.z])

func _use() -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or use_wait > 0: return
	use_wait = 0.22
	var it := held()
	for q in c.parts: if q.use(target, it): return
	if it.has("apply") and not (target.has("x") and Data.blocks[target.id].has("use") and not crouching()):
		var t := target if it.apply != "liquid" else world().raycast(view.ox, view.oz, eye(), look(), Game.REACH - 1.0, true)
		if it.apply != "animal" and t.has("x"):
			hand_swing = 1.0
			avatar.swing = 1.0
			Net.act("apply", [t.x, t.y, t.z])
			if not it.has("places"): return
		elif not it.has("places"): return
	if target.has("x") and not crouching():
		var u: String = Data.blocks[target.id].get("use", "")
		if u == "crafting_table":
			use_wait = 0.5
			c.ui.open("bag")
			return
		if u != "":
			use_wait = 0.5
			Net.act("use", [target.x, target.y, target.z])
			return
	if float(it.get("food", 0)) > 0 and not it.has("places"):
		if c.stats.get("food", 20) < 19.9:
			use_wait = 1.0
			hand_swing = 1.0
			Net.act("eat", [])
		return
	if it.has("slot"):
		use_wait = 0.5
		Net.act("quick", [slot])
		return
	if not target.has("x"): return
	var n: Vector3 = target.normal
	var p := Vector3i(target.x, target.y, target.z)
	if Data.fills(target.id): p += Vector3i(n)
	if it.has("vehicle"):
		use_wait = 0.6
		Net.act("place", [p.x, p.y, p.z])
		return
	var id := Data.bid(it.get("places"))
	if id == 0: return
	var bl: Dictionary = Data.blocks[id]
	var at := Vector3(Space.wrap_dx(planet(), float(p.x) - view.ox), p.y, float(p.z) - view.oz)
	if bl.solid and at.x < l.x + 0.3 and at.x + 1 > l.x - 0.3 and at.z < l.z + 0.3 and at.z + 1 > l.z - 0.3 and at.y < l.y + 1.8 and at.y + 1 > l.y + 0.001: return
	var old := world().get_block(p.x, p.y, p.z)
	if old < 0 or Data.fills(old): return
	var turn := posmod(roundi(yaw / (PI / 2)), 4) # turn 0 faces a player who looks north
	id = Data.turned(id, turn)
	world().set_block(p.x, p.y, p.z, id)
	hand_swing = 1.0
	avatar.swing = 1.0
	c.sfx.play("place", -4, 0.9)
	Net.act("place", [p.x, p.y, p.z, turn])

func _use_entity() -> void:
	var ready := charge()
	# every click hits at once, holding the button hits each time the marker is full
	if aim_ent.kind == "animal" and down_now and hit_wait <= 0 and (ready >= 1.0 or not was_down):
		hit_wait = 0.1
		hand_swing = 1.0
		avatar.swing = 1.0
		c.sfx.play("swish", lerpf(-22, -9, ready), lerpf(1.5, 1.0, ready))
		Net.act("hit", [aim_ent.id])
		struck = c.now
		for q in c.parts: q.attack(aim_ent, held())
	if aim_ent.kind == "animal" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and use_wait <= 0 and held().has("apply"):
		use_wait = 0.3
		hand_swing = 1.0
		avatar.swing = 1.0
		Net.act("apply", [aim_ent.id])
	if aim_ent.kind == "ship" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and use_wait <= 0:
		use_wait = 0.6
		Net.act("board", [aim_ent.id])
