class_name PadHints
extends Control
## What the buttons of the controller do right now, in the lower right corner. On foot from the rows of controls.json
## with a "hint" and from what is in the hand, in a vehicle from FlightHud. Only there while a controller is used, and
## only what no other text on the screen says already. The setting "List of buttons" turns it off.

const LINE := 25.0
const PIC := 21.0

var c ## the client
var rows: Array = [] ## [buttons, words], from the top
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

func wanted() -> bool:
	var game = c.part("games").view
	return Controls.pad and c.opt.pad_list and Controls.at in Controls.PLAY and c.ui.name_ == "" and not c.controls.wheel.open and (game == null or game.bag() or c.player.veh != "")

func step(dt: float) -> void:
	show = move_toward(show, 1.0 if wanted() else 0.0, dt * 6.0)
	visible = show > 0.0
	if not visible: return
	modulate.a = show
	wait -= dt
	if wait > 0.0 or not wanted(): return
	wait = 0.15
	var now_ := _foot() if c.player.afoot() else _vehicle()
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

func _vehicle() -> Array:
	var out := []
	for q in c.player.dash.keys(): _add(out, q[0], q[1])
	return _always(out, "Quests, chat, friends")

func _always(out: Array, more: String) -> Array:
	out.append([["pad:wheel"], more])
	_add(out, "M", "Map")
	_add(out, "Esc", "Menu")
	return out

func _draw() -> void:
	var f := get_theme_default_font()
	var y := size.y - 14.0 - rows.size() * LINE
	for q in rows:
		var w := 0.0
		for b in q[0]: w += Keys.width(b, PIC) + 3.0
		var x := size.x - 16.0 - maxf(w, PIC * 1.34 + 3.0)
		var tw := f.get_string_size(q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var at := Vector2(x - tw - 7.0, y + 16.0)
		draw_string_outline(f, at, q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.6))
		draw_string(f, at, q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Kit.TEXT, 0.95))
		if w < PIC * 1.34 + 3.0: x += (PIC * 1.34 + 3.0 - w) / 2.0
		for b in q[0]: x += Keys.draw(self, Vector2(x, y), b, PIC) + 3.0
		y += LINE
