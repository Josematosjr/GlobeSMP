class_name PersonBeast
extends Beast
## A creature with the body of a person: raiders and fighters. Everything a player's body can do works for them too, it is
## the same Avatar. Data: "body": "person", "look" (one Look or a list to pick from, only what differs from the standard),
## "wear" [head, body, back], "arms" (what they may carry). What they hold comes with "beast_arms".

var man := Avatar.new()
var held := ""
var off_hand := ""
var bits := 0 ## what they are doing, the same number as in a player's state
var pitch := 0.0 ## where they aim, up or down
var hunch := 0.0
var step_v := Vector3.ZERO

func _init(of := 0, number := 0) -> void:
	super(of, number)
	remove_child(skel)
	skel.free()
	add_child(man)
	man.rotation.y = PI # animals look along +z, people along -z
	man.background = true
	man.on_step = func(k: float) -> void: _step(0.0, 0.0, k)

## Which of the looks of its kind somebody wears.
static func look_of(k: Dictionary, number: int) -> Dictionary:
	var l: Variant = k.get("look", {})
	var d: Dictionary = l[number % l.size()] if l is Array else l
	var o := Look.of(int(d.get("species", 0)))
	for q in d: o[q] = int(d[q])
	return o

func dress(b := 0, wait := false) -> bool:
	if ready_: return true
	if look < 0:
		look = b
		var k: Dictionary = Data.animals[kind]
		man.background = not wait
		hunch = float(k.get("hunch", 0.0))
		var w: Array = k.get("wear", ["", "", ""])
		man.gear = [w[0], w[1], w[2]]
		man.wear(look_of(k, id))
	if man.fig == null: man._collect()
	ready_ = man.fig != null
	return ready_

func hurt() -> void:
	flash = FLASH
	daze = maxf(daze, 0.12)

func set_far(on: bool) -> void:
	far = on
	man.near_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func arms(id_: String, off_: String, state := 0, aim := 0.0) -> void:
	bits = state
	man.bits = state
	pitch = aim
	if held == id_ and off_hand == off_: return
	held = id_
	off_hand = off_
	man.set_off(off_)
	man.hold(id_)

func threaten(_what: String, sec: float) -> void: wind = sec
func dash(_what: String, _sec: float) -> void: man.make(Arms.LUNGE)
func strike(_what: String) -> void: man.make(Arms.ONE)

func move(dt: float, speed: float, spin: float, see: Variant = null, _climb := 0.0) -> void:
	time += dt
	flash = maxf(0.0, flash - dt)
	daze = maxf(0.0, daze - dt)
	man.distance = 45.0 if far else 10.0
	var v := step_v if step_v.length() > 0.3 else Vector3(0, 0, -speed)
	var to: Vector2 = see if see != null else Vector2(0.0, pitch)
	man.extra = {"head": Vector3(sin(time * 9.0) * 0.25, 0, sin(time * 7.0) * 0.3)} if daze > 0.3 else {}
	if hunch > 0.0 and daze <= 0.3: # bent forward, and the head sways
		man.extra = {"torso": Vector3(-hunch, sin(time * 1.1 + id) * 0.08, 0), "head": Vector3(hunch * 0.8, 0, sin(time * 0.8 + id) * 0.1), "arm_r": Vector3(hunch * 0.9, 0, 0.12), "arm_l": Vector3(hunch * 0.9, 0, -0.12)}
	man.animate(dt, 0 if speed < 0.25 else (2 if speed > 4.6 else 1), to.y, {"vel": v, "head": to.x, "turn": spin})
