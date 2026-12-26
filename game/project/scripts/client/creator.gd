class_name Creator
extends Control
## Character editor: quick choices here, or paint the picture in any image editor.

signal finished
var c
var look := {}
var custom := false
var img: Image
var avatar: Avatar
var spin := 0.4
var swatches: VBoxContainer
var note: Label
const FILE := "user://character.png"

func setup(client, done_text: String) -> void:
	c = client
	set_anchors_preset(PRESET_FULL_RECT)
	look = c.opt.get("look", SkinArt.DEFAULT).duplicate()
	custom = c.opt.get("custom_skin", false)
	img = c.skin_image()
	var vp := SubViewportContainer.new()
	vp.stretch = true
	vp.custom_minimum_size = Vector2(380, 520)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	vp.add_child(sv)
	avatar = Avatar.new()
	sv.add_child(avatar)
	var cam := Camera3D.new()
	cam.fov = 32
	cam.transform = Transform3D(Basis(), Vector3(0, 1.25, -4.1)).looking_at(Vector3(0, 0.93, 0))
	sv.add_child(cam)
	for q in [[Vector3(0.45, -0.5, 0.9), 1.4, Color(1, 0.96, 0.9)], [Vector3(-0.9, -0.1, 0.4), 0.5, Color(0.6, 0.8, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.transform.basis = Basis.looking_at(q[0], Vector3.UP)
		l.light_energy = q[1]
		l.light_color = q[2]
		sv.add_child(l)
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	en.ambient_light_color = Color(0.5, 0.56, 0.68)
	en.ambient_light_energy = 0.8
	we.environment = en
	sv.add_child(we)
	vp.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask: spin -= e.relative.x * 0.012)
	swatches = Kit.col([], 9)
	note = Kit.label("", 13, Kit.DIM, true)
	note.custom_minimum_size.x = 460
	var tools := Kit.row([Kit.button("Surprise me", func(): look = SkinArt.random_look(randi()); custom = false; _redo()), Kit.button("Paint it yourself", _paint), Kit.button("Load a picture", _load)])
	var p := Kit.panel(24)
	p.add_child(Kit.row([vp, Kit.col([Kit.label("Your character", 26), Kit.label("Helmets, suits and hats are items you find or craft later.", 14, Kit.DIM), swatches, tools, note, Kit.space(), Kit.row([Kit.space(), Kit.button(done_text, _done, true)])], 14)], 26))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.add_child(p)
	add_child(cc)
	_rows()
	_show()

func _process(dt: float) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): spin += dt * 0.25
	avatar.rotation.y = spin
	avatar.animate(dt, 0, 0)

func _rows() -> void:
	Kit.clear(swatches)
	for q in [["Skin", "tone", SkinArt.TONES], ["Hair", "hair", SkinArt.HAIRS], ["Eyes", "eyes", SkinArt.CLOTH], ["Top", "top", SkinArt.CLOTH], ["Second", "top2", SkinArt.CLOTH], ["Trousers", "pants", SkinArt.CLOTH], ["Shoes", "shoes", SkinArt.CLOTH]]:
		var r := Kit.row([Kit.sized(Kit.label(q[0], 14, Kit.DIM), 74)], 6)
		for i in q[2].size():
			var b := Button.new()
			b.focus_mode = FOCUS_NONE
			b.custom_minimum_size = Vector2(30, 30)
			var on: bool = look[q[1]] == i and not custom
			b.add_theme_stylebox_override("normal", Kit.box(Color(q[2][i]), 15, 0, Color.WHITE if on else Color(1, 1, 1, 0.15)))
			b.add_theme_stylebox_override("hover", Kit.box(Color(q[2][i]).lightened(0.15), 15, 0, Color.WHITE))
			b.pressed.connect(func(): look[q[1]] = i; custom = false; _redo())
			r.add_child(b)
		swatches.add_child(r)
	for q in [["Hair style", "hair_style", SkinArt.HAIR_STYLES], ["Outfit", "top_style", SkinArt.TOPS], ["Extra", "extra", SkinArt.EXTRAS]]:
		var r := Kit.row([Kit.sized(Kit.label(q[0], 14, Kit.DIM), 74)], 6)
		for i in q[2].size():
			var b := Kit.button(q[2][i], func(): look[q[1]] = i; custom = false; _redo(), look[q[1]] == i and not custom)
			b.add_theme_font_size_override("font_size", 14)
			r.add_child(b)
		swatches.add_child(r)

func _redo() -> void:
	img = SkinArt.paint(look)
	_rows()
	_show()

func _show() -> void:
	avatar.set_skin(img.save_png_to_buffer())

func _paint() -> void:
	img.save_png(FILE)
	custom = true
	OS.shell_open(ProjectSettings.globalize_path(FILE))
	note.text = "The picture opened in your image editor. Top left is colour, top right is height (white sticks out), bottom left is shine: red for metal, green for gloss, blue for glow. Save it and come back here."

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and custom and note and FileAccess.file_exists(FILE): use_file(FILE)

func _load() -> void:
	DisplayServer.file_dialog_show("Choose a character picture", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.png ; PNG pictures"]), func(ok, paths, _f): if ok and paths.size(): use_file(paths[0]))

func use_file(path: String) -> void:
	var im := Image.new()
	if im.load(path) != OK: return
	im.convert(Image.FORMAT_RGBA8)
	if im.get_width() == 64 and im.get_height() == 64: # a classic skin: add neutral height and shine
		var big := SkinArt.paint(look)
		big.fill_rect(Rect2i(64, 0, 64, 64), Color(0.5, 0.5, 0.5))
		big.fill_rect(Rect2i(0, 64, 64, 64), Color(0, 0.15, 0))
		big.blit_rect(im, Rect2i(0, 0, 64, 64), Vector2i.ZERO)
		im = big
	if im.get_width() != 128 or im.get_height() != 128:
		note.text = "The picture must be 128 by 128, or a classic 64 by 64 skin."
		return
	img = im
	custom = true
	_rows()
	_show()

func _done() -> void:
	c.opt.look = look
	c.opt.custom_skin = custom
	img.save_png(FILE)
	c.save_options()
	Net.act("skin", [img.save_png_to_buffer()])
	finished.emit()
	queue_free()
