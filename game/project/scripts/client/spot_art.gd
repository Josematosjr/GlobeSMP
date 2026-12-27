class_name SpotArt
extends RefCounted
## Shapes of the things that server/part_spots.gd puts into the world. A new kind is one more branch in _shape().
## Lengths are in sixteenths of a block, y 0 is the ground, the front looks towards +z. One mesh and one picture each.

const D := 1.0 / 16.0
const WOOD := "#a8703c"
const DARK := "#6b4426"
const BIG := {"game": 1.3, "job": 1.25, "stand": 1.5, "peril": 1.5, "song": 1.45, "rune": 1.3, "gate": 1.8, "courier": 6.5, "salvager": 3.4, "survivor": 1.25, "hut": 3.0, "dome": 2.8, "heart": 1.7, "page": 1.6, "derelict": 13.0, "satellite": 7.0, "cargo": 9.0, "wreck": 2.3, "pod": 1.6, "camp": 1.35, "liferaft": 1.3, "buoy": 1.5, "meteor": 1.35, "shooting": 11.0, "bloom": 1.3} ## drawn this many times larger
static var _made := {}

## [mesh, material], shared by all of a kind
static func of(kind: String) -> Array:
	if not _made.has(kind):
		var s := Shaper.new()
		s.px = D
		s.unit = D * 0.5
		if not _shape(s, kind): _shape(s, "bundle")
		s.finish()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/beast.gdshader")
		mat.set_shader_parameter("coat", ImageTexture.create_from_image(Coat.new().paint(s)))
		_made[kind] = [Shaper.mesh(s.arrays(false)), mat]
	return _made[kind]

static func node(kind: String) -> MeshInstance3D:
	if kind == "none": return MeshInstance3D.new() # what is used there is built of blocks
	var a := of(kind)
	var m := MeshInstance3D.new()
	m.mesh = a[0]
	m.material_override = a[1]
	m.scale = Vector3.ONE * float(BIG.get(kind.get_slice(":", 0), 1.0))
	return m

static func _c(hex: String, glow := 0.0) -> Dictionary: return {"c": Color(hex), "tone": 0.05, "shine": [0.0, 0.3, glow]}
static func _b(s: Shaper, st: Dictionary, x: float, y: float, z: float, wide: float, high: float, long: float, turn := Vector3.ZERO) -> void: ## x, y, z: its middle
	s.box(st, Vector3(x, y, z) * D, Vector3(wide, high, long) * D, 0, turn)

## The banner of Meridian: navy, a gold edge, the M, and a point at the bottom. For meshes made with Hull. Looks to -z.
static func banner(h: Hull, at: Vector3, w: float, high: float) -> void:
	for q in [[1.0, 0.0, "e3b04b"], [0.9, -0.04, "1d2463"]]:
		var k: float = q[0]
		var z: float = at.z + q[1]
		h.face([Vector3(at.x - w * 0.5 * k, at.y + high * 0.5 * k, z), Vector3(at.x + w * 0.5 * k, at.y + high * 0.5 * k, z), Vector3(at.x + w * 0.5 * k, at.y - high * 0.3 * k, z), Vector3(at.x, at.y - high * 0.5 * k, z), Vector3(at.x - w * 0.5 * k, at.y - high * 0.3 * k, z)], Vector3(0, 0, -1), Color(q[2]))
	h.box(Vector3(at.x, at.y + high * 0.5, at.z), Vector3(w * 1.12, 0.14, 0.2), Color("e3b04b"), 0.03)
	h.t = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(at.x, at.y + high * 0.06, at.z - 0.07))
	TaxiShips.letter(h, Vector3.ZERO, high * 0.42, Color("f3e3bf"))
	h.t = Transform3D()

