class_name SettingsPage
extends VBoxContainer
## The settings, in plain words. Every change shows at once, and "Undo changes" goes back to how it was when the page opened.

const TABS := [["graphics", "Graphics"], ["screen", "Screen"], ["play", "Controls"], ["sound", "Sound"]]
const WIDE := 620.0
static var tab := "graphics" ## the one that was open last

var c ## the client
var first := {} ## everything as it was when the page opened
var undo: Button
var top: HBoxContainer
var rate: Label
var levels: HBoxContainer
var words: Label
var body: VBoxContainer
var t := 0.0
var n := 0

func setup(client) -> SettingsPage:
	c = client
	first = c.opt.duplicate(true)
	add_theme_constant_override("separation", 14)
	custom_minimum_size.x = WIDE
	top = Kit.row([], 0)
	add_child(top)
	rate = Kit.label("", 14, Kit.DIM)
	rate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body = Kit.col([], 8)
	body.set_meta("first", true)
	var room := MarginContainer.new() # so the bar for scrolling doesn't touch what is in it
	room.add_theme_constant_override("margin_right", 12)
	room.add_child(body)
	add_child(Kit.grow(Kit.scroll(room, WIDE, 440), true)) # the page keeps its size on every tab
	undo = Kit.button("Undo changes", back)
	var foot := Kit.row([undo, Kit.space()], 8)
	var test := Kit.button("Test speed", func(): c.bench())
	test.tooltip_text = "Leaves the world and plays the same scenes on every computer, for about a minute"
	foot.add_child(test)
	foot.add_child(rate)
	foot.move_child(rate, 1)
	add_child(foot)
	build()
	return self

func _process(dt: float) -> void:
	t += dt
	n += 1
	if t >= 0.5:
		rate.text = "%d frames per second" % roundi(n / t)
		t = 0.0
		n = 0

func build() -> void:
	for ch in top.get_children():
		top.remove_child(ch)
		ch.queue_free()
	top.add_child(Kit.tabs(TABS, tab, func(to: String): tab = to; build()))
	for ch in body.get_children(): # out at once, or the page would jump for a moment
		body.remove_child(ch)
		ch.queue_free()
	match tab:
		"graphics": _graphics()
		"screen":
			_language()
			if Split.number == 0: check("Full screen", "Off puts the game in a window.", "full")
			check("Match the screen's speed", "Stops the picture from tearing and keeps the computer cooler.", "vsync")
			slide("Field of view", "Higher shows more at the sides.", "fov", 60, 100, 1, func(x): return "%d" % int(x))
			check("Walking sway", "The view moves a little with every step.", "bob")
			check("Discovery cameras", "A short camera ride when you find a place.", "cine")
			check("Show frame rate", "In the corner. 60 feels smooth, 30 is playable.", "fps")
			check("Show coordinates", "Where you are, in numbers.", "coords")
			if FileAccess.file_exists(Tuner.DRIVER): action("Older graphics mode", "Globe uses it because the normal one kept closing.", "Try the normal one", func():
				Tuner.older_driver(false)
				build()
				c.tell("Globe tries the normal graphics mode the next time it starts."))
		"play":
			slide("Mouse speed", "How far you turn when you move the mouse.", "sens", 0.2, 3.0, 0.05, percent)
			slide("Ship steering", "How far the mouse turns your ship. In space it always turns more.", "ship_sens", 0.2, 3.0, 0.05, percent)
			check("Turn mouse up and down around", "Moving the mouse up looks down.", "flip")
			slide("Controller look speed", "How far the right stick turns you.", "pad_sens", 0.3, 2.5, 0.05, percent)
			check("Turn sticks up and down around", "Pushing a stick up looks down and points your ship down.", "pad_flip")
			check("Controller vibration", "The controller shakes with hits, landings and explosions.", "rumble")
			check("List of buttons", "What the keys do while you fly or drive, and what all buttons of a controller do, in the lower corners. Hints for what you look at always show.", "pad_list")
			_looks()
		"sound":
			slide("Volume", "All sounds and music.", "vol", 0.0, 1.0, 0.05, percent)
			slide("Music", "Radios, records and instruments. Only you hear the difference.", "music", 0.0, 1.0, 0.05, percent)
			check("Music that others carry", "Off, you only hear your own instruments and radio, and those that stand somewhere.", "others")
	_marks()

