class_name JobArt
extends RefCounted
## What people of the professions work at on foot: things that broke, somebody who is hurt, instruments. Each looks one way
## while there is something to do and another when it is done; a lamp on it is red, then green. Kind: job:<shape>:<1 = done>.
## Made like the rest of spot_art.gd: sixteenths of a block, y 0 is the ground, the front looks towards +z.

const STEEL := "#8d95a6"
const DARK := "#3d4458"
const PALE := "#dfe3ea"
const ORANGE := "#e07a2c"

static func _c(hex: String, glow := 0.0) -> Dictionary: return SpotArt._c(hex, glow)
static func _b(s: Shaper, st: Dictionary, x: float, y: float, z: float, wide: float, high: float, long: float, turn := Vector3.ZERO) -> void: SpotArt._b(s, st, x, y, z, wide, high, long, turn)

static func _lamp(s: Shaper, ok: bool, x: float, y: float, z: float, big := 2.6) -> void:
	_b(s, _c(DARK), x, y - big * 0.6, z, big * 1.5, big * 0.5, big * 1.5)
	_b(s, _c("#7be07b" if ok else "#ff4a3c", 1.0), x, y + big * 0.2, z, big, big * 1.2, big)
## A crate for tools, open while there is work.
static func _tools(s: Shaper, ok: bool, x: float, z: float) -> void:
	_b(s, _c("#d8433c"), x, 2.2, z, 8, 4.4, 4.6, Vector3(0, 0.3, 0))
	_b(s, _c("#a8332d"), x, 5 if ok else 6.4, z if ok else z - 2.8, 8.2, 1, 4.8, Vector3(0.0 if ok else -1.1, 0.3, 0))
	if not ok: _b(s, _c("#c9ced9"), x + 6, 0.6, z + 3, 1.2, 0.8, 6, Vector3(0, 0.9, 0))
static func _feet(s: Shaper, wide: float, long: float) -> void:
	_b(s, _c("#7f8596"), 0, 1, 0, wide, 2, long)

