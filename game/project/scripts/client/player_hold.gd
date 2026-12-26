class_name PlayerHold
extends PlayerDrive
## What the player sees of their own hand: always the character's own arm with its sleeve, the thing in its fist, and
## how both move. A swing starts with hand_swing = 1.0 (and avatar.swing = 1.0 for everybody else) and takes swing_time
## seconds. Everything hangs on the camera: hand (sways and bobs) > rig (swings) > arm and item.

const FIST := Vector3(-0.06, 0.07, -0.08) ## where the fist is, seen from the hand node
const SHOULDER := Vector3(0.23, -0.07, 0.3) ## the arm comes from here, outside the picture, so its end never shows
const SIZE := 0.58 ## of the arm compared to the body
const BIG := {"pickaxe": 0.84, "axe": 0.84, "shears": 0.95, "sword": 1.0, "hammer": 0.74, "spade": 0.84, "saw": 0.86, "drill": 0.88} ## of tools in the own hand, others 0.9

var hand: Node3D
var rig: HandRig
var hand_lamp: OmniLight3D ## a soft light from the eyes, so hand and tool stay readable in the shade
var hand_id := "?"
var plate: Dining.Plate ## in front of the player while they eat from a dish
var hand_swing := 0.0
var digs := false ## at work on a block right now
var swing_time := 0.3 ## seconds for one swing; whoever starts a swing may set it for the item in the hand
var _hand_look := Vector2.ZERO
var _sway := Vector2.ZERO
var _sway_v := Vector2.ZERO
var _raise := Vector2.ZERO ## a new thing in the hand comes up from below and a little too far
var _mouth := Vector2.ZERO ## how close the hand is to the mouth, and its speed
var _ready_low := 0.0 ## the weapon hangs lower until the next full hit is ready

