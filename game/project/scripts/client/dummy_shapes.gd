class_name DummyShapes
extends MonsterShapes
## What one trains with: straw dummies, some with a shield, a disc to shoot at, painted boards of friend and foe, and a
## turret. "wear" in data/animals.arena.json says which. colors: straw or board, wood, paint, metal. Front is +z.

const BODIES := ["dummy"]
enum {FOOT, BODY}

func build(kind: Dictionary, _bald := false, _coat := 0) -> BeastShapes:
	k = kind
	for c in k.colors: p.append(Color(c))
	plan = "dummy"
	_scale(26.0 if k.get("wear", "") == "turret" else 38.0)
	bones([[Vector3(0, 0, 0), -1], [Vector3(0, 3, 0), FOOT]])
	info = {"wear": k.get("wear", "")}
	match k.get("wear", ""):
		"disc": _disc()
		"board": _board()
		"turret": _turret()
		_: _straw()
	s.finish()
	return self

func _foot(wide := 12.0) -> void:
	var wood := coat(p[1], {"tone": 0.05})
	b(wood, 0, 0, 0, wide, 2.0, 3.0, FOOT)
	b(wood, 0, 0, 0, 3.0, 2.0, wide, FOOT)

func _straw() -> void:
	var straw := coat(p[0], {"tone": 0.1})
	var dark := flat(p[0].darkened(0.24))
	var wood := coat(p[1], {"tone": 0.05})
	var rope := flat(p[2] if k.get("wear", "") != "watcher" else p[1].darkened(0.3))
	_foot()
	b(wood, 0, 2, 0, 2.6, 12, 2.6, BODY)
	taper(straw, [[0, 11.0, 0, 8.6, 6.4, BODY], [0, 16.0, 0, 11.4, 8.2, BODY], [0, 24.4, 0, 11.0, 7.8, BODY]], {"up": Vector3.BACK})
	for q in [[-3.4, 2.2, 0.2], [0.2, 3.2, 0.0], [3.2, 2.0, -0.2]]: b(dark, q[0], 11.2 - q[1], 1.6, 2.2, q[1], 2.4, BODY, {"turn": Vector3(0, 0, q[2])})
	b(rope, 0, 15.4, 0, 12.2, 1.5, 9.0, BODY)
	b(rope, 0, 21.8, 0, 12.0, 1.3, 8.8, BODY)
	b(wood, 0, 19.0, 0, 26.0, 2.4, 2.4, BODY) # its arms
	for x in [-1, 1]:
		b(straw, x * 9.2, 17.9, 0, 5.8, 4.6, 4.8, BODY)
		b(dark, x * 12.4, 18.2, 0, 1.4, 4.0, 4.2, BODY)
	b(straw, 0, 25.4, 0, 8.6, 8.4, 8.0, BODY) # the head: a sack of straw
	b(rope, 0, 24.8, 0, 6.8, 1.4, 6.6, BODY)
	if k.get("wear", "") == "watcher": # a helmet with one lit slit
		b(flat(p[3].darkened(0.35)), 0, 27.0, 0, 9.8, 7.6, 9.2, BODY)
		b(flat(p[3]), 0, 34.2, 0, 2.0, 2.6, 8.4, BODY)
		b(glow(p[2], 0.95), 0, 29.8, 4.5, 6.6, 1.5, 0.5, BODY)
	else:
		b(dark, 0, 33.0, 0, 6.2, 1.6, 5.8, BODY)
		for x in [-2.0, 2.0]: b(flat(Color("#3A2A20")), x, 29.6, 4.0, 1.5, 1.7, 0.4, BODY)
		b(flat(Color("#3A2A20")), 0, 27.4, 4.0, 3.4, 0.7, 0.4, BODY)
	if k.get("wear", "") in ["shield", "watcher"]: _shield()
	else:
		b(flat(p[3]), 0, 16.6, 4.15, 6.4, 5.6, 0.5, BODY) # where to hit
		b(flat(p[2]), 0, 17.8, 4.45, 3.2, 3.2, 0.4, BODY)

func _shield() -> void:
	var red := flat(p[2] if k.get("wear", "") == "shield" else Color("#46507A"))
	b(flat(p[3]), 0, 10.4, 7.0, 13.4, 16.4, 1.2, BODY)
	b(red, 0, 11.6, 7.6, 11.0, 14.0, 0.8, BODY)
	b(flat(p[3].lightened(0.2)), 0, 11.6, 8.0, 1.6, 14.0, 0.6, BODY)
	b(flat(p[3].lightened(0.2)), 0, 16.8, 8.4, 4.4, 4.4, 0.9, BODY)