static func _shape(s: Shaper, kind: String) -> bool:
	if kind.begins_with("peril:"): return PerilArt.shape(s, kind.trim_prefix("peril:"))
	if kind.begins_with("song:"): return SongArt.shape(s, kind.trim_prefix("song:"))
	if kind.begins_with("job:"): return JobArt.shape(s, kind.trim_prefix("job:"))
	if kind.begins_with("fish:"): # fish:<colour>
		var c := Color(kind.substr(5))
		_b(s, _c("#" + c.to_html(false)), 0, 0, 0, 5, 9, 18)
		_b(s, _c("#" + c.lightened(0.4).to_html(false)), 0, -2.6, 0.6, 5.2, 4.6, 15)
		_b(s, _c("#" + c.to_html(false)), 0, 0, -10, 4, 6, 6)
		_b(s, _c("#" + c.darkened(0.25).to_html(false)), 0, 0, 12, 1.6, 11, 6, Vector3(0, 0, 0))
		_b(s, _c("#" + c.darkened(0.3).to_html(false)), 0, 6, 0, 1.4, 4, 8)
		for x in [-1, 1]: _b(s, _c("#14182a"), x * 2.1, 1, -10.6, 0.6, 1.6, 1.6)
		return true
	if kind.begins_with("stand:"): # stand:<which>:<101000, what is on it>
		_stand(s, kind.get_slice(":", 1), kind.get_slice(":", 2))
		return true
	if kind.begins_with("game:"): # game:<which>[:sea]
		_game(s, kind.get_slice(":", 1), kind.ends_with(":sea"))
		return true
	if kind.begins_with("rune:"): # rune:<marks>:<1 = awake>
		_rune(s, int(kind.get_slice(":", 1)), kind.get_slice(":", 2) == "1")
		return true
	if kind.begins_with("gate:"): # gate:<1 = open>
		_gate(s, kind.get_slice(":", 1) == "1")
		return true
	match kind:
		"office": # a counter under a lit roof, the banner with the M behind it, a screen and a lamp
			_b(s, _c("#3a3f58"), 0, 0.8, -4, 58, 1.6, 34)
			for x in [-27, 27]:
				_b(s, _c("#4a4d68"), x, 24, -18, 4, 46, 4)
				_b(s, _c("#ffa63d", 0.9), x * 0.93, 24, -15.8, 1, 38, 0.6)
			_b(s, _c("#2b2f48"), 0, 23, -19, 52, 44, 2)
			_b(s, _c("#d6d3cf"), 0, 47.4, -11, 62, 3, 22)
			_b(s, _c("#e07a2c"), 0, 47.4, 0.4, 62.4, 3.4, 1.4)
			_b(s, _c("#ffd27a", 0.95), 0, 45.6, -6, 44, 0.8, 3)
			# banner
			_b(s, _c("#e3b04b"), 0, 40.6, -17.2, 20, 1.6, 1.8)
			_b(s, _c("#1d2463"), 0, 31, -17.4, 17.6, 18, 1)
			_b(s, _c("#1d2463"), 0, 22, -17.4, 12.4, 12.4, 1, Vector3(0, 0, PI / 4))
			for x in [-8.4, 8.4]: _b(s, _c("#e3b04b"), x, 31, -17, 0.8, 18, 0.8)
			for x in [-4.6, 4.6]: _b(s, _c("#ffe2a8", 0.55), x, 30, -16.6, 1.9, 12, 0.8)
			for x in [-1, 1]: _b(s, _c("#ffe2a8", 0.55), x * 2.3, 32.2, -16.6, 1.9, 7.6, 0.8, Vector3(0, 0, x * -0.6))
			# counter
			_b(s, _c("#d6d3cf"), 0, 9, 3, 44, 15, 9)
			_b(s, _c("#34333e"), 0, 17.4, 3.4, 47, 2, 11.4)
			_b(s, _c("#e07a2c"), 0, 11, 7.7, 44.2, 2.2, 0.6)
			_b(s, _c("#5ce1ff", 0.85), 0, 5, 7.7, 30, 0.8, 0.6)
			for x in [-20.6, 20.6]: _b(s, _c("#34333e"), x, 9, 3, 3, 15.2, 9.6)
			# screen, papers, lamp
			_b(s, _c("#34333e"), -10, 23.4, 1.6, 14, 9.4, 1.4, Vector3(-0.2, 0.18, 0))
			_b(s, _c("#5ce1ff", 0.7), -10, 23.5, 2.5, 12.4, 7.8, 0.5, Vector3(-0.2, 0.18, 0))
			_b(s, _c("#ffa63d", 0.9), -11.6, 23.2, 3.0, 4.6, 1.2, 0.4, Vector3(-0.2, 0.18, 0))
			_b(s, _c("#f3ead8"), 7, 18.8, 4, 5, 0.6, 6.4, Vector3(0, 0.3, 0))
			_b(s, _c("#ffb052", 1.0), 17, 21, 2, 3.4, 4.4, 3.4)
			_b(s, _c("#34333e"), 17, 23.8, 2, 4.4, 1.2, 4.4)
			for x in [-24, 24]:
				_b(s, _c("#8a5a34"), x, 4.4, 8, 6, 6, 6)
				_b(s, _c("#4f7f3f"), x, 10, 8, 7.4, 6, 7.4, Vector3(0, 0.6, 0))
				_b(s, _c("#6f9f4c"), x + 1, 13.4, 7.4, 4.4, 3.6, 4.4, Vector3(0, 0.2, 0.2))
		"board":
			for x in [-15, 15]:
				_b(s, _c(DARK), x, 18, 0, 3.4, 36, 3.4)
				_b(s, _c("#8d8f9c"), x, 1.5, 0, 5.4, 3, 5.4)
			_b(s, _c(WOOD), 0, 23, 0, 28, 18, 2)
			for y in [14.4, 31.6]: _b(s, _c(DARK), 0, y, 0.2, 31, 2, 3)
			_b(s, _c("#c8553d"), 0, 38.4, 3.2, 40, 1.8, 8, Vector3(0.5, 0, 0))
			_b(s, _c("#a8432f"), 0, 38.4, -3.2, 40, 1.8, 8, Vector3(-0.5, 0, 0))
			for q in [[-8.5, 25, "#f3ead8", 0.06], [-1.0, 21, "#fff6df", -0.05], [6.5, 26, "#e9dcc0", 0.03], [10, 18.5, "#f3ead8", -0.09]]:
				_b(s, _c(q[2]), q[0], q[1], 1.3, 6.4, 7.6, 0.5, Vector3(0, 0, q[3]))
				_b(s, _c("#e8404a"), q[0], q[1] + 3, 1.8, 1.1, 1.1, 0.7)
				_b(s, _c(q[2]), q[0] * 0.8 + 1, 46 - q[1], -1.3, 6.4, 7.6, 0.5, Vector3(0, 0, -q[3]))
				_b(s, _c("#5fa8d8"), q[0] * 0.8 + 1, 49 - q[1], -1.8, 1.1, 1.1, 0.7)
				for i in 3: _b(s, _c("#8a7a66"), q[0], q[1] + 1.0 - i * 1.6, 1.62, 4.2 - i, 0.55, 0.2, Vector3(0, 0, q[3]))
			_b(s, _c("#3d4260"), 17.8, 30, 1.5, 2, 1, 5)
			_b(s, _c("#ffc46b", 0.95), 17.8, 27, 3.5, 3, 4, 3)
		"raft":
			for x in 5: _b(s, _c([WOOD, "#97622f"][x % 2]), -16 + x * 8, -0.6, 0, 7.6, 3, 26)
			for z in [-9, 9]: _b(s, _c(DARK), 0, 1.2, z, 42, 1.6, 3)
			_shape(s, "board")
		"bundle":
			_b(s, _c("#9a6a3f"), 0, 3.4, 0, 10, 6.8, 7)
			_b(s, _c("#b98452"), 0, 6.6, 0.4, 10.6, 2.2, 7.6)
			_b(s, _c(DARK), 0, 4.4, 3.9, 2.4, 3, 1)
			_b(s, _c("#e3b04a"), 0, 4.2, 4.5, 1.2, 1.2, 0.5)
			_b(s, _c("#d8574f"), 0, 9.4, 0, 9.4, 3.4, 3.4)
		"letter":
			_b(s, _c("#f3ead8"), 0, 1, 0, 9, 0.8, 6.4, Vector3(0.12, 0.3, 0))
			_b(s, _c("#d8574f"), 0, 1.7, 0, 2, 0.7, 2)
		"crate":
			_b(s, _c("#c98d54"), 0, 7, 0, 14, 14, 14)
			for x in [-6.4, 6.4]: for z in [-6.4, 6.4]: _b(s, _c(DARK), x, 7.2, z, 2.4, 15, 2.4)
			for y in [1.2, 13.6]:
				_b(s, _c(DARK), 0, y, 6.6, 13, 2.2, 1.6)
				_b(s, _c(DARK), 0, y, -6.6, 13, 2.2, 1.6)
				_b(s, _c(DARK), 6.6, y, 0, 1.6, 2.2, 13)
				_b(s, _c(DARK), -6.6, y, 0, 1.6, 2.2, 13)
			_b(s, _c("#5ce1ff", 0.9), 0, 7.4, 7.4, 4, 4, 0.6)
		"float":
			_b(s, _c("#ffffff"), 0, 0.4, 0, 3.4, 2.6, 3.4)
			_b(s, _c("#e9533c", 0.15), 0, 2.6, 0, 3.4, 2.4, 3.4)
			_b(s, _c("#53301e"), 0, 5.2, 0, 0.8, 3.4, 0.8)
		"hoard":
			_b(s, _c("#6b4a30"), 0, 0.6, 0, 22, 1.6, 20, Vector3(0, 0.3, 0))
			_b(s, _c("#8a5a34"), 0, 4.6, 0, 15, 8, 10)
			for x in [-6, 0, 6]: _b(s, _c("#d8a640"), x, 4.6, 0, 1.6, 8.6, 10.6)
			_b(s, _c("#8a5a34"), 0, 11.6, -6.6, 15, 9, 3, Vector3(-0.35, 0, 0))
			for q in [[-3, 9, 1, "#ffd24a"], [2, 9.4, -1, "#ffc02e"], [5, 9, 2, "#ffd24a"], [-5, 9.2, -2, "#ffe07a"], [0, 9.8, 2.4, "#ff5a6a"], [3, 10, 1.4, "#5ce1ff"]]: _b(s, _c(q[3], 0.35), q[0], q[1], q[2], 3, 2, 3, Vector3(0.3, q[0], 0.2))
		"mound":
			_b(s, _c("#7d5a3a"), 0, 0.8, 0, 15, 2.4, 15, Vector3(0, 0.3, 0))
			_b(s, _c("#96704a"), 0, 2.2, 0, 10, 2.2, 10, Vector3(0, 0.7, 0))
			_b(s, _c("#d8433c"), 0, 3.6, 0, 11, 0.8, 2.4, Vector3(0, 0.78, 0))
			_b(s, _c("#d8433c"), 0, 3.7, 0, 11, 0.8, 2.4, Vector3(0, -0.78, 0))
		"meteor":
			_b(s, _c("#4b4452"), 0, 5, 0, 13, 10, 11, Vector3(0.2, 0.4, 0.1))
			_b(s, _c("#5d5566"), 3, 8.5, -2, 8, 6, 7, Vector3(-0.1, 0.9, 0.2))
			_b(s, _c("#3a3440"), -6, 3, 4, 7, 7, 6, Vector3(0.3, 0.2, 0.5))
			_b(s, _c("#ff8a3c", 1.0), 0, 5, 0, 10, 8.4, 13.4, Vector3(0.5, 0.9, 0.4)) # what glows inside looks out at the edges
			_b(s, _c("#ffd27a", 1.0), 1, 10.4, 1, 3.4, 2.4, 3.4, Vector3(0.4, 0.4, 0))
			for a in 7: _b(s, _c("#4a3d38" if a % 2 else "#6b574c"), cos(a * 0.9) * 13, 0.8, sin(a * 0.9) * 13, 7, 3.4, 5, Vector3(0.2, -a * 0.9, 0.3)) # the ground it pushed up
			for q in [[-11, 9, 3], [12, -7, 2.4], [15, 6, 2]]: _b(s, _c("#ff7a3c", 0.8), q[0], 1, q[1], q[2], q[2] * 0.7, q[2], Vector3(0.3, 0.5, 0))
		"shooting": # its tail points to -z, where it comes from
			_b(s, _c("#fff3c4", 1.0), 0, 0, 0, 7, 7, 7, Vector3(0.5, 0.5, 0))
			_b(s, _c("#ffb347", 1.0), 0, 0, -9, 5.4, 5.4, 14, Vector3(0, 0, 0.6))
			_b(s, _c("#ff7a3c", 1.0), 0, 0, -24, 3.4, 3.4, 20, Vector3(0, 0, 0.3))
			_b(s, _c("#d8433c", 0.8), 0, 0, -44, 1.6, 1.6, 24)
		"chute":
			for x in 5: _b(s, _c("#ff8a3c" if x % 2 else "#f3ead8"), (x - 2) * 9, 44 - absi(x - 2) * absi(x - 2) * 2.2, 0, 9.4, 3, 30, Vector3(0, 0, (x - 2) * -0.24))
			for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: _b(s, _c("#5b6274"), q[0] * 12, 26, q[1] * 8, 0.7, 28, 0.7, Vector3(q[1] * 0.2, 0, q[0] * -0.42))
		"bloom":
			for q in [[0, 0, 12, 4, 0.1, "#b48cff"], [5, 2, 8, 3, -0.5, "#7fd8ff"], [-4.6, 2.6, 9, 3, 0.5, "#ffb3e6"], [1, -5, 7, 2.6, 0.2, "#7fd8ff"], [-2, 5.4, 5, 2.4, 0.3, "#b48cff"]]:
				_b(s, _c(q[5], 0.75), q[0], q[2] * 0.45, q[1], q[3], q[2], q[3], Vector3(q[1] * 0.07, 0.6, q[4]))
			_b(s, _c("#6d6a75"), 0, 0.8, 0, 12, 2, 11, Vector3(0, 0.4, 0))
		"pod":
			_b(s, _c("#dfe3ea"), 0, 11, 0, 20, 18, 20)
			_b(s, _c("#dfe3ea"), 0, 11, 0, 20, 17.6, 20, Vector3(0, PI / 4, 0))
			_b(s, _c("#c3c9d4"), 0, 22, 0, 14, 5, 14, Vector3(0, PI / 8, 0))
			_b(s, _c("#5b6274"), 0, 2, 0, 23, 4, 23, Vector3(0, PI / 8, 0))
			_b(s, _c("#ff8a3c"), 0, 16.6, 0, 20.8, 2, 20.8)
			_b(s, _c("#3d4458"), 0, 10, 10.6, 9, 12, 1)
			_b(s, _c("#5ce1ff", 0.8), 0, 12.6, 11.2, 5, 4, 0.6)
			_b(s, _c("#ff5a4a", 1.0), 0, 25.4, 0, 3, 2.4, 3)
			for a in 4: _b(s, _c("#7f8596"), cos(a * PI / 2 + 0.8) * 13, 2.4, sin(a * PI / 2 + 0.8) * 13, 3, 7, 3, Vector3(0, -a * PI / 2, 0.4))
		"camp":
			for z in [-9, 9]:
				_b(s, _c(DARK), -5, 9, z, 1.6, 22, 1.6, Vector3(0, 0, -0.5))
				_b(s, _c(DARK), 5, 9, z, 1.6, 22, 1.6, Vector3(0, 0, 0.5))
			_b(s, _c("#d9a441"), -5.4, 9, 0, 1, 20, 21, Vector3(0, 0, -0.5))
			_b(s, _c("#c08f34"), 5.4, 12, -4, 1, 14, 13, Vector3(0, 0, 0.5))
			_b(s, _c("#d9a441"), 9.4, 2, 7, 6, 0.8, 7, Vector3(0, 0.4, 0.2))
			_b(s, _c("#c0504d"), 0, 1.4, 0, 6, 2, 15)
			for a in 5: _b(s, _c("#8d8f9c"), -16 + cos(a * 1.26) * 4, 1, 12 + sin(a * 1.26) * 4, 2.6, 2, 2.6, Vector3(0, a, 0))
			_b(s, _c("#3a2a20"), -16, 1.2, 12, 5, 1.6, 1.8, Vector3(0, 0.6, 0))
			_b(s, _c("#ff9a3c", 1.0), -16, 1.8, 12, 1.8, 1.4, 1.8)
			_b(s, _c(DARK), 15, 9, 13, 1.6, 18, 1.6, Vector3(0.1, 0, 0.12))
			_b(s, _c("#ffd98a", 0.95), 14, 15, 15, 3.4, 4.4, 3.4)
		"wreck":
			_b(s, _c("#c9ced9"), 0, 9, 0, 16, 11, 34, Vector3(0.14, 0, 0.16))
			_b(s, _c("#dfe3ea"), 0, 12.6, 9, 12, 8, 14, Vector3(0.14, 0, 0.16))
			_b(s, _c("#3a6ea5", 0.25), -1, 15.4, 12, 9, 5, 8, Vector3(0.14, 0, 0.16))
			_b(s, _c("#ff8a3c"), 0, 9.6, -6, 16.8, 2.2, 5, Vector3(0.14, 0, 0.16))
			_b(s, _c("#aeb4c2"), -18, 5, -4, 22, 2, 11, Vector3(0, 0.3, 0.3))
			_b(s, _c("#aeb4c2"), 21, 1.4, 10, 17, 2, 10, Vector3(0.06, 0.9, 0))
			_b(s, _c("#4d5363"), 3, 8, -18, 8, 8, 6, Vector3(0.14, 0.1, 0.16))
			_b(s, _c("#2c2f3a"), 3, 8.4, -21.4, 5.6, 5.6, 1.4, Vector3(0.14, 0.1, 0.16))
			_b(s, _c("#ff7a3c", 0.9), 6, 4, -14, 3, 2, 3)
			_b(s, _c("#5b6274"), -9, 1.4, 22, 6, 3, 4, Vector3(0, 0.7, 0))
			_b(s, _c("#ff5a4a", 1.0), -2, 18, 1, 2, 2, 2)
		"liferaft":
			for q in [[0, -13, 30, 7], [0, 13, 30, 7]]: _b(s, _c("#ff8a3c"), q[0], 1, q[1], q[2], 7, q[3])
			for x in [-14, 14]: _b(s, _c("#f07a2c"), x, 1, 0, 7, 7, 24)
			_b(s, _c("#3d4458"), 0, -1, 0, 24, 1.4, 22)
			_b(s, _c("#c9a26b"), 4, 1.4, -5, 7, 4, 5)
			_b(s, _c("#f3ead8"), -5, 0.8, 4, 9, 2, 7, Vector3(0, 0.5, 0))
			_b(s, _c("#dfe3ea"), -13, 13, -12, 1.4, 20, 1.4)
			_b(s, _c("#d8433c"), -9, 20, -12, 8, 6, 0.8)
		"buoy":
			for a in 2: _b(s, _c("#d8433c"), 0, -1, 0, 16, 8, 16, Vector3(0, a * PI / 4, 0))
			_b(s, _c("#f3ead8"), 0, 3.6, 0, 14, 2, 14)
			for q in [[-4, -4], [4, -4], [-4, 4], [4, 4]]: _b(s, _c("#5b6274"), q[0] * 0.8, 14, q[1] * 0.8, 1.4, 20, 1.4, Vector3(q[1] * -0.03, 0, q[0] * 0.03))
			_b(s, _c("#e3b04a"), 0, 15, 0, 5, 5, 5)
			_b(s, _c("#ff5a4a", 1.0), 0, 25, 0, 4, 3.4, 4)
			_b(s, _c("#3d4458"), 0, 7, 5.4, 6, 5, 3)
		"derelict":
			_b(s, _c("#8a90a0"), 0, 0, 0, 14, 11, 46)
			_b(s, _c("#a7adbd"), 0, 6, 10, 10, 5, 18)
			_b(s, _c("#c98d54"), 0, 1, -8, 14.6, 3, 8)
			_b(s, _c("#6b7182"), 0, 0, 25, 9, 7, 8)
			for x in [-1, 1]:
				_b(s, _c("#767c8d"), x * 15, -1, -10, 18, 2, 14, Vector3(0, x * 0.3, 0))
				_b(s, _c("#4d5363"), x * 24, -1, -14, 6, 6, 20)
				_b(s, _c("#2c2f3a"), x * 24, -1, -24.4, 4, 4, 1)
			for i in 5: _b(s, _c("#ffd98a", 0.9 if i == 3 else 0.0), 7.2, 2.6, 14 - i * 6, 0.6, 2, 3)
			_b(s, _c("#2c2f3a"), -4, 5.4, -14, 7, 2, 7, Vector3(0, 0.5, 0.1))
			_b(s, _c("#767c8d"), -11, 13, -18, 6, 1.4, 5, Vector3(0.7, 0.5, 0.4))
			_b(s, _c("#767c8d"), -7, 18, -9, 3, 1, 4, Vector3(1.7, 0.2, 0.9))
			_b(s, _c("#ff5a4a", 1.0), 0, 9.6, 3, 1.6, 1.6, 1.6)
		"satellite":
			_b(s, _c("#d9a441"), 0, 0, 0, 9, 13, 9)
			_b(s, _c("#dfe3ea"), 0, 7.4, 0, 7, 2, 7)
			for x in [-1, 1]:
				_b(s, _c("#7f8596"), x * 7, 0, 0, 6, 1.2, 1.2)
				_b(s, _c("#2f5fc8"), x * 20, 0, 0, 21, 0.8, 10, Vector3(0.4, 0, 0))
				for i in 3: _b(s, _c("#c9ced9"), x * (13 + i * 7), 0.1, 0, 0.6, 1.1, 10.4, Vector3(0.4, 0, 0))
			_b(s, _c("#dfe3ea"), 0, -3, 7, 10, 10, 1.4, Vector3(0.3, 0, 0))
			_b(s, _c("#7f8596"), 0, -2, 10, 1, 1, 6, Vector3(0.3, 0, 0))
			_b(s, _c("#ff5a4a", 1.0), 0, 9.4, 0, 1.6, 2, 1.6)
		"cargo":
			for q in [[0, 0, 0, "#d8574f", 0.1], [18, 6, -10, "#3a6ea5", 0.7], [-16, -5, 8, "#5f9e5a", -0.5], [6, -11, 18, "#e3b04a", 1.2]]:
				_b(s, _c(q[3]), q[0], q[1], q[2], 9, 9, 20, Vector3(q[4] * 0.4, q[4], 0))
				for k in [-9.4, 9.4]: _b(s, _c("#3d4458"), q[0] + sin(q[4]) * k, q[1] - sin(q[4] * 0.4) * k, q[2] + cos(q[4]) * k, 9.8, 9.8, 1.6, Vector3(q[4] * 0.4, q[4], 0))
			_b(s, _c("#ff5a4a", 1.0), 0, 5.4, 0, 1.6, 1.4, 1.6)
		"courier": # broken in two, the nose in the ground
			var hull := Vector3(0.16, 0.0, 0.1)
			_b(s, _c("#c9ced9"), 0, 8, 4, 15, 11, 30, hull)
			_b(s, _c("#dfe3ea"), 0, 12.4, 1, 11, 6, 22, hull)
			_b(s, _c("#ff8a3c"), 0, 9, -5, 15.6, 2, 6, hull)
			_b(s, _c("#ff8a3c"), 0, 7, 13, 15.6, 2, 3, hull)
			_b(s, _c("#2b3f63", 0.3), 0, 10.6, 15, 9, 4.6, 7, Vector3(0.5, 0, 0.1))
			_b(s, _c("#3d4458"), 7.8, 7, 2, 0.8, 7, 5.6, hull) # the hatch
			_b(s, _c("#5ce1ff", 0.9), 8.2, 8, 2, 0.6, 2, 3, hull)
			for i in 4: _b(s, _c("#ffd98a", 0.9 if i % 2 else 0.1), -7.8, 9.4, 9 - i * 5, 0.6, 1.6, 2.4, hull)
			_b(s, _c("#5b6274"), 0, 9.6, -12, 12, 8, 3, Vector3(0.16, 0.12, 0.3)) # torn open
			for q in [[-5, 13, 0.4], [4, 14, -0.3], [6, 6, 0.8], [-6, 6, -0.7], [1, 5, 0.1]]: _b(s, _c("#8d95a6"), q[0], q[1], -14.6, 1.4, 1.2, 5, Vector3(q[2], q[2] * 0.7, 0))
			_b(s, _c("#ff7a3c", 1.0), 1, 8.6, -13.8, 6, 4, 1)
			_b(s, _c("#aeb4c2"), 4, 5, -27, 14, 10, 13, Vector3(-0.1, 0.5, -0.35)) # the tail lies behind it
			_b(s, _c("#ff8a3c"), 4, 5.4, -27, 14.4, 2, 5, Vector3(-0.1, 0.5, -0.35))
			_b(s, _c("#c9ced9"), 8, 13, -30, 1.8, 12, 8, Vector3(0.2, 0.5, -0.5))
			for x in [-3.6, 3.6]:
				_b(s, _c("#3d4458"), x + 0.6, 5.2, -34.4, 5.4, 5.4, 4, Vector3(-0.1, 0.5, -0.35))
				_b(s, _c("#ff9a3c", 1.0), x - 0.6, 5.2, -36.6, 3.4, 3.4, 1, Vector3(-0.1, 0.5, -0.35))
			_b(s, _c("#aeb4c2"), -17, 3.4, 0, 21, 1.8, 9, Vector3(0, 0.35, 0.26)) # wings
			_b(s, _c("#d8574f"), -25, 1.6, 2, 5, 2, 8.4, Vector3(0, 0.35, 0.26))
			_b(s, _c("#aeb4c2"), 21, 1.2, -13, 17, 1.8, 9, Vector3(0.1, 1.1, 0.05))
			for a in 11: _b(s, _c("#6b574c" if a % 2 else "#57483f"), cos(a * 0.38 + 0.6) * 13, 1, 15 + sin(a * 0.38 + 0.6) * 9, 6, 3.6 + a % 3, 4.6, Vector3(0.25, -a * 0.6, 0.3)) # the ground it pushed up
			for q in [[-12, -10, 0.4], [13, 9, 1.2], [-9, -24, 2.0], [16, -26, 0.9]]: _b(s, _c("#5b6274"), q[0], 0.8, q[1], 3.4, 1.6, 2.2, Vector3(0.1, q[2], 0.2))
			_b(s, _c("#ff5a4a", 1.0), 0, 16.4, 0, 1.4, 1.6, 1.4)
		"salvager": # hangs in the air, its light down to the ground
			_b(s, _c("#e3b04a"), 0, 0, 0, 16, 6, 24)
			_b(s, _c("#3d4458"), 0, -3.4, 0, 12, 1.6, 18)
			_b(s, _c("#f1c767"), 0, 3.6, 5, 10, 3, 10)
			_b(s, _c("#2b3f63", 0.4), 0, 3.4, 10.6, 8, 2.6, 3, Vector3(0.4, 0, 0))
			for i in 4: _b(s, _c("#2c2f3a"), 0, 0.2, -9 + i * 6, 16.4, 6.2, 1.6, Vector3(0, 0.5, 0))
			for x in [-1, 1]:
				_b(s, _c("#5b6274"), x * 11, 0, -5, 6, 2.4, 8)
				_b(s, _c("#4d5363"), x * 15.6, 0, -5, 5.6, 5.6, 13)
				_b(s, _c("#5ce1ff", 1.0), x * 15.6, 0, -11.8, 4, 4, 0.8)
				_b(s, _c("#5ce1ff", 1.0), x * 15.6, -3, -5, 4, 0.8, 8)
				_b(s, _c("#8d95a6"), x * 6.4, -6, 6, 1.2, 7, 1.2, Vector3(0.4, 0, x * 0.3))
			_b(s, _c("#8d95a6"), 0, -9, 0, 0.7, 11, 0.7)
			_b(s, _c("#d8574f"), 0, -15, 0, 3, 2, 3)
			for q in [[-6, 12.2], [6, 12.2]]: _b(s, _c("#fff3c4", 1.0), q[0], -0.6, q[1], 2.4, 1.8, 0.8)
		"survivor": # sits on a case and holds the arm
			_b(s, _c("#5b6274"), 0, 3, -1, 9, 6, 6)
			_b(s, _c("#ff8a3c"), 0, 11, -1, 7.4, 9, 4.4, Vector3(0.12, 0, 0))
			_b(s, _c("#dfe3ea"), 0, 12.4, 1.4, 5, 2, 0.8, Vector3(0.12, 0, 0))
			for x in [-1, 1]:
				_b(s, _c("#e07a30"), x * 2.2, 6.6, 3.4, 3.2, 3.2, 8)
				_b(s, _c("#e07a30"), x * 2.2, 3.4, 6.4, 3, 6, 3)
				_b(s, _c("#3d4458"), x * 2.2, 0.9, 7, 3.2, 1.8, 4.6)
			_b(s, _c("#ff8a3c"), -5, 11, 0.4, 2.8, 7.4, 3, Vector3(-0.5, 0, 0))
			_b(s, _c("#f3ead8"), 3, 9.8, 2.6, 8, 2.8, 2.8, Vector3(0, 0.5, 0.2)) # in a bandage
			_b(s, _c("#c98f6a"), 0, 18.6, 0.2, 6, 6, 6)
			_b(s, _c("#4a3226"), 0, 21.4, -0.4, 6.6, 1.8, 6.8)
			_b(s, _c("#4a3226"), 0, 19, -3, 6.6, 5, 1.4)
			for x in [-1.4, 1.4]: _b(s, _c("#231d26"), x, 18.8, 3.4, 0.9, 1.2, 0.5)
			_b(s, _c("#5ce1ff", 1.0), 7, 3, 4, 2, 3, 2) # a lamp
			_b(s, _c("#3d4458"), 7, 5, 4, 2.6, 1, 2.6)
		"hut": # what is left of one
			for q in [[-13, -11, 24, 0.03], [13, -11, 21, -0.05], [-13, 11, 17, 0.1], [13, 11, 6, 0.2]]: _b(s, _c(DARK), q[0], q[2] / 2.0, q[1], 2.6, q[2], 2.6, Vector3(q[3], 0, -q[3]))
			for i in 5: _b(s, _c(WOOD if i % 2 else "#94602f"), i * 0.4 - 1, 2.2 + i * 4.2, -11, 27 - i * 1.6, 3.8, 1.4, Vector3(0, 0, 0.02 * (i % 3 - 1)))
			for i in 4: _b(s, _c("#94602f" if i % 2 else WOOD), -13, 2.2 + i * 4.2, -i * 1.8, 1.4, 3.8, 22 - i * 4)
			for i in 6: _b(s, _c("#8a8060" if i % 2 else "#9c9070"), -10 + i * 4.4, 20.6 - i * 1.5, -4 + i * 0.4, 4.6, 1.4, 21 - i, Vector3(0.04 * i, 0, -0.33)) # the roof has come down on one side
			_b(s, _c("#7a5530"), 15, 1.2, 6, 3, 1, 17, Vector3(0, 0.6, 0.1))
			_b(s, _c("#7a5530"), 9, 0.9, 14, 15, 1, 3, Vector3(0, 0.3, 0))
			_b(s, _c("#c9a26b"), -7, 7, -5, 8, 1.2, 6) # a table, a stool, a stove
			for x in [-10, -4]: _b(s, _c(DARK), x, 3.2, -5, 1.2, 6.4, 5)
			_b(s, _c("#f3ead8"), -8, 7.8, -4.6, 3, 0.4, 3.6, Vector3(0, 0.4, 0))
			_b(s, _c("#c8a060"), 2, 2, 3, 4, 4, 4, Vector3(0, 0.5, 1.5))
			_b(s, _c("#4d5363"), 6, 4, -7, 6, 8, 5)
			_b(s, _c("#5b6274"), 6, 14, -7.6, 2, 13, 2, Vector3(0, 0, 0.06))
			_b(s, _c("#5f9e5a"), -14, 5, 6, 2, 9, 5) # what grows in again
			_b(s, _c("#6fae62"), -9, 22, -8, 7, 1.6, 6, Vector3(0, 0, -0.33))
			_b(s, _c("#5f9e5a"), 11, 1.6, -13.6, 7, 3.4, 3)
		"dome": # the same on a moon
			for a in 8: if a != 2: _b(s, _c("#c9ced9" if a % 2 else "#dfe3ea"), cos(a * PI / 4) * 11, 6, sin(a * PI / 4) * 11, 9.4, 12, 2, Vector3(0, PI / 2 - a * PI / 4, 0))
			for a in 8: if a % 3: _b(s, _c("#aeb4c2"), cos(a * PI / 4) * 8, 14, sin(a * PI / 4) * 8, 8, 8, 1.6, Vector3(0, PI / 2 - a * PI / 4, 0) + Vector3(-0.75, 0, 0))
			_b(s, _c("#ff8a3c"), 0, 18, 0, 8, 1.6, 8, Vector3(0.1, 0.3, 0))
			_b(s, _c("#5b6274"), 0, 0.8, 0, 22, 1.6, 22, Vector3(0, PI / 8, 0))
			for x in [-5.6, 5.6]: _b(s, _c("#3d4458"), x, 6, 11.6, 1.6, 12, 2.6)
			_b(s, _c("#3d4458"), 0, 12.4, 11.6, 12.8, 1.6, 2.6)
			_b(s, _c("#c9a26b"), -3, 4, -3, 7, 1, 5)
			_b(s, _c("#5b6274"), -3, 2.4, -3, 2, 3, 2)
			_b(s, _c("#c8553d"), 4, 2.4, -4, 4, 3, 9)
			_b(s, _c("#8d95a6"), 13, 9, -10, 1, 18, 1, Vector3(0.1, 0, -0.1))
			_b(s, _c("#ff5a4a", 1.0), 12, 18.4, -9, 1.6, 1.6, 1.6)
			for q in [[14, 6, 0.5], [-15, 4, 1.3], [-12, 13, 0.2]]: _b(s, _c("#aeb4c2"), q[0], 0.8, q[1], 6, 1.4, 4, Vector3(0.1, q[2], 0.1))
		"page": # on a flat stone, held down by a small one
			_b(s, _c("#8d8f9c"), 0, 1.6, 0, 9, 3.2, 8, Vector3(0, 0.3, 0))
			_b(s, _c("#f7edd2", 0.35), 0, 3.6, 0, 6, 0.5, 7.4, Vector3(0, 0.15, 0))
			for i in 4: _b(s, _c("#8a7a66"), -0.2, 3.9, -2.2 + i * 1.4, 4 - i % 2, 0.2, 0.5, Vector3(0, 0.15, 0))
			_b(s, _c("#6d6f7c"), 2, 4.4, 2.6, 2.2, 1.4, 2, Vector3(0, 0.6, 0))
		"heart": # the core of a falling star
			_b(s, _c("#3a3440"), 0, 6, 0, 17, 12, 15, Vector3(0.2, 0.3, 0.1))
			_b(s, _c("#4b4452"), 4, 11, -3, 10, 8, 9, Vector3(-0.2, 0.8, 0.2))
			_b(s, _c("#2f2a36"), -8, 4, 5, 9, 9, 8, Vector3(0.3, 0.2, 0.5))
			for q in [[0, 8, 0, 18, 5, 4, 0.5], [0, 7, 0, 5, 14, 17, 0.2], [2, 9, 1, 12, 12, 5, 1.1]]: _b(s, _c("#7fe8ff", 1.0), q[0], q[1], q[2], q[3], q[4], q[5], Vector3(q[6], q[6] * 1.7, q[6]))
			_b(s, _c("#e6fbff", 1.0), 1, 14.6, 0, 4, 5, 4, Vector3(0.2, 0.6, 0.2))
			for a in 9: _b(s, _c("#4a3d38" if a % 2 else "#6b574c"), cos(a * 0.7) * 17, 1.2, sin(a * 0.7) * 17, 9, 5, 6, Vector3(0.25, -a * 0.7, 0.35))
		"key":
			_b(s, _c("#e3b04a"), -4.4, 1, 0, 2, 1.6, 6)
			_b(s, _c("#e3b04a"), 0, 1, 0, 2, 1.6, 6)
			for z in [-2.6, 2.6]: _b(s, _c("#f1c767"), -2.2, 1, z, 5, 1.6, 1.8)
			_b(s, _c("#e3b04a"), 4, 1, 0, 8, 1.4, 1.8)
			for x in [5, 7.4]: _b(s, _c("#f1c767"), x, 1, 1.9, 1.4, 1.4, 2.4)
		"bell":
			_b(s, _c("#e3b04a"), 0, 1.2, 0, 10, 2.4, 10)
			_b(s, _c("#f1c767"), 0, 4.6, 0, 7.6, 5, 7.6)
			_b(s, _c("#e3b04a"), 0, 8, 0, 5.4, 2.4, 5.4)
			_b(s, _c(DARK), 0, 10.4, 0, 1.8, 3, 4)
		"stone":
			_b(s, _c("#cfc6b6"), 0, 2.6, 0, 9, 5.4, 6.4, Vector3(0.12, 0.4, 0.08))
			_b(s, _c("#b7ad9c"), 3, 4.4, -1, 5, 4, 5, Vector3(-0.2, 0.9, 0.1))
			_b(s, _c("#7d7468"), -1, 4.4, 2.6, 4.4, 0.8, 1.2, Vector3(0.12, 0.4, 0.08))
		"gear":
			for a in 4: _b(s, _c("#7f8596"), 0, 1.4, 0, 12.4, 2, 2.6, Vector3(0, a * PI / 4, 0))
			_b(s, _c("#a7adbd"), 0, 1.6, 0, 7.6, 2.6, 7.6)
			_b(s, _c("#a7adbd"), 0, 1.6, 0, 7.6, 2.5, 7.6, Vector3(0, PI / 4, 0))
			_b(s, _c("#3a3f4e"), 0, 2.8, 0, 2.6, 0.6, 2.6)
		"coin":
			_b(s, _c("#e3b04a"), 0, 1, 0, 6.4, 1.6, 6.4)
			_b(s, _c("#e3b04a"), 0, 1, 0, 6.4, 1.5, 6.4, Vector3(0, PI / 4, 0))
			_b(s, _c("#ffe08a", 0.35), 0, 1.9, 0, 2.6, 0.5, 2.6, Vector3(0, PI / 4, 0))
		"hat":
			_b(s, _c("#8a5f38"), 0, 1, 0, 15, 1.4, 13)
			_b(s, _c("#a3744a"), 0, 4, 0, 8.4, 5, 7.4)
			_b(s, _c("#5b3a22"), 0, 2.4, 0, 8.9, 1.6, 7.9)
		"boot":
			_b(s, _c("#7a4d2c"), 0, 2, 1.6, 5, 3.4, 10)
			_b(s, _c("#8d5c37"), 0, 6.6, -1.6, 5, 7, 5)
			_b(s, _c("#c99a63"), 0, 10, -1.6, 5.8, 1.6, 5.8)
			_b(s, _c("#3a2a20"), 0, 0.6, 1.6, 5.6, 1.2, 10.8)
		"glove":
			_b(s, _c("#c8553d"), 0, 1.4, 0, 6, 2.4, 6)
			for i in 4: _b(s, _c("#d8674e"), -2.3 + i * 1.55, 1.4, 4.4 + [0, 0.8, 0.8, 0.2][i], 1.35, 2, 4)
			_b(s, _c("#d8674e"), 3.8, 1.4, 0.4, 3, 2, 1.8, Vector3(0, -0.5, 0))
			_b(s, _c("#f3ead8"), 0, 1.6, -3.8, 6.6, 3, 2.2)
		"cup":
			_b(s, _c("#f3ead8"), 0, 0.7, 0, 9, 1, 9)
			_b(s, _c("#fff6df"), 0, 3.6, 0, 5.6, 5, 5.6)
			_b(s, _c("#5fa8d8"), 0, 4.2, 0, 5.9, 1.2, 5.9)
			_b(s, _c("#7a4d2c"), 0, 6.1, 0, 4.4, 0.3, 4.4)
			_b(s, _c("#fff6df"), 4, 3.8, 0, 2.6, 3, 1.2)
		"ball":
			for a in [Vector3.ZERO, Vector3(PI / 4, 0, 0), Vector3(0, PI / 4, 0), Vector3(0, 0, PI / 4)]: _b(s, _c("#f7f1e3"), 0, 3.6, 0, 5.6, 5.6, 5.6, a)
			for x in [-2.6, 2.6]: _b(s, _c("#d8433c"), x, 4.4, 1.6, 0.7, 5, 4.4, Vector3(0.3, 0, 0))
		"plank":
			_b(s, _c(WOOD), 0, 1.4, 0, 16, 1.8, 5.4, Vector3(0, 0.3, 0.05))
			_b(s, _c(DARK), -5, 2.4, -0.8, 1.2, 0.8, 1.2)
			_b(s, _c(DARK), 5, 2.2, 1.4, 1.2, 0.8, 1.2)
			_b(s, _c("#f3ead8"), 0, 2.5, 0, 8, 0.5, 2, Vector3(0, 0.3, 0.05))
		"cushion":
			_b(s, _c("#c23b3b"), 0, 2.4, 0, 12, 3.4, 12, Vector3(0, 0.3, 0))
			_b(s, _c("#d8574f"), 0, 2.6, 0, 9.4, 4.6, 9.4, Vector3(0, 0.3, 0))
			_b(s, _c("#e3b04a"), 0, 5, 0, 1.8, 0.8, 1.8)
		_: return false
	return true

