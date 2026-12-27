class_name PadHints
extends Control
## The hints of the game, all in the lower right corner. On top what can be done with the thing one looks at or holds
## (aim(), from what the parts say), below it what the other buttons do: on foot from the rows of controls.json with a
## "hint", in a vehicle from FlightHud, in the air from what carries the player. On foot with a keyboard only the top
## part is there, the rest comes with a controller, in vehicles and in the air. The setting "List of buttons" turns
## the lower part off, the hints for what one looks at stay.

const LINE := 25.0
const PIC := 21.0
const HEAD := 21.0 ## the height of the name of what is aimed at
const GAP := 12.0 ## between that and the other buttons

var c ## the client
var rows: Array = [] ## [buttons, words], from the top
var near: Array = [] ## the same for what is aimed at or in the hand; without buttons it only says something
var head := "" ## its name
var _aim := ["", ""] ## the name and the text of the thing now
var _aim_as := "" ## for which device near was read
var wait := 0.0
var show := 0.0
static var known := {} ## keys -> their buttons, in the situation known_in
static var known_in := ""
var look := "" ## whose buttons were drawn last

func setup(client) -> void:
	c = client
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

## What is aimed at and what one can do: "[key:F] Get in   [key:H] Hold", three spaces between two things.
func aim(name_: String, text: String) -> void:
	var as_ := "%s %s %s" % [Controls.at, Controls.family, Controls.pad]
	if _aim[0] == name_ and _aim[1] == text and _aim_as == as_: return
	_aim = [name_, text]
	_aim_as = as_
	if name_ == "" and text.strip_edges() == "" and not wanted(): return # what was there fades away
	head = name_
	near = offers(text)
	wait = 0.0
	queue_redraw()

func aiming() -> bool: return _aim[0] != "" or _aim[1].strip_edges() != ""
func asks(key: String) -> bool: return visible and _aim[1].contains("[key:%s]" % key)

## A text of the parts as rows: "Hold [key:RMB] to eat   3 left" is [[["RMB"], "Hold to eat"], [[], "3 left"]].
static func offers(text: String) -> Array:
	var out := []
	for q in Controls.words(text).split("   ", false):
		var all := Keys.parse(q.strip_edges())
		var says := " ".join(all.filter(func(e): return e[0] == 0).map(func(e): return e[1]))
		if says != "": out.append([all.filter(func(e): return e[0] == 1).map(func(e): return e[1]), says.left(1).to_upper() + says.substr(1)])
	return out

func _may() -> bool: return Controls.at in Controls.PLAY and c.ui.name_ == "" and not c.controls.wheel.open

func wanted() -> bool:
	var game = c.part("games").view
	return _may() and (Controls.pad or c.player.veh != "" and not c.player.on_deck or flying()) and c.opt.pad_list and (game == null or game.bag() or c.player.veh != "")

## Off the ground without a vehicle: under a wing or canopy, with a jetpack, on a rope or in free fall.
func flying() -> bool: return c.player.veh == "" and (c.player.aloft != "" or c.player.falls)

func step(dt: float) -> void:
	show = move_toward(show, 1.0 if wanted() or _may() and aiming() else 0.0, dt * 8.0)
	visible = show > 0.0
	if not visible:
		near = []
		head = ""
		rows = []
		return
	modulate.a = show
	wait -= dt
	if wait > 0.0 or not (wanted() or _may() and aiming()): return
	wait = 0.15
	if not aiming() and (near.size() or head != ""):
		near = []
		head = ""
		queue_redraw()
	var now_ := [] if not wanted() else _air() if flying() else _foot() if c.player.afoot() else _vehicle()
	if now_ != rows or look != Controls.family:
		rows = now_
		look = Controls.family
		queue_redraw()

## The buttons of a key as pictures: ["pad:rt"]. [] for one that a controller doesn't have.
static func pictures(keys: String) -> Array:
	var now_ := "%s %s %s" % [Controls.at, Controls.family, Controls.pad]
	if now_ != known_in:
		known.clear()
		known_in = now_
	if not known.has(keys): known[keys] = _pictures(keys)
	return known[keys]

static func _pictures(keys: String) -> Array:
	if not Controls.pad: return Array(keys.split(" ", false))
	return Keys.parse(Controls.words("".join(Array(keys.split(" ")).map(func(k): return "[key:%s]" % k)))).filter(func(q): return q[0] == 1).map(func(q): return q[1])

func _add(out: Array, keys: String, says: String) -> void:
	var b := pictures(keys)
	if says == "" or b.is_empty(): return
	for q in b: if c.ui.hint.said.contains("[%s]" % q): return # said in the middle of the screen
	for r in near: for q in b: if q in r[0]: return # or by what is aimed at
	out.append([b, says])

