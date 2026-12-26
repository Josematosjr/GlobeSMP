class_name WeatherTest
## Part of `--selftest world`: the weather is the same for everybody, joins around a world, and comes often enough to be met.

static func run(ok: Callable) -> void:
	var p: Dictionary = Data.planets[Data.planet_index.earth]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var wet := 0
	var stormy := 0
	var jump := 0.0
	var n := 4000
	var t0 := Time.get_ticks_usec()
	for i in n:
		var x := rng.randf_range(0, p.width)
		var z := rng.randf_range(0, p.depth)
		var t := rng.randf_range(0, 1e6)
		var w := Weather.at(p, "grassland", x, 100.0, z, t)
		if w.rain > 0.3: wet += 1
		if w.storm > 0.3: stormy += 1
	var us := float(Time.get_ticks_usec() - t0) / n
	for i in 300:
		var z := rng.randf_range(0, p.depth)
		var t := rng.randf_range(0, 1e6)
		jump = maxf(jump, absf(Weather.front(p, 0.0, z, t, 5) - Weather.front(p, float(p.width), z, t, 5)))
		jump = maxf(jump, absf(Weather.front(p, 900.0, z, t, 5) - Weather.front(p, 900.0, z, t + 1.0, 5)) - 0.02)
	ok.call("rain falls now and then", wet > n * 0.06 and wet < n * 0.35 and stormy > 0 and stormy < wet, "%.0f%% rain, %.0f%% storms, %.0f us each" % [100.0 * wet / n, 100.0 * stormy / n, us])
	ok.call("weather joins around the world and changes slowly", jump < 0.001, "%.4f" % jump)
	ok.call("deserts get dust, cold lands snow", Weather.at(p, "desert", 5, 100, 5, 9, "").rain == 0.0 and _ever(p, "desert", "dust") and _ever(p, "tundra", "snow") and not _ever(p, "tundra", "rain"))
	var bolts := 0
	var calm := 0
	for i in 200:
		bolts += Weather.strikes(p, 5000, 60000, i * Weather.SLOT, "storm").size()
		calm += Weather.strikes(p, 5000, 60000, i * Weather.SLOT, "clear").size()
	ok.call("lightning only in storms", bolts > 60 and calm == 0, "%.1f in %d seconds within 1,000 blocks" % [bolts / 200.0, Weather.SLOT])
	ok.call("no weather without air", Weather.at(Data.planets[Data.planet_index.luna], "", 5, 100, 5, 9, "storm").rain == 0.0)

static func _ever(p: Dictionary, biome: String, kind: String) -> bool:
	for i in 400: if Weather.at(p, biome, i * 700.0, 100.0, 40000.0, i * 300.0)[kind] > 0.3: return true
	return false
