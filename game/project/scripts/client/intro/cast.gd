extends RefCounted
## The people in the film. They are the game's own characters, so they always match what players see and wear.

const AELARI := 1
const VEKRAN := 2
const EVACUEE := 10

static func _make(set_: Node3D, look: Dictionary, size: float, with := {}) -> Avatar:
	Look.dress(look, EVACUEE)
	look.merge(with, true)
	var a := Avatar.new()
	a.wear(look)
	a.scale = Vector3.ONE * size
	set_.add_child(a)
	return a

static func person(set_: Node3D, i: int) -> Avatar:
	var plain := {"back": 0, "head": 0, "waist": 0, "neck": 0, "ear_gear": 0}
	return _make(set_, Look.random(40 + i, [VEKRAN, AELARI][i % 2]), 0.96 + 0.03 * (i % 4), plain)

static func witness(set_: Node3D) -> Avatar:
	return _make(set_, Look.of(VEKRAN), 1.0, {"tone": 3, "hair": 13, "hair_c": 7, "eyes": 1, "brows": 1, "marks": 1, "mark_c": 1, "ears": 1, "neck": 0})

static func father(set_: Node3D) -> Avatar:
	return _make(set_, Look.of(AELARI), 1.05, {"tone": 5, "hair": 13, "hair_c": 7, "eyes": 1, "brows": 1, "marks": 4, "mark_c": 1, "ears": 1, "body": 3})

static func mother(set_: Node3D) -> Avatar:
	return _make(set_, Look.of(VEKRAN), 1.0, {"tone": 2, "hair": 13, "hair_c": 13, "eyes": 1, "marks": 4, "mark_c": 1, "ears": 1, "neck": 0})

static func child(set_: Node3D) -> Avatar:
	return _make(set_, Look.of(VEKRAN), 0.62, {"tone": 2, "hair": 11, "hair_c": 10, "eyes": 1, "marks": 4, "mark_c": 1, "ears": 1, "neck": 0})

## anim as in Avatar.animate. Options: face, head (turn), pitch, tilt (head to the side), and any bone name for acted angles.
static func move(a: Avatar, dt: float, anim: int, speed: float, o := {}) -> void:
	a.face(o.get("face", "calm"))
	a.extra = {}
	for k in o: if o[k] is Vector3: a.extra[k] = o[k]
	if "tilt" in o: a.extra["head"] = Vector3(0, 0, o.tilt)
	a.animate(dt, anim, o.get("pitch", 0.0), {"vel": Vector3(0, 0, -speed), "head": o.get("head", 0.0)})
