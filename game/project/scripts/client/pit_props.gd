class_name PitProps
extends ArenaProps
## What stands in the Pit besides its blocks: people at the rail, the board over the middle, neon, cups on a shelf, and the
## weapons that are thrown in. The place: scripts/pit.gd.

const FOLK := [70, 130, 200, 270]
const STEEL := Color("#4A5170")
const HOT := Color("#FF4D5E")
const COLD := Color("#45D6FF")
const COLOR := {"iron_shield": "#7DB7FF", "throwing_axe": "#FFC861", "throwing_knife": "#FFC861", "smoke_bomb": "#C9CEDA"}

var lines: Array = [] ## of the board, on each of its four sides

func _people() -> void:
	thrown = Vector2(11.5, 6.0)
	crowd = crowd_on(Pit.seats(), FOLK[Quality.level], folk, Arena.yaw)
	add_child(crowd)
	folk.set_shader_parameter("lit", 0.22)

func _bowls() -> Array: return []

func _banners() -> void:
	var list := []
	for i in 3: for k in [-1, 1]:
		var a: float = [0.0, PI / 2, -PI / 2][i]
		var at := Pit.toward(a, 17.9, 11.6)
		list.append([at + Vector3(cos(a), 0, -sin(a)) * k * 5.0, Vector2(1.9, 4.6), Arena.yaw(at) + PI])
	add_child(hang(list, cloth(Color("#23304F"))))
	_rail()
	_board()
	_sign("THE PIT", Vector3(0.5, 12.6, -17.3), 0.0, 2.1, HOT)
	_sign("NO WEAPONS", Vector3(0.5, 12.3, 18.3), PI, 0.95, COLD)
	_sign("ONE RULE: GET UP", Vector3(-17.3, 14.4, 0.5), PI / 2, 0.6, Color("#FFC861"))
	_sign("NO REFUNDS", Vector3(18.3, 14.4, 0.5), -PI / 2, 0.6, Color("#FFC861"))
	_cups()
	var l := OmniLight3D.new() # what falls on the fighters
	l.light_color = Color("#FFE3B8")
	l.light_energy = 3.0
	l.omni_range = 17.0
	l.omni_attenuation = 0.6
	l.position = Vector3(0.5, 9.4, 0.5)
	add_child(l)