## A stand of the museum: a stone foot, six places under glass posts, and what has been brought so far.
static func _rune(s: Shaper, marks: int, on: bool) -> void:
	_b(s, _c("#a59d8a"), 0, 14, 0, 9, 28, 6, Vector3(0.03, 0.1, 0.05))
	_b(s, _c("#b8af9b"), 0.6, 27.6, 0, 7, 4, 5, Vector3(0.05, 0.1, 0.35))
	_b(s, _c("#8b8372"), -0.4, 2.4, 0.4, 12, 5, 9, Vector3(0, 0.25, 0))
	_b(s, _c("#5f9e5a"), -3.4, 4.6, 2.6, 5, 3, 4, Vector3(0, 0.4, 0.1))
	var glow := _c("#8ff5e6", 1.0) if on else _c("#4e493f")
	for i in marks: _b(s, glow, 0.4, 23.4 - i * 4.2, 3.2, 5, 2, 0.9, Vector3(0.03, 0.1, 0.05 + (0.35 if i % 2 else -0.35)))
	if on: _b(s, _c("#d8fff8", 1.0), 1, 33, 0, 2, 3.4, 2, Vector3(0.6, 0.6, 0))

## Two leaning stones, one across, and in the ground between them a lid that turns away.
static func _gate(s: Shaper, open: bool) -> void:
	for x in [-1, 1]:
		_b(s, _c("#a59d8a"), x * 13, 17, 0, 8, 34, 9, Vector3(0, 0, x * 0.05))
		_b(s, _c("#8b8372"), x * 13.6, 3, 0.6, 11, 6, 12, Vector3(0, x * 0.2, 0))
		_b(s, _c("#b8af9b"), x * 12.4, 24, 0, 8.6, 3, 9.6, Vector3(0, 0, x * 0.05))
		for i in 3: _b(s, _c("#8ff5e6", 1.0) if open else _c("#4e493f"), x * 12.6, 12 + i * 5, 4.8, 3.4, 1.4, 0.8, Vector3(0, 0, 0.4 if i % 2 else -0.4))
	_b(s, _c("#b8af9b"), 0, 36.4, 0, 38, 7, 10, Vector3(0, 0, 0.03))
	_b(s, _c("#5f9e5a"), -9, 40, 0, 13, 2, 9, Vector3(0, 0, 0.03))
	_b(s, _c("#5f9e5a"), -17, 33, 4.6, 3, 9, 2)
	for a in 10: _b(s, _c("#8b8372" if a % 2 else "#a59d8a"), cos(a * TAU / 10) * 11, 1.2, 12 + sin(a * TAU / 10) * 11, 7, 2.6, 4, Vector3(0, -a * TAU / 10 + PI / 2, 0))
	if open:
		_b(s, _c("#8ff5e6", 1.0), 0, 1, 12, 14, 0.8, 14, Vector3(0, PI / 4, 0))
		_b(s, _c("#8ff5e6", 1.0), 0, 1.1, 12, 14, 0.8, 14)
		_b(s, _c("#8b8372"), 14, 2.8, 22, 14, 2.4, 14, Vector3(0.1, 0.4, 0.12))
		_b(s, _c("#d9a441"), 0, 5, 12, 9, 7, 6, Vector3(0, 0.3, 0))
		_b(s, _c("#f1c767"), 0, 9, 11, 9.4, 2.6, 6.4, Vector3(-0.4, 0.3, 0))
		_b(s, _c("#d8fff8", 1.0), 0, 20, 0, 15, 26, 0.5) # light stands between the stones
	else:
		_b(s, _c("#b8af9b"), 0, 1.6, 12, 15, 2.4, 15, Vector3(0, PI / 4, 0))
		_b(s, _c("#4e493f"), 0, 3, 12, 5, 0.6, 5)

