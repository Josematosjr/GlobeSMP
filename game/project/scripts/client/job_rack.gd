class_name JobRack
extends RefCounted
## The shelf in the back of a working ship: the player chooses what to take to the machine. Each part is shown as it is.

var c
var parts: Array = []
static var _pics := {} ## part -> its picture

func open(client, l: Array, why: String) -> void:
	c = client
	parts = l
	var q := Kit.panel(20)
	var tiles := []
	for i in l.size():
		var b := Kit.button("", take.bind(i))
		Kit.sized(b, 138, 150)
		if i == 0: b.set_meta("first", true)
		var t := Kit.col([Kit.icon(picture(l[i]), 92), Kit.keys(("" if Controls.pad else "[key:%d]  " % (i + 1)) + Jobs.thing(l[i]).capitalize(), 15)], 6)
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		for n in t.get_children(): n.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_through(t)
		b.add_child(t)
		tiles.append(b)
	q.add_child(Kit.col([Kit.row([Kit.head("Parts aboard"), Kit.space(), c.ui._esc()], 12), Kit.label(why, 16, Kit.WARM), Kit.row(tiles, 10)], 14))
	c.ui.center(q)

func _through(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in n.get_children(): if k is Control: _through(k)

func take(i: int) -> void:
	Net.act("jobs_take", [parts[i]])
	c.sfx.play("pop", -6, 1.0)
	c.ui.close()

func key(k: Key) -> bool:
	if k == KEY_E:
		c.ui.close()
		return true
	if k < KEY_1 or k >= KEY_1 + parts.size(): return false
	take(k - KEY_1)
	return true

## Drawn once from the thing itself.
func picture(part: String) -> Texture2D:
	if not _pics.has(part):
		var v := SubViewport.new()
		v.size = Vector2i(184, 184)
		v.own_world_3d = true
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		var n := SpotArt.node("job:thing-" + part)
		var box: AABB = n.mesh.get_aabb()
		n.scale = Vector3.ONE / box.get_longest_axis_size()
		n.position = -box.get_center() * n.scale
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 1.45
		cam.transform = Transform3D(Basis.from_euler(Vector3(-0.5, 0.6, 0)), Basis.from_euler(Vector3(-0.5, 0.6, 0)) * Vector3(0, 0, 4))
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, 0.9, 0)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color("aab4d8")
		env.environment.ambient_light_energy = 0.7
		for q in [n, cam, sun, env]: v.add_child(q)
		c.part("jobs").add_child(v)
		_pics[part] = v.get_texture()
	return _pics[part]
