class_name AlienProps
extends RefCounted
## What the people of the station hold: small shapes in the style of the tools (Shaper and Coat), one mesh and one
## picture each, shared by everybody. Lengths are in dots of 0.031 blocks.

const D := 0.031
## where it is held: "hand" (right fist), "both" (one in each fist), "chest" or "feet"; then place and turn there
const HOLD := {
	"tablet": ["hand", Vector3(-0.05, -0.02, -0.1), Vector3(-0.75, 0, 0)], "box": ["chest", Vector3(0, 0.12, -0.46), Vector3.ZERO], "broom": ["hand", Vector3(0, 0, 0), Vector3(-0.75, 0, 0)], "bag": ["hand", Vector3(0, -0.02, 0), Vector3.ZERO],
	"tray": ["hand", Vector3(0, 0.0, -0.1), Vector3(-1.97, 0, 0)], "ladle": ["hand", Vector3(0, -0.02, 0), Vector3(-1.2, 0, 0)],
	"cup": ["hand", Vector3(0, -0.03, -0.05), Vector3(-1.5, 0, 0)], "bread": ["hand", Vector3(0, -0.06, -0.03), Vector3(-1.3, 0, 0)], "gem": ["hand", Vector3(0, -0.09, -0.02), Vector3(-1.4, 0, 0)], "can": ["hand", Vector3(0, -0.03, 0), Vector3(-1.4, 0, 0)],
	"blaster": ["hand", Vector3(0, -0.1, -0.03), Vector3.ZERO], "torch": ["hand", Vector3(0, -0.02, 0), Vector3(-1.2, 0, 0)], "hammer": ["hand", Vector3(0, -0.01, 0), Vector3(-1.3, 0, 0)], "sticks": ["both", Vector3(0, -0.02, 0), Vector3(-2.6, 0, 0)], "sticks_wood": ["both", Vector3(0, -0.02, 0), Vector3(-2.3, 0, 0)],
	"mic": ["hand", Vector3(0, -0.02, 0), Vector3(-1.0, 0, 0)], "lute": ["chest", Vector3(0.02, -0.12, -0.27), Vector3(0, 0, 0.42)], "step": ["feet", Vector3(0, -0.155, 0), Vector3.ZERO], "drums": ["feet", Vector3.ZERO, Vector3.ZERO], "keys": ["chest", Vector3(0, -0.3, -0.62), Vector3.ZERO],
}
static var _made := {}
static func clear() -> void: _made.clear()

## [mesh, material]
static func get_prop(id: String) -> Array:
	if not _made.has(id):
		var s := Shaper.new()
		s.px = D
		s.unit = D * 0.42
		_shape(s, id)
		s.finish()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/beast.gdshader")
		mat.set_shader_parameter("coat", ImageTexture.create_from_image(Coat.new().paint(s)))
		_made[id] = [Shaper.mesh(s.arrays(false)), mat]
	return _made[id]

static func _c(hex: String, glow := 0.0) -> Dictionary: return {"c": Color(hex), "tone": 0.045, "shine": [0.0, 0.3, glow]}
static func _b(s: Shaper, st: Dictionary, x: float, y: float, z: float, wide: float, high: float, long: float, turn := Vector3.ZERO) -> void: ## x, y, z: its middle
	s.box(st, Vector3(x, y, z) * D, Vector3(wide, high, long) * D, 0, turn)

