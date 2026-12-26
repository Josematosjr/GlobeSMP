extends RefCounted
## The people in the film. They are the game's own characters, so they always match what players see and wear.

const AELARI := 1
const VEKRAN := 2
const EVACUEE := 10

static func looks() -> Object: return load("res://scripts/client/look.gd") if ResourceLoader.exists("res://scripts/client/look.gd") else null

static func _make(set_: Node3D, look: Variant, size: float) -> Node3D:
	var a := Avatar.new()
	if look != null: a.call("wear", look)
	a.scale = Vector3.ONE * size
	set_.add_child(a)
	return a

static func person(set_: Node3D, i: int) -> Node3D:
	var L := looks()
	return _make(set_, L.dress(L.random(40 + i, [VEKRAN, AELARI][i % 2]), EVACUEE) if L else null, 0.96 + 0.03 * (i % 4))
static func father(set_: Node3D) -> Node3D:
	var L := looks()
	return _make(set_, L.dress(L.of(AELARI), EVACUEE) if L else null, 1.05)
static func mother(set_: Node3D) -> Node3D:
	var L := looks()
	return _make(set_, L.dress(L.of(VEKRAN), EVACUEE) if L else null, 1.0)
static func child(set_: Node3D) -> Node3D:
	var L := looks()
	return _make(set_, L.dress(L.of(VEKRAN), EVACUEE) if L else null, 0.62)

## anim as in Avatar.animate. Options: face, head (turn), pitch, breathe, and any joint name for acted angles.
static func move(a: Node3D, dt: float, anim: int, speed: float, o := {}) -> void:
	if a.has_method("wear"):
		a.call("face", o.get("face", "calm"))
		var x := {}
		for k in o: if o[k] is Vector3: x[k] = o[k]
		a.set("extra", x)
		a.call("animate", dt, anim, o.get("pitch", 0.0), {"vel": Vector3(0, 0, -speed), "head": o.get("head", 0.0)})
	else:
		a.call("animate", dt, anim, o.get("pitch", 0.0))
		a.get("limb").head.rotation.y = o.get("head", 0.0)