static func shape(s: Shaper, kind: String) -> bool:
	var ok := kind.get_slice(":", 1) == "1"
	var what := kind.get_slice(":", 0)
	if what.begins_with("thing-"):
		_thing(s, what.substr(6), 0, 0, 0)
		return true
	if what.begins_with("load-"):
		_thing(s, what.substr(5), 0, 0, 0)
		return true
	if what.begins_with("drop-"):
		_drop(s, what.substr(5), ok)
		return true
	match what:
		"hatch": # a ramp up to the ship, its edges lit while there is something to do here
			_b(s, _c("#5b6274"), 0, 3.4, -4, 22, 1.4, 18, Vector3(0.32, 0, 0))
			for i in 4: _b(s, _c("#8d95a6"), 0, 1.6 + i * 1.5, 3 - i * 4.4, 18, 0.7, 1.2, Vector3(0.32, 0, 0))
			for x in [-1, 1]: _b(s, _c("#ffb04a" if ok else "#6d6a62", 1.0 if ok else 0.0), x * 10.4, 4.5, -4, 1, 0.9, 18, Vector3(0.32, 0, 0))
			if ok: for x in [-1, 1]: _b(s, _c("#ffb04a", 1.0), x * 3.2, 0.3, 11, 1.6, 0.5, 8, Vector3(0, x * 0.75, 0))
		"patient": # a blanket, a pillow and the bag of the medic
			_b(s, _c("#4f7fa8"), 0, 0.5, 0, 15, 1, 29)
			_b(s, _c("#5f93bf"), 0, 1.1, 8, 15.4, 0.6, 9)
			_b(s, _c("#f4f7f5"), 0, 1.6, -12, 9, 2, 5)
			_b(s, _c("#3fa877"), 12, 2.6, -4, 5, 5.2, 8, Vector3(0, 0.2, 0))
			_b(s, _c("#2c7a56"), 12, 5.8, -4, 1.4, 1.2, 4, Vector3(0, 0.2, 0))
			_b(s, _c("#f4f7f5"), 9.4, 2.8, -4.4, 0.6, 1, 3, Vector3(0, 0.2, 0))
			_b(s, _c("#f4f7f5"), 9.4, 2.8, -4.4, 0.6, 3, 1, Vector3(0, 0.2, 0))
			_lamp(s, ok, 12, 8, 3, 1.8)
		"cabinet": # a field cabinet with bottles, all over the place or in rows
			_b(s, _c(PALE), 0, 11, -1, 20, 20, 7)
			_b(s, _c("#3fa877"), 0, 21.6, -1, 21, 1.6, 8)
			_b(s, _c("#f4f7f5"), 0, 11, 2.7, 17.4, 17, 0.6)
			for y in [6, 12, 18]: _b(s, _c("#b9c4c8"), 0, y - 2.4, 4, 17, 0.8, 3)
			for i in 12: _b(s, _c(["#6fe0a0", "#5fa8d8", "#ffc46b"][(i / 4) if ok else (i * 5) % 3], 0.15), -6 + (i % 4) * 4, 5.6 + (i / 4) * 6, 4.2, 2, 3.2, 2, Vector3(0, 0, 0.0 if ok or i % 3 else 1.2))
			_plus(s, 0, 26.2, 0, 6)
			_lamp(s, ok, 8, 24, -1, 2)
		"mast":
			for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: _b(s, _c(STEEL), q[0] * 3.4, 31, q[1] * 3.4, 1.4, 64, 1.4, Vector3(q[1] * -0.07, 0, q[0] * 0.07))
			for i in 6:
				var w := 11.0 - i * 1.35
				for z in [-1, 1]: _b(s, _c("#d8433c" if i % 2 else "#f3f1ea"), 0, 6 + i * 10, z * w * 0.42, w, 1.3, 1.1, Vector3(0, 0, 0.5 if i % 2 else -0.5))
				for x in [-1, 1]: _b(s, _c("#d8433c" if i % 2 else "#f3f1ea"), x * w * 0.42, 6 + i * 10, 0, 1.1, 1.3, w, Vector3(0.5 if i % 2 else -0.5, 0, 0))
			_b(s, _c(STEEL), 0, 70, 0, 1.2, 16, 1.2)
			var tilt := Vector3(-0.35, 0, 0) if ok else Vector3(0.9, 0.4, 0.5) # the dish hangs down until it is tuned
			_b(s, _c(PALE), 0, 56 if ok else 53, 6, 14, 14, 1.4, tilt)
			_b(s, _c("#c9ced9"), 0, 56 if ok else 53, 7, 9, 9, 1.4, tilt)
			_b(s, _c(ORANGE), 0, 57 if ok else 50, 10, 1.4, 1.4, 6, tilt)
			_feet(s, 16, 16)
			_b(s, _c("#5b6274"), 0, 11, 7, 9, 12, 4)
			_b(s, _c("#5ce1ff" if ok else "#3a4a66", 0.9 if ok else 0.1), 0, 13.6, 9.2, 6.4, 4, 0.6)
			_lamp(s, ok, 0, 79, 0, 3)
			_tools(s, ok, -13, 7)
		"box":
			_feet(s, 14, 9)
			_b(s, _c("#5b6274"), 0, 13, -1, 15, 23, 7)
			_b(s, _c("#ffc46b"), 0, 25, -1, 16, 1.6, 8)
			_b(s, _c("#2c2f3a"), 0, 13, 2.6, 12.4, 19, 0.6)
			for i in 4:
				var hang: float = 0.0 if ok else [0.5, -0.4, 0.7, -0.6][i]
				_b(s, _c(["#ff6b5a", "#ffc46b", "#5ce1ff", "#7be07b"][i], 0.25), -4.4 + i * 2.9, 13, 3.4, 1.1, 14, 1.1, Vector3(0, 0, hang))
			_b(s, _c("#5b6274"), 7.4 if ok else 11.6, 13, 6, 0.9 if ok else 9.0, 21, 7.4 if ok else 1.0) # its door
			for i in 5: _b(s, _c("#7be07b" if ok else "#5a3a3a", 0.9 if ok else 0.0), -4.4 + i * 2.2, 21.4, 3.6, 1.2, 1.2, 0.6)
			_lamp(s, ok, 0, 28, -1)
			_tools(s, ok, -13, 6)
		"generator":
			_feet(s, 30, 17)
			_b(s, _c(ORANGE), -3, 9.6, 0, 20, 14, 13)
			_b(s, _c("#f0953f"), -3, 17.2, 0, 17, 2, 11)
			for i in 5: _b(s, _c("#2c2f3a"), -9 + i * 3, 9.6, 6.6, 1.5, 9, 0.8)
			for a in 2: _b(s, _c(DARK), 11, 9.6, 0, 7, 11, 11, Vector3(a * PI / 4, 0, 0))
			_b(s, _c("#c9ced9"), 14.8, 9.6, 0, 1.4, 5, 5, Vector3(0.4, 0, 0))
			_b(s, _c("#5b6274"), -10, 21, -3, 2.6, 9, 2.6)
			_b(s, _c("#5b6274"), -10, 25.6, -3, 3.8, 1.4, 3.8)
			if ok: _b(s, _c("#ffd27a", 1.0), -3, 9.6, 6.9, 13, 2, 0.6)
			else: for q in [[-9, 29, 6], [-7, 34, 7.4], [-10, 40, 5]]: _b(s, _c("#4a4a55"), q[0], q[1], -3, q[2], q[2] * 0.8, q[2], Vector3(0.3, q[1], 0.2)) # smoke
			_lamp(s, ok, 3, 20.4, 0)
			_tools(s, ok, 4, 14)
		"pump":
			_feet(s, 18, 18)
			for a in 2: _b(s, _c("#3a6ea5"), 0, 10, 0, 10, 17, 10, Vector3(0, a * PI / 4, 0))
			_b(s, _c("#2c5480"), 0, 19, 0, 12, 2, 12)
			_b(s, _c(STEEL), 0, 23, 0, 3, 8, 3)
			_b(s, _c("#d8433c"), 6, 27, 0, 18, 1.8, 2, Vector3(0, 0, 0.35 if ok else -0.5)) # the handle
			_b(s, _c(STEEL), 0, 13, 9, 3.4, 3.4, 9)
			_b(s, _c(STEEL), 0, 11, 13, 3.4, 5, 3.4)
			_b(s, _c("#8a5a34"), 0, 3, 14, 9, 6, 8)
			if ok:
				_b(s, _c("#6fd3ff", 0.3), 0, 7, 13.4, 1.8, 7, 1.8)
				_b(s, _c("#6fd3ff", 0.25), 0, 5.8, 14, 7.4, 1, 6.4)
			_b(s, _c("#f3f1ea"), -5.6, 14, 4.4, 5, 5, 1.4, Vector3(0, -0.8, 0))
			_b(s, _c("#d8433c"), -6.2, 14, 5, 0.7, 3.4, 0.6, Vector3(0, -0.8, 0.6 if ok else -1.3))
			_lamp(s, ok, -6, 22, 0)
			_tools(s, ok, 14, 8)
		"pipe":
			for x in [-1, 1]:
				_b(s, _c("#c98d54"), x * 12, 7, 0, 14, 6, 6)
				_b(s, _c("#a56c3c"), x * 5.6, 7, 0, 2.4, 8.4, 8.4)
				_b(s, _c("#a56c3c"), x * 18.8, 7, 0, 2.4, 8.4, 8.4)
				_b(s, _c("#7f8596"), x * 13, 2, 0, 4, 4, 8)
				_b(s, _c("#c98d54"), x * 22, 3, 0, 5, 10, 6)
			_b(s, _c("#c98d54"), 0, 7, 0, 10, 6.6, 6.6)
			_b(s, _c(STEEL), 0, 12.6, 0, 2, 6, 2)
			for a in 2: _b(s, _c("#d8433c"), 0, 16, 0, 12, 1.6, 2, Vector3(0, a * PI / 2 + (0.0 if ok else 0.5), 0))
			for a in 4: _b(s, _c("#d8433c"), cos(a * PI / 2 + PI / 4) * 5.4, 16, sin(a * PI / 2 + PI / 4) * 5.4, 7, 1.6, 1.8, Vector3(0, -a * PI / 2 + PI / 4, 0))
			_b(s, _c("#4a86b0", 0.1), 2, 0.3, 6, 18 if not ok else 11, 0.6, 12 if not ok else 7, Vector3(0, 0.3, 0)) # a puddle
			if not ok: for q in [[-5, 12, 4, 0.5], [-6, 15, 6, 0.8], [6, 11, 5, -0.6], [5, 5, 7, 0.2]]: _b(s, _c("#9fe4ff", 0.35), q[0], q[1], q[2], 1.2, 7, 1.2, Vector3(q[3], 0, q[3]))
			_lamp(s, ok, 9, 12.4, 0, 2)
			_tools(s, ok, -14, 12)
		"beacon":
			_feet(s, 18, 18)
			for a in 3: _b(s, _c("#5b6274"), cos(a * TAU / 3) * 5, 12, sin(a * TAU / 3) * 5, 2, 23, 2, Vector3(sin(a * TAU / 3) * -0.24, 0, cos(a * TAU / 3) * 0.24))
			_b(s, _c("#ffc46b"), 0, 24, 0, 11, 2.4, 11)
			var turn := Vector3(-0.5, 0, 0) if ok else Vector3(0.7, 0.8, 0.2)
			_b(s, _c(DARK), 0, 30, 0, 11, 11, 9, turn)
			_b(s, _c(DARK), 0, 30, 0, 9, 13, 8, turn)
			_b(s, _c("#fff3c4" if ok else "#6d6a62", 1.0 if ok else 0.0), 0, 30, 0, 8, 8, 10.4, turn)
			_b(s, _c("#5b6274"), 0, 13, 6, 8, 8, 3)
			_b(s, _c("#5ce1ff" if ok else "#3a4a66", 0.9 if ok else 0.1), 0, 14, 7.8, 5.6, 3.6, 0.6)
			_lamp(s, ok, 0, 39.6, 0)
			_tools(s, ok, 13, 9)
		"solar":
			_feet(s, 12, 12)
			_b(s, _c(STEEL), 0, 11, 0, 3, 20, 3)
			var turn := Vector3(0.6, 0, 0) if ok else Vector3(-0.3, 0.7, 0.45)
			_b(s, _c("#c9ced9"), 0, 22, 0, 32, 1.4, 20, turn)
			_b(s, _c("#2f5fc8" if ok else "#2a3b66", 0.25 if ok else 0.0), 0, 22.2, 0, 30, 1.6, 18, turn)
			if ok: for x in [-7.5, 0, 7.5]: _b(s, _c("#c9ced9"), x, 22.3, 0, 0.6, 1.8, 18, turn)
			_b(s, _c("#5b6274"), 0, 9, 3, 6, 8, 3)
			_lamp(s, ok, 0, 14.6, 3.4, 2)
			_tools(s, ok, 13, 6)
		"quake": # a drum that draws a line
			_case(s, "#c79bff")
			_b(s, _c("#f7f1e3"), 0, 12, 0, 13, 7, 7)
			_b(s, _c("#f7f1e3"), 0, 12, 0, 13, 7, 7, Vector3(PI / 4, 0, 0))
			for x in [-7.4, 7.4]: _b(s, _c(DARK), x, 11, 0, 1.6, 10, 5)
			for i in 7: _b(s, _c("#d8433c"), -5 + i * 1.7, 12 + ((1.4 if i % 2 else -1.4) if ok else 0.0), 4.8, 1.6, 0.6, 0.5, Vector3(0, 0, (0.8 if i % 2 else -0.8) if ok else 0.0))
			_lamp(s, ok, 10, 9.6, 4, 2)
		"probe":
			for a in 3: _b(s, _c(STEEL), cos(a * TAU / 3 + 0.5) * 7, 10, sin(a * TAU / 3 + 0.5) * 7, 1.4, 22, 1.4, Vector3(sin(a * TAU / 3 + 0.5) * -0.6, 0, cos(a * TAU / 3 + 0.5) * 0.6))
			_b(s, _c(DARK), 0, 20.6, 0, 7, 3, 7)
			var down := 0.0 if ok else 9.0
			_b(s, _c("#c79bff"), 0, 14 + down, 0, 2.4, 22, 2.4)
			_b(s, _c("#ffc46b"), 0, 4 + down, 0, 3.4, 3, 3.4)
			_b(s, _c(PALE), 0, 26 + down, 0, 5, 3, 5)
			_b(s, _c("#5b6274"), 10, 3, 7, 8, 6, 6, Vector3(0, 0.4, 0))
			_b(s, _c("#5ce1ff" if ok else "#3a4a66", 0.9 if ok else 0.1), 10.8, 6.2, 7.4, 6, 0.6, 4, Vector3(0, 0.4, 0))
			_lamp(s, ok, 0, 30.6 + down, 0, 2.2)
		"dish":
			for a in 3: _b(s, _c(STEEL), cos(a * TAU / 3 + 0.5) * 6, 8, sin(a * TAU / 3 + 0.5) * 6, 1.6, 18, 1.6, Vector3(sin(a * TAU / 3 + 0.5) * -0.6, 0, cos(a * TAU / 3 + 0.5) * 0.6))
			_b(s, _c(DARK), 0, 17, 0, 5, 4, 5)
			var turn := Vector3(-0.7, 0, 0) if ok else Vector3(0.5, 0.6, 0)
			for a in 2: _b(s, _c(PALE), 0, 24, 0, 18, 18, 1.8, turn + Vector3(0, 0, a * PI / 4))
			_b(s, _c("#c79bff"), 0, 24.4, 0.4, 11, 11, 2.2, turn)
			_b(s, _c(STEEL), 0, 27.4 if ok else 21.6, 4, 1.2, 1.2, 9, turn)
			_b(s, _c("#ffc46b", 0.6 if ok else 0.0), 0, 30 if ok else 19.4, 7.4, 2.4, 2.4, 2.4, turn)
			_lamp(s, ok, 5, 18.6, 3, 2)
		"sampler": # a rack with glasses
			_case(s, "#c79bff")
			_b(s, _c("#a8703c"), 0, 10.4, 0, 18, 1.4, 7)
			_b(s, _c("#a8703c"), 0, 14.4, 0, 18, 1, 6)
			for i in 5:
				_b(s, _c("#dff3ff", 0.1), -7 + i * 3.5, 14, 0, 2.2, 8, 2.2)
				if ok or i < 1: _b(s, _c(["#8fd66a", "#ffb04a", "#5ce1ff", "#d06bff", "#c98d54"][i], 0.3), -7 + i * 3.5, 12.4, 0, 2.4, 4.6, 2.4)
			_b(s, _c("#7d5a3a"), -13, 1, 6, 9, 2.4, 8, Vector3(0, 0.4, 0)) # where the ground was opened
			_b(s, _c("#5d4028"), -13, 1.8, 6, 5, 1.4, 4, Vector3(0, 0.4, 0))
			_b(s, _c("#c9ced9"), -9, 5, 3, 1, 11, 1, Vector3(0.3, 0, -0.5))
			_lamp(s, ok, 9.6, 10, 3, 2)
		"camera":
			for a in 3: _b(s, _c("#a8703c"), cos(a * TAU / 3 + 0.5) * 5.6, 10, sin(a * TAU / 3 + 0.5) * 5.6, 1.6, 22, 1.6, Vector3(sin(a * TAU / 3 + 0.5) * -0.5, 0, cos(a * TAU / 3 + 0.5) * 0.5))
			_b(s, _c(DARK), 0, 20.4, 0, 6, 2, 6)
			_b(s, _c("#4a4d68"), 0, 25, -1, 9, 8, 8)
			_b(s, _c("#c79bff"), 0, 29.4, -1, 9.4, 1.2, 8.4)
			for a in 2: _b(s, _c("#2c2f3a"), 0, 25, 5, 5, 5, 5, Vector3(0, 0, a * PI / 4))
			_b(s, _c("#5ce1ff" if ok else "#3a4a66", 0.9 if ok else 0.2), 0, 25, 7.6, 3.4, 3.4, 0.6)
			if not ok: _b(s, _c("#f3ead8"), 0, 25, 8.4, 6, 6, 0.8, Vector3(0, 0, 0.1)) # the lid
			_lamp(s, ok, 3, 31.4, -2, 1.8)
		"beacon2":
			_case(s, "#c79bff")
			_b(s, _c(STEEL), 0, 16, 0, 1.8, 18, 1.8)
			_b(s, _c("#c79bff", 1.0 if ok else 0.0), 0, 27, 0, 5, 5, 5, Vector3(0.6, 0.6, 0))
			for y in [13, 17, 21]: _b(s, _c("#f3f1ea"), 0, y, 0, 6, 1, 6)
			for x in [-1, 1]: _b(s, _c("#2f5fc8"), x * 11, 12, 0, 10, 0.8, 8, Vector3(0.3, 0, x * (0.15 if ok else -0.9)))
			_lamp(s, ok, 5, 10, 4, 2)
		"rubbing": # an old stone, and paper over it that takes on its signs
			_b(s, _c("#a59d8a"), 0, 13, 0, 17, 26, 6, Vector3(-0.08, 0.05, 0.04))
			_b(s, _c("#8b8372"), 0, 2, 0.6, 21, 4, 10, Vector3(0, 0.15, 0))
			_b(s, _c("#5f9e5a"), -7, 24.6, -0.6, 6, 3, 5, Vector3(0, 0.2, 0.1))
			_b(s, _c("#fff6df"), 0.4, 14.4, 4, 12, 15, 0.6, Vector3(-0.08, 0.05, 0.04 if ok else 0.16))
			if ok: for i in 8: _b(s, _c("#4a4458"), -3.4 + (i % 3) * 3.6, 19.4 - (i / 3) * 4.4, 4.5, 2.2, 0.9, 0.5, Vector3(-0.08, 0.05, [0.7, -0.7, 0.0, 1.57][i % 4]))
			_b(s, _c("#a8703c"), 12, 2, 6, 7, 4, 5, Vector3(0, 0.4, 0))
			_b(s, _c("#c79bff"), 12, 4.4, 6, 7.4, 1, 5.4, Vector3(0, 0.4, 0))
			_lamp(s, ok, 12, 7.2, 6, 2)
		_: return false
	return true