func _foot() -> Array:
	var out := []
	var p = c.player
	var it: Dictionary = p.held()
	var arm: bool = Game.is_weapon(it) or it.has("arm")
	if not p.on_deck: _add(out, "LMB", "Shoot" if Arms.shoots(it) or Arms.bow(it) else "Chop or strike" if it.get("tool", "") == "axe" else "Strike" if arm else "Hit" if p.aim_ent.get("kind", "") in ["animal", "player"] else "Break")
	if p.on_deck: pass
	elif Arms.shoots(it) or Arms.bow(it): _add(out, "RMB", "Aim")
	elif it.has("block"): _add(out, "RMB", "Place")
	elif float(it.get("food", 0)) > 0: _add(out, "RMB", "Eat")
	elif it.has("vehicle"): _add(out, "RMB", "Set it down")
	if Arms.shoots(it): _add(out, "R", "Reload")
	elif arm and not Arms.bow(it) and not p.on_deck: _add(out, "R", "Lock on")
	for r in Controls.rows:
		if r.when != "foot" or not r.has("hint"): continue
		if r.key == "Q" and it.is_empty() or r.key == "X" and p.in_water or r.key in ["Q", "X", "V"] and p.on_deck: continue
		var other := false # the button answers a question now
		for q in Controls.rows: if q.when == "foot" and q.pad == r.pad and q.get("asked", false) and c.controls.asked(q.key): other = true
		if other: continue
		_add(out, r.key, {"Space": "Swim up", "Shift": "Dive"}.get(r.key, r.hint) if p.in_water else {"Space": "Up", "Shift": "Down"}.get(r.key, r.hint) if p.fly else r.hint)
	return _always(out, "Ship, quests, chat")

func _air() -> Array:
	var out := []
	var p = c.player
	match p.aloft:
		"glider":
			_add(out, "Mouse", "Down for speed, up for height")
			_add(out, "Space", "Fold the wing")
		"chute": _add(out, "W A S D", "Steer")
		"jet":
			_add(out, "Space", "Hold to climb")
			_add(out, "W A S D", "Steer")
		"hook": _add(out, "Space", "Let go")
		_:
			_add(out, "W", "Dive")
			_add(out, "Shift", "Slow down")
			_add(out, "A D", "Steer")
			var s = p.worn()
			_add(out, "Space", {"chute": "Open parachute", "glider": "Open glider", "jet": "Jetpack"}.get(Gear.kind_of(s), "") if Gear.ready(s, p.planet()) else "Flip")
	_add(out, "V", "Camera")
	return _always(out, "Ship, quests, chat")

func _vehicle() -> Array:
	var out := []
	for q in c.player.dash.keys(): _add(out, q[0], q[1])
	return _always(out, "Quests, chat, friends")

func _always(out: Array, more: String) -> Array:
	if Controls.pad: out.append([["pad:wheel"], more])
	_add(out, "M", "Map")
	_add(out, "Esc", "Menu")
	return out

func _draw() -> void:
	var f := get_theme_default_font()
	var under := rows.size() * LINE
	if near.size() or head != "":
		var hw := f.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var w := hw
		for q in near: w = maxf(w, _wide(f, q))
		var h := (HEAD if head != "" else 0.0) + near.size() * LINE
		var r := Rect2(size.x - 24.0 - w, size.y - 18.0 - under - h - (GAP if under > 0.0 else 0.0), w + 16.0, h + 8.0)
		draw_style_box(Kit.box(Color(c.ui.ground, 0.6), 5, 0, c.ui.edge), r)
		if head != "": draw_string(f, Vector2(size.x - 16.0 - hw, r.position.y + 18.0), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.WARM)
		_list(f, near, r.end.y - 4.0 - near.size() * LINE)
	_list(f, rows, size.y - 14.0 - under)

func _wide(f: Font, q: Array) -> float:
	var w := f.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var pics := 0.0
	for b in q[0]: pics += Keys.width(b, PIC) + 3.0
	return w if pics == 0.0 else w + 7.0 + maxf(pics, PIC * 1.34 + 3.0)

func _list(f: Font, list: Array, y: float) -> void:
	for q in list:
		var w := 0.0
		for b in q[0]: w += Keys.width(b, PIC) + 3.0
		var x := size.x - 16.0 - maxf(w, PIC * 1.34 + 3.0) if w > 0.0 else size.x - 9.0
		var tw := f.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var at := Vector2(x - tw - 7.0, y + 16.0)
		draw_string_outline(f, at, q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 6, Color(0, 0, 0, 0.75))
		draw_string(f, at, q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Kit.TEXT, 0.95))
		if w < PIC * 1.34 + 3.0: x += (PIC * 1.34 + 3.0 - w) / 2.0
		for b in q[0]: x += Keys.draw(self, Vector2(x, y), b, PIC) + 3.0
		y += LINE
