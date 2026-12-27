class_name PlayerHands
extends PlayerHold
## Hands: aiming, mining, building and using things. What is seen of the hand is in player_hold.gd.

var dig := 0.0
var dig_at := Vector3i(0, -99, 0)
var wait := 0.0
var use_wait := 0.0
var hit_wait := 0.0
var target := {}
var aim_ent := {}
var struck := -9.0 ## when the last hit landed
var armed := "?" ## what the marker is getting ready
var down_now := false ## the left mouse button, now and in the frame before
var was_down := false
var tapped := 0 ## buttons pressed since the last frame, so a click shorter than a frame counts too
var outline: MeshInstance3D
var crack: MultiMeshInstance3D ## cracks on every block that is about to go
var cracks: Array = []
var box_line: ImmediateMesh ## the outline of one block, and of all a big tool takes
var wide_line := ImmediateMesh.new()
var area: Array[Vector3i] = [] ## the blocks the next blow takes, see Gear.cells
var area_side := -1
var area_key := []
var area_t := 0.0
var dig_sound := 0.0
var meal_id := "" ## what is being eaten
var use_now := false ## the right mouse button, now and in the frame before
var use_was := false

func _setup_hands() -> void:
	_setup_hold()
	outline = MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 12:
		var a := i % 4
		var u := Vector2(a & 1, a >> 1)
		var p := [Vector3(0, u.x, u.y), Vector3(u.x, 0, u.y), Vector3(u.x, u.y, 0)][i / 4] as Vector3
		var d := [Vector3.RIGHT, Vector3.UP, Vector3.BACK][i / 4] as Vector3
		im.surface_add_vertex(p)
		im.surface_add_vertex(p + d)
	im.surface_end()
	box_line = im
	outline.mesh = im
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.albedo_color = Color(0, 0, 0, 0.55)
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outline.material_override = om
	add_child(outline)
	crack = MultiMeshInstance3D.new()
	crack.multimesh = MultiMesh.new()
	crack.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crack.multimesh.mesh = BoxMesh.new()
	crack.multimesh.instance_count = 81
	crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for t in Tex.cracks():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = t
		m.uv1_scale = Vector3(3, 2, 1)
		cracks.append(m)
	add_child(crack)
	outline.visible = false
	crack.visible = false

## How far a weapon reaches along a line, through grass and flowers.
func _past_plants(t: Dictionary, from: Vector3, d: Vector3, td: float) -> float:
	for i in 8:
		if not t.has("id") or Data.blocks[t.id].shape != "cross": break
		if td >= Game.REACH - 1.2: return Game.REACH - 1.0
		var at := td + 0.15
		t = world().raycast(view.ox, view.oz, from + d * at, d, Game.REACH - 1.0 - at, false)
		td = at + float(t.dist) if t.has("dist") else Game.REACH - 1.0
	return td

## How ready the next hit is, 0 to 1. The server works out the same and decides the damage.
func charge() -> float: return Game.charge(held(), c.now - struck)

