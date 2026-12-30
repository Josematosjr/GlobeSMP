extends ClientPart
## The words on signs, and the screen to write them. Rules: server/part_signs.gd, limits: scripts/signs.gd.
## Only the closest signs have words, and only on the side one sees, so a wall full of signs stays cheap.

const Shape := preload("res://scripts/client/models_signs.gd")
const SIZE := 48 ## of the letters in the picture
const TIGHT := -12.0 ## less room between the lines

var there := {} ## key -> {"b", "at", "pos", "t", "c", "g"}
var near: Array = [] ## keys close enough to matter, looked up again after a few steps
var shown := {} ## key -> its Label3D
var free: Array = [] ## labels without a sign
var view: SignView
var _from := Vector3.INF
var _wait := 0.0
var _turn := 0

func reset() -> void:
	there.clear()
	near.clear()
	for k in shown.keys(): _hide(k)
	_from = Vector3.INF
	view = null

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"signs": _hear(d[0], d[1])
		"sign_edit": _edit(d)
		"sign_shut": if _open() and view.key == d: view.gone()
		_: return false
	return true

func _hear(cells: Array, list: Array) -> void:
	if cells.size(): for k in there.keys(): if there[k].cell not in cells: _forget(k)
	for q in list:
		_forget(q[0])
		if q.size() < 4: continue
		var a: PackedStringArray = q[0].split(":")
		there[q[0]] = {"b": int(a[0]), "at": Vector3i(int(a[1]), int(a[2]), int(a[3])), "pos": [int(a[1]) + 0.5, float(a[2]), int(a[3]) + 0.5], "cell": Signs.cell_of(q[0]), "t": q[1], "c": q[2], "g": q[3]}
	_from = Vector3.INF
	_wait = 0.0

func _forget(k: String) -> void:
	there.erase(k)
	near.erase(k)
	_hide(k)

# ------------------------------------------------------------------ writing and dyeing
func _open() -> bool: return view != null and is_instance_valid(view) and c.menu == view

func _edit(d: Array) -> void:
	if c.state != "play" or c.menu != null: return Net.act("sign_shut", [])
	view = SignView.new()
	view.open(c, d)
	c.show_menu(view)

func _is(t: Dictionary) -> bool: return t.has("x") and t.has("id") and Signs.is_one(t.id)
func _paints(it: Dictionary) -> bool: return it.get("id", "") == Signs.GLOW or str(it.get("id", "")).ends_with("_dye")

func use(t: Dictionary, it: Dictionary) -> bool:
	if not _is(t) or c.player.crouching() or not _paints(it): return false
	c.player.hand_swing = 1.0
	c.player.avatar.swing = 1.0
	c.player.use_wait = 0.4
	c.sfx.play("chime" if it.id == Signs.GLOW else "soft", -8)
	Net.act("sign_dye", [t.x, t.y, t.z])
	return true

func says(t: Dictionary, it: Dictionary) -> String:
	if not _is(t): return ""
	if c.guarded(t) != "": return " " # only to read: no hint at all
	if not _paints(it): return "[key:RMB] Write"
	return "[key:RMB] Glow on or off" if it.id == Signs.GLOW else "[key:RMB] Colour the words"

# ------------------------------------------------------------------ the words
func step(dt: float) -> void:
	if there.is_empty() and shown.is_empty(): return
	_wait -= dt
	if _wait <= 0:
		_wait = 0.2
		_choose()
	for k in shown: _put(k)
	if shown.size(): # one of them each frame looks how bright it is
		_turn = (_turn + 1) % shown.size()
		_light(shown.keys()[_turn])

func _gap(o: Dictionary) -> Vector3: return c.view.loc(o.pos) + Vector3(0, 0.6, 0) - c.view.cam.position

func _choose() -> void:
	var fine: int = c.view.detail.fine
	var far := 24.0 + 4.0 * fine
	var here: Vector3 = Vector3(c.view.ox, 0, c.view.oz) + c.view.cam.position
	if here.distance_to(_from) > 4.0:
		_from = here
		near = there.keys().filter(func(k): return there[k].b == c.view.body and _gap(there[k]).length() < far + 6.0)
	var list := []
	for k in near:
		var d := _gap(there[k]).length()
		if d < far: list.append([d, k])
	list.sort()
	var keep := {}
	for q in list.slice(0, 12 * fine):
		var o: Dictionary = there[q[1]]
		var id: int = maxi(0, c.view.here().get_block(o.at.x, o.at.y, o.at.z))
		if not Signs.is_one(id): continue # the land isn't there yet
		var side := Signs.side(id, -_gap(o))
		if Signs.blank(o.t[side]): continue
		keep[q[1]] = true
		if shown.has(q[1]) and shown[q[1]].get_meta("as") == [id, side]: continue
		_hide(q[1])
		_show(q[1], id, side)
	for k in shown.keys(): if not keep.has(k): _hide(k)

func _show(k: String, id: int, side: int) -> void:
	var o: Dictionary = there[k]
	var l: Label3D = free.pop_back() if free.size() else _label()
	var ink := Signs.ink(id, o.c[side])
	var glows: bool = o.g[side]
	l.text = "\n".join(o.t[side].map(func(t): return t if t != "" else " ")) # an empty line would be left out
	l.outline_size = 12 if glows else 0
	l.set_meta("as", [id, side])
	l.set_meta("ink", ink.lightened(0.25) if glows else ink)
	l.set_meta("glows", glows)
	l.outline_modulate = ink.darkened(0.72) if ink.get_luminance() > 0.12 else Color("f4e3b0")
	var wide := Kit.bold().get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_CENTER, -1, SIZE).x
	var high := Signs.LINES * (Kit.bold().get_height(SIZE) + TIGHT)
	l.pixel_size = minf(Shape.HIGH / high, Shape.WIDE / maxf(wide, 1.0)) / 16.0
	l.rotation.y = Signs.angle(id) + side * PI
	var w: Array = Shape.WORDS[1 if Signs.on_wall(id) else 0]
	l.set_meta("off", Vector3(0, w[0] / 16.0, 0) + Basis(Vector3.UP, l.rotation.y) * Vector3(0, 0, w[1] / 16.0))
	shown[k] = l
	l.show()
	_put(k)
	_light(k)

func _label() -> Label3D:
	var l := Label3D.new()
	Kit.as_is(l)
	l.font = Kit.bold()
	l.font_size = SIZE
	l.line_spacing = TIGHT
	l.double_sided = false
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	return l

func _hide(k: String) -> void:
	if not shown.has(k): return
	shown[k].hide()
	free.append(shown[k])
	shown.erase(k)

func _put(k: String) -> void: shown[k].position = c.view.loc(there[k].pos) + shown[k].get_meta("off")

## Words that don't glow are as bright as the board they are on: by day the sky, at night the lamps.
func _light(k: String) -> void:
	var l: Label3D = shown[k]
	var ink: Color = l.get_meta("ink")
	if not l.get_meta("glows"):
		var at: Vector3i = there[k].at
		var q: Vector2 = c.view.here().light_near(at.x, at.y, at.z)
		var k_ := clampf(maxf(q.x * q.x * lerpf(0.3, 1.0, c.view.day), pow(q.y, 1.5)), 0.16, 1.0)
		ink = Color(ink.r * k_, ink.g * k_, ink.b * k_)
	l.modulate = ink
