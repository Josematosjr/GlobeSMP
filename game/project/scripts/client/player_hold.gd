class_name PlayerHold
extends PlayerDrive
## What the player sees of their own hand: always the character's own arm with its sleeve, the thing in its fist, and
## how both move. A swing starts with hand_swing = 1.0 (and avatar.swing = 1.0 for everybody else) and takes swing_time
## seconds. Everything hangs on the camera: hand (sways and bobs) > rig (swings) > arm and item.

const FIST := Vector3(-0.06, 0.07, -0.08) ## where the fist is, seen from the hand node
const SHOULDER := Vector3(0.23, -0.07, 0.3) ## the arm comes from here, outside the picture, so its end never shows
const SIZE := 0.62 ## of the arm compared to the body

var hand: Node3D
var rig: HandRig
var hand_lamp: OmniLight3D ## a soft light from the eyes, so hand and tool stay readable in the shade
var hand_id := "?"
var hand_swing := 0.0
var swing_time := 0.22 ## seconds for one swing; whoever starts a swing may set it for the item in the hand
var _hand_look := Vector2.ZERO
var _sway := Vector2.ZERO
var _raise := 0.0
var _eating := 0.0 ## seconds left of eating
var _swing_was := 0.0
var _ready_low := 0.0 ## the weapon hangs lower until the next full hit is ready

## Arm and item, also used for pictures without a player.
class HandRig extends Node3D:
	var arm: MeshInstance3D
	var item := Node3D.new()
	var fist := Vector3.ZERO
	var kind := "" ## empty, tool kinds, block, food, thing
	var worn := "?"

	func _init() -> void: add_child(item)

	## Only the lamp of the hand shines on this layer.
	func _mark(m: MeshInstance3D) -> void: m.layers = 1 | 4

	## The look or the clothes changed.
	func dress(a: Avatar) -> void:
		var now := str(hash([a.look, a.gear, a.layers]))
		if now == worn or a.look.is_empty(): return
		worn = now
		if arm: arm.queue_free()
		arm = a.arm()
		var y := (SHOULDER - FIST).normalized()
		var x := (Vector3.RIGHT - y * y.x).normalized()
		var l: float = a.fig.d.al * Figure.S
		var reach := FIST.distance_to(SHOULDER) * 1.12 # every arm is long enough to leave the picture
		arm.basis = Basis(x * SIZE, y * reach / l, x.cross(y) * SIZE)
		arm.position = FIST + y * reach
		_mark(arm)
		add_child(arm)
		fist = FIST + y * 0.045
		item.position = fist

	func take(id: String) -> void:
		for ch in item.get_children(): ch.queue_free()
		kind = ToolArt.kind_of(id)
		if id == "": return
		var m := Avatar.held_mesh(id, 0.24)
		var it: Dictionary = Data.item(id)
		if kind != "": # upright in the fist, leaning ahead, seen a little from the side
			m.transform = Transform3D((Basis.from_euler({"sword": Vector3(-0.42, 0.5, 0.2), "shears": Vector3(-0.95, 0.35, 0.1), "shovel": Vector3(-0.5, 0.75, 0.16)}.get(kind, Vector3(-0.3, 0.55, 0.14)))).scaled(Vector3.ONE * 0.62), Vector3(0, -0.005, 0))
		elif m.mesh is BoxMesh:
			kind = "block"
			m.transform = Transform3D(Basis.from_euler(Vector3(0.12, 0.62, 0.0)), Vector3(-0.045, 0.152, -0.05))
		else:
			kind = "food" if float(it.get("food", 0)) > 0 else "thing"
			var plant: bool = it.has("block") or m.mesh is QuadMesh # held by the stem, the rest lies on the hand
			m.transform = Transform3D(Basis.from_euler(Vector3(-0.1 if plant else 0.15, 0.2 if m.mesh is QuadMesh else (0.6 if plant else 2.15), 0)) * Basis.from_scale(m.scale), Vector3.ZERO)
			var low: float = (m.transform * m.mesh.get_aabb()).position.y
			m.position = Vector3(-0.01, -low + (-0.05 if plant else 0.005), -0.02)
		_mark(m)
		item.add_child(m)

	## k: how far the swing is, 0 to 1. eat: strength of holding it to the mouth, t: a clock
	func swing(k: float, eat := 0.0, t := 0.0) -> void:
		var hit := sin(sqrt(k) * PI) # out fast, back slowly
		var wide := sin(k * k * PI)
		var turn := Vector3.ZERO
		var go := Vector3.ZERO
		match kind:
			"sword", "shears":
				turn = Vector3(-hit * 0.95, hit * 0.75, hit * 0.55)
				go = Vector3(-hit * 0.26, hit * 0.09 - wide * 0.05, -hit * 0.14)
			"pickaxe", "axe", "hoe":
				turn = Vector3(-hit * 1.25 + sin(k * TAU) * 0.1, hit * 0.34, wide * 0.1)
				go = Vector3(-hit * 0.17, hit * 0.13 - wide * 0.09, -hit * 0.12)
			"shovel":
				turn = Vector3(-hit * 0.95, hit * 0.3, 0)
				go = Vector3(-hit * 0.14, -hit * 0.02, -hit * 0.24)
			"":
				turn = Vector3(-hit * 0.5, hit * 0.55, 0)
				go = Vector3(-hit * 0.2, hit * 0.1, -hit * 0.2)
			_:
				turn = Vector3(-hit * 0.55, hit * 0.3, 0)
				go = Vector3(-hit * 0.13, hit * 0.02, -hit * 0.18)
		var b := Basis.from_euler(turn * 0.35) # the arm turns a little in the shoulder, the rest is in the wrist
		var to := Transform3D(b, SHOULDER - b * SHOULDER + go)
		item.basis = Basis.from_euler(turn * 0.75)
		if eat > 0.0:
			var bite := absf(sin(t * 15.0)) * 0.02
			to = to.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.12, 0.42, 0.1)), Vector3(-0.12, 0.03 + bite, 0.05)), eat)
		transform = to

