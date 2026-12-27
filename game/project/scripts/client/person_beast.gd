class_name PersonBeast
extends Beast
## A creature with the body of a person: raiders and fighters. Everything a player's body can do works for them too, it is
## the same Avatar. Data: "body": "person", "look" (one Look or a list to pick from, only what differs from the standard),
## "wear" [head, body, back], "arms" (what they may carry). "pose" how they carry themselves.
## What they hold comes with the herd rows (report.gd, put_arms).

static var crest := {} ## the emblem of the nation whose guards ("crest" in the data) are near: they wear its colours

var man := Avatar.new()
var held := ""
var off_hand := ""
var bits := 0 ## what they are doing, the same number as in a player's state
var pitch := 0.0 ## where they aim, up or down
var pose := {} ## how they carry themselves: hunch, reach (arms towards the prey), limp, tilt (of the head), in radians
var gait := 0.0
var reach := 0.0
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
		pose = k.get("pose", {})
		var w: Array = k.get("wear", ["", "", ""])
		man.gear = [w[0], w[1], w[2]]
		man.wear(Wear.crested(look_of(k, id), crest) if k.get("crest", false) else look_of(k, id))
	if man.fig == null: man._collect()
	ready_ = man.fig != null
	return ready_

func hurt() -> void:
	flash = FLASH
	daze = maxf(daze, 0.12)
	man.sting()
	if wind <= 0.0 and man.bits & Arms.AIM == 0 and (man.fight.move == 0 or man.fight.t > 0.3): man.make(Arms.HURT) # a blow on its way stays to be seen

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

## What makes one of them walk like no other: bent, dragging a leg, arms out, the head to one side.
func _posture(dt: float, speed: float) -> Dictionary:
	gait += dt * speed * 1.6
	var on := clampf(speed, 0.0, 1.0)
	var h := float(pose.get("hunch", 0.0))
	var limp := float(pose.get("limp", 0.0)) * on
	var calm := clampf((man.fight.t - 0.5) * 3.0, 0.0, 1.0) # a blow has the arms for itself
	reach = move_toward(reach, float(pose.get("reach", 0.0)) * (1.0 if angry else 0.25), dt * 2.5)
	var up := (h * 0.9 + reach + sin(time * 1.7 + id) * 0.06) * calm
	var roll := sin(gait) * limp
	return {"torso": Vector3(-h - 0.05 * sin(time * 1.3 + id), roll * 0.5 + sin(time * 1.1 + id) * 0.05, roll), "head": Vector3(h * 0.8, 0, float(pose.get("tilt", 0.0)) + sin(time * 0.8 + id) * 0.09 - roll * 0.6),
		"arm_r": Vector3(up if held == "" else h * 0.6 * calm, 0, 0.1), "arm_l": Vector3(up * 0.9 if off_hand == "" else 0.0, 0, -0.1), "leg_l": Vector3(limp * 0.5, 0, -limp * 0.25), "shin_l": Vector3(-limp * 0.7 * (0.6 + 0.4 * sin(gait)), 0, 0)}

func move(dt: float, speed: float, spin: float, see: Variant = null, _climb := 0.0) -> void:
	time += dt
	flash = maxf(0.0, flash - dt)
	daze = maxf(0.0, daze - dt)
	man.distance = 45.0 if far else 10.0
	var v := step_v if step_v.length() > 0.3 else Vector3(0, 0, -speed)
	var to: Vector2 = see if see != null else Vector2(0.0, pitch)
	man.extra = {"head": Vector3(sin(time * 9.0) * 0.25, 0, sin(time * 7.0) * 0.3)} if daze > 0.3 else {}
	if pose and daze <= 0.3: man.extra = _posture(dt, absf(speed))
	man.animate(dt, 0 if speed < 0.25 else (2 if speed > 4.6 else 1), to.y, {"vel": v, "head": to.x, "turn": spin})
