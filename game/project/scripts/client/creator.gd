class_name Creator
extends Control
## The character creator: what to change on the left, the person in the middle, the choices on the right.
## Choices are the layers of a Look. The finished picture can also be painted by hand in any image editor.

signal finished
const FILE := "character.png" ## in the folder of Split.store
const MINE := "character_painted.png" ## the last hand-painted picture, kept safe while trying other things
var pages := ["Species", "Body", "Face", "Eyes", "Markings", "Hair", "Outfit", "Accessories", "Name", "Paint it"]
const FACE := Vector3(0, 1.46, 4.4) ## height the camera looks at and how far away it is
const BODY := Vector3(0, 0.98, 6.6)

var c
var look := {}
var custom := false
var img: Image
var avatar: Avatar
var page := "Species"
var spin := 0.45
var zoom := 1.0
var cam := Camera3D.new()
var at := BODY
var menu: VBoxContainer
var side: VBoxContainer
var head: Label
var note: Label
var thumbs: Thumbs
var pose := Avatar.STAND
var low := 0.0 ## how much lower the head is because of the pose
var dot := 34 ## size of a colour to choose

func setup(client, done_text: String) -> void:
	c = client
	set_anchors_preset(PRESET_FULL_RECT)
	look = Look.fix(c.opt.get("look", Look.DEFAULT))
	custom = c.opt.get("custom_skin", false)
	img = c.skin_image()
	thumbs = Thumbs.new()
	add_child(thumbs)
	_stage()
	menu = Kit.col([], 4)
	var left := Kit.panel(12)
	left.add_child(Kit.sized(Kit.col([Kit.head("YOUR CHARACTER", 15), menu, KeyText.make("<<Drag to turn, scroll to zoom||[pad:rs] Turn and zoom>>", 12, Kit.DIM)], 14), 190))
	head = Kit.head("", 17)
	side = Kit.col([], 14)
	note = Kit.label("", 13, Kit.DIM, true)
	var right := Kit.panel(16)
	right.add_child(Kit.col([head, Kit.grow(Kit.scroll(side, 372, 200), true), note, Kit.row([Kit.button("Surprise me", _surprise), Kit.space(), Kit.sized(Kit.button(done_text.to_upper(), _done, true), 160, 42)])], 14))
	var frame := MarginContainer.new()
	frame.set_anchors_preset(PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]: frame.add_theme_constant_override("margin_" + k, 40)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	left.size_flags_vertical = SIZE_SHRINK_BEGIN
	var gap := Kit.space()
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	var line := Kit.row([left, gap, right])
	line.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(line)
	add_child(frame)
	menu.set_meta("turn", func(by: int): _open(pages[posmod(pages.find(page) + by, pages.size())]))
	_open(page)
	_show()

## The person on a dark stage with a bright rim, like a portrait.
func _stage() -> void:
	var back := TextureRect.new()
	var g := Gradient.new()
	g.colors = [Color("#1b2c5c"), Color("#0a1026"), Color("#05070f")]
	g.offsets = [0.0, 0.55, 1.0]
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.47, 0.5)
	gt.fill_to = Vector2(1.05, 0.9)
	back.texture = gt
	back.set_anchors_preset(PRESET_FULL_RECT)
	if c.state == "story": back.modulate.a = 0.3 # the film goes on behind it
	add_child(back)
	var vp := SubViewportContainer.new()
	vp.stretch = true
	vp.set_anchors_preset(PRESET_FULL_RECT)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	vp.add_child(sv)
	add_child(vp)
	avatar = Avatar.new()
	avatar.background = true
	sv.add_child(avatar)
	light(sv)
	cam.fov = 24
	sv.add_child(cam)
	vp.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask: spin += e.relative.x * 0.011
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(0.55, zoom * 0.92)
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(1.7, zoom * 1.08))