## Arm and item, also used for pictures without a player.
class HandRig extends Node3D:
	const FORK := 0.62 ## of its size on the table
	var arm: MeshInstance3D
	var hold: MeshInstance3D ## the fingers around the handle
	var item := Node3D.new()
	var trail := MeshInstance3D.new() ## a flat streak behind a fast tool
	var streak := Color.WHITE
	var lean := Basis() ## how the tool stands in the fist
	var lift := Vector3.ZERO ## a bucket hangs under the fist, so the arm is held higher
	var fist := Vector3.ZERO
	var run := 0.0 ## 0 to 1: how fast the motor of a saw or drill turns
	var _shake := 0.0
	var kind := "" ## empty, tool kinds, block, food, thing
	var worn := "?"
	var thing: MeshInstance3D ## what is held
	var base := Transform3D() ## its place in the fist

	func _init() -> void:
		add_child(item)
		add_child(trail)
		trail.top_level = false
		trail.mesh = ImmediateMesh.new()
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		trail.material_override = m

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
		_fist(_skin(a))

	## The colour at the end of the arm: skin, a glove or a suit.
	func _skin(a: Avatar) -> Color:
		var m := arm.mesh.surface_get_arrays(0)
		var tex: Texture2D = a.mat.get_shader_parameter("skin")
		var im: Image = tex.get_image() if tex else null
		if im == null: return Color("#e8b48c")
		var low := 9.0
		for v in m[Mesh.ARRAY_VERTEX]: low = minf(low, v.y)
		var at := Vector2.ZERO
		var n := 0
		for i in m[Mesh.ARRAY_VERTEX].size():
			if m[Mesh.ARRAY_VERTEX][i].y < low + 0.002 and m[Mesh.ARRAY_NORMAL][i].y < -0.8:
				at += m[Mesh.ARRAY_TEX_UV][i]
				n += 1
		var c := im.get_pixelv(Vector2i((at / maxi(n, 1)).clampf(0.0, 0.999) * Vector2(im.get_size())))
		return Color(c, 1.0) if c.a > 0.5 else Color("#e8b48c")

	## A square fist with four chunky fingers and a thumb. It stands around the handle: y is up along it.
	func _fist(c: Color) -> void:
		var s := Shaper.new()
		s.px = 0.029
		s.unit = s.px * 0.4
		var p := s.px
		var skin := {"c": c, "tone": 0.0}
		s.box(skin, Vector3(1.0, 0.0, 0.7) * p, Vector3(4.4, 5.4, 5.2) * p)
		for i in 4:
			var out: float = [0.0, 0.25, 0.2, -0.1][i]
			s.box({"c": c.lightened(0.05) if i % 2 else c, "tone": 0.0}, Vector3(-1.9 - out * 0.5, -2.05 + i * 1.36, 0.0) * p, Vector3(2.4 + out, 1.24, 5.4 + out) * p)
		s.box({"c": c.lightened(0.1), "tone": 0.0}, Vector3(-0.5, 1.9, 3.3) * p, Vector3(4.4, 1.6, 1.8) * p, 0, Vector3(0, 0, 0.18))
		s.finish()
		if hold == null:
			hold = MeshInstance3D.new()
			hold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			item.add_child(hold)
			_mark(hold)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/beast.gdshader")
		mat.set_shader_parameter("coat", ImageTexture.create_from_image(Coat.new().paint(s)))
		hold.mesh = Shaper.mesh(s.arrays(false))
		hold.material_override = mat
		hold.basis = Basis.from_euler(Vector3(-0.3, 0.55, 0.14))

	func take(id: String) -> void:
		for ch in item.get_children(): if ch != hold: ch.queue_free()
		kind = ToolArt.kind_of(id)
		lift = Vector3(-0.03, 0.2, -0.06) if kind == "bucket" else Vector3.ZERO
		thing = null
		if id == "": return
		if Dining.is_dish(id):
			kind = "fork"
			thing = Dining.fork(Dining.of(id))
			_mark(thing)
			_mark(thing.get_child(0))
			item.add_child(thing)
			return
		var m := Avatar.held_mesh(id, 0.24)
		var it: Dictionary = Data.item(id)
		if kind == "bucket": m.transform = Transform3D(Basis.from_euler(Vector3(0.1, 0.9, 0.0)).scaled(Vector3.ONE * 0.85), Vector3(0, -0.02, 0))
		elif kind in ToolArt.PACKS:
			kind = "thing"
			m.transform = Transform3D(Basis.from_euler(Vector3(0.15, 0.5, 0)) * Basis.from_scale(m.scale * 1.35), Vector3(-0.03, 0.2, -0.05))
		elif kind != "": # upright in the fist, leaning ahead, seen a little from the side
			var made: Array = ToolArt.MADE.get(id.get_slice("_", 0), ToolArt.MADE.iron)
			streak = Color(made[1])
			lean = Basis.from_euler({"sword": Vector3(-0.5, 0.5, 0.22), "shears": Vector3(-0.5, 0.2, 0.12), "shovel": Vector3(-0.4, 0.3, 0.16), "spade": Vector3(-0.4, 0.3, 0.16), "hammer": Vector3(-0.25, 0.75, 0.16), "saw": Vector3(-0.95, 0.42, 0.2), "drill": Vector3(-1.2, 0.4, 0.12)}.get(kind, Vector3(-0.3, 0.55, 0.14)))
			var small := kind == "shears"
			m.transform = Transform3D(lean.scaled(Vector3.ONE * BIG.get(kind, 0.9)), lean.y * (0.13 if small else 0.03))
		elif m.mesh is BoxMesh:
			kind = "block"
			m.transform = Transform3D(Basis.from_euler(Vector3(0.12, 0.62, 0.0)), Vector3(-0.045, 0.152, -0.05))
		else:
			kind = "food" if float(it.get("food", 0)) > 0 else "thing"
			var plant: bool = it.has("block") or m.mesh is QuadMesh # held by the stem, the rest lies on the hand
			m.transform = Transform3D(Basis.from_euler(Vector3(-0.1 if plant else 0.15, 0.2 if m.mesh is QuadMesh else (0.6 if plant else 2.15), 0)) * Basis.from_scale(m.scale), Vector3.ZERO)
			var low: float = (m.transform * m.mesh.get_aabb()).position.y
			m.position = Vector3(-0.01, -low + (-0.05 if plant else 0.06), -0.02)
		_mark(m)
		item.add_child(m)
		thing = m
		base = m.transform

	## How far a blow is, for k from 0 to 1: a short windup, a very quick hit that goes too far, a springy way back.
	static func blow(k: float) -> float:
		if k <= 0.0 or k >= 1.0: return 0.0
		if k < 0.16: return -0.2 * sin(k / 0.16 * PI * 0.5)
		if k < 0.4: return lerpf(-0.2, 1.1, pow((k - 0.16) / 0.24, 1.5))
		var t := (k - 0.4) / 0.6
		return 1.1 * exp(-2.6 * t) * cos(t * 4.712)

	## Where arm and item are at that moment: [place of the rig, turn of the item].
	func pose(k: float) -> Array:
		var hit := blow(k)
		var wide := sin(clampf((k - 0.1) / 0.6, 0.0, 1.0) * PI)
		var turn := Vector3.ZERO
		var go := Vector3.ZERO
		match kind:
			"sword", "shears":
				turn = Vector3(-hit * 0.95, hit * 0.85, hit * 0.65)
				go = Vector3(-hit * 0.27, wide * 0.05 + hit * 0.02, -hit * 0.15)
			"pickaxe", "axe", "hoe":
				turn = Vector3(-hit * 1.3, hit * 0.34, wide * 0.12)
				go = Vector3(-hit * 0.17, wide * 0.09 - hit * 0.03, -hit * 0.14)
			"hammer": # slow and heavy: it comes from far up
				turn = Vector3(-hit * 1.5, hit * 0.3, wide * 0.1)
				go = Vector3(-hit * 0.18, wide * 0.15 - hit * 0.05, -hit * 0.16)
			"saw": go = Vector3(-0.1 - 0.05 * sin(_shake * 0.11), 0.05, -0.1) * run + Vector3(sin(_shake), cos(_shake * 1.3), 0) * 0.005 * run
			"drill": go = Vector3(-0.12, 0.05, -0.16 - 0.02 * sin(_shake * 0.17)) * run + Vector3(sin(_shake), cos(_shake * 1.3), 0) * 0.006 * run
			"shovel", "spade":
				turn = Vector3(-hit * 0.95, hit * 0.3, 0)
				go = Vector3(-hit * 0.14, -hit * 0.02, -hit * 0.26)
			"":
				turn = Vector3(-hit * 0.45, hit * 0.5, 0)
				go = Vector3(-hit * 0.2, hit * 0.1, -hit * 0.24)
			_:
				turn = Vector3(-hit * 0.55, hit * 0.3, 0)
				go = Vector3(-hit * 0.13, hit * 0.02, -hit * 0.2)
		var b := Basis.from_euler(turn * 0.35) # the arm turns a little in the shoulder, the rest is in the wrist
		return [Transform3D(b, SHOULDER - b * SHOULDER + go + lift), Basis.from_euler(turn * 0.75)]

	## k: how far the swing is, 0 to 1. mouth: how close to the mouth, 0 to 1, meal: seconds into eating, see meal.gd
	func swing(k: float, mouth := 0.0, meal := 0.0) -> void:
		var at := pose(k)
		var to: Transform3D = at[0]
		item.basis = at[1]
		if kind == "fork": # from the plate to the mouth and back
			var k_ := Meal.fork(meal)
			to = Transform3D(Basis.from_euler(Vector3(0.1 + 0.2 * k_, 0.4, 0.2 * k_)), to.origin + Vector3(-0.12, 0.05, -0.1).lerp(Vector3(-0.2, 0.12, 0.06), k_) * mouth)
			var y := Vector3(-0.8, -0.25, -0.55).slerp(Vector3(-0.8, 0.55, 0.0), k_).normalized() # where the prongs point
			var x := y.cross(Vector3(0, 1, 0.35)).normalized()
			thing.get_child(0).visible = Meal.loaded(meal)
			thing.transform = Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3.ONE * FORK), -y * 0.05)
		elif absf(mouth) > 0.001:
			var bite := Meal.push(meal)
			var turn := Vector3(0.1 + bite * 0.22, 0.5, 0.16 + bite * 0.1) * mouth
			to = Transform3D(Basis.from_euler(turn), to.origin + Vector3(-0.25, 0.03 + bite * 0.04, 0.09 + bite * 0.08) * mouth)
		if thing and kind in ["food", "thing", "block"]: thing.transform = Transform3D(Basis.from_scale(Vector3.ONE * (Meal.left(meal) if meal > 0.0 else 1.0)), Vector3.ZERO) * base
		transform = to
		_streak(k, to)

	## A crescent in three flat steps, along the way the tip has just gone.
	func _streak(k: float, now: Transform3D) -> void:
		var im: ImmediateMesh = trail.mesh
		im.clear_surfaces()
		trail.visible = kind in ["sword", "axe", "pickaxe", "shovel", "hoe", "hammer", "spade"] and k > 0.24 and k < 0.6
		if not trail.visible: return
		var from := maxf(0.17, k - 0.2 + maxf(0.0, k - 0.42) * 1.2)
		var to := minf(k, 0.42)
		if to - from < 0.02: return
		var tip: float = 0.79 * BIG.get(kind, 0.9)
		var back := now.affine_inverse()
		var fade := clampf((0.6 - k) / 0.16, 0.0, 1.0)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 13:
			var q := i / 12.0
			var at := pose(lerpf(from, to, q))
			var place: Transform3D = back * (at[0] as Transform3D) * Transform3D(at[1], fist)
			var wide := sin(q * PI * 0.5)
			im.surface_set_color(Color(streak.lerp(Color.WHITE, 0.4), (0.2 + 0.4 * floorf(q * 3.0) / 3.0) * fade))
			im.surface_add_vertex(place * (lean * Vector3(0, tip, 0)))
			im.surface_add_vertex(place * (lean * Vector3(0, tip - 0.34 * wide, 0)))
		im.surface_end()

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