func _aim(dt: float) -> void:
	was_down = down_now
	use_was = use_now
	use_now = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or tapped & MOUSE_BUTTON_RIGHT != 0
	down_now = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or tapped & MOUSE_BUTTON_LEFT != 0
	tapped = 0
	var id: String = c.inv[slot][0] if c.inv.size() > slot and c.inv[slot] else ""
	if id != armed:
		armed = id
		struck = c.now
		swing_time = {"axe": 0.38, "sword": 0.3, "pickaxe": 0.34, "hammer": 0.55, "spade": 0.5}.get(held().get("art", held().get("tool", "")), 0.3)
	wait -= dt
	use_wait -= dt
	hit_wait -= dt
	hand_swing = maxf(0, hand_swing - dt / swing_time)
	target = {}
	aim_ent = {}
	digs = false
	outline.visible = false
	crack.visible = false
	if veh != "" or view.body < 0 or not c.playing() or busy_hands():
		meal = 0.0
		return
	var from := eye()
	var d := _aim_at(from) if third == 1 else look()
	target = world().raycast(view.ox, view.oz, from, d, Game.REACH - 1.0, false)
	var td: float = target.dist if target.has("dist") else Game.REACH - 1.0
	if Game.is_weapon(held()): td = _past_plants(target, from, d, td) # grass doesn't stop a sword
	aim_ent = c.ents.pick(from, d, td)
	if meal > 0.0:
		dig = 0.0
		_eat(dt)
		return
	if fight and fight.hands(): return
	if not aim_ent.is_empty():
		_use_entity()
		return
	if target.has("x"):
		var o := Vector3(Space.wrap_dx(planet(), float(target.x) - view.ox), target.y, float(target.z) - view.oz)
		outline.visible = not c.hide_ui
		var edge: AABB = Pieces.bounds(world(), target)
		target.at = o
		_find_area()
		var many := area.size() > 1
		outline.mesh = wide_line if many else box_line
		outline.position = o if many else o + edge.position - Vector3.ONE * 0.002
		outline.scale = Vector3.ONE if many else edge.size + Vector3.ONE * 0.004
	_mine(dt)
	_use()

## With the camera beside the head, what is under the crosshair is found from the camera and then aimed at from the
## eyes, so a blow lands where the crosshair is and never reaches further than usual.
func _aim_at(from: Vector3) -> Vector3:
	var d := look()
	var o := view.cam.position
	o += d * maxf(0.0, (from - o).dot(d)) # nothing behind the player counts
	var far := Game.REACH - 1.0
	var t := world().raycast(view.ox, view.oz, o, d, far, false)
	var td: float = t.dist if t.has("dist") else far
	if Game.is_weapon(held()): td = _past_plants(t, o, d, td)
	td = c.ents.pick(o, d, td).get("dist", td)
	return (o + d * (td + 0.02) - from).normalized() if td > 0.3 else d

func hungry() -> bool: return c.stats.get("food", 20) < 19.9

## Starts eating what is in the hand. It goes on for as long as the button is held.
## from, at: the dish on a table that it is a serving of. There is always room for one of those.
func start_meal(from := "", at := Vector3i.ZERO) -> void:
	if hungry() or (from != "" and not use_was):
		meal = 0.001
		meal_id = armed
		served = false
		dish = from
		dish_at = at
		if from != "": Net.act("meals_take", [at.x, at.y, at.z])
	elif not use_was: c.ui.tip("You are not hungry.")

## A plate that somebody brought to the table (part_dine.gd). Nobody has to hold a button for it.
func serve(id: String) -> void:
	meal = 0.001
	meal_id = armed
	dish = id
	served = true
func stop_meal() -> void:
	meal = 0.0
	served = false

## Bite by bite while the button is held; only a finished meal counts.
func _eat(dt: float) -> void:
	var there := dish == "" or served or Data.base(maxi(0, world().get_block(dish_at.x, dish_at.y, dish_at.z))) == dish
	if not (served or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)) or not there or (dish == "" and (not hungry() or float(held().get("food", 0)) <= 0)) or armed != meal_id:
		stop_meal()
		return
	var was := Meal.bites(meal)
	meal += dt
	if Meal.bites(meal) > was:
		c.sfx.play("eat", -7, randf_range(0.9, 1.15) + was * 0.06)
		if third == 0: view.bits.pop(view.cam.transform * Vector3(0.0, -0.07, -0.34), Meal.color(dish if dish else armed), 11, "nibble")
	if meal < Game.MEAL: return
	meal = 0.0
	use_wait = 0.12
	_raise = Vector2(0.8, 0.0) # the next piece comes up
	if dish == "": return Net.act("eat", [])
	dish_until = c.now + 0.45
	if served:
		served = false
		return c.part("dine").bite()
	Net.act("meals_eat", [dish_at.x, dish_at.y, dish_at.z])

