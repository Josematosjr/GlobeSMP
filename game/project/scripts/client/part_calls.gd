extends ClientPart
## Distress calls (server/part_calls.gd): only the ticking of a trap. The rest are alerts, tracker lines and spots.

var ticks := [] ## [seconds until it bursts, seconds until the next tick]

func msg(kind: String, d: Variant) -> bool:
	if kind != "call_ticks": return false
	ticks.append([3.2, 0.0, d])
	return true

func step(dt: float) -> void:
	for t in ticks.duplicate():
		t[0] -= dt
		t[1] -= dt
		if t[0] <= 0.0: ticks.erase(t)
		elif t[1] <= 0.0:
			t[1] = clampf(t[0] * 0.2, 0.08, 0.6)
			c.sfx.play("click", 2, 1.6)
