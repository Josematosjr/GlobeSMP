extends "res://scripts/client/intro/stage.gd"
## Evacuation bay 7: the last pod, one seat, and the goodbye through the glass.

const Props := preload("res://scripts/client/intro/props.gd")
const POD := Vector3(-2.6, 0.25, -5.0)
const RED := Color(1.0, 0.13, 0.1)
var hall: ShaderMaterial
var strips: ShaderMaterial
var pod: MeshInstance3D
var door: MeshInstance3D
var cabin: Node3D
var cabin_mat: ShaderMaterial
var sign_: Node3D
var guards := []
var family := {}
var key: OmniLight3D
var fill: OmniLight3D
var seat_lamp: OmniLight3D
var red_a: OmniLight3D
var red_b: OmniLight3D
var blast: MeshInstance3D
var glass: MeshInstance3D
var steam: MultiMeshInstance3D
var fog_burst: MultiMeshInstance3D

func build() -> void:
	env.background_color = Color(0.02, 0.005, 0.01)
	env.ambient_light_color = Color(0.36, 0.2, 0.28)
	env.ambient_light_energy = 0.4
	hall = make("block", {"up_col": Color(0.16, 0.03, 0.04), "power": 1.0, "cell": 1.0, "grain": 0.14})
	strips = make("block", {"power": 1.0, "grain": 0.0})
	var d := Color(0.23, 0.2, 0.25)
	for x in range(-18, 19, 3):
		for z in range(-15, 25, 3): brick(hall, Vector3(2.94, 0.6, 2.94), Vector3(x, -0.3, z), d.lightened(rng.randf() * 0.05))
	# ribs, wall panels and ceiling beams
	for z in range(-15, 25, 5):
		for s in [-1, 1]:
			brick(hall, Vector3(1.6, 15, 1.2), Vector3(s * 17.0, 7.5, z), d.lightened(0.05))
			brick(hall, Vector3(1.2, 8, 1.0), Vector3(s * 15.2, 12.6, z), d, 0, 0.0, 0.0, Vector3(0, 0, s * 0.7))
			for y in 5: brick(hall, Vector3(0.6, 2.7, 3.6), Vector3(s * (18.0 - 0.15 * (y % 2)), 1.5 + y * 2.9, z + 2.5), d.darkened(0.15 + rng.randf() * 0.2))
			brick(strips, Vector3(0.12, 0.22, 2.6), Vector3(s * 17.5, 5.9, z + 2.5), RED, 0, 0.0, 2.4)
			if rng.randf() < 0.6: brick(strips, Vector3(0.12, 1.6, 0.2), Vector3(s * 16.1, 3.4, z), RED, 0, 0.0, 2.0)
		brick(hall, Vector3(26, 1.0, 1.2), Vector3(0, 14.8, z), d)
		for x in [-8, 0, 8]: brick(strips, Vector3(3.0, 0.12, 0.3), Vector3(x + rng.randf_range(-1, 1), 14.2, z), RED, 0, 0.0, 2.6)
	brick(hall, Vector3(40, 0.6, 46), Vector3(0, 15.6, 4), d.darkened(0.4))
	for x in range(-16, 17, 4): # back wall
		for y in 5: brick(hall, Vector3(3.8, 2.9, 0.8), Vector3(x, 1.5 + y * 3.0, -16.4 + 0.3 * ((x / 4 + y) % 2)), d.darkened(rng.randf() * 0.3))
		if x % 8 == 0: brick(strips, Vector3(0.24, 9, 0.2), Vector3(x + 2, 7, -15.6), RED, 0, 0.0, 2.0)
		for y in [3, 9]: if rng.randf() < 0.7: brick(strips, Vector3(1.4, 0.35, 0.1), Vector3(x, y, -15.7), RED.lerp(Color(1, 0.5, 0.2), rng.randf()), 0, 0.0, 1.6)
	for q in [[-11, -9, 2.0], [-12.5, -6.5, 1.3], [10, -11, 1.8], [12, -8, 2.2], [12.6, -5, 1.2], [-13, 3, 1.5]]: # crates and machines
		brick(hall, Vector3(q[2], q[2], q[2]), Vector3(q[0], q[2] / 2, q[1]), Color(0.3, 0.24, 0.24))
		brick(strips, Vector3(q[2] * 0.6, 0.08, 0.05), Vector3(q[0], q[2] * 0.7, q[1] + q[2] / 2 + 0.02), Color(1, 0.55, 0.2), 0, 0.0, 1.8)
	for x in range(-16, 17, 4): # the wall they came through, with the city burning behind the gate
		for y in 5: if absi(x) > 4 or y > 2: brick(hall, Vector3(3.8, 2.9, 0.8), Vector3(x, 1.5 + y * 3.0, 24.5 + 0.3 * ((x / 4 + y) % 2)), d.darkened(rng.randf() * 0.3))
		if absi(x) in [8, 16]: brick(strips, Vector3(0.24, 9, 0.2), Vector3(x + 2, 7, 23.8), RED, 0, 0.0, 2.0)
	for s in [-1, 1]:
		brick(hall, Vector3(1.2, 9.4, 1.6), Vector3(s * 5.6, 4.7, 23.8), d.lightened(0.08))
		brick(strips, Vector3(0.2, 8.0, 0.2), Vector3(s * 4.8, 4.2, 22.9), Color(1, 0.5, 0.2), 0, 0.0, 2.2)
	brick(strips, Vector3(10, 9, 0.2), Vector3(0, 4.4, 26), Color(0.5, 0.18, 0.08), 0, 0.0, 0.0)
	pack(hall)
	pack(strips, false)
	# launch plate
	var f := Forge.new()
	f.hull([[0.0, 4.1, 4.1], [0.2, 3.9, 3.9]], 16, Color(0.3, 0.28, 0.32))
	for i in 16:
		f.at = Transform3D(Basis(Vector3.UP, TAU * i / 16.0), Vector3.ZERO)
		f.box(Vector3(0.7, 0.05, 0.12), Vector3(0, 0.22, 3.5), Color(1, 0.55, 0.16), {"glow": 1.8, "b": 0.0})
	f.at = Transform3D.IDENTITY
	for s in [-1, 1]:
		f.box(Vector3(0.7, 7.5, 0.7), Vector3(s * 3.4, 3.7, -1.6), Color(0.24, 0.21, 0.25), {"b": 0.1})
		f.box(Vector3(1.9, 0.35, 0.4), Vector3(s * 2.6, 4.6, -1.2), Color(0.3, 0.27, 0.3), {"b": 0.06})
	put(f.mesh(), solid, Vector3(POD.x, 0, POD.z))
	pod = put(Props.pod(), solid, POD)
	pod.rotation.y = 0.22
	door = put(Props.pod_door(), solid, Vector3(0, 1.65, 2.13), pod)
	cabin_mat = make("solid", {"rim": 0.0, "grain": 0.12})
	cabin = Node3D.new()
	cabin.position = POD + Vector3(0, 0.75, 0)
	cabin.rotation.y = PI
	add_child(cabin)
	put(Props.cabin(0.8), cabin_mat, Vector3.ZERO, cabin)
	var g := StandardMaterial3D.new()
	g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	g.albedo_color = Color(1.0, 0.6, 0.3, 0.014)
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gf := Forge.new() # slanted streaks of light on the glass
	for q in [[-0.75, 0.22], [-0.48, 0.07], [0.7, 0.3]]: gf.box(Vector3(q[1], 1.7, 0.001), Vector3(q[0], 1.3, -1.1), Color.WHITE, {"b": 0.0, "rot": Vector3(0, 0, -0.35)})
	glass = put(gf.mesh(), g, Vector3.ZERO, cabin)
	words("B7", 3.4, Color(1.7, 0.2, 0.17), Vector3(-12.2, 8.6, -15.3))
	sign_ = notice([["FINAL EVACUATION UNIT", 0.52, 1.1], ["CAPACITY: 1", 0.62, 0.3], ["-", 0, -0.2], ["LAUNCH READY", 0.62, -0.85]], Vector2(6.6, 3.5))
	sign_.transform = Transform3D(Basis(Vector3.UP, -0.34) * Basis(Vector3.BACK, 0.05), Vector3(4.9, 3.5, -6.0))
	sun(Vector3(-0.3, -1, -0.35), Color(1.0, 0.3, 0.25), 0.5, true, 40)
	red_a = lamp(Vector3(7, 6, 2), RED, 3.0, 17)
	red_b = lamp(Vector3(-11, 7, -9), RED, 3.2, 15)
	key = lamp(Vector3.ZERO, Color(1.0, 0.66, 0.38), 0.0, 7)
	fill = lamp(Vector3.ZERO, Color(0.45, 0.6, 1.0), 0.0, 7)
	seat_lamp = lamp(Vector3(0, 2.0, -0.4), Color(1.0, 0.6, 0.3), 0.0, 4.0, cabin)
	blast = glow(POD + Vector3(0, 0, 0), 14, Color(0.5, 0.8, 1.0), 0.0)
	steam = smoke(Vector3(POD.x, 0.1, POD.z), Vector2(3.6, 3.4), 1.6, 70, Vector2(0.06, 0.2), Color(0.4, 0.13, 0.14))
	fog_burst = bits(320, func(_i): return POD + Vector3(rng.randf_range(-6, 6), -0.4, rng.randf_range(5, 9)), Vector2(0.12, 0.4), {"start": 98.6, "life": 2.2, "vel": Vector3(0, 0.8, 0), "spread": 1.6, "swirl": 1.0, "size0": 0.5, "size1": 1.3, "g0": 1.6, "g1": 1.0, "c0": Color(0.65, 0.8, 1.0), "c1": Color(0.4, 0.4, 0.55), "c2": Color(0.16, 0.1, 0.14)})
	embers(AABB(Vector3(-14, 1, -12), Vector3(28, 9, 26)), 90, 0.4, Vector2(0.015, 0.045))
	var Cast: GDScript = story.Cast
	for q in [[-8.4, -7.5, 0.6], [-7.2, -8.4, 0.2], [-7.6, -5.6, 1.3], [8.2, -3.6, -0.7], [9.4, -5.0, -1.1]]:
		var a: Node3D = Cast.person(self, guards.size())
		a.position = Vector3(q[0], 0, q[1])
		a.rotation.y = q[2] + PI
		guards.append(a)
	family = {"father": Cast.father(self), "mother": Cast.mother(self), "child": Cast.child(self)}
	all({"fog_col": Color(0.13, 0.012, 0.02), "fog_hot": Color(0.13, 0.012, 0.02), "fog_density": 0.02})
	solid.set_shader_parameter("rim", 0.7)
	solid.set_shader_parameter("rim_col", RED)