func _setup_hold() -> void:
	hand = Node3D.new()
	view.cam.add_child(hand)
	rig = HandRig.new()
	hand.add_child(rig)
	hand_lamp = OmniLight3D.new()
	hand_lamp.light_cull_mask = 4
	hand_lamp.omni_range = 2.0
	hand_lamp.omni_attenuation = 0.3
	hand_lamp.light_specular = 0.3
	hand_lamp.light_color = Color(1.0, 0.95, 0.88)
	hand_lamp.position = Vector3(-0.35, 0.45, 0.1)
	view.cam.add_child(hand_lamp)

func _hand(dt: float) -> void:
	hand.visible = veh == "" and third == 0 and not c.hide_ui
	hand_lamp.visible = hand.visible
	if not hand.visible: return
	hand_lamp.light_energy = 0.08 + view.day * 0.27
	var id: String = c.inv[slot][0] if c.inv.size() and c.inv[slot] else ""
	rig.dress(avatar)
	if id != hand_id:
		_raise = 1.0
		_eating = 0.0
		hand_id = id
		rig.take(id)
	if hand_swing > _swing_was and rig.kind == "food" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): _eating = 0.7
	_swing_was = hand_swing
	_eating = maxf(0.0, _eating - dt)
	rig.swing(1.0 - hand_swing if hand_swing > 0.0 and _eating <= 0.0 else 0.0, smoothstep(0.0, 0.15, _eating) * smoothstep(0.7, 0.58, _eating), c.now)
	# the hand lags a little behind the eyes, walks along with the steps and dips when the item changes
	var turn := Vector2(angle_difference(_hand_look.x, yaw), pitch - _hand_look.y) / maxf(dt, 0.004)
	_hand_look = Vector2(yaw, pitch)
	_sway = _sway.lerp((turn * 0.012).limit_length(0.06), 1.0 - exp(-10.0 * dt))
	_raise = lerpf(_raise, 0.0, 1.0 - exp(-11.0 * dt))
	var wait := 1.0 - float(call("charge")) if has_method("charge") and rig.kind in ToolArt.KINDS else 0.0
	_ready_low = lerpf(_ready_low, clampf(wait, 0.0, 1.0), 1.0 - exp(-16.0 * dt))
	var a := _amp * (1.0 if c.opt.bob else 0.0)
	hand.position = Vector3(0.36 + sin(bob * 1.75) * 0.014 * a + _sway.x, -0.3 - absf(cos(bob * 1.75)) * 0.016 * a - _sway.y - _raise * 0.35 - _ready_low * 0.07 + clampf(_dip, -0.1, 0.05) * 0.4 + sin(c.now * 1.6) * 0.003, -0.56)
	hand.rotation = Vector3(-_sway.y * 0.8 - _ready_low * 0.12, _sway.x * 1.2, 0)
	if in_water and not ground and id == "" and vel.length() > 1.0: # a swimming stroke
		var t: float = c.now * 3.4
		hand.position += Vector3(-0.1 + sin(t) * 0.16, cos(t) * 0.05, -0.12 * cos(t))
		hand.rotation += Vector3(0, sin(t) * 0.5, 0)