static func _stand(s: Shaper, which: String, have: String) -> void:
	var glow: String = {"stones": "#8fd8ff", "plants": "#8fd66a", "sea": "#6fd3ff", "pictures": "#ffd36b", "things": "#ffb27a", "peoples": "#d8a8ff"}.get(which, "#5ce1ff")
	var full := not have.contains("0")
	_b(s, _c("#3d4260"), 0, 1.2, 0, 42, 2.4, 20)
	_b(s, _c("#d9dbe6"), 0, 7, 0, 38, 9.4, 16)
	_b(s, _c(glow, 0.9), 0, 11.9, 0, 39, 0.8, 17)
	_b(s, _c("#f0f1f7"), 0, 13, 0, 41, 1.6, 19)
	_b(s, _c("#3d4260"), 0, 7.4, 8.3, 16, 4.6, 0.8)
	_b(s, _c("#ffe9b0", 0.5), 0, 7.4, 8.8, 12, 0.7, 0.3)
	for x in [-19.4, 19.4]: for z in [-8.4, 8.4]: _b(s, _c("#c9a24a"), x, 22, z, 1.2, 17, 1.2)
	for z in [-8.4, 8.4]: _b(s, _c("#c9a24a"), 0, 30.8, z, 40, 1.2, 1.2)
	for x in [-19.4, 19.4]: _b(s, _c("#c9a24a"), x, 30.8, 0, 1.2, 1.2, 17)
	_b(s, _c("#3d4260"), 0, 34, -8, 30, 5, 1.4)
	_b(s, _c(glow, 1.0 if full else 0.45), 0, 34, -7.1, 27, 2.6, 0.6)
	for i in have.length():
		var x: float = -13.5 + (i % 3) * 13.5
		var z: float = -4.0 if i < 3 else 4.0
		var y := 13.8 + (4.0 if i < 3 else 0.0)
		if i < 3: _b(s, _c("#d9dbe6"), x, 15.8, z, 9, 4, 6.4)
		if have[i] != "1":
			_b(s, _c("#8f94ad"), x, y + 0.3, z, 5, 0.5, 3.4)
			continue
		match which:
			"stones":
				var c: String = ["#bff4ff", "#ff8a3c", "#ffd24a", "#a9d8ff", "#d06bff", "#5aa8ff"][i]
				_b(s, _c(c, 0.45), x, y + 2.8, z, 3.4, 5.6, 3.4, Vector3(0.2, 0.6, 0.3))
				_b(s, _c(c, 0.3), x + 2.2, y + 1.4, z + 0.6, 2.2, 3, 2.2, Vector3(0, 0.3, -0.5))
			"plants":
				var c: String = ["#f08ad0", "#a98bf0", "#fff3a0", "#ffb04a", "#a9e4ff", "#6ff0c0"][i]
				_b(s, _c("#a8603c"), x, y + 1.3, z, 4, 2.6, 4)
				_b(s, _c("#4f9a4a"), x, y + 4.4, z, 0.9, 4, 0.9)
				_b(s, _c("#5fb055"), x + 1.2, y + 3.8, z, 2.4, 0.7, 1.4, Vector3(0, 0, 0.5))
				_b(s, _c(c, 0.35), x, y + 7.2, z, 4, 2.4, 4, Vector3(0, 0.5, 0))
			"sea":
				var c := Color(["#c9d3e0", "#8fa3b8", "#4a5a8a", "#b5583a", "#b98cff", "#8fe0ff"][i])
				_b(s, _c("#c9a24a"), x, y + 1.6, z, 0.8, 3, 0.8)
				_b(s, _c("#" + c.to_html(false)), x, y + 4.6, z, 7, 3.2, 1.8)
				_b(s, _c("#" + c.darkened(0.3).to_html(false)), x + 4.2, y + 4.6, z, 1.8, 4, 1)
				_b(s, _c("#14182a"), x - 2.4, y + 5, z + 0.8, 0.8, 0.8, 0.5)
			"pictures":
				_b(s, _c("#8a5a34"), x, y + 4, z, 8.6, 7.6, 1, Vector3(-0.18, 0, 0))
				_b(s, _c(["#3f7fc8", "#dcecf5", "#7fae5a", "#e0b25a", "#b9a3e8", "#2f8f96"][i]), x, y + 4, z + 0.5, 7, 6, 0.6, Vector3(-0.18, 0, 0))
				_b(s, _c(["#24466e", "#f8f6ee", "#22242c", "#a8642c", "#f4ecff", "#ff9a4a"][i]), x, y + 3.4, z + 0.9, 3.6, 2.4, 0.4, Vector3(-0.18, 0, 0))
			"peoples":
				match i:
					0: # a keystone with a thumbprint
						_b(s, _c("#b8a09a"), x, y + 2, z, 4.4, 4, 3.4)
						_b(s, _c("#c8b2ab"), x, y + 5, z, 6, 2.2, 3.6)
						_b(s, _c("#7d6862"), x, y + 3, z + 1.8, 1.3, 1.8, 0.3)
					1: # page nine, under glass
						_b(s, _c("#a9d8ff", 0.3), x, y + 3.4, z, 5.4, 6.4, 0.5, Vector3(-0.2, 0, 0))
						_b(s, _c("#eef2f8"), x, y + 3.4, z + 0.5, 4.2, 5.2, 0.3, Vector3(-0.2, 0, 0))
						for q in 4: _b(s, _c("#5a6478"), x - 0.3 * (q % 2), y + 5 - q * 1.05, z + 0.6 + q * 0.21, 2.9, 0.35, 0.2, Vector3(-0.2, 0, 0))
					2:
						_b(s, _c("#6b4426"), x, y + 7.2, z, 7, 0.9, 1.2)
						for q in [-3.2, 3.2]: _b(s, _c("#6b4426"), x + q, y + 3.6, z, 0.9, 7.2, 1.2)
						_b(s, _c("#d8a23c"), x, y + 5, z, 2.6, 2.4, 2.6)
						_b(s, _c("#d8a23c"), x, y + 3.3, z, 4, 1.2, 4)
						_b(s, _c("#7a5418"), x, y + 2.4, z, 0.9, 1.2, 0.9)
					3:
						_b(s, _c("#6a4a9a"), x, y + 1.9, z, 6.4, 0.9, 5, Vector3(0.5, 0, 0))
						_b(s, _c("#f3ead8"), x, y + 2.6, z, 5.8, 0.9, 4.5, Vector3(0.5, 0, 0))
						_b(s, _c("#ffd36b"), x + 1.6, y + 2.6, z + 0.6, 0.7, 1.2, 4.6, Vector3(0.5, 0, 0))
					4: # one hour, the important one
						_b(s, _c("#b8842c"), x, y + 0.6, z, 6.4, 1.2, 6.4)
						_b(s, _c("#f0c860"), x, y + 1.4, z, 5.2, 0.5, 5.2, Vector3(0, PI / 4, 0))
						_b(s, _c("#7a5418"), x, y + 3, z, 0.6, 3.4, 3.4, Vector3(0.6, 0, 0))
					5:
						_b(s, _c("#b8542c"), x, y + 3, z, 6, 6, 1, Vector3(-0.25, 0, 0))
						_b(s, _c("#f3ead8"), x, y + 3, z + 0.5, 4.8, 4.8, 0.4, Vector3(-0.25, 0, 0))
						for q in [-0.7, 0.7]: _b(s, _c("#c83c4a"), x + q, y + 3.3, z + 0.9, 1.7, 2.6, 0.3, Vector3(-0.25, 0, q * 1.1))
			_:
				match i:
					0:
						_b(s, _c("#f0f1f7"), x, y + 1.8, z, 4, 3.4, 4)
						_b(s, _c("#5fa8d8"), x + 2.8, y + 2, z, 1.8, 0.8, 0.8)
						_b(s, _c("#f0f1f7"), x - 3.6, y + 0.9, z + 1, 1.8, 1.8, 1.8)
					1:
						_b(s, _c("#c9a24a"), x, y + 5, z, 2, 2, 8, Vector3(0.45, 0.5, 0))
						for q in [-0.4, 0.4]: _b(s, _c("#6b4426"), x + q * 4, y + 2, z, 0.7, 4.6, 0.7, Vector3(0, 0, q))
					2:
						_b(s, _c("#8a5a34"), x, y + 3.4, z, 6, 6, 1.6)
						_b(s, _c("#fff6df"), x, y + 3.4, z + 0.8, 4.6, 4.6, 0.5)
						_b(s, _c("#22242c"), x, y + 4.2, z + 1.2, 0.6, 2, 0.3)
						_b(s, _c("#22242c"), x + 0.8, y + 3.4, z + 1.2, 1.8, 0.6, 0.3)
					3:
						_b(s, _c("#3a7fc0"), x, y + 2.4, z, 4, 4.6, 4, Vector3(0, 0.7, 0))
						_b(s, _c("#3a7fc0"), x, y + 5.6, z, 2.4, 2, 2.4, Vector3(0, 0.7, 0))
						_b(s, _c("#f3ead8"), x, y + 3, z, 4.2, 0.8, 4.2, Vector3(0, 0.7, 0))
					4:
						_b(s, _c("#22242c"), x, y + 2.6, z, 8, 5, 3)
						_b(s, _c("#f3f3f0"), x, y + 3, z + 2, 7, 0.7, 1.6)
					5:
						_b(s, _c("#6b4426"), x, y + 0.6, z, 4, 1, 4)
						_b(s, _c("#3f8fe0"), x, y + 4, z, 4.4, 4.4, 4.4, Vector3(0.3, 0.5, 0.2))
						_b(s, _c("#5fb055"), x, y + 4.3, z, 4.6, 1.8, 3.4, Vector3(0.3, 0.5, 0.2))