## Which blocks go with the next blow. Looked up again when something about it changes, and now and then.
func _find_area() -> void:
	var at := Vector3i(target.x, target.y, target.z)
	var s = c.inv[slot] if c.inv.size() > slot else null
	var it := Gear.working(s)
	area_side = -1
	if it.has("area") and not crouching():
		area_side = Gear.side_of(target.normal)
		if it.area == "tunnel" and target.normal.y == 0 and at.y < l.y + 0.9: area_side += Gear.UPWARD # the block at the feet: the head needs room too
	var key := [at, area_side, slot, target.id]
	area_t -= get_process_delta_time()
	if key == area_key and area_t > 0: return
	area_t = 0.25
	var was := area
	area = Gear.cells(world(), at, area_side, it)
	if area.size() > 1: # what may not be broken stays out of it
		area = area.filter(func(q): return q == at or c.guarded({"x": q.x, "y": q.y, "z": q.z, "id": world().get_block(q.x, q.y, q.z)}) == "")
	if key == area_key and was == area: return
	area_key = key
	if area.size() < 2: return
	for i in area.size(): crack.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 1.006), Vector3(area[i] - at)))
	_draw_area(at)

## Lines around all blocks together, seen from the first: an edge between two of them that lie flat is left out.
func _draw_area(at: Vector3i) -> void:
	var have := {}
	for q in area: have[q - at] = true
	var edges := {}
	for q in have: for a in 3: for i in 2: for j in 2:
		var u := Vector3i.ZERO
		u[(a + 1) % 3] = i
		u[(a + 2) % 3] = j
		edges[[q + u, a]] = true
	wide_line.clear_surfaces()
	wide_line.surface_begin(Mesh.PRIMITIVE_LINES)
	for e in edges:
		var n := 0
		var first := -1
		var last := -1
		for k in 4:
			var u := Vector3i.ZERO
			u[(int(e[1]) + 1) % 3] = -(k & 1)
			u[(int(e[1]) + 2) % 3] = -(k >> 1)
			if have.has(e[0] + u):
				n += 1
				if first < 0: first = k
				last = k
		if n == 4 or (n == 2 and first + last != 3): continue
		var d := Vector3.ZERO
		d[e[1]] = 1.0
		wide_line.surface_add_vertex(Vector3(e[0]))
		wide_line.surface_add_vertex(Vector3(e[0]) + d)
	wide_line.surface_end()

func _mine(dt: float) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dig = 0.0
		dig_at.y = -99
		return
	if hand_swing <= 0 and (target.has("x") or hit_wait <= 0):
		hand_swing = 1.0
		avatar.swing = 1.0
		hit_wait = 0.3
	if not target.has("x"): return
	var at := Vector3i(target.x, target.y, target.z)
	if at != dig_at:
		dig_at = at
		dig = 0.0
	if wait > 0: return
	var no: String = c.guarded(target)
	if no != "":
		wait = 1.5
		c.ui.tip(no)
		return
	var bl: Dictionary = Data.blocks[target.id]
	var t := Gear.cells_time(world(), area, Gear.working(c.inv[slot] if c.inv.size() > slot else null), c.creative())
	if t == INF: return
	dig += dt / maxf(t, 0.001)
	digs = true
	dig_sound -= dt
	if dig_sound <= 0:
		dig_sound = 0.22
		c.sfx.play(Sfx.block_sound(bl), -12, 0.75)
		var face: Vector3 = target.normal
		if dig > 0.06: view.bits.pop(target.at + Vector3.ONE * 0.5 + face * 0.55, Data.color_of(target.id), 3, "chip", target.at.y if face.y == 0 else INF)
		if bl.get("pattern", "") == "log": c.ents.nature.shed(target.at, 1)
	if dig < 1.0:
		crack.visible = true
		crack.position = target.at + Vector3.ONE * 0.5
		if area.size() < 2: crack.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 1.006), Vector3.ZERO))
		crack.multimesh.visible_instance_count = area.size()
		crack.material_override = cracks[clampi(int(dig * 6), 0, 5)]
		return
	dig = 0.0
	wait = 0.2 if c.creative() else 0.06
	c.sfx.play(Sfx.block_sound(bl), -3)
	for q in area:
		var id := maxi(0, world().get_block(q.x, q.y, q.z))
		c.ents.burst(target.at + Vector3(q - at) + Vector3.ONE * 0.5, Data.color_of(id), 7 if area.size() < 3 else 3)
		c.ents.nature.broke(q.x, q.y, q.z, id)
		world().set_block(q.x, q.y, q.z, Data.after(id))
	if area_side >= 0:
		c.sfx.play(Sfx.block_sound(bl), -5, 0.6)
		shake = maxf(shake, 0.035)
	area_key = []
	Net.act("break", [at.x, at.y, at.z] if area_side < 0 else [at.x, at.y, at.z, area_side])