func _disc() -> void: # rings painted on straw, a little round
	var wood := coat(p[1], {"tone": 0.05})
	_foot(13.0)
	for x in [-1, 1]: b(wood, x * 4.4, 1.0, -1.6, 2.0, 24.0, 2.0, BODY, {"turn": Vector3(-0.08, 0, x * 0.12)})
	for q in [[24.0, 15.0, 0.0, p[0]], [15.0, 24.0, 0.0, p[0]], [21.0, 21.0, 0.0, p[0]], [17.0, 10.0, 0.5, p[2]], [10.0, 17.0, 0.5, p[2]], [14.6, 14.6, 0.5, p[2]], [9.6, 5.6, 1.0, p[0]], [5.6, 9.6, 1.0, p[0]], [8.0, 8.0, 1.0, p[0]], [3.8, 3.8, 1.5, p[3]]]:
		b(flat(q[3]) if q[2] > 0 else coat(q[3], {"tone": 0.04}), 0, 25.0 - q[1] * 0.5, 0.6 + q[2] * 0.7, q[0], q[1], 2.4, BODY)

func _board() -> void: # a painted board in the shape of a person, hinged at the foot
	var foe: bool = k.id == "training_foe"
	var c := flat(p[0])
	var dark := flat(p[3])
	_foot(10.0)
	b(coat(p[1]), 0, 2, -0.6, 2.4, 10, 1.6, BODY)
	b(dark, 0, 7.4, -0.2, 14.4, 17.2, 1.2, BODY)
	b(c, 0, 8.2, 0.3, 12.8, 15.6, 1.2, BODY)
	b(dark, 0, 24.0, -0.2, 11.0, 12.0, 1.2, BODY)
	b(c, 0, 24.8, 0.3, 9.4, 10.4, 1.2, BODY)
	if foe:
		for x in [-1, 1]:
			b(flat(p[2]), x * 2.3, 29.4, 1.0, 2.8, 1.7, 0.5, BODY, {"turn": Vector3(0, 0, x * 0.35)})
			b(dark, x * 4.6, 34.0, 0.0, 2.2, 3.8, 1.2, BODY, {"turn": Vector3(0, 0, -x * 0.35)})
		for x in [-2.4, 0.0, 2.4]: b(flat(p[2]), x, 26.2, 1.0, 1.2, 1.6, 0.4, BODY)
		for x in [-1, 1]: b(flat(p[2]), 0, 14.8, 1.0, 9.0, 1.9, 0.5, BODY, {"turn": Vector3(0, 0, x * 0.75)})
	else:
		for x in [-1, 1]: b(flat(p[2]), x * 2.3, 29.2, 1.0, 1.8, 2.4, 0.5, BODY)
		b(flat(p[2]), 0, 26.4, 1.0, 5.0, 1.2, 0.4, BODY)
		b(flat(p[2]), 0, 11.6, 1.0, 2.6, 8.6, 0.5, BODY)
		b(flat(p[2]), 0, 14.6, 1.0, 8.6, 2.6, 0.5, BODY)

func _turret() -> void:
	var shell := coat(p[0], {"tone": 0.04})
	var dark := flat(p[1])
	b(coat(p[1].lerp(Color("#8A5A34"), 0.7), {"tone": 0.05}), 0, -44.0, 0, 6.0, 44.0, 6.0, FOOT) # the post it stands on
	b(dark, 0, 0, 0, 14.0, 3.0, 14.0, FOOT)
	b(shell, 0, 3.0, 0, 8.0, 7.0, 8.0, FOOT)
	b(flat(p[3]), 0, 5.4, 0, 8.8, 1.6, 8.8, FOOT)
	b(shell, 0, 10.0, -0.6, 12.0, 10.0, 11.4, BODY)
	b(dark, 0, 19.6, -1.0, 9.4, 2.0, 8.6, BODY)
	for x in [-1, 1]: b(dark, x * 6.8, 12.0, -0.6, 1.8, 6.0, 7.0, BODY)
	b(dark, 0, 12.4, 6.6, 5.4, 5.4, 4.6, BODY)
	b(glow(p[2], 1.0), 0, 13.2, 8.9, 3.6, 3.6, 0.8, BODY)
	b(flat(p[3]), 0, 20.8, -3.0, 1.0, 5.0, 1.0, BODY)