## Where a group game is opened: a lit board in the colour of the game with its sign on it, and its name above.
static func _game(s: Shaper, which: String, sea: bool) -> void:
	var col := Color(Games.info(which).color)
	var hue := "#" + col.to_html(false)
	var deep := "#" + col.darkened(0.55).to_html(false)
	if sea: # it swims
		for x in 5: _b(s, _c([WOOD, "#97622f"][x % 2]), -20 + x * 10, -1.4, 0, 9.6, 3, 34)
		for x in [-22, 22]: _b(s, _c("#e07a2c"), x, -2.0, 0, 5, 5, 30)
	_b(s, _c("#3d4260"), 0, 1.4, 0, 40, 2.8, 14)
	_b(s, _c(hue, 0.9), 0, 3.0, 0, 37, 0.6, 12.4)
	for x in [-17, 17]:
		_b(s, _c("#d9dbe6"), x, 22, 0, 3.6, 40, 4.6)
		_b(s, _c(hue, 0.9), x, 22, 2.5, 1.0, 36, 0.5)
	_b(s, _c("#d9dbe6"), 0, 6.6, 0, 31, 5, 3)
	_b(s, _c("#171c33"), 0, 21.6, -0.4, 31, 26, 2)
	_b(s, _c(deep, 0.25), 0, 21.6, 0.7, 28.4, 23.4, 0.4)
	_b(s, _c(hue, 0.6), 0, 21.6, -1.6, 24, 19, 0.4)
	_b(s, _c("#171c33"), 0, 21.6, -1.8, 21, 16, 0.4)
	_b(s, _c("#3d4260"), 0, 40.4, 0, 46, 9.6, 5)
	_b(s, _c("#f0f1f7", 0.35), 0, 40.4, 2.6, 43, 7.2, 0.5)
	_b(s, _c(hue, 0.95), 0, 45.8, 0, 46, 1.2, 5.4)
	var z := 1.6
	match which:
		"arena": # two swords
			for i in [-1, 1]:
				var t := Vector3(0, 0, i * 0.72)
				_b(s, _c("#eef2ff", 0.3), i * -1.4, 23.6, z + i * 0.3, 2.4, 18, 0.9, t)
				_b(s, _c("#c9a24a"), i * 5.2, 15.4, z + i * 0.3, 7.4, 1.6, 1.3, t)
				_b(s, _c("#7a4a2a"), i * 7.4, 12.8, z + i * 0.3, 1.8, 4.6, 1.2, t)
		"pit": # a fist
			for i in 4: _b(s, _c("#e8b48c"), -6 + i * 4, 25, z + 0.4, 3.7, 7, 2.6)
			_b(s, _c("#d79f78"), 0, 19.4, z, 15.6, 6, 2.2)
			_b(s, _c("#e8b48c"), -5, 20, z + 1.4, 8, 3.4, 1.6)
			_b(s, _c("#f0f1f7"), 0, 14, z, 12.4, 5, 2.2)
			_b(s, _c("#c8352f"), 0, 14, z + 1.2, 12.6, 1.2, 0.4)
		"training": # a target with an arrow in it
			for q in [[20, "#f3ead8"], [15, "#c8352f"], [10, "#f3ead8"], [5, "#ffc46b"]]:
				_b(s, _c(q[1]), 0, 21.6, z + (20 - q[0]) * 0.04, q[0], q[0] * 0.5, 0.8)
				_b(s, _c(q[1]), 0, 21.6, z + (20 - q[0]) * 0.04, q[0] * 0.72, q[0], 0.8)
			_b(s, _c("#8a5a34"), 1.4, 22.6, z + 5, 0.9, 0.9, 9, Vector3(-0.2, 0.2, 0))
			_b(s, _c("#5CE1FF"), 2.4, 23.6, z + 9.2, 2.6, 2.6, 1.6, Vector3(-0.2, 0.2, 0.7))
		"stowaway": # a helmet with somebody dark in it
			_b(s, _c("#f0f1f7"), 0, 23, z, 16, 14, 2.4)
			_b(s, _c("#f0f1f7"), 0, 13.4, z, 20, 5, 2.4)
			_b(s, _c("#0c1024"), 0, 23, z + 1.3, 12, 8.6, 0.6)
			for x in [-2.8, 2.8]: _b(s, _c("#ff4d4d", 1.0), x, 23.4, z + 1.8, 2.4, 1.4, 0.4)
			_b(s, _c(hue, 0.9), 0, 13.4, z + 1.4, 5, 1.6, 0.5)
		"showpiece": # a small house of blocks
			for x in 4: for y in 2: _b(s, _c(["#d9a066", "#c98f55"][(x + y) % 2]), -6 + x * 4, 14 + y * 4, z, 3.8, 3.8, 2)
			_b(s, _c("#6b4426"), 0, 14.6, z + 0.6, 3.6, 5, 1.6)
			for q in [[20, 0], [14, 1], [8, 2]]: _b(s, _c("#d8493f"), 0, 22 + q[1] * 2.4, z + 0.3, q[0], 2.3, 2.6)
			_b(s, _c("#ffd36b", 0.8), 9, 31, z, 2, 2, 0.8, Vector3(0, 0, 0.78))
		"fort": # a tower with a banner
			for x in [-7, 7]:
				_b(s, _c("#8f94ad"), x, 18, z, 6, 14, 2)
				for i in [-1, 1]: _b(s, _c("#8f94ad"), x + i * 2, 26, z, 1.8, 2.2, 2)
			_b(s, _c("#7b809a"), 0, 16, z - 0.2, 9, 10, 1.6)
			_b(s, _c("#171c33"), 0, 13.6, z + 0.7, 4, 5.4, 0.5)
			_b(s, _c("#d9dbe6"), 0, 26, z, 0.9, 12, 0.9)
			_b(s, _c("#c8352f"), 3.4, 29.4, z, 6, 4.4, 0.6)
		"race": # a chequered flag
			_b(s, _c("#d9dbe6"), -9.6, 21.4, z, 1.2, 21, 1.2)
			for x in 6: for y in 4: _b(s, _c("#f0f1f7" if (x + y) % 2 else "#1b2030"), -7.4 + x * 3, 29.4 - y * 3, z + sin(x * 1.1) * 0.5, 3, 3, 0.8)
