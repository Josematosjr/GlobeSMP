extends Node
func _ready() -> void:
	var w := Data.make_world("earth")
	var want := {"grassland": 4, "savanna": 5, "tundra": 3, "steppe": 4, "ice_cap": 3, "temperate_forest": 2, "taiga": 2}
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for t in 400000:
		var x := rng.randi_range(0, 314000); var z := rng.randi_range(9000, 120000)
		var id: String = Data.biome_info("earth", w.biome(x, z)).get("id", "")
		if want.get(id, 0) <= 0: continue
		var h: int = w.height(x, z)
		if h < 66: continue
		var ok := true
		for i in range(-14, 15, 2):
			for j in range(-14, 15, 2):
				if absi(w.height(x + i, z + j) - h) > 0: ok = false; break
			if not ok: break
		if not ok: continue
		want[id] -= 1
		print("spot ", id, " ", x, " ", z, " ", h)
	get_tree().quit()
