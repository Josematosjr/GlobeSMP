class_name LookTest
## Checks people, their clothes and hair. Run with `-- --selftest looks`; `--sheet <file.png>` also draws a page of them
## (needs a screen: xvfb-run), `--page <women|hair|clothes|things|men|nation>` says which.

const MOST := 2600 ## triangles of somebody dressed up to the nines

static func run(ok: Callable, tree: SceneTree) -> void:
	var worst := 0
	var who := ""
	for q in everything():
		var n: int = Figure.new().setup(q[1]).arrays()[Mesh.ARRAY_INDEX].size() / 3
		if n > worst:
			worst = n
			who = q[0]
	ok.call("every piece of clothing and hair stays light", worst <= MOST, "%d triangles at most (%s)" % [worst, who])
	# an old picture knows nothing of the later choices
	var old := Look.of(2)
	var b := Look.bytes(old).slice(0, 26)
	var back := Look.from_bytes(b)
	ok.call("a character of an earlier version stays the same", back == Look.fix(old) and back.gender == 0, str(back))
	var she := Look.random(5, 1, 1)
	ok.call("a picture remembers the whole look", SkinArt.read(SkinArt.paint(she)) == Look.fix(she))
	var fine := true
	for i in 300:
		var r := Look.random(i)
		for k in Look.SHOP_ONLY: if r[k] in Look.SHOP_ONLY[k]: fine = false
	ok.call("random people wear nothing that is only for sale", fine)
	var sheet: String = preload("res://scripts/main.gd").arg("--sheet")
	if sheet: await draw(sheet, preload("res://scripts/main.gd").arg("--page", "women"), tree)

static func everything() -> Array:
	var out := []
	for page in ["women", "hair", "clothes", "things", "men", "nation"]: out.append_array(people(page))
	return out

static func people(page: String) -> Array: ## [name, look, seen from behind]
	var out := []
	match page:
		"women":
			for i in Look.SPECIES.size(): out.append([Look.SPECIES[i].name, Look.of(i, 1), false])
			for i in Look.BODIES.size(): out.append([Look.BODIES[i], Look.of(i, 1).merged({"body": i, "outfit": 15, "c1": 17, "c2": 15}, true), false])
			for i in 13: out.append(["", Look.random(i + 20, i % 6, 1), false])
		"hair":
			for i in range(16, Look.HAIRS.size()): for back in [false, true]: out.append([Look.HAIRS[i], Look.of(0, 1).merged({"hair": i, "hair_c": (i * 5) % 8, "tone": i % 12}, true), back])
		"clothes":
			for i in range(11, Look.OUTFITS.size()): for back in [false, true]:
				var o := Look.of(i % 6, 1)
				Look.dress(o, i)
				out.append([Look.OUTFITS[i], o, back])
			for i in range(11, Look.OUTFITS.size()):
				var o := Look.of(i % 6)
				Look.dress(o, i)
				out.append([Look.OUTFITS[i] + ", man", o, false])
		"things":
			for q in [["head", range(7, Look.HEADS.size()), Look.HEADS], ["ear_gear", [4, 5, 6], Look.EAR_GEAR], ["neck", [5, 6, 7], Look.NECKS], ["back", [5], Look.BACKS], ["waist", [3], Look.WAISTS]]:
				for v in q[1]: out.append([q[2][v], Look.of(v % 2 * 4, 1).merged({"neck": 0, "ear_gear": 0, "hair": 17 if q[0] != "head" else 22, "head_c": [10, 9, 4, 16][v % 4]}, true).merged({q[0]: v}, true), false])
		"men":
			for i in Look.SPECIES.size(): out.append([Look.SPECIES[i].name, Look.of(i), false])
			for i in 12: out.append(["", Look.random(i + 20, i % 6, 0), false])
		"nation": # what a nation wears, and what tailors in remote places have
			var ems := [{"shape": 1, "a": 15, "b": 9}, {"shape": 2, "a": 11, "b": 0}, {"shape": 9, "a": 18, "b": 1}, {"shape": 5, "a": 0, "b": 19}]
			for i in 4: for back in [false, true]:
				var o := Look.of(i, i % 2)
				o.merge([{"outfit": 19, "head": 19}, {"outfit": 20, "back": 0}, {"outfit": 19, "back": 6, "head": 0}, {"outfit": 5, "c1": 2, "emblem": 4, "back": 6, "head": 19}][i], true)
				o.merge({"neck": 0, "shoulder": 0, "waist": 0}, true)
				out.append([["Uniform and cap", "Nation jacket", "Uniform and cape", "Crest, cape, cap"][i], Wear.crested(o, ems[i]), back])
			for i in range(21, 26): for back in [false, true]:
				var o := Look.of(i % 6, i % 2)
				Look.dress(o, i)
				o.merge({"neck": 0, "shoulder": 0}, true)
				if i == 21: o.merge({"head": 18, "head_c": 5}, true)
				out.append([Look.OUTFITS[i], o, back])
			out.append(["Fur mantle", Look.of(3).merged({"back": 7, "back_c": 11, "head": 0}, true), false])
			for v in [15, 16, 17]:
				out.append([Look.HEADS[v], Look.of(v % 3, 1).merged({"head": v, "head_c": [4, 3, 11][v % 3], "outfit": 23, "neck": 0}, true), false])
	return out

static func draw(path: String, page: String, tree: SceneTree) -> void:
	var vp := SubViewport.new()
	var list := people(page)
	var close := page in ["hair", "things"]
	var cols := 8
	var rows := ceili(list.size() / float(cols))
	vp.size = Vector2i(cols * 240, rows * (330 if close else 380))
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await tree.process_frame
	tree.root.add_child(vp)
	Creator.light(vp)
	var we: WorldEnvironment = vp.get_children().filter(func(n): return n is WorldEnvironment)[0]
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("#22305a")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var h := 1.65 if close else 2.3
	cam.size = h * rows
	cam.position = Vector3(0, 0, -20)
	vp.add_child(cam)
	cam.look_at(Vector3.ZERO)
	var step := h * 240 / (330 if close else 380)
	for i in list.size():
		var a := Avatar.new()
		vp.add_child(a)
		a.wear(list[i][1])
		a.position = Vector3((cols / 2.0 - 0.5 - i % cols) * step, (rows / 2.0 - 0.5 - i / cols) * h - (1.3 if close else 0.98), 0)
		a.rotation.y = 2.6 if list[i][2] else 0.45
		for k in 20: a.animate(0.05, Avatar.STAND, 0.0)
		var l := Label3D.new()
		l.text = list[i][0]
		l.font_size = 40
		l.pixel_size = 0.0022
		l.position = a.position + Vector3(0, 0.5 if close else -0.1, -3)
		l.rotation.y = PI
		vp.add_child(l)
	for i in 4: await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(path)