func _still(parts: Array, at: Vector3, turn := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = StowawayProps._mesh(parts)
	n.position = at
	n.rotation.y = turn
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

## Posts and two pipes along the edge, so nobody falls in.
func _rail() -> void:
	var post := StowawayProps.mat(STEEL)
	var pipe := StowawayProps.mat(Color("#E3703A"))
	var r := Pit.FLOOR + 1.25
	var wide := r * 0.8284 # one of eight sides
	for i in 8:
		var a := i * PI / 4
		var posts := []
		for k in 4: posts.append([Vector3((k - 1.5) * wide / 3.0, 0.55, 0), Vector3(0.14, 1.1, 0.14)])
		_still([[post, posts], [pipe, [[Vector3(0, 1.08, 0), Vector3(wide, 0.1, 0.12)], [Vector3(0, 0.62, 0), Vector3(wide, 0.07, 0.08)]]]], Pit.toward(a, r, Pit.WALL + 1), a)

func _board() -> void:
	var size := Vector2(4.6, 2.5)
	var h := size.x * 0.5
	var frame := StowawayProps.mat(STEEL)
	var parts := [[frame, [[Vector3(0, size.y / 2 + 0.12, 0), Vector3(size.x + 0.5, 0.24, size.x + 0.5)], [Vector3(0, -size.y / 2 - 0.12, 0), Vector3(size.x + 0.5, 0.24, size.x + 0.5)]]], [StowawayProps.mat(Color("#130C1C"), true), [[Vector3.ZERO, Vector3(size.x, size.y, size.x)], [Vector3(0, -size.y / 2 - 0.25, 0), Vector3(size.x, 0.04, size.x)]]], [StowawayProps.mat(HOT, true), []]]
	for x in [-1, 1]: parts[2][1].append_array([[Vector3(x * (h + 0.26), -size.y / 2 - 0.12, 0), Vector3(0.06, 0.08, size.x + 0.5)], [Vector3(0, -size.y / 2 - 0.12, x * (h + 0.26)), Vector3(size.x + 0.5, 0.08, 0.06)]])
	for x in [-1, 1]: for z in [-1, 1]: parts[0][1].append_array([[Vector3(x * h, 0, z * h), Vector3(0.24, size.y, 0.24)], [Vector3(x * h * 0.8, 1.9, z * h * 0.8), Vector3(0.1, 1.4, 0.1)]])
	var n := _still(parts, Vector3(0.5, 12.2, 0.5))
	for i in 4:
		var turn := Basis(Vector3.UP, i * PI / 2)
		var side := []
		for e in [[0.78, 0.42, "#FFC861"], [0.0, 0.95, "#FFFFFF"], [-0.82, 0.34, "#45D6FF"]]: side.append(_text(n, "", Transform3D(turn, turn * Vector3(0, e[0], h + 0.03)), e[1], Color(e[2])))
		lines.append(side)

func _text(on: Node3D, t: String, at: Transform3D, high: float, col: Color) -> Label3D:
	var l := Label3D.new()
	l.font = Kit.wide()
	l.font_size = 64
	l.pixel_size = high / 64.0
	l.outline_size = 0
	l.modulate = col
	l.text = t
	l.transform = at
	l.double_sided = false
	on.add_child(l)
	return l

func write(a: String, b: String, d: String) -> void:
	for side in lines: for q in [[0, a], [1, b], [2, d]]: if side[q[0]].text != q[1]:
		side[q[0]].text = q[1]
		var wide: float = Kit.wide().get_string_size(Words.say(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * side[q[0]].pixel_size
		side[q[0]].scale = Vector3.ONE * minf(1.0, 4.1 / maxf(wide, 0.1))

## Letters of light in a frame of tubes, on a dark plate.
func _sign(t: String, at: Vector3, turn: float, high: float, col: Color) -> void:
	var wide := Kit.wide().get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * high / 64.0 + high * 0.9
	var tall := high * 1.65
	var tube := maxf(0.06, high * 0.06)
	var n := _still([[StowawayProps.mat(Color("#17121F")), [[Vector3(0, 0, -0.1), Vector3(wide + 0.3, tall + 0.3, 0.16)]]],
		[StowawayProps.mat(col, true), [[Vector3(0, tall / 2, 0.06), Vector3(wide, tube, tube)], [Vector3(0, -tall / 2, 0.06), Vector3(wide, tube, tube)], [Vector3(-wide / 2, 0, 0.06), Vector3(tube, tall + tube, tube)], [Vector3(wide / 2, 0, 0.06), Vector3(tube, tall + tube, tube)]]]], at, turn)
	_text(n, t, Transform3D(Basis(), Vector3(0, 0, 0.08)), high, col.lerp(Color.WHITE, 0.45))
	if Quality.level > 0: # what it throws on the wall and the people
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.6
		l.omni_range = 5.0 + high * 3.0
		l.position = Vector3(0, -0.4, 1.8)
		n.add_child(l)

func _cups() -> void: # on a shelf under the sign in the south
	var gold := StowawayProps.mat(Color("#F0B93A"))
	var wood := StowawayProps.mat(Color("#6A4126"))
	var cups := []
	var feet := [[Vector3(0, 0, 0), Vector3(7.4, 0.16, 0.8)]]
	for i in 5:
		var x := (i - 2) * 1.4
		var k: float = [0.8, 1.0, 1.35, 1.0, 0.8][i]
		feet.append([Vector3(x, 0.08 + 0.14 * k, 0), Vector3(0.5, 0.28, 0.5) * k])
		cups.append_array([[Vector3(x, (0.28 + 0.14) * k + 0.08, 0), Vector3(0.12, 0.28, 0.12) * k], [Vector3(x, 0.78 * k + 0.08, 0), Vector3(0.46, 0.5, 0.46) * k], [Vector3(x, 1.06 * k + 0.08, 0), Vector3(0.56, 0.1, 0.56) * k], [Vector3(x - 0.33 * k, 0.8 * k + 0.08, 0), Vector3(0.1, 0.32, 0.12) * k], [Vector3(x + 0.33 * k, 0.8 * k + 0.08, 0), Vector3(0.1, 0.32, 0.12) * k]])
	_still([[wood, feet], [gold, cups]], Vector3(0.5, 9.6, 18.4), PI)

# ------------------------------------------------------------------ what flies in
func about(what: String) -> Array: return GIFT[what] if GIFT.has(what) else [COLOR.get(what, "#FF8A5E"), Data.item(what).name]

func gift(n: int, g: Array) -> void:
	if GIFT.has(g[1]) or gifts.has(n): return super(n, g)
	var box := Node3D.new()
	var m := Avatar.held_mesh(g[1], 0.8)
	m.transform = Transform3D(Basis.from_scale(m.transform.basis.get_scale()), Vector3.ZERO)
	var size: AABB = m.transform * m.mesh.get_aabb()
	m.position = Vector3(0, 0.35, 0) - Vector3(size.get_center().x, size.position.y, size.get_center().z)
	box.add_child(m)
	box.add_child(_beam(Color(about(g[1])[0]), 3.4))
	box.set_meta("g", g)
	add_child(box)
	gifts[n] = box