func _graphics() -> void:
	levels = Kit.row([], 6)
	for q in ["auto"] + Quality.NAMES:
		var on: bool = c.opt.auto if q == "auto" else (not c.opt.auto and c.opt.quality == q)
		var b := Kit.button("Automatic" if q == "auto" else q.capitalize(), func(): set_level(q), on)
		if c.opt.auto and q == Quality.NAMES[c.opt.level]: b.add_theme_stylebox_override("normal", Kit.pad_box(Kit.CARD, Kit.ACCENT))
		levels.add_child(Kit.grow(b))
	body.add_child(levels)
	words = Kit.label("", 14, Kit.TEXT, true)
	words.custom_minimum_size = Vector2(WIDE - 12, 62)
	body.add_child(words)
	slide("View distance", "How far you see real blocks. Changes the speed the most.", "view", 4, 24, 1, func(x): return "%d blocks" % (int(x) * 32))
	slide("Picture sharpness", "Lower is softer and faster. Texts always stay sharp.", "scale", Quality.LEAST, 1.0, 0.05, percent)
	check("Shadows", "Sun shadows of land, trees, people and ships.", "shadows")
	check("Simple lighting", "Flatter light without sun shadows. Much faster on old computers.", "simple")
	check("Clouds", "Clouds in the sky.", "clouds")
	check("Rain and small things in the air", "Rain, snow, leaves, sparks and distant storms.", "motes")
	check("Bright flashes", "The land lights up with lightning. Turn off if flashing light bothers you.", "flashes")
	check("Glow around lights", "A soft shine around lamps, windows and engines.", "bloom")
	check("Low-resolution textures", "Coarser blocks. Saves a little memory.", "lowtex")

func percent(x: float) -> String: return "%d%%" % roundi(x * 100)

# ------------------------------------------------------------------ rows
func line(name_: String, hint: String, control: Control) -> void:
	var left := Kit.col([Kit.label(name_, 15), Kit.label(hint, 12, Kit.DIM)], 0)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r := Kit.row([Kit.grow(left), control], 12)
	r.custom_minimum_size.y = 40
	body.add_child(r)

func slide(name_: String, hint: String, key: String, lo: float, hi: float, by: float, fmt: Callable) -> void:
	var s := HSlider.new()
	s.min_value = lo; s.max_value = hi; s.step = by; s.value = c.opt[key]
	s.custom_minimum_size = Vector2(150, 24)
	s.focus_mode = Control.FOCUS_NONE
	s.set_meta("key", key)
	var v := Kit.sized(Kit.label(fmt.call(c.opt[key]), 14, Kit.DIM), 74)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(x): v.text = fmt.call(x); put(key, x))
	line(name_, hint, Kit.row([s, v], 8))

func check(name_: String, hint: String, key: String) -> void:
	var b := CheckButton.new()
	b.focus_mode = Control.FOCUS_NONE
	b.button_pressed = c.opt[key]
	b.toggled.connect(func(x): put(key, x))
	if key == "shadows" and c.opt.simple:
		b.disabled = true
		hint = "Off while simple lighting is on."
	line(name_, hint, b)

## Whose buttons the hints show, for controllers that say they are something else.
func _looks() -> void:
	var b := OptionButton.new()
	b.focus_mode = Control.FOCUS_NONE
	var all := ["auto"] + PadArt.FAMILIES
	for q in all: b.add_item({"auto": "Automatic", "xbox": "Xbox", "playstation": "PlayStation", "nintendo": "Nintendo"}[q])
	b.selected = maxi(0, all.find(c.opt.pad_look))
	b.item_selected.connect(func(i):
		put("pad_look", all[i])
		Controls.me.relook())
	line("Controller button pictures", "Globe looks at your controller by itself. Change it if the pictures are wrong.", b)

func _language() -> void:
	var b: OptionButton = Kit.as_is(OptionButton.new())
	b.focus_mode = Control.FOCUS_NONE
	for q in Words.ALL: b.add_item(Words.ALL[q])
	b.selected = Words.ALL.keys().find(Words.code)
	b.item_selected.connect(func(i):
		put("lang", Words.ALL.keys()[i])
		Words.use(c.opt.lang))
	line("Language", "Of all texts in the game. Players write in their own.", b)

func action(name_: String, hint: String, what: String, f: Callable) -> void: line(name_, hint, Kit.button(what, f))

# ------------------------------------------------------------------ changes
func put(key: String, x: Variant) -> void:
	if c.opt[key] == x: return
	c.change_option(key, x)
	if key == "simple": build() # shadows depend on it
	else: _marks()

func set_level(q: String) -> void:
	if q == "auto": c.change_option("auto", true)
	else: c.change_option("quality", q)
	build()

func back() -> void:
	c.restore_options(first)
	Words.use(c.opt.lang)
	build()

## Says what is chosen, and lets undo be pressed when there is something to undo.
func _marks() -> void:
	var same := true
	for k in first: same = same and (first[k] == c.opt[k] or k in ["ease", "machine", "heavy", "invert"])
	undo.disabled = same
	if tab != "graphics": return
	var q: String = Quality.NAMES[c.opt.level]
	if c.opt.auto: words.text = "Automatic chose %s for this computer and corrects it when the game runs slowly.\nThis computer: %s." % [q.capitalize(), Quality.about(Quality.machine())]
	elif c.opt.quality == "custom":
		words.text = "Your own mix, based on %s. Press a level above to drop your changes." % q.capitalize()
		for b in levels.get_children():
			b.add_theme_stylebox_override("normal", Kit.pad_box(Kit.CARD, Color(Kit.LINE, 0.55)))
	else: words.text = Quality.WORDS[q]