func _step(dt: float, inside: bool) -> void:
	var beat := 0.72 + 0.28 * sin(t * 4.2)
	strips.set_shader_parameter("power", beat)
	red_a.light_energy = 3.4 * beat
	red_b.light_energy = 3.6 * beat
	pod.visible = not inside
	cabin.visible = inside
	key.light_energy = 0.0
	fill.light_energy = 0.0
	seat_lamp.light_energy = 0.0
	sign_.visible = not inside and hash(int(t * 11.0)) % 29 != 0
	steam.visible = not inside
	blast.visible = false
	pod.position = POD
	cabin.position = POD + Vector3(0, 0.75, 0)
	for i in guards.size():
		guards[i].visible = not inside
		story.Cast.move(guards[i], dt, 0, 0, {"head": sin(t * 0.5 + i) * 0.5})
	for k in family: family[k].scale = Vector3.ONE * {"father": 1.05, "mother": 1.0, "child": 0.62}[k]

func _stand(who: String, pos: Vector3, yaw: float) -> Node3D:
	var a: Node3D = family[who]
	a.position = pos
	a.rotation = Vector3(0, yaw, 0)
	return a

func wide(u: float, dt: float, cam: Camera3D) -> void:
	_step(dt, false)
	door.position.y = 3.6
	door.visible = false
	var C = story.Cast
	var z := maxf(3.0, 9.6 - u * 1.75) # they come in past the camera and slow down
	var go := z > 3.0
	for q in [["father", -0.2, 0.2], ["mother", 1.1, 0.0], ["child", 0.45, -0.5]]:
		var a := _stand(q[0], Vector3(q[1] + 0.55, 0, z - 1.2 + q[2]), 0.32)
		C.move(a, dt, 1 if go else 0, 1.75 if go else 0.0, {"face": "worried", "pitch": 0.1, "head": 0.25 if not go else 0.0})
	key.position = Vector3(-1.5, 2.2, 0.5)
	key.light_energy = 2.2
	fill.position = POD + Vector3(0.6, 2.0, 3.4)
	fill.light_energy = 4.5
	var k := soft(u / 7.0)
	look(cam, Vector3(1.9 - k * 0.7, 1.3 + k * 0.3, 10.6 - k * 1.6), Vector3(1.0, 3.3 - k * 0.2, -5.0), 46)
	shake(cam, 0.3)