static func light(to: Node) -> void:
	for q in [[Vector3(-0.55, -0.55, 0.8), 1.35, Color(1, 0.95, 0.9)], [Vector3(0.9, -0.1, 0.5), 0.5, Color(0.5, 0.65, 1.0)], [Vector3(0.45, -0.35, -0.9), 0.9, Color(0.45, 0.75, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.transform.basis = Basis.looking_at(q[0], Vector3.UP)
		l.light_energy = q[1]
		l.light_color = q[2]
		to.add_child(l)
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.55, 0.58, 0.74)
	en.ambient_light_energy = 0.75
	we.environment = en
	to.add_child(we)

func _process(dt: float) -> void:
	var want := FACE if _close_up() else BODY
	at = at.lerp(Vector3(0, want.y * (0.95 + 0.01 * look.height) - low, want.z * zoom), 1.0 - exp(-7.0 * dt))
	cam.position = Vector3(0.0, at.y + 0.05 * at.z, -at.z)
	cam.look_at(Vector3(0, at.y, 0))
	cam.h_offset = 0.056 * at.z # between the two panels
	avatar.rotation.y = lerp_angle(avatar.rotation.y, spin, 1.0 - exp(-14.0 * dt))
	# the eyes follow the mouse a little
	var m := Controls.mouse(self) / size - Vector2(0.43, 0.4)
	avatar.animate(dt, pose, clampf(-m.y * 0.5, -0.3, 0.3), {"head": clampf(-m.x * 0.7 - wrapf(spin, -PI, PI) * 0.35, -0.7, 0.7)})

## The right stick turns the person and goes closer.
func pad_sticks(_ls: Vector2, rs: Vector2, dt: float) -> bool:
	spin += rs.x * dt * 3.2
	zoom = clampf(zoom + rs.y * dt, 0.55, 1.7)
	return false

func pad_help() -> String: return "[pad:rs] Turn"

func _close_up() -> bool: return page in ["Species", "Face", "Eyes", "Markings", "Hair"]

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed: return
	var i := pages.find(page)
	match e.keycode:
		KEY_UP: _open(pages[posmod(i - 1, pages.size())])
		KEY_DOWN: _open(pages[(i + 1) % pages.size()])
		KEY_LEFT: spin -= 0.35
		KEY_RIGHT: spin += 0.35
		KEY_ENTER, KEY_KP_ENTER: if not e.echo: _done()
		_: return
	get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ pages
func _open(p: String) -> void:
	if p != page: zoom = 1.0
	page = p
	Kit.clear(menu)
	for k in pages:
		var b := Kit.button(k, _open.bind(k))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if k == page: _mark(b)
		menu.add_child(b)
	_fill()

static func _mark(b: Button) -> void:
	for k in ["normal", "hover"]: b.add_theme_stylebox_override(k, Kit.pad_box(Color(Kit.ACCENT, 0.24), Kit.ACCENT))

func _fill() -> void:
	head.text = page.to_upper()
	Kit.clear(side)
	thumbs.forget()
	note.text = "You painted this picture by hand. Choosing something here starts from a fresh one; yours stays safe under Paint it." if custom and page not in ["Name", "Paint it"] else ""
	var kin: Dictionary = Look.SPECIES[look.species]
	match page:
		"Species":
			_cards("", Look.GENDERS, look.gender, func(i): return Look.turned(look, i), func(i): _set_all(Look.turned(look, i)), 170)
			_cards("Species", Look.SPECIES.map(func(s): return s.name), look.species, func(i): return Look.of(i, look.gender), func(i): _become(i), 112)
			side.add_child(Kit.label(kin.info, 14, Kit.DIM, true))
			_cards("Presets", ["", "", ""], -1, func(i): return Look.random(look.species * 100 + i + 1, look.species, look.gender), func(i): _set_all(Look.random(look.species * 100 + i + 1, look.species, look.gender)), 112)
			_dots("Skin tone", "tone", kin.tones)
		"Body":
			_words("Build", "body", Look.BODIES)
			var s := HSlider.new()
			s.max_value = Look.options("height") - 1
			s.value = look.height
			s.focus_mode = FOCUS_NONE
			s.value_changed.connect(func(v): look.height = int(v); _redo(false))
			_part("Height", s)
			_dots("Skin tone", "tone", kin.tones)
		"Face":
			_pick("Brows", "brows", Look.BROWS)
			_pick("Mouth", "mouth", Look.MOUTHS)
			_pick("Ears", "ears", Look.EARS)
			_words("Lips", "lips", Look.LIPS)
			if not look.gender or look.beard: _pick("Beard", "beard", Look.BEARDS)
		"Eyes":
			_dots("Eye colour", "eyes", Look.EYES)
			_pick("Brows", "brows", Look.BROWS)
		"Markings":
			_pick("Marking style", "marks", Look.MARKS)
			_dots("Marking colour", "mark_c", Look.MARK_C)
		"Hair":
			_dots("Hair colour", "hair_c", Look.HAIR_C)
			var first: Array = Look.HAIR_FIRST[look.gender]
			_pick("Style", "hair", Look.HAIRS, false, false, first)
			_pick("More styles", "hair", Look.HAIRS, false, false, range(Look.HAIRS.size()).filter(func(i): return i not in first))
		"Outfit":
			side.add_child(Kit.label("These are yours to keep. Shops at Meridian Station sell more, and a wardrobe is where you change.", 13, Kit.DIM, true))
			var have := _free("outfit")
			_cards("Clothes", have.map(func(i): return Look.OUTFITS[i]), have.find(look.outfit), func(i): return _worn({}, have[i]), func(i): Look.dress(look, have[i]); _redo(), 86, true)
			for q in [["Main colour", "c1"], ["Second colour", "c2"], ["Accent", "c3"]]: _dots(q[0], q[1], Look.DYES)
			_words("Badge", "emblem", _free("emblem").map(func(i): return Look.EMBLEMS[i]))
		"Accessories":
			side.add_child(Kit.label("Helmets, suits and hats go on top. You find or craft those in the game.", 13, Kit.DIM, true))
			_pick("Head", "head", Look.HEADS)
			if Wear.dyes("head", look.head) == ["head_c"]: _dots("Its colour", "head_c", Look.DYES)
			_pick("Ears", "ear_gear", Look.EAR_GEAR)
			_pick("Neck", "neck", Look.NECKS, true)
			if Wear.dyes("neck", look.neck): _dots("Neck colour", "neck_c", Look.DYES)
			_pick("Back", "back", Look.BACKS, true, true)
			if look.back or look.head == 4: _dots("Back colour", "back_c", Look.DYES)
			_pick("Shoulders", "shoulder", Look.SHOULDERS, true)
			_pick("Waist", "waist", Look.WAISTS, true)
		"Name":
			var f := Kit.field("Your name", c.opt.name, 300)
			f.max_length = 20
			f.text_changed.connect(func(t): c.opt.name = t)
			_part("What others call you", f)
			if c.state != "menu": side.add_child(Kit.label("A new name shows the next time you join.", 13, Kit.DIM, true))
		"Paint it":
			side.add_child(Kit.label("Your whole character is one picture of 256 by 256. Open it in any image editor, save, and come back here to see it.", 14, Kit.TEXT, true))
			var r := Kit.icon(ImageTexture.create_from_image(img), 256)
			side.add_child(r)
			for t in ["Top left: colour", "Top right: height, white sticks out", "Bottom left: shine. Red is metal, green is gloss, blue is glow", "Bottom right: colours of hair, clothes and accessories"]: side.add_child(Kit.label(t, 13, Kit.DIM, true))
			side.add_child(Kit.button("Open in my image editor", _paint, true))
			side.add_child(Kit.button("Load a picture", _load))
			if not custom and FileAccess.file_exists(mine()): side.add_child(Kit.button("Bring back my painted picture", func(): use_file(mine())))

func _part(title: String, n: Control) -> void: side.add_child(Kit.col([Kit.label(title, 14, Kit.TEXT), n] if title else [n], 7))

static func _flow(gap := 7) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", gap)
	f.add_theme_constant_override("v_separation", gap)
	return f

func _dots(title: String, key: String, colors: Array) -> void:
	var f := _flow(7 if dot > 30 else 4)
	for i in colors.size():
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(dot, dot)
		var k := Color(colors[i])
		var on: bool = look[key] == i
		b.add_theme_stylebox_override("normal", _ring(k, on))
		b.add_theme_stylebox_override("hover", _ring(k.lightened(0.15), true))
		b.add_theme_stylebox_override("pressed", _ring(k, true))
		b.pressed.connect(func(): look[key] = i; _redo())
		f.add_child(b)
	_part(title, f)

static func _ring(k: Color, on: bool) -> StyleBoxFlat:
	var s := Kit.box(k, 6, 0, Color.WHITE if on else Color(1, 1, 1, 0.14))
	if on: s.set_border_width_all(3)
	return s

func _words(title: String, key: String, names: Array) -> void:
	var f := _flow()
	for i in names.size():
		var b := Kit.button(names[i], func(): look[key] = i; _redo())
		if look[key] == i: _mark(b)
		f.add_child(b)
	_part(title, f)

## Little portraits to choose from, each showing this person with that choice.
## only: which of them to offer, otherwise all that aren't kept for the shops.
func _pick(title: String, key: String, names: Array, whole := false, behind := false, only: Array = _free(key)) -> void:
	_cards(title, only.map(func(i): return names[i]), only.find(look[key]), func(i): return _worn({key: only[i]}), func(i): look[key] = only[i]; _redo(), 86, whole, behind)

static func _free(key: String) -> Array: return range(Look.options(key)).filter(func(i): return i not in Look.SHOP_ONLY.get(key, []))

func _worn(change: Dictionary, outfit := -1) -> Dictionary:
	var o := look.duplicate()
	o.merge(change, true)
	if outfit >= 0: Look.dress(o, outfit)
	return o

func _cards(title: String, names: Array, now: int, person: Callable, choose: Callable, w := 86, whole := false, behind := false) -> void:
	var f := _flow()
	for i in names.size():
		var b := Kit.button("", choose.bind(i))
		b.custom_minimum_size = Vector2(w, w + (18 * (1 + names[i].count("\n")) if names[i] else 0))
		if i == now: _mark(b)
		var t := Kit.icon(null, w - 8)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.position = Vector2(4, 4)
		t.size = Vector2(w - 8, w - 8)
		b.add_child(t)
		if names[i]:
			var l := Kit.label(names[i], 12, Kit.TEXT)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.position = Vector2(0, w - 4)
			l.size = Vector2(w, 18)
			l.mouse_filter = MOUSE_FILTER_IGNORE
			b.add_child(l)
			l.ready.connect(func():
				Kit.snug(l, w - 6)
				l.set_deferred("size", Vector2(w, 18)))
		f.add_child(b)
		thumbs.want(t, person.call(i), whole, behind)
	_part(title, f)

# ------------------------------------------------------------------ changes
func _become(species: int) -> void:
	if species != look.species: _set_all(Look.of(species, look.gender))

func _set_all(o: Dictionary) -> void:
	look = o
	_redo()

func _surprise() -> void: _set_all(Look.random(randi(), -1, look.gender))

func _redo(all := true) -> void:
	custom = false
	img = null
	avatar.wear(look)
	if all: _fill()

func _picture() -> Image:
	if img == null: img = SkinArt.paint(look)
	return img

func _show() -> void: avatar.set_skin(_picture().save_png_to_buffer())

func _paint() -> void:
	_picture().save_png(file())
	custom = true
	OS.shell_open(ProjectSettings.globalize_path(file()))
	note.text = "The picture opened in your image editor. Save it there and come back."

static func file() -> String: return Split.store(FILE)
static func mine() -> String: return Split.store(MINE)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and custom and note and FileAccess.file_exists(file()): use_file(file())

func _load() -> void:
	DisplayServer.file_dialog_show("Choose a character picture", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.png ; PNG pictures"]), func(ok, paths, _f): if ok and paths.size(): use_file(paths[0]))

func use_file(path: String) -> void:
	var im := Image.new()
	if im.load(path) != OK: return
	if im.get_width() != im.get_height() or im.get_width() not in [64, 128, 256]:
		note.text = "The picture must be 256 by 256. Older ones of 128 and classic skins of 64 work too."
		return
	im.convert(Image.FORMAT_RGBA8)
	if im.save_png_to_buffer().size() > 65536:
		note.text = "This picture has too much fine detail to send to other players. Use fewer different colours."
		return
	img = im
	custom = true
	var inside := SkinArt.read(im)
	if not inside.is_empty(): look = inside
	im.save_png(mine())
	_show()
	_fill()

func _done() -> void:
	c.opt.look = look
	c.opt.custom_skin = custom
	_picture().save_png(file())
	c.save_options()
	Net.act("skin", [img.save_png_to_buffer()])
	finished.emit()
	queue_free()


## Takes small portraits one after another, so a full page of choices never stops the picture.
class Thumbs extends SubViewport:
	static var done := {} ## what it shows -> picture
	var who := Avatar.new()
	var eye := Camera3D.new()
	var queue: Array = []
	var busy := []
	var wait := 0

	func _init() -> void:
		size = Vector2i(168, 168)
		own_world_3d = true
		transparent_bg = true
		msaa_3d = Viewport.MSAA_4X
		render_target_update_mode = SubViewport.UPDATE_DISABLED
		who.background = true
		add_child(who)
		eye.fov = 24
		add_child(eye)
		Creator.light(self)

	func forget() -> void: queue.clear()

	func want(to: TextureRect, o: Dictionary, whole: bool, behind: bool) -> void:
		var key := "%s%s%s" % [Look.bytes(o).hex_encode(), whole, behind]
		if done.has(key): to.texture = done[key]
		else: queue.append([to, o, whole, behind, key])

	func _process(_dt: float) -> void:
		if busy.is_empty():
			if queue.is_empty(): return
			busy = queue.pop_front()
			who.wear(busy[1])
			wait = 0
		who.animate(0.05, Avatar.STAND, 0.0)
		if who._job: return
		wait += 1
		if wait == 1:
			var tall: float = 0.95 + 0.01 * busy[1].height
			who.rotation.y = 2.6 if busy[3] else 0.5
			var hat := 0.09 if busy[1].head >= 6 else 0.0 # room above the head
			eye.position = Vector3(0, 1.15 * tall, -4.9) if busy[2] else Vector3(0, 1.58 * tall + hat, -2.1 - hat * 3.0)
			eye.look_at(Vector3(0, (0.98 if busy[2] else 1.5 + hat) * tall, 0))
			render_target_update_mode = SubViewport.UPDATE_ONCE
		elif wait == 3:
			var t := ImageTexture.create_from_image(get_texture().get_image())
			if done.size() > 200: done.clear()
			done[busy[4]] = t
			if is_instance_valid(busy[0]): busy[0].texture = t
			busy = []