static func _shape(s: Shaper, id: String) -> void:
	match id:
		"tablet":
			_b(s, _c("#3d4260"), 0, 0, 0, 11, 1.2, 8)
			_b(s, _c("#5ce1ff", 0.9), 0, 0.7, 0, 9.6, 0.4, 6.6)
			for i in 3: _b(s, _c("#eafcff", 0.9), -1.5 + i * 0.6, 1.0, -1.8 + i * 1.7, 5.0 - i * 1.2, 0.3, 0.7)
		"tray":
			_b(s, _c("#c9ced8"), 0, 0, 0, 15, 0.8, 11)
			_b(s, _c("#e8ebf1"), 0, 0.7, -5.3, 15, 1.2, 0.8)
			_b(s, _c("#e8ebf1"), 0, 0.7, 5.3, 15, 1.2, 0.8)
			_b(s, _c("#e8ebf1"), -7.3, 0.7, 0, 0.8, 1.2, 11)
			_b(s, _c("#e8ebf1"), 7.3, 0.7, 0, 0.8, 1.2, 11)
		"ladle":
			_b(s, _c("#7a4f2e"), 0, 2, 0, 1.3, 12, 1.3)
			_b(s, _c("#c9ced8"), 0, -8, 0, 1.0, 10, 1.0)
			_b(s, _c("#c9ced8"), 0, -13.5, 0.6, 4.0, 2.6, 4.0)
		"box":
			_b(s, _c("#c98d54"), 0, 0, 0, 16, 11, 12)
			_b(s, _c("#e9bd7e"), 0, 0.2, 0, 3, 11.4, 12.4)
			_b(s, _c("#7a4f2e"), 0, 5, 0, 16.6, 1.6, 12.6)
			_b(s, _c("#7a4f2e"), 0, -5, 0, 16.6, 1.6, 12.6)
			_b(s, _c("#4fa8ff", 0.5), 5, 0, -6.2, 2.4, 2.4, 0.5)
		"blaster": # the barrel follows the arm
			_b(s, _c("#3d4260"), 0, -4, -1.5, 3.2, 12, 4)
			_b(s, _c("#6d7392"), 0, -12, -2, 2, 7, 2)
			_b(s, _c("#5ce1ff", 0.9), 0, -5, -3.8, 1.4, 6, 0.6)
			_b(s, _c("#2b2f45"), 0, 1, 2, 2.4, 3, 5)
		"broom":
			_b(s, _c("#c4772f"), 0, 2, 0, 1.5, 50, 1.5)
			_b(s, _c("#7a4f2e"), 0, -23, 0, 9, 2.4, 3.2)
			_b(s, _c("#e7c36a"), 0, -26.5, 0, 10.5, 5.5, 3.6)
			_b(s, _c("#d8574f"), 0, -21.4, 0, 3, 1.6, 2.6)
		"bag":
			_b(s, _c("#8c4678"), 0, -8.5, 0, 4.2, 9, 10)
			_b(s, _c("#b96aa0"), 0, -4.6, 0, 4.8, 2.2, 10.6)
			_b(s, _c("#e3b04a"), -2.5, -7, 0, 0.8, 2, 2.4)
			for z in [-2.6, 2.6]: _b(s, _c("#5a2c50"), 0, -1.8, z, 1, 4, 1)
			_b(s, _c("#5a2c50"), 0, 0, 0, 1.2, 1, 6.2)
		"cup":
			_b(s, _c("#f3ead8"), 0, 1, 0, 4.4, 5.2, 4.4)
			_b(s, _c("#e07a2c"), 0, 0.6, 0, 4.7, 1.4, 4.7)
			_b(s, _c("#6d3b22"), 0, 3.7, 0, 3.4, 0.3, 3.4)
			_b(s, _c("#f3ead8"), 0, 1, 3, 1, 3, 1.6)
		"bread":
			_b(s, _c("#d99a4a"), 0, 1.2, 0, 4.6, 3.6, 8)
			for z in [-2.2, 0.0, 2.2]: _b(s, _c("#f3cf8a"), 0, 3.1, z, 3.6, 0.5, 0.9)
		"gem":
			_b(s, _c("#5ce1ff", 0.55), 0, 2.4, 0, 3.4, 4.4, 3.4, Vector3(0, 0.78, 0))
			_b(s, _c("#c8f7ff", 0.7), 0, 4.8, 0, 2, 1.6, 2, Vector3(0, 0.78, 0))
		"can":
			_b(s, _c("#3f8fd0"), 0, -4.5, -1, 6.4, 6.8, 7.6)
			_b(s, _c("#7cc0ee"), 0, -0.9, -1, 6.8, 1, 8)
			_b(s, _c("#2f6fa6"), 0, -3.2, -7.4, 1.8, 1.8, 7.4, Vector3(0.55, 0, 0))
			_b(s, _c("#e3b04a"), 0, -1, -10.8, 3.6, 1.4, 1.6, Vector3(0.55, 0, 0))
			_b(s, _c("#2f6fa6"), 0, 0.6, 0, 1.2, 1.2, 6)
		"torch":
			_b(s, _c("#5a5762"), 0, 0, 1, 2, 5, 2.4)
			_b(s, _c("#e07a2c"), 0, 2.4, -1.5, 2.8, 2.6, 8)
			_b(s, _c("#b9b4b2"), 0, 2.4, -7, 1.4, 1.4, 4)
			_b(s, _c("#bdf6ff", 1.0), 0, 2.4, -9.6, 1.6, 1.6, 1.6)
		"hammer":
			_b(s, _c("#b06f3c"), 0, 4, 0, 1.7, 17, 1.7)
			_b(s, _c("#c3c7d6"), 0, 12.4, -0.4, 4, 4.2, 8.6)
			_b(s, _c("#eef0f8"), 0, 12.4, -5, 4.4, 4.6, 1.2)
		"sticks":
			_b(s, _c("#3d3945"), 0, 0, 0, 2, 5, 2)
			_b(s, _c("#ffa63d", 1.0), 0, 9, 0, 2.4, 14, 2.4)
			_b(s, _c("#ffe2a8", 1.0), 0, 16.4, 0, 2, 1.2, 2)
		"sticks_wood": _b(s, _c("#e0b070"), 0, 5, 0, 1.2, 15, 1.2)
		"mic":
			_b(s, _c("#3d3945"), 0, 1, 0, 1.7, 7, 1.7)
			_b(s, _c("#c3c7d6"), 0, 5.8, 0, 3, 3, 3)
			_b(s, _c("#5ce1ff", 0.8), 0, 4, 0, 2, 0.8, 2)
		"lute":
			_b(s, _c("#c4672f"), 3, 0, 0, 15, 11, 4)
			_b(s, _c("#e59a55"), 3, 0, -2.1, 12.4, 8.6, 0.5)
			_b(s, _c("#3d2430"), 2, 0, -2.5, 3.6, 3.6, 0.4)
			_b(s, _c("#5a3224"), -12, 0, -0.6, 18, 2.2, 1.8)
			_b(s, _c("#5ce1ff", 0.7), -22, 0, -0.6, 4, 4, 2)
			for y in [-0.7, 0.7]: _b(s, _c("#fff2d0"), -5, y, -2.6, 28, 0.3, 0.3)
		"step": # what sellers stand on behind the counter
			_b(s, _c("#8a5a36"), 0, 0, 0, 30, 8, 24)
			_b(s, _c("#b98353"), 0, 4.4, 0, 32, 1.2, 26)
		"drums": # with the stool, set around somebody who sits and looks to the front
			_b(s, _c("#3d3945"), 0, 7, 1, 11, 14, 11)
			_b(s, _c("#d8574f"), 0, 14.6, 1, 12, 2, 12)
			_b(s, _c("#8b5cf6"), 0, 9, -21, 18, 18, 10)
			_b(s, _c("#f4f2fa"), 0, 9, -26.4, 14, 14, 0.8)
			_b(s, _c("#e3b04a"), 0, 9, -27, 6, 6, 0.6, Vector3(0, 0, 0.78))
			for x in [-9.0, 9.0]:
				_b(s, _c("#a78bfa"), x, 19.5, -17, 11, 8, 10, Vector3(0.16, 0, 0))
				_b(s, _c("#f4f2fa"), x, 24, -16.4, 9.6, 1, 8.6, Vector3(0.16, 0, 0))
				_b(s, _c("#5a5762"), x * 2.3, 15, -21, 1.2, 30, 1.2)
				_b(s, _c("#e3b04a"), x * 2.3, 30.5, -21, 13, 0.8, 13, Vector3(0.14, 0, signf(x) * 0.12))
		"keys":
			_b(s, _c("#2f2e4a"), 0, 0, 0, 30, 3, 9)
			_b(s, _c("#f4f2fa"), 0, 1.8, 1.4, 27, 0.8, 5)
			for i in 9: _b(s, _c("#26232c"), -11.5 + i * 2.9, 2.4, 0.4, 1.3, 0.7, 3)
			_b(s, _c("#8b5cf6", 0.9), 0, 1.8, -3.2, 27, 0.7, 1.2)
			for x in [-11.0, 11.0]: _b(s, _c("#5a5762"), x, -10, 0, 1.6, 17, 1.6)