func board(u: float, dt: float, cam: Camera3D) -> void: ## 61 to 76: one seat, and the choice
	_step(dt, false)
	var C = story.Cast
	door.visible = u > 12.0
	door.position = Vector3(0, 3.7 - 2.05 * soft((u - 12.0) / 1.5), 2.13)
	if u < 2.6: # the notice
		_stand("father", Vector3(1.0, 0, 3.0), 0.1)
		_stand("mother", Vector3(2.0, 0, 3.0), 0.1)
		_stand("child", Vector3(1.5, 0, 2.6), 0.1)
		for n in family: C.move(family[n], dt, 0, 0, {"face": "worried", "pitch": 0.2})
		look(cam, Vector3(3.5 + u * 0.12, 3.2, 0.6 - u * 0.25), Vector3(4.75, 3.45, -6), 42, 0.02)
	elif u < 6.6: # they understand
		var k := u - 2.6
		var f := _stand("father", Vector3(0.35, 0, 2.2), 0.1)
		var m := _stand("mother", Vector3(1.4, 0, 2.2), -0.05)
		var c := _stand("child", Vector3(0.88, 0, 1.75), 0.0)
		var turn := ramp(k, 0.9, 1.6)
		C.move(f, dt, 0, 0, {"face": "shocked" if k < 1.0 else "sad", "head": -turn * 0.85, "pitch": 0.15 - turn * 0.2, "arm_r": Vector3(0.25, 0, 0)})
		C.move(m, dt, 0, 0, {"face": "shocked" if k < 1.3 else "sad", "head": turn * 0.85, "pitch": 0.15 - turn * 0.3})
		C.move(c, dt, 0, 0, {"face": "worried", "head": ramp(k, 2.0, 2.6) * 0.6, "pitch": ramp(k, 2.0, 2.6) * 0.5})
		key.position = Vector3(0.0, 2.1, -0.4)
		key.light_energy = 2.0
		look(cam, Vector3(1.5 - k * 0.1, 1.5, -1.35 + k * 0.1), Vector3(0.87, 1.42, 2.1), 40)
	elif u < 11.6: # a parent kneels
		var k := u - 6.6
		var base := POD + Vector3(0.75, -0.25, 4.6)
		var f := _stand("father", base + Vector3(1.45, 0, -0.45), 1.35)
		var m := _stand("mother", base + Vector3(0.55, 0, 0.5), 0.95)
		var c := _stand("child", base + Vector3(-0.3, 0, -0.1), -2.05)
		C.move(m, dt, 5, 0, {"face": "sad", "pitch": -0.1, "arm_r": Vector3(0.9, 0, -0.1), "arm_l": Vector3(0.9, 0, 0.1), "fore_r": Vector3(0.35, 0, 0), "fore_l": Vector3(0.35, 0, 0)})
		C.move(f, dt, 0, 0, {"face": "sad", "pitch": -0.42, "head": -0.3, "arm_r": Vector3(0.5, 0, 0)})
		C.move(c, dt, 0, 0, {"face": "worried", "pitch": 0.22, "head": 0.1, "arm_r": Vector3(0.55, 0, 0), "arm_l": Vector3(0.55, 0, 0)})
		key.position = base + Vector3(-1.6, 2.0, 1.6)
		key.light_energy = 1.8
		fill.position = base + Vector3(-0.3, 1.8, -2.0)
		fill.light_energy = 2.2
		look(cam, base + Vector3(-1.8 + k * 0.1, 1.05, 3.1 - k * 0.12), base + Vector3(0.35, 1.05, 0.1), 38)
	else: # into the pod, and the door comes down
		var k := u - 11.6
		var o := pod.basis
		var c := _stand("child", POD + o * Vector3(0, 0.6, 2.0), pod.rotation.y + PI)
		c.visible = k < 2.6
		C.move(c, dt, 0, 0, {"face": "sad", "pitch": 0.15, "arm_r": Vector3(0.8, 0, 0) * ramp(k, 0.3, 0.8)})
		var f := _stand("father", POD + o * Vector3(-1.25, -0.25, 4.1), pod.rotation.y - 0.25)
		var m := _stand("mother", POD + o * Vector3(1.1, -0.25, 4.3), pod.rotation.y + 0.25)
		C.move(f, dt, 0, 0, {"face": "sad", "pitch": -0.1})
		C.move(m, dt, 0, 0, {"face": "sad", "pitch": -0.1, "arm_r": Vector3(1.0, 0, 0.1), "fore_r": Vector3(0.2, 0, 0)})
		fill.position = POD + o * Vector3(0, 2.0, 2.9)
		fill.light_energy = 2.6
		look(cam, POD + o * Vector3(0.1, 1.35, 7.6 - k * 0.25), POD + o * Vector3(0, 1.75, 2), 38)
	for n in family: family[n].visible = family[n].visible if n == "child" and u > 11.6 else true
	shake(cam, 0.2)

