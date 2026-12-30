class_name PadHints
extends Control
## The hints of the game, in the two lower corners: what the left hand does stands on the left, what the right hand does
## on the right, by where the button sits on the controller or the key on the keyboard (side()). On top what can be done
## with the thing one looks at or holds (aim(), from what the parts say), below it, quieter, what the other buttons do:
## on foot from the rows of controls.json with a "hint", in a vehicle from FlightHud, in the air from what carries the
## player. On foot with a keyboard only the top part is there, the rest comes with a controller, in vehicles and in the
## air. The setting "List of buttons" turns the lower part off, the hints for what one looks at stay.

const LINE := 24.0
const PIC := 20.0
const HEAD := 20.0 ## the height of the name of what is aimed at
const GAP := 8.0 ## between that and the other buttons
const EDGE := 18.0 ## from the edges of the screen
const WORDS := 9.0 ## between a button and its words
const HOT := 260.0 ## half of the item bar in the middle
const LEFT := ["pad:lt", "pad:lb", "pad:ls", "pad:ls_up", "pad:ls_down", "pad:ls_left", "pad:ls_right", "pad:l3", "pad:up", "pad:left", "pad:right", "pad:sides", "pad:down", "pad:wheel", "pad:back",
	"W", "S", "A", "D", "Q", "E", "Shift", "Ctrl", "C", "X", "R", "F", "G", "T", "V", "B", "Z", "1", "2", "3", "4", "5", "Tab", "Esc"] ## from the top
const RIGHT := ["pad:rt", "pad:rb", "pad:y", "pad:x", "pad:b", "pad:a", "pad:rs", "pad:rs_up", "pad:rs_down", "pad:rs_left", "pad:rs_right", "pad:r3", "pad:start",
	"Mouse", "LMB", "RMB", "MMB", "Wheel", "WheelUp", "WheelDown", "Space"] ## Space is in the middle, there is more room on this side; the other keys come after them
const HALVES := {"Speed": ["Faster", "Slower"], "Up, down": ["Up", "Down"]} ## words for two buttons that sit on different sides or say more alone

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
var areas: Array[Rect2] = [] ## what the hints cover now, for others who draw near the edge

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
	near = merged(offers(text))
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

## Two things on the same button, as with the quick menu, are one row: "Hold, pack up".
static func merged(list: Array) -> Array:
	var out := []
	for q in list:
		var same := out.filter(func(o): return o[0] == q[0] and q[0].size())
		if same.is_empty(): out.append(q)
		else: same[0][1] += ", " + q[1].left(1).to_lower() + q[1].substr(1)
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
		areas = []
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
	var out := Keys.parse(Controls.words("".join(Array(keys.split(" ")).map(func(k): return "[key:%s]" % k)))).filter(func(q): return q[0] == 1).map(func(q): return q[1])
	return ["pad:sides"] if out == ["pad:left", "pad:right"] else out # one picture for both

func _add(out: Array, keys: String, says: String) -> void:
	var b := pictures(keys)
	if says == "" or b.is_empty(): return
	if b.size() == 2 and side(b[0]) != side(b[1]) and HALVES.has(says): # one for each hand
		for i in 2: _add(out, keys.split(" ")[i], HALVES[says][i])
		return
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
	return _always(out)

func _air() -> Array:
	var out := []
	var p = c.player
	match p.aloft:
		"glider":
			_add(out, "Mouse", "Dive or climb")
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
	return _always(out)

func _vehicle() -> Array:
	var out := []
	for q in c.player.dash.keys(): _add(out, q[0], q[1])
	return _always(out)

func _always(out: Array) -> Array:
	var game: bool = c.part("games").view != null
	if not game: _add(out, "M", "Map")
	if Controls.pad: # Esc needs no explaining
		if not game and not near.any(func(q): return "pad:wheel" in q[0]): out.append([["pad:wheel"], "Quick menu"])
		_add(out, "Esc", "Menu")
	return out

## 0: the left hand has this button or key, 1: the right one.
static func side(b: String) -> int: return 0 if b in LEFT else 1

## The rows of one side, from the top. Always in the order of the buttons, so that none jumps when another one comes.
static func column(list: Array, which: int) -> Array:
	var order: Array = LEFT if which == 0 else RIGHT
	var out := []
	for q in list: if q[0].size() and side(q[0][0]) == which: out.append(q)
	var place := func(q) -> int: return order.find(q[0][0]) if q[0][0] in order else 99
	for i in range(1, out.size()): # few rows, and those of the same button stay as they came
		var k := i
		while k > 0 and place.call(out[k]) < place.call(out[k - 1]):
			var q = out[k]
			out[k] = out[k - 1]
			out[k - 1] = q
			k -= 1
	return out