## The plate in front of the player while they eat from a dish.
func _serve(id: String) -> void:
	var want := Dining.of(id) if Dining.is_dish(id) else ""
	if (plate.dish if plate else "") != want:
		if plate: plate.queue_free()
		plate = null
		if want != "":
			plate = Dining.Plate.new(want)
			view.cam.add_child(plate)
			plate.scale = Vector3.ONE * 0.5
			for m in plate.get_children(): rig._mark(m)
	if plate == null: return
	plate.left(Meal.left(meal) if meal > 0.0 else 0.001)
	plate.position = Vector3(-0.1, -0.235 - (1.0 - _mouth.x) * 0.25, -0.56)
	plate.rotation = Vector3(0.45, 0, 0)

func _hand(dt: float) -> void:
	hand.visible = veh == "" and third == 0 and not c.hide_ui and not busy_hands()
	hand_lamp.visible = hand.visible
	if not hand.visible: return _serve("")
	hand_lamp.light_energy = 0.02 if view.old_gpu else 0.08
	var id := in_hand()
	rig.dress(avatar)
	_serve(id)
	if id != hand_id:
		_raise = Vector2(1.0, 0.0)
		hand_id = id
		rig.take(id)
	_mouth = Beast.spring(_mouth, 1.0 if meal > 0.0 and meal < Game.MEAL - 0.12 else 0.0, 19.0, 0.55, minf(dt, 0.1))
	rig.run = lerpf(rig.run, 1.0 if digs and rig.kind in ToolArt.MOTOR else 0.0, 1.0 - exp(-9.0 * dt))
	rig._shake = fposmod(rig._shake + dt * 95.0, TAU * 1000.0)
	rig.swing(1.0 - hand_swing if rig.kind not in ToolArt.MOTOR and hand_swing > 0.0 and meal <= 0.0 else 0.0, _mouth.x, meal)
	# the hand lags a little behind the eyes, walks along with the steps and dips when the item changes
	var turn := Vector2(angle_difference(_hand_look.x, yaw), pitch - _hand_look.y) / maxf(dt, 0.004)
	_hand_look = Vector2(yaw, pitch)
	var late := (turn * 0.013).limit_length(0.075)
	var sx := Beast.spring(Vector2(_sway.x, _sway_v.x), late.x, 15.0, 0.5, minf(dt, 0.1))
	var sy := Beast.spring(Vector2(_sway.y, _sway_v.y), late.y, 15.0, 0.5, minf(dt, 0.1))
	_sway = Vector2(sx.x, sy.x)
	_sway_v = Vector2(sx.y, sy.y)
	_raise = Beast.spring(_raise, 0.0, 17.0, 0.52, minf(dt, 0.1))
	var wait := 1.0 - float(call("charge")) if has_method("charge") and rig.kind in ToolArt.KINDS else 0.0
	_ready_low = lerpf(_ready_low, clampf(wait, 0.0, 1.0), 1.0 - exp(-16.0 * dt))
	var a := _amp * (1.0 if c.opt.bob else 0.0)
	hand.position = Vector3(0.36 + sin(bob * 1.75) * 0.02 * a + _sway.x, -0.3 - absf(cos(bob * 1.75)) * 0.024 * a - _sway.y - _raise.x * 0.35 - _ready_low * 0.07 + clampf(_dip, -0.1, 0.05) * 0.4 + sin(c.now * 1.6) * 0.003, -0.56)
	hand.rotation = Vector3(-_sway.y * 0.9 - _ready_low * 0.12 - _raise.x * 0.4, _sway.x * 1.4, -_sway.x * 0.9)
	if in_water and not ground and id == "" and vel.length() > 1.0: # a swimming stroke
		var t: float = c.now * 3.4
		hand.position += Vector3(-0.1 + sin(t) * 0.16, cos(t) * 0.05, -0.12 * cos(t))
		hand.rotation += Vector3(0, sin(t) * 0.5, 0)
