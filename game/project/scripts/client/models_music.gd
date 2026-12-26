extends RefCounted
## Radio and record player. Same language as models_home.gd. How to draw a shape: Models.Maker. "record_disc" is the record
## that turns while it plays, a thing of its own, see client/part_music.gd.

const RED := Color("c8553d")
const RED2 := Color("a23f2d")
const CREAM := Color("f1e4c8")
const DARK := Color("3a3743")
const BLACK := Color("23222c")
const VINYL := Color("2c2a36")
const GROOVE := Color("484556")
const WALNUT := Color("7b5234")
const WALNUT2 := Color("5f3f2a")
const BRASS := Color("d8a84e")
const STEEL := Color("c9cedb")
const AMBER := Color("ffcf7a")

func radio(m: Models.Maker) -> void: _radio(m, false)
func radio_on(m: Models.Maker) -> void: _radio(m, true)

func _radio(m: Models.Maker, on: bool) -> void:
	for x in [-4.4, 4.4]: m.bar(x - 0.8, 0, -1.6, x + 0.8, 0.6, 1.6, DARK)
	m.soft(-6, 0.6, -2.4, 6, 8.0, 2.4, RED, 1.1)
	m.block(-5.3, 1.3, 2.0, 5.3, 7.3, 2.9, CREAM, 0.4)
	# the speaker: a dark round with a lighter middle
	m.drum(Vector3(-2.5, 4.3, 2.9), Vector3.BACK, 2.35, 0.5, 12, DARK)
	m.drum(Vector3(-2.5, 4.3, 3.15), Vector3.BACK, 1.6, 0.3, 10, RED2)
	m.drum(Vector3(-2.5, 4.3, 3.35), Vector3.BACK, 0.7, 0.3, 8, BRASS)
	# the dial, lit while it plays
	if on: m.light(0.6, 4.9, 2.9, 4.8, 6.6, 3.1, AMBER)
	else: m.bar(0.6, 4.9, 2.9, 4.8, 6.6, 3.1, Color("8d8576"))
	m.bar(2.0 if on else 1.2, 4.9, 3.1, 2.3 if on else 1.5, 6.6, 3.2, RED2)
	for x in [1.6, 3.8]: m.drum(Vector3(x, 3.0, 3.1), Vector3.BACK, 0.9, 0.7, 8, BRASS)
	# handle and aerial
	for x in [-4.6, 4.6]: m.bar(x - 0.4, 7.8, -0.5, x + 0.4, 9.2, 0.5, DARK)
	m.block(-5, 9.0, -0.6, 5, 9.8, 0.6, WALNUT, 0.3)
	m.slab(Vector3(4.6, 7.9, -1.7), Vector3(4.9, 7.9, -1.7), 0.3, Vector3(7.0, 15.4 if on else 9.2, -1.7), Vector3(7.3, 15.4 if on else 9.2, -1.7), 0.3, STEEL, Vector3(0, 0, 1))

func record_player(m: Models.Maker) -> void:
	_case(m)
	_arm(m, false)
func record_player_loaded(m: Models.Maker) -> void:
	_case(m)
	_arm(m, false)
	record_disc(m)
func record_player_on(m: Models.Maker) -> void:
	_case(m)
	_arm(m, true)

func _case(m: Models.Maker) -> void:
	for x in [-5.6, 5.6]: for z in [-5.4, 5.0]: m.post(x, 0, z, 0.7, 1.0, BRASS, 6)
	m.mat = Models.WOOD
	m.block(-7, 1, -6.8, 7, 5.4, 6.8, WALNUT, 0.6)
	m.mat = Models.PLATE
	m.block(-6.3, 5.4, -6.0, 6.3, 5.9, 6.2, CREAM, 0.2)
	# front with two speakers of cloth and a brass strip
	m.mat = Models.CLOTH
	for x in [-1.0, 1.0]: m.bar(x * 0.9, 1.9, 6.7, x * 6.0, 4.6, 7.0, WALNUT2)
	m.mat = Models.PLATE
	m.bar(-0.3, 1.9, 6.7, 0.3, 4.6, 7.1, BRASS)
	# the open lid
	m.mat = Models.WOOD
	m.slab(Vector3(-7, 5.5, -6.4), Vector3(7, 5.5, -6.4), 0.9, Vector3(-7, 15.4, -8.0 + 0.2), Vector3(7, 15.4, -8.0 + 0.2), 0.9, WALNUT, Vector3(0, 0, 1))
	m.mat = Models.PLATE
	m.post(-1.2, 5.9, 0.2, 4.7, 0.4, DARK, 14)
	for z in [2.2, 4.2]: m.post(5.2, 5.9, z, 0.6, 0.6, BRASS, 8)

func _arm(m: Models.Maker, over: bool) -> void:
	m.post(4.8, 5.9, -3.8, 0.9, 1.5, STEEL, 8)
	var to := Vector3(1.0, 7.2, 2.4) if over else Vector3(4.8, 7.4, 1.4)
	var side := (to - Vector3(4.8, 7.4, -3.8)).cross(Vector3.UP).normalized() * 0.25
	m.slab(Vector3(4.8, 7.4, -3.8) - side, Vector3(4.8, 7.4, -3.8) + side, 0.4, to - side, to + side, 0.4, STEEL, Vector3.UP)
	m.block(to.x - 0.6, to.y - 0.4, to.z - 0.4, to.x + 0.6, to.y + 0.4, to.z + 0.9, RED, 0.15)

func record_disc(m: Models.Maker) -> void:
	m.post(-1.2, 6.3, 0.2, 4.5, 0.25, VINYL, 16)
	m.post(-1.2, 6.55, 0.2, 3.6, 0.05, GROOVE, 16)
	m.post(-1.2, 6.6, 0.2, 3.3, 0.05, VINYL, 16)
	m.post(-1.2, 6.65, 0.2, 1.5, 0.1, AMBER, 12)
	m.bar(-1.5, 6.75, 0.4, -0.9, 6.8, 1.5, RED2)
	m.post(-1.2, 6.6, 0.2, 0.25, 0.7, STEEL, 6)
	for a in [0.5, 0.5 + PI]: # two streaks of light, or one wouldn't see it turn
		var d := Vector3(cos(a), 0, sin(a))
		var q := Vector3(-d.z, 0, d.x) * 0.4
		m.face([Vector3(-1.2, 6.68, 0.2) + d * 1.7, Vector3(-1.2, 6.68, 0.2) + d * 4.2 - q, Vector3(-1.2, 6.68, 0.2) + d * 4.2 + q], Vector3.UP, Color("6a6680"))