## The sign of the healers: a green plus.
static func _plus(s: Shaper, x: float, y: float, z: float, w: float) -> void:
	_b(s, _c("#5fe0a0", 0.8), x, y, z, w, w * 0.34, 1.4)
	_b(s, _c("#5fe0a0", 0.8), x, y, z, w * 0.34, w, 1.4)

## The box instruments come in, on four feet.
static func _case(s: Shaper, hex: String) -> void:
	_b(s, _c("#5b6274"), 0, 5, 0, 22, 6, 13)
	_b(s, _c(hex), 0, 8.4, 0, 22.6, 1.2, 13.6)
	for x in [-9.4, 9.4]: for z in [-4.8, 4.8]: _b(s, _c(DARK), x, 1.4, z, 2.4, 3, 2.4)
	_b(s, _c("#c9ced9"), 0, 5, 6.8, 5, 2, 0.8)

## Things that are carried, their foot at x, y, z.
static func _thing(s: Shaper, id: String, x: float, y: float, z: float) -> void:
	match id:
		"express": # small, red and in a hurry
			_b(s, _c("#d8433c"), x, y + 3, z, 11, 6, 8)
			_b(s, _c("#f3f1ea"), x, y + 3, z, 11.4, 1.6, 8.4)
			_b(s, _c("#ffc46b", 0.5), x, y + 6.4, z, 5, 0.6, 2)
		"glass": # in a frame, with a sign that says so
			for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: _b(s, _c("#a8703c"), x + q[0] * 5.4, y + 5, z + q[1] * 4.4, 1.4, 10, 1.4)
			for h in [0.7, 9.6]: _b(s, _c("#b98249"), x, y + h, z, 12.4, 1.4, 10.4)
			_b(s, _c("#9fe4ff", 0.25), x, y + 5, z, 6, 7.4, 5)
			_b(s, _c("#d8f4ff", 0.35), x, y + 6, z, 3, 7, 3)
			_b(s, _c("#ff6b5a"), x, y + 5, z + 5.2, 5, 5, 0.6)
			_b(s, _c("#f3f1ea"), x, y + 5.4, z + 5.6, 1, 3, 0.4)
		"cooler":
			_b(s, _c("#f3f6f8"), x, y + 4, z, 12, 8, 8)
			_b(s, _c("#4a9fe0"), x, y + 8.8, z, 12.6, 1.8, 8.6)
			_b(s, _c("#c9ced9"), x, y + 11, z, 7, 1, 1.4)
			_plus(s, x, y + 4, z + 4.2, 5)
		"stretcher": # floats: two rails, a mat, lights below
			for i in [-1, 1]: _b(s, _c("#c9ced9"), x + i * 7, y + 1, z, 1.2, 1.2, 34)
			_b(s, _c("#f4f7f5"), x, y + 1.2, z, 13, 1.6, 28)
			_b(s, _c("#3fa877"), x, y + 2, z + 6, 13.4, 0.8, 3)
			_b(s, _c("#dbe7f2"), x, y + 2.6, z - 11, 9, 1.6, 5)
			for i in [-1, 1]: _b(s, _c("#5ce1ff", 1.0), x, y - 0.6, z + i * 9, 8, 1, 4)
		"machine_part":
			for i in 3: _b(s, _c("#8d95a6"), x, y + 5, z, 13 - i * 0.2, 5, 6, Vector3(0, 0, i * PI / 3))
			_b(s, _c("#c98d54"), x, y + 5, z, 5, 5, 8.4)
			_b(s, _c("#3d4458"), x, y + 5, z, 2.4, 2.4, 9)
		"samples":
			_b(s, _c("#5b6274"), x, y + 2.6, z, 12, 5.2, 7)
			_b(s, _c("#c79bff"), x, y + 5.6, z, 12.6, 1, 7.6)
			for i in 4: _b(s, _c(["#8fd66a", "#ffb04a", "#5ce1ff", "#d06bff"][i], 0.35), x - 4 + i * 2.7, y + 7.6, z, 1.7, 3.6, 1.7)
		"fuse":
			_b(s, _c("#dff3ff", 0.15), x, y + 3, z, 9, 4, 4)
			for i in [-1, 1]: _b(s, _c("#d0a552"), x + i * 5.4, y + 3, z, 3, 5, 5)
			_b(s, _c("#ff8a4a", 0.8), x, y + 3, z, 9, 0.9, 0.9)
		"coil":
			_b(s, _c("#3d4458"), x, y + 5, z, 3, 11, 3)
			for i in 5: _b(s, _c("#d8743c" if i % 2 else "#b85a2c"), x, y + 2 + i * 1.6, z, 9, 1.4, 9, Vector3(0, i * 0.3, 0))
			for h in [0.6, 10]: _b(s, _c("#5b6274"), x, y + h, z, 10, 1.2, 10)
		"valve":
			_b(s, _c("#c98d54"), x, y + 3, z, 13, 5, 5)
			for i in [-1, 1]: _b(s, _c("#a56c3c"), x + i * 6, y + 3, z, 1.8, 7, 7)
			_b(s, _c("#8d95a6"), x, y + 7, z, 1.6, 5, 1.6)
			for i in 2: _b(s, _c("#d8433c"), x, y + 9.6, z, 9, 1.4, 1.8, Vector3(0, i * PI / 2, 0))
		"belt":
			for i in 10:
				var a := TAU * i / 10.0
				_b(s, _c("#2c2f3a"), x + cos(a) * 5.4, y + 1.8, z + sin(a) * 4.2, 3.8, 3.6, 1.6, Vector3(0, -a + PI / 2, 0))
				_b(s, _c("#ffc46b"), x + cos(a) * 5.6, y + 1.8, z + sin(a) * 4.4, 3.4, 0.7, 1.7, Vector3(0, -a + PI / 2, 0))
		"cell":
			_b(s, _c("#3d4458"), x, y + 5, z, 7, 10, 7)
			_b(s, _c("#7be07b", 0.9), x, y + 5, z + 3.6, 3, 7, 0.6)
			_b(s, _c("#ffc46b"), x, y + 10.4, z, 7.6, 1.2, 7.6)
			for i in [-1, 1]: _b(s, _c("#c9ced9"), x + i * 2, y + 11.6, z, 1.4, 1.6, 1.4)
		_: # a crate with straps and the sign of Meridian
			_b(s, _c("#b07a42"), x, y + 5.4, z, 12, 10.8, 10)
			for h in [0.8, 10]: _b(s, _c("#8a5a2e"), x, y + h, z, 12.6, 1.6, 10.6)
			for i in [-1, 1]: _b(s, _c("#3d4458"), x + i * 3.6, y + 5.4, z, 1.2, 11.2, 10.8)
			_b(s, _c("#1d2463"), x, y + 5.6, z + 5.2, 4.6, 4.6, 0.5)
			_b(s, _c("#ffb04a", 0.4), x, y + 5.6, z + 5.5, 2.6, 2.6, 0.4)

