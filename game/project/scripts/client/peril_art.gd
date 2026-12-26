class_name PerilArt
## What marks a danger of the land while it is quiet, so that people learn to see it: see perils.gd. Drawn by SpotArt ("peril:<kind>").

static func shape(s: Shaper, kind: String) -> bool:
	match kind:
		"geyser": # a rim of pale stone around a blue pool
			_ring(s, 11, 17.0, [7.5, 5.0, 8.0], ["#e9e2d2", "#d3c7b2", "#f4efe2"], 0.32)
			_ring(s, 9, 11.0, [5.0, 3.4, 5.0], ["#c9b592", "#e0b56a"], 0.2)
			SpotArt._b(s, SpotArt._c("#4fc3dc", 0.35), 0, 1.0, 0, 17, 1.6, 17, Vector3(0, 0.4, 0))
			SpotArt._b(s, SpotArt._c("#9be8f0", 0.5), 0, 1.4, 0, 9, 1.6, 9, Vector3(0, 1.1, 0))
		"embers": # a small cone, its throat aglow
			_ring(s, 10, 16.0, [9.0, 6.0, 9.0], ["#3b3238", "#4a3d40", "#2d272e"], 0.5)
			_ring(s, 8, 9.0, [6.0, 11.0, 6.0], ["#574247", "#3b3238"], 0.35)
			SpotArt._b(s, SpotArt._c("#ff6a1c", 1.0), 0, 5.0, 0, 11, 3, 11, Vector3(0, 0.5, 0))
			SpotArt._b(s, SpotArt._c("#ffd35a", 1.0), 0, 6.2, 0, 6, 2, 6, Vector3(0, 1.2, 0))
			for q in [[13, 9, 0.3], [-12, 11, 1.4], [3, -15, 2.2]]: SpotArt._b(s, SpotArt._c("#ff8a2a", 0.9), q[0], 1.2, q[1], 7, 0.8, 1.6, Vector3(0, q[2], 0))
		"spores": # three fat caps, open at the top
			for q in [[0, 0, 1.0], [12, 6, 0.6], [-9, 10, 0.5]]:
				var k: float = q[2]
				SpotArt._b(s, SpotArt._c("#efe6cf"), q[0], 7.0 * k, q[1], 8 * k, 15 * k, 8 * k)
				SpotArt._b(s, SpotArt._c("#8a5aa8"), q[0], 17.5 * k, q[1], 19 * k, 6 * k, 19 * k, Vector3(0, 0.3 + q[0], 0))
				SpotArt._b(s, SpotArt._c("#a878c4"), q[0], 21.8 * k, q[1], 14 * k, 4 * k, 14 * k, Vector3(0, 0.3 + q[0], 0))
				SpotArt._b(s, SpotArt._c("#c8ee6a", 0.7), q[0], 24.2 * k, q[1], 7 * k, 1.6 * k, 7 * k, Vector3(0, 0.3 + q[0], 0))
				for a in 4: SpotArt._b(s, SpotArt._c("#e6d6f2"), q[0] + cos(a * PI / 2 - 0.3 - q[0]) * 9.2 * k, 17.8 * k, q[1] + sin(a * PI / 2 - 0.3 - q[0]) * 9.2 * k, 1.6 * k, 3 * k, 5 * k, Vector3(0, 0.3 + q[0] - a * PI / 2, 0)) # pale spots on its sides
		"sparks": # leaning crystals around a tall one
			SpotArt._b(s, SpotArt._c("#7fe9ff", 0.55), 0, 13, 0, 6, 26, 6, Vector3(0.05, 0.4, 0.08))
			SpotArt._b(s, SpotArt._c("#dffbff", 0.8), 0.9, 27, -0.4, 3.6, 6, 3.6, Vector3(0.05, 0.4, 0.08))
			for a in 6: SpotArt._b(s, SpotArt._c(["#4fb4e6", "#8a7cf0", "#62d0f0"][a % 3], 0.35), cos(a * 1.05) * 8.0, 3.5 + a % 3 * 1.6, sin(a * 1.05) * 8.0, 4.4, 13 + a % 3 * 4, 4.4, Vector3(sin(a * 1.05) * 0.5, 0.3, -cos(a * 1.05) * 0.5))
			_ring(s, 9, 14.0, [6.0, 3.0, 6.0], ["#4a4f66", "#5b6280"], 0.3)
		"frost": # a den of ice that opens to the front (+z)
			for x in [-1, 1]:
				SpotArt._b(s, SpotArt._c("#e6f5fd"), x * 11, 9, -2, 7, 20, 9, Vector3(0.25, x * 0.3, x * 0.35))
				SpotArt._b(s, SpotArt._c("#cdeefa"), x * 15, 5, 4, 6, 12, 7, Vector3(0.4, x * 0.5, x * 0.2))
				SpotArt._b(s, SpotArt._c("#eefaff"), x * 5, 13.5, 5, 2.4, 6, 2.4, Vector3(0.2, 0, x * -0.1))
			SpotArt._b(s, SpotArt._c("#d5edf9"), 0, 18, -3, 20, 6, 12, Vector3(0.2, 0, 0))
			SpotArt._b(s, SpotArt._c("#eefaff"), 0, 21.4, -4, 16, 2.4, 11, Vector3(0.2, 0, 0))
			SpotArt._b(s, SpotArt._c("#1f4f86", 0.2), 0, 8, -5, 16, 16, 3)
			SpotArt._b(s, SpotArt._c("#c4e2f3"), 0, 8.5, -8, 21, 18, 5, Vector3(0.12, 0, 0))
			SpotArt._b(s, SpotArt._c("#dff4ff"), 0, 0.8, 3, 26, 1.8, 20, Vector3(0, 0.1, 0))
		_: return false
	return true

static func _ring(s: Shaper, n: int, r: float, size: Array, cols: Array, lean: float) -> void:
	for i in n:
		var a := TAU * i / n
		var k := 0.85 + 0.3 * absf(sin(i * 2.7))
		SpotArt._b(s, SpotArt._c(cols[i % cols.size()]), sin(a) * r, size[1] * k * 0.42, cos(a) * r, size[0] * k, size[1] * k, size[2] * k, Vector3(-lean, a + sin(i * 5.1) * 0.3, 0))
