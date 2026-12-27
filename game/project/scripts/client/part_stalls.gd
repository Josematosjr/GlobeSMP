extends ClientPart
## Stalls of players: the goods on the counters near by, and the screen. Rules: server/part_stalls.gd.

const FAR := 48.0
var there := {} ## key -> {"node", "pos"}
var view: StallView
var looks := {} ## item -> mesh to copy

func reset() -> void:
	for k in there: there[k].node.queue_free()
	there.clear()
	view = null

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"stalls": for q in d: _put(q)
		"stall":
			if _open() and d.is_empty(): c.show_menu(null)
			elif _open(): view.news(d)
			elif c.state == "play" and c.menu == null and d.size():
				view = StallView.new()
				view.open(c, d)
				c.show_menu(view)
				view.tree_exited.connect(func(): if c.playing(): Net.act("stall", d.at + ["close"]))
		_: return false
	return true

func _open() -> bool: return view != null and is_instance_valid(view) and c.menu == view

func _input(e: InputEvent) -> void:
	if not _open() or not e is InputEventKey or not e.pressed or e.echo: return
	var k: Key = e.physical_keycode if e.physical_keycode else e.keycode
	if k != KEY_ESCAPE and (k != KEY_E or get_viewport().gui_get_focus_owner() is LineEdit): return
	get_viewport().set_input_as_handled()
	c.show_menu(null)

func says(t: Dictionary, _it: Dictionary) -> String: return "[key:RMB] See the stall" if t.has("x") and t.has("id") and Stall.is_one(t.id) else ""

## What a serving of the dish at this place costs, 0 when nobody asks for money.
func serving(t: Dictionary, dish: String) -> int:
	var near := Stall.TABLES
	var cost := 0
	for k in there:
		var o: Dictionary = there[k]
		if o.b != c.view.body or not o.menu.has(dish) or absi(o.at.y - t.y) > 4: continue
		var far := Vector2(Space.wrap_dx(Data.planets[o.b], o.at.x - t.x), o.at.z - t.z).length()
		if far > near: continue
		near = far
		cost = 0 if o.owner == c.my_name else int(o.menu[dish])
	return cost

## [key, title, owner, up to four goods, up to one thing it looks for, {dish: price of a serving}]
func _put(q: Array) -> void:
	if there.has(q[0]):
		there[q[0]].node.queue_free()
		there.erase(q[0])
	if q.size() < 2: return
	var a: PackedStringArray = q[0].split(":")
	var root := Node3D.new()
	var goods := Node3D.new()
	root.add_child(goods)
	for i in q[3].size():
		var m := _look(q[3][i])
		m.position += Vector3([0.0, -0.25, -0.3, -0.36][q[3].size() - 1] + i * [0.0, 0.5, 0.3, 0.24][q[3].size() - 1], 1.08, 0.04 - 0.1 * (i % 2))
		goods.add_child(m)
	var l := Label3D.new()
	l.text = q[1] + ("\nbuys " + Data.item_name(q[4][0]) if q[4].size() else "") + ("\nmeals from " + Kit.money(int(q[5].values().min())) if q[5].size() else "")
	l.font = Kit.bold()
	l.font_size = 40
	l.outline_size = 12
	l.pixel_size = 0.0042
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.modulate = Kit.WARM
	l.position = Vector3(0, 1.9, 0)
	l.visibility_range_end = 16.0
	root.add_child(l)
	root.hide()
	add_child(root)
	there[q[0]] = {"menu": q[5], "owner": q[2], "node": root, "goods": goods, "b": int(a[0]), "turned": false, "at": Vector3i(int(a[1]), int(a[2]), int(a[3])), "pos": [int(a[1]) + 0.5, float(a[2]), int(a[3]) + 0.5]}

func _look(item: String) -> MeshInstance3D:
	if not looks.has(item):
		var m := Avatar.held_mesh(item, 0.3)
		m.visibility_range_end = FAR
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3.ZERO
		if m.mesh is ArrayMesh: m.position = -(m.transform * m.mesh.get_aabb()).get_center()
		looks[item] = m
	return looks[item].duplicate()

func step(_dt: float) -> void:
	for k in there:
		var o: Dictionary = there[k]
		if o.b != c.view.body:
			o.node.hide()
			continue
		if not o.turned: # its front is known once the land is there
			var id: int = c.view.here().get_block(o.at.x, o.at.y, o.at.z)
			o.turned = Stall.is_one(id)
			if o.turned: o.goods.rotation.y = Data.blocks[id].get("turn", 0) * PI / 2.0
		o.node.visible = o.turned
		o.node.position = c.view.loc(o.pos)
