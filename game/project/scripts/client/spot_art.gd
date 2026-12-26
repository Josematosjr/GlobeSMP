class_name SpotArt
extends RefCounted
## Shapes of the things that server/part_spots.gd puts into the world. A new kind is one more branch in _shape().
## Lengths are in sixteenths of a block, y 0 is the ground, the front looks towards +z. One mesh and one picture each.

const D := 1.0 / 16.0
const WOOD := "#a8703c"
const DARK := "#6b4426"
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
	var a := of(kind)
	var m := MeshInstance3D.new()
	m.mesh = a[0]
	m.material_override = a[1]
	return m

static func _c(hex: String, glow := 0.0) -> Dictionary: return {"c": Color(hex), "tone": 0.05, "shine": [0.0, 0.3, glow]}
static func _b(s: Shaper, st: Dictionary, x: float, y: float, z: float, wide: float, high: float, long: float, turn := Vector3.ZERO) -> void: ## x, y, z: its middle
	s.box(st, Vector3(x, y, z) * D, Vector3(wide, high, long) * D, 0, turn)

static func _shape(s: Shaper, kind: String) -> bool:
	match kind:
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
		"mound":
			_b(s, _c("#7d5a3a"), 0, 0.8, 0, 15, 2.4, 15, Vector3(0, 0.3, 0))
			_b(s, _c("#96704a"), 0, 2.2, 0, 10, 2.2, 10, Vector3(0, 0.7, 0))
			_b(s, _c("#d8433c"), 0, 3.6, 0, 11, 0.8, 2.4, Vector3(0, 0.78, 0))
			_b(s, _c("#d8433c"), 0, 3.7, 0, 11, 0.8, 2.4, Vector3(0, -0.78, 0))
		"meteor":
			_b(s, _c("#4b4452"), 0, 5, 0, 15, 11, 13, Vector3(0.2, 0.4, 0.1))
			_b(s, _c("#5d5566"), 2, 9.5, -1, 9, 6, 8, Vector3(-0.1, 0.9, 0.2))
			_b(s, _c("#3a3440"), -5, 3, 4, 8, 7, 7, Vector3(0.3, 0.2, 0.5))
			for q in [[4.5, 7, 6.2, 2.4], [-3, 9.6, 3.6, 2], [6, 11, 0, 1.8], [-6.5, 5, -3, 2.2]]: _b(s, _c("#ff9a3c", 1.0), q[0], q[1], q[2], q[3], q[3] * 0.7, q[3], Vector3(0.4, 0.4, 0))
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