func _use() -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or use_wait > 0: return
	use_wait = 0.22
	var it := held()
	for q in c.parts: if q.use(target, it): return
	if it.has("apply") and not (target.has("x") and Data.blocks[target.id].has("use") and not crouching()):
		var t := target if it.apply != "liquid" else world().raycast(view.ox, view.oz, eye(), look(), Game.REACH - 1.0, true)
		if it.apply != "animal" and t.has("x"):
			hand_swing = 1.0
			avatar.swing = 1.0
			Net.act("apply", [t.x, t.y, t.z])
			if not it.has("places"): return
		elif not it.has("places"): return
	if target.has("x") and not crouching():
		var u: String = Data.blocks[target.id].get("use", "")
		if u == "crafting_table":
			use_wait = 0.5
			c.ui.open("bag")
			return
		if u != "":
			use_wait = 0.5
			Net.act("use", [target.x, target.y, target.z])
			return
	if it.has("slot"):
		use_wait = 0.5
		Net.act("quick", [slot])
		return
	if not target.has("x"): return
	var n: Vector3 = target.normal
	var p := Vector3i(target.x, target.y, target.z)
	if Data.fills(target.id): p += Vector3i(n)
	if it.has("vehicle"):
		use_wait = 0.6
		Net.act("place", [p.x, p.y, p.z])
		return
	var id := Data.bid(it.get("places"))
	if id == 0: return
	var bl: Dictionary = Data.blocks[id]
	var at := Vector3(Space.wrap_dx(planet(), float(p.x) - view.ox), p.y, float(p.z) - view.oz)
	if bl.solid and at.x < l.x + 0.3 and at.x + 1 > l.x - 0.3 and at.z < l.z + 0.3 and at.z + 1 > l.z - 0.3 and at.y < l.y + 1.8 and at.y + 1 > l.y + 0.001: return
	var old := world().get_block(p.x, p.y, p.z)
	if old < 0 or Data.fills(old): return
	var turn := posmod(roundi(yaw / (PI / 2)), 4) # turn 0 faces a player who looks north
	id = Data.turned(id, turn)
	world().set_block(p.x, p.y, p.z, id)
	hand_swing = 1.0
	avatar.swing = 1.0
	c.sfx.play("place", -4, 0.9)
	view.bits.pop(at + Vector3(0.5, 0.12, 0.5), Data.color_of(id).lightened(0.35), 6, "puff")
	Net.act("place", [p.x, p.y, p.z, turn])

func _use_entity() -> void:
	if aim_ent.kind == "animal" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and use_wait <= 0 and held().has("apply"):
		use_wait = 0.3
		hand_swing = 1.0
		avatar.swing = 1.0
		Net.act("apply", [aim_ent.id])
	elif aim_ent.kind == "animal" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and use_wait <= 0 and float(held().get("food", 0)) > 0: start_meal()
	if aim_ent.kind == "ship" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and use_wait <= 0:
		use_wait = 0.6
		Net.act("board", [aim_ent.id])
