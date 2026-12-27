extends ClientPart
const Drops := preload("res://scripts/client/part_drops.gd")
## Farming as the player sees it: what a hoe, a seed, a sapling and a bucket do under the crosshair, and trees that tip over.

var tipping := [] ## [node, direction, time, height, colour, where]
var tip_wait := 0.0

func reset() -> void:
	for t in tipping: t[0].queue_free()
	tipping.clear()

func _swing(sound: String, vol := -4.0, pitch := 1.0) -> bool:
	c.player.hand_swing = 1.0
	c.player.avatar.swing = 1.0
	c.sfx.play(sound, vol, pitch)
	return true

func _tip(t: String) -> bool:
	if tip_wait <= 0: c.ui.tip(t)
	tip_wait = 1.5
	return true

func use(t: Dictionary, it: Dictionary) -> bool:
	var p: Player = c.player
	var w: GlobeWorld = p.world()
	if t.has("x") and Data.blocks[t.id].has("use") and not p.crouching():
		if Data.blocks[t.id].use == "pick": _swing("soft", -6, 1.4)
		return false
	if it.is_empty(): return false
	if it.get("apply") == "liquid": # fill the bucket: only from still water
		var l := w.raycast(p.view.ox, p.view.oz, p.eye(), p.look(), Game.REACH - 1.0, true)
		if l.has("x") and Data.blocks[l.id].shape == "liquid":
			Net.act("apply", [l.x, l.y, l.z])
			return _swing("splash", -10, 1.5)
		return true
	if not t.has("x"): return _eat() if it.has("places") and float(it.get("food", 0)) > 0 and c.stats.get("food", 20) < 19.9 else false
	var bl: Dictionary = Data.blocks[t.id]
	if it.id == "water_bucket":
		var at := Vector3i(t.x, t.y, t.z)
		if Data.fills(t.id): at += Vector3i(t.normal)
		p.use_wait = 0.4
		var old := w.get_block(at.x, at.y, at.z)
		if old >= 0 and not Data.fills(old): w.set_block(at.x, at.y, at.z, Data.bid("water")) # there at once, so it can break a fall
		p.send() # the server should know how far down we are by now
		Net.act("farm_pour", [at.x, at.y, at.z])
		return _swing("splash", -8, 1.2)
	if it.get("tool") == "hoe":
		if bl.shape == "cross": # through the grass onto the soil
			t = {"x": t.x, "y": t.y - 1, "z": t.z, "id": maxi(0, w.get_block(t.x, t.y - 1, t.z))}
			bl = Data.blocks[t.id]
		if not Farm.is_soil(bl): return true
		p.use_wait = 0.3
		Net.act("apply", [t.x, t.y, t.z])
		c.ents.burst(p.view.loc([t.x + 0.5, t.y + 1.0, t.z + 0.5]), Color(bl.color), 5)
		return _swing("soft", -3, 0.8)
	if it.has("places"):
		var plant: Dictionary = Data.blocks[Data.bid(it.places)]
		if plant.shape != "cross" or not (Farm.grows(plant) or plant.has("again")): return false
		var at := Vector3i(t.x, t.y, t.z)
		if Data.fills(t.id): at += Vector3i(t.normal)
		var no := Farm.refuses(w, plant, at.x, at.y, at.z)
		if no == "": return false
		if float(it.get("food", 0)) > 0 and c.stats.get("food", 20) < 19.9: return _eat()
		return _tip(no)
	return false

func _eat() -> bool:
	c.player.start_meal()
	return true

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"snip":
			c.ents.burst(c.view.loc([d[0], d[1], d[2]]), Color(d[3]), 8)
			c.sfx.play("click", -4, 0.7)
		"fell": _tree(d)
		"farm_dry": # no water there after all: a fall that it seemed to break counts
			var p: Player = c.player
			if c.now - p.saved[1] < 2.0 and p.saved[0] > 4.0 and not p.can_fly: Net.act("fall", [p.saved[0]])
			p.saved = [0.0, -9.0]
		_: return false
	return true

## The trunk that stood there tips away from whoever cut it. The blocks themselves are gone already.
func _tree(d: Array) -> void:
	var v: View = c.view
	var at: Vector3 = v.loc([d[0] + 0.5, d[1], d[2] + 0.5])
	var far: float = at.distance_to(c.player.l)
	if far > 80 or v.body < 0: return
	c.sfx.play("wood", -2 - far * 0.3, 0.45)
	var logs: PackedInt32Array = d[5]
	var one := Avatar.held_mesh(Data.base(d[3]), 1.0)
	if not one.mesh is BoxMesh:
		one.free()
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one.mesh
	mm.instance_count = mini(logs.size() / 3, 160)
	var top := 1.0
	for i in mm.instance_count:
		var o := Vector3(Space.wrap_dx(Data.planets[v.body], logs[i * 3] - d[0]), logs[i * 3 + 1] - d[1] + 0.5, logs[i * 3 + 2] - d[2])
		top = maxf(top, o.y)
		mm.set_instance_transform(i, Transform3D(Basis(), o))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	c.ents.nature.shed(at, 14, 7.0, 0.8)
	var lit: bool = not Drops.tint(one)
	n.material_override = one.material_override
	if not lit:
		var k := clampf(0.28 + v.day * 0.6, 0, 1)
		n.material_override.albedo_color = Color(k, k, k)
	one.free()
	add_child(n)
	tipping.append([n, float(d[4]), 0.0, top, Color(Data.blocks[d[3]].color), [d[0] + 0.5, float(d[1]), d[2] + 0.5]])

func step(dt: float) -> void:
	tip_wait -= dt
	for i in range(tipping.size() - 1, -1, -1):
		var t: Array = tipping[i]
		t[2] += dt / (0.75 + t[3] * 0.035)
		var a: float = t[2] * t[2] * PI * 0.48
		var dir := Vector3(sin(t[1]), 0, cos(t[1]))
		var at: Vector3 = c.view.loc(t[5])
		t[0].transform = Transform3D(Basis(Vector3.UP.cross(dir).normalized(), a), at + Vector3(0, 0.2, 0))
		if t[2] < 1.0: continue
		for h in range(0, int(t[3]) + 1, 2): c.ents.burst(at + dir * h + Vector3(0, 0.4, 0), t[4], 4)
		c.sfx.play("boom", -20 - at.distance_to(c.player.l) * 0.3, 2.2)
		t[0].queue_free()
		tipping.remove_at(i)
