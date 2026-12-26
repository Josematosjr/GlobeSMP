extends SceneTree
## Makes project/data/sky.map: the cloud pattern, the cloud cover of every planet with air, and the milky way.
## Run after changing anything here: godot --headless --path project -s ../tools/bake_sky.gd

const COVERED := {"earth": 0.0, "oruna": 0.35, "aeris": 0.15} ## planet -> how much its clouds gather in long streaks

func _init() -> void:
	var out := {"puffs": puffs().save_png_to_buffer(), "deep": deep().save_webp_to_buffer(true, 0.86)}
	for id in COVERED: out[id] = cover(id, COVERED[id]).save_webp_to_buffer(true, 0.86)
	var f := FileAccess.open("res://data/sky.map", FileAccess.WRITE)
	f.store_buffer(var_to_bytes(out))
	f.close()
	for k in out: print(k, " ", out[k].size(), " bytes")
	if OS.has_environment("LOOK"): for k in out:
		var im := Image.new()
		if k == "puffs": im.load_png_from_buffer(out[k])
		else: im.load_webp_from_buffer(out[k])
		im.save_png(OS.get_environment("LOOK").path_join(k + ".png"))
	quit()

## Runs a picture's rows side by side on all processor cores.
func rows(h: int, f: Callable) -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(f, h))

## Clouds as heights, 256 by 256 cells, every side fits the opposite one. Evenly spread from 0 to 1, so a cover of 0.4 fills 40%.
func puffs() -> Image:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.017
	n.fractal_octaves = 4
	n.fractal_gain = 0.52
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 14.0
	n.domain_warp_frequency = 0.02
	var im := n.get_seamless_image(256, 256)
	im.convert(Image.FORMAT_L8)
	return Image.create_from_data(256, 256, false, Image.FORMAT_L8, even(im.get_data()))

## Every grey equally often.
func even(d: PackedByteArray) -> PackedByteArray:
	var count := PackedInt32Array()
	count.resize(256)
	for v in d: count[v] += 1
	var sum := 0
	for i in 256:
		sum += count[i]
		count[i] = int(255.0 * sum / d.size())
	for i in d.size(): d[i] = count[d[i]]
	return d

## Cloud cover around a whole planet: belts, fronts and storms that turn, also seen from space.
func cover(id: String, streaks: float) -> Image:
	var W := 1024
	var H := 512
	var n := FastNoiseLite.new()
	n.seed = hash(id) & 0xffff
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0
	n.fractal_octaves = 5
	n.fractal_gain = 0.56
	var big := FastNoiseLite.new()
	big.seed = n.seed + 1
	big.frequency = 0.9
	big.fractal_octaves = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = n.seed
	var storms: Array[Vector4] = [] # where they turn, and how wide they are; north and south turn opposite ways
	for i in 10:
		var f := rng.randf_range(0.22, 1.05) * (1.0 if i % 2 else -1.0)
		var l := rng.randf() * TAU
		storms.append(Vector4(cos(l) * cos(f), sin(f), sin(l) * cos(f), rng.randf_range(0.12, 0.26)))
	var d := PackedByteArray()
	d.resize(W * H)
	var raw := PackedFloat32Array()
	raw.resize(W * H)
	var write := func(j: int):
		var row := PackedFloat32Array()
		row.resize(W)
		var f := PI * (0.5 - (j + 0.5) / H)
		var dry := exp(-pow((absf(f) - 0.45) / 0.17, 2.0)) # deserts lie under the dry belts
		var wet := exp(-pow(f / 0.09, 2.0)) * 0.55 + exp(-pow((absf(f) - 0.95) / 0.25, 2.0))
		for i in W:
			var l := TAU * (i + 0.5) / W
			var p := Vector3(cos(l) * cos(f), sin(f), sin(l) * cos(f))
			var still := p
			for s in storms:
				var c := Vector3(s.x, s.y, s.z)
				var far := (p - c).length() / s.w
				if far < 2.5: p = p.rotated(c, 2.5 * signf(s.y) * exp(-far * far * 1.3)).normalized()
			p = p.rotated(Vector3.UP, 0.9 * sin(f * 5.0) * 0.3)
			var q := Vector3(p.x, p.y * (1.7 + streaks * 3.0), p.z)
			var bend := Vector3(big.get_noise_3dv(q), big.get_noise_3dv(q + Vector3(7, 3, 1)), big.get_noise_3dv(q + Vector3(2, 9, 5)))
			var fine := n.get_noise_3dv(q * 1.6 + bend * 1.1)
			var wide := big.get_noise_3dv(q * 1.5 + Vector3(11, 4, 8))
			row[i] = fine * 0.6 + n.get_noise_3dv(still * 3.1) * 0.34 + wide * 0.5 + wet * 0.13 - dry * 0.16
		return row
	var done: Array = []
	done.resize(H)
	rows(H, func(j: int): done[j] = write.call(j))
	var low := INF
	var high := -INF
	for r: PackedFloat32Array in done: for v in r: low = minf(low, v); high = maxf(high, v)
	for j in H: for i in W: d[j * W + i] = int(255.0 * (done[j][i] - low) / (high - low))
	return Image.create_from_data(W, H, false, Image.FORMAT_L8, even(d))

## The milky way and coloured nebulae, once around the sky.
func deep() -> Image:
	var W := 1024
	var H := 512
	var n := FastNoiseLite.new()
	n.frequency = 1.6
	n.fractal_octaves = 6
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 0.4
	n.domain_warp_frequency = 1.5
	var axis := Vector3(0.35, 0.8, -0.48).normalized()
	var done: Array = []
	done.resize(H)
	rows(H, func(j: int):
		var row := PackedByteArray()
		row.resize(W * 3)
		var f := PI * (0.5 - (j + 0.5) / H)
		for i in W:
			var l := TAU * ((i + 0.5) / W - 0.5)
			var v := Vector3(cos(f) * cos(l), sin(f), cos(f) * sin(l))
			var k := v.dot(axis)
			var a := n.get_noise_3dv(v) * 0.5 + 0.5
			var b := n.get_noise_3dv(v * 1.9 + Vector3(5, 1, 3)) * 0.5 + 0.5
			var e := n.get_noise_3dv(v * 0.8 + Vector3(9, 4, 7)) * 0.5 + 0.5
			var band := exp(-pow(k * 3.4 + (a - 0.5) * 1.3, 2.0)) * smoothstep(0.28, 0.75, b)
			var lane := smoothstep(0.02, 0.22, absf(k * 1.1 + (b - 0.5) * 0.5))
			var cloud := smoothstep(0.52, 0.85, e) * smoothstep(0.35, 0.8, a)
			var c := Color(0.36, 0.30, 0.52) * band * (0.35 + 0.65 * lane) + Color(0.42, 0.13, 0.55) * cloud * 0.62 + Color(0.08, 0.2, 0.5) * smoothstep(0.45, 0.9, 1.0 - e) * b * 0.42
			row[i * 3] = int(255.0 * clampf(c.r, 0, 1)); row[i * 3 + 1] = int(255.0 * clampf(c.g, 0, 1)); row[i * 3 + 2] = int(255.0 * clampf(c.b, 0, 1))
		done[j] = row)
	var d := PackedByteArray()
	for r in done: d.append_array(r)
	return Image.create_from_data(W, H, false, Image.FORMAT_RGB8, d)