## How high the hints stand on a side, from the lower edge of the screen.
func height(which: int) -> float:
	return areas.reduce(func(h, r): return maxf(h, size.y - r.position.y) if int(r.get_center().x > size.x / 2) == which else h, 0.0)

func _draw() -> void:
	areas = []
	var f := get_theme_default_font()
	var sides := [column(near, 0), column(near, 1)]
	var loose := near.filter(func(q): return q[0].is_empty()) # says something without a button
	var first: int = 1 if near.size() == loose.size() else side(near.filter(func(q): return q[0].size())[0][0][0])
	for which in 2:
		var top: Array = sides[which] + (loose if which == first else [])
		var name_ := head if which == first else ""
		var low := column(rows, which)
		if top.is_empty() and name_ == "" and low.is_empty(): continue
		# the pictures stand in a column of their own, as wide as the widest
		var pic := PIC
		for q in top + low: pic = maxf(pic, _pics(q))
		var words := 0.0
		for q in top + low: words = maxf(words, _w(f, q[1]) - (pic + WORDS if q[0].is_empty() else 0.0))
		var w := maxf(pic + WORDS + words, _w(f, name_))
		var h := (HEAD if name_ != "" else 0.0) + (top.size() + low.size()) * LINE + (GAP if low.size() and (top.size() or name_ != "") else 0.0)
		var y := size.y - EDGE - h
		if c.ui.hot.visible and EDGE + w > size.x / 2 - HOT - 60.0: y -= 116.0 # a narrow window: above the item bar and the hearts
		var r := Rect2(EDGE if which == 0 else size.x - EDGE - w, y, w, h)
		areas.append(r)
		_shade(r, which)
		if name_ != "":
			_text(f, Vector2(r.position.x if which == 0 else r.end.x - _w(f, name_), y + 13.0), name_, Kit.WARM)
			y += HEAD
		y = _list(f, top, r, y, pic, which, 1.0)
		if low.size(): _list(f, low, r, y + (GAP if top.size() or name_ != "" else 0.0), pic, which, 0.86)

func _w(f: Font, t: String) -> float: return f.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
func _pics(q: Array) -> float: return q[0].reduce(func(w, b): return w + Keys.width(b, PIC) + 3.0, 0.0) - 3.0 if q[0].size() else 0.0

func _text(f: Font, at: Vector2, t: String, col: Color) -> void:
	draw_string_outline(f, at, Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.02, 0.04, 0.1, 0.6 * col.a))
	draw_string(f, at, Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, col)

## A shadow at the edge of the screen instead of a box: the words read well over snow and nothing is framed. Even under
## the words, then it fades to the middle and to the top.
func _shade(r: Rect2, which: int) -> void:
	var dark := Color(c.ui.ground, 0.5)
	var none := Color(dark, 0.0)
	var xs := [0.0, r.end.x, r.end.x + 70.0] if which == 0 else [size.x, r.position.x, r.position.x - 70.0]
	var ys := [r.position.y - 34.0, r.position.y - 2.0, minf(size.y, r.end.y + EDGE)]
	for i in 2: for k in 2:
		var ink := func(a: int, b: int) -> Color: return dark if a < 2 and b > 0 else none
		var at := func(a: int, b: int) -> Vector2: return Vector2(xs[a], ys[b])
		# the corner is cut from the inside out, so that it fades evenly
		draw_polygon([at.call(i, k + 1), at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1)], [ink.call(i, k + 1), ink.call(i, k), ink.call(i + 1, k), ink.call(i + 1, k + 1)])

func _list(f: Font, list: Array, r: Rect2, y: float, pic: float, which: int, alpha: float) -> float:
	for q in list:
		var w := _pics(q)
		var x := r.position.x + (pic - w) / 2.0 if which == 0 else r.end.x - (pic + w) / 2.0
		for b in q[0]: x += Keys.draw(self, Vector2(x, y), b, PIC, alpha) + 3.0
		var tw := _w(f, q[1])
		var off := pic + WORDS if q[0].size() else 0.0
		_text(f, Vector2(r.position.x + off if which == 0 else r.end.x - off - tw, y + 15.0), q[1], Color(Kit.TEXT, alpha))
		y += LINE
	return y