## The place something is brought to: a frame of light on the ground, later the thing itself.
static func _drop(s: Shaper, id: String, ok: bool) -> void:
	var big := id == "stretcher"
	var w := 18.0 if big else 14.0
	var l := 32.0 if big else 13.0
	var col := "#7be07b" if ok else "#ffb04a"
	for i in [-1, 1]:
		_b(s, _c(col, 0.9), i * w / 2, 0.4, 0, 1, 0.8, l)
		_b(s, _c(col, 0.9), 0, 0.4, i * l / 2, w, 0.8, 1)
	if big: # a bed
		_b(s, _c("#c9ced9"), 0, 3, 0, 14, 2, 28)
		for q in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: _b(s, _c("#5b6274"), q[0] * 6, 1.4, q[1] * 12, 1.4, 3, 1.4)
		if not ok: _b(s, _c("#f4f7f5"), 0, 4.6, 0, 13, 1.4, 27)
	if ok: _thing(s, id, 0, 4.4 if big else 0.6, 0)
	elif not big:
		_b(s, _c(col, 0.7), 0, 0.3, -1, 1.6, 0.5, 5)
		for x in [-1, 1]: _b(s, _c(col, 0.7), x * 1.8, 0.3, 1.6, 1.6, 0.5, 5, Vector3(0, x * -0.8, 0))
