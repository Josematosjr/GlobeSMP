class_name PlayerHold
extends PlayerDrive
## What the player sees of their own hand: the arm, the thing in it, and how both move.
## A swing starts with hand_swing = 1.0 (and avatar.swing = 1.0 for everybody else) and takes swing_time seconds.

var hand: Node3D
var hand_id := "?"
var hand_swing := 0.0
var swing_time := 0.22 ## seconds for one swing; whoever starts a swing may set it for the item in the hand
var _hand_look := Vector2.ZERO
var _sway := Vector2.ZERO
var _raise := 0.0

func _setup_hold() -> void:
	hand = Node3D.new()
	view.cam.add_child(hand)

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