func _through_glass(dt: float, lift: float, press: float, face: String) -> void:
	_step(dt, true)
	cabin.position.y += lift
	var C = story.Cast
	var sway := sin(t * 1.1) * 0.015
	var g := POD + Vector3(0, 0.52, 1.5)
	var f := _stand("father", g + Vector3(0.5 + sway, 0, 0.02 + (1.0 - press) * 0.55), 0.3)
	var m := _stand("mother", g + Vector3(-0.5 - sway, 0, 0.05 + (1.0 - press) * 0.5), -0.3)
	var up := 1.0 * press
	C.move(f, dt, 0, 0, {"face": face, "pitch": -0.22 + sin(t * 1.7) * 0.02, "head": 0.12, "tilt": 0.09, "arm_l": Vector3(up, 0, 0.1), "fore_l": Vector3(0.75 * press, 0, 0), "arm_r": Vector3(up * 0.95, 0, -0.1), "fore_r": Vector3(0.8 * press, 0, 0)})
	C.move(m, dt, 0, 0, {"face": face, "pitch": -0.26 + sin(t * 1.5 + 1.0) * 0.02, "head": -0.12, "tilt": -0.09, "arm_r": Vector3(up, 0, -0.1), "fore_r": Vector3(0.75 * press, 0, 0), "arm_l": Vector3(up * 0.95, 0, 0.1), "fore_l": Vector3(0.8 * press, 0, 0)})
	var c := _stand("child", cabin.position + Vector3(0, 0.12, 0.3), PI)
	C.move(c, dt, 0, 0, {"face": "sad", "pitch": 0.18, "head": sin(t * 0.9) * 0.16})
	key.position = POD + Vector3(0, 1.75, 1.0)
	key.light_energy = 1.05 + 0.12 * sin(t * 9.0)
	key.omni_range = 5
	seat_lamp.light_energy = 0.12
	for n in family: family[n].visible = true

func glass_in(u: float, dt: float, cam: Camera3D) -> void:
	_through_glass(dt, 0.0, soft(u / 1.6), "sad")
	var k := soft(u / 9.5)
	look(cam, cabin.position + Vector3(0.04, 1.34, -1.1 + k * 0.2), cabin.position + Vector3(0, 1.32, 1.6), 32)
	shake(cam, 0.12)

func glass_out(u: float, dt: float, cam: Camera3D) -> void: # the child, seen from between them
	_through_glass(dt, 0.0, 1.0, "sad")
	var c: Node3D = family.child
	story.Cast.move(c, 0.0, 0, 0, {"face": "sad", "pitch": 0.3, "arm_r": Vector3(1.0, 0, 0) * ramp(u, 1.2, 2.2), "fore_r": Vector3(0.5, 0, 0) * ramp(u, 1.2, 2.2)})
	seat_lamp.light_energy = 0.9
	fill.position = cabin.position + Vector3(-0.8, 1.5, -0.6)
	fill.light_energy = 0.7
	look(cam, cabin.position + Vector3(0.24, 1.36, 1.02 - u * 0.015), cabin.position + Vector3(0.0, 1.08, 0.2), 58)
	shake(cam, 0.12)

func part(u: float, dt: float, cam: Camera3D) -> void: # engines wake, and the pod climbs away from their hands
	var lift := pow(maxf(0.0, u - 7.6), 2.0) * 1.5
	var away := ramp(u, 6.6, 8.2) * 0.8
	_through_glass(dt, lift, 1.0 - away, "sad" if u < 6.0 else "worried")
	blast.visible = u > 6.0
	blast.position = POD + Vector3(0, -0.4, 1.0)
	(blast.material_override as ShaderMaterial).set_shader_parameter("power", 0.7 * ramp(u, 6.0, 8.5))
	fill.position = POD + Vector3(0, 0.5, 2.6)
	fill.light_energy = 2.2 * ramp(u, 6.0, 8.0)
	var k := soft(u / 6.0)
	look(cam, cabin.position + Vector3(0.0, 1.36, -1.1 + k * 0.12), cabin.position + Vector3(0, 1.3 - ramp(u, 7.6, 10.0) * 0.8, 1.6), 32 - k * 2)
	shake(cam, 0.12 + 1.5 * ramp(u, 5.8, 8.5), 1.6)
