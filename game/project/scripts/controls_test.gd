class_name ControlsTest
extends RefCounted
## Checks the table of the controls against the game: `-- --selftest controls`. A feature that uses a new key without a
## row in data/controls.json (or controls.<part>.json) fails here, because players with a controller couldn't reach it.

const FREE := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "ENTER", "KP_ENTER", "BACKSPACE", "F3", "NONE", "QUOTELEFT"] ## for writing, and what the shoulders do

static func run(ok: Callable) -> void:
	Controls.read()
	_table(ok)
	_used(ok)
	_brands(ok)
	_texts(ok)
	_no_keys(ok)
	_split(ok)

static func _table(ok: Callable) -> void:
	var bad := []
	var seen := {}
	for r in Controls.rows:
		if r.when not in Controls.PLAY + ["menu", "film"]: bad.append("%s: when %s" % [r.key, r.when])
		if r.pad not in PadArt.BUTTONS + ["none"]: bad.append("%s: no button %s" % [r.key, r.pad])
		if r.code == 0 and r.key not in ["Mouse", "Wheel", "Quick"]: bad.append("no key " + r.key)
		if r.get("asked", false) or r.get("share", false): continue
		var used := ["key " + r.key]
		if r.pad not in ["none", "wheel"]: used.append("button " + r.pad)
		if r.has("also"): used.append("button " + r.also)
		if r.pad == "up": bad.append("%s: D-pad up opens the ring" % r.key)
		for u in used:
			var id := "%s, %s" % [r.when, u]
			if seen.has(id) and r.name != seen[id]: bad.append("%s: %s and %s" % [id, seen[id], r.name])
			seen[id] = r.name
	ok.call("every key and button does one thing in each situation", bad.is_empty(), str(bad))

static func _files(dir: String, end: String, out: Array = []) -> Array:
	for f in DirAccess.get_files_at(dir): if f.ends_with(end): out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir): _files(dir.path_join(d), end, out)
	return out

static func _used(ok: Callable) -> void:
	var known := {}
	for r in Controls.rows: known[r.key.to_upper()] = true
	var screens := RegEx.create_from_string("\"key\": *KEY_([A-Z0-9_]+)") # screens of parts are in the ring by themselves
	var spoken := RegEx.create_from_string("\\[(key|pad|kb):([^\\]%\\\\\"]+)\\]")
	var pressed := RegEx.create_from_string("\\bKEY_([A-Z0-9_]+)")
	var own := ["controls.gd", "pointer.gd", "typing.gd", "film.gd", "bench.gd", "controls_test.gd", "split.gd"]
	var bad := []
	var files := _files("res://scripts/client", ".gd")
	for f in files: for m in screens.search_all(FileAccess.get_file_as_string(f)): known[m.get_string(1)] = true
	for f in files + _files("res://data", ".json"):
		var t := FileAccess.get_file_as_string(f)
		for m in spoken.search_all(t):
			var n := m.get_string(2).get_slice("@", 0) # [key:R@ship]
			if (n not in PadArt.BUTTONS) if m.get_string(1) == "pad" else not (known.has(n.to_upper()) or n.to_upper() in FREE): bad.append("%s in %s" % [m.get_string(), f.get_file()])
		if f.get_file() in own or f.ends_with(".json"): continue
		for m in pressed.search_all(t):
			var n: String = {"ESCAPE": "ESC", "SLASH": "/", "PAGEUP": "PAGEUP"}.get(m.get_string(1), m.get_string(1))
			if not (known.has(n) or n in FREE): bad.append("KEY_%s in %s" % [m.get_string(1), f.get_file()])
	ok.call("every key the game uses is in the table", bad.is_empty() and files.size() > 40, "%d files %s" % [files.size(), str(bad)])

static func _brands(ok: Callable) -> void:
	for q in [["Xbox Series X Controller", "030000005e040000130b000000000000", {}, "xbox"], ["PS5 Controller", "030000004c050000e60c000000000000", {}, "playstation"],
		["DualSense Wireless Controller", "", {}, "playstation"], ["Nintendo Switch Pro Controller", "030000007e0500000920000000000000", {}, "nintendo"],
		["Pad", "", {"vendor_id": 0x057e}, "nintendo"], ["8BitDo Ultimate", "", {}, "xbox"], ["", "", {}, "xbox"]]:
		ok.call("a %s shows %s buttons" % ["nameless controller" if q[0] == "" else q[0], q[3]], Controls.brand(q[0], q[1], q[2]) == q[3])

static func _texts(ok: Callable) -> void:
	Controls.at = "foot"
	Controls.pad = false
	ok.call("texts keep their keys on a keyboard", Controls.words("[key:F] Talk [pad:a]") == "[key:F] Talk " and Controls.words("[kb:E] Bag") == "[key:E] Bag")
	Controls.pad = true
	Controls.family = "xbox"
	ok.call("and show buttons with a controller", Controls.words("[key:F] Talk") == "[pad:x] Talk", Controls.words("[key:F] Talk"))
	ok.call("four directions become one stick", Controls.words("[key:W][key:A][key:S][key:D] Walk") == "[pad:ls] Walk", Controls.words("[key:W][key:A][key:S][key:D] Walk"))
	Controls.family = "nintendo"
	Controls.at = "menu"
	ok.call("Nintendo's players confirm with the right button", Controls.words("[key:LMB] Choose") == "[pad:b] Choose" and PadArt.title("b", "nintendo") == "A")
	Controls.at = "foot"
	ok.call("but jump with the lowest", Controls.words("[key:Space]") == "[pad:a]")
	ok.call("the chat gets words", Controls.plain("[key:F] Talk") == "Y Talk", Controls.plain("[key:F] Talk"))
	Controls.pad = false
	Controls.family = "xbox"

## Whoever plays with a controller never reads about a key, the mouse or a click.
static func _no_keys(ok: Callable) -> void:
	Controls.pad = true
	Controls.at = "ship"
	ok.call("a key drawn by itself becomes its button", is_equal_approx(Keys.width("W", 20.0), PadArt.width("rt", 20.0)), str(Keys.width("W", 20.0)))
	ok.call("and nothing when no button does it", Keys.width("F11", 20.0) == 0.0)
	ok.call("the list in a vehicle knows sticks and buttons", PadHints.pictures("W S") != [] and PadHints.pictures("W S").all(func(b): return b.begins_with("pad:")), str(PadHints.pictures("W S")))
	Controls.at = "foot"
	ok.call("hints in the corner: buttons and words", str(PadHints.offers("[key:RMB] Hold to eat   3 left")) == str([[["pad:lt"], "Hold to eat"], [[], "3 left"]]), str(PadHints.offers("[key:RMB] Hold to eat   3 left")))
	ok.call("also when the button stands inside the words", str(PadHints.offers("Hold [key:F] to open")) == str([[["pad:x"], "Hold to open"]]), str(PadHints.offers("Hold [key:F] to open")))
	var both := [[["pad:start"], "Menu"], [["pad:back"], "Map"], [["pad:rt"], "Hit"], [["pad:l3"], "Run"], [["pad:x"], "Open"]]
	ok.call("the left hand's buttons stand on the left", PadHints.column(both, 0).map(func(q): return q[1]) == ["Run", "Map"], str(PadHints.column(both, 0)))
	ok.call("and the right hand's on the right", PadHints.column(both, 1).map(func(q): return q[1]) == ["Hit", "Open", "Menu"], str(PadHints.column(both, 1)))
	ok.call("every button of a controller has its place", PadArt.BUTTONS.all(func(b): return "pad:" + b in PadHints.LEFT or "pad:" + b in PadHints.RIGHT))
	ok.call("two things on one button are one row", PadHints.merged([[["pad:wheel"], "Hold"], [["pad:wheel"], "Pack up"], [[], "3 left"]]) == [[["pad:wheel"], "Hold, pack up"], [[], "3 left"]])
	ok.call("keys too: F is on the left, the mouse, J and the arrows on the right", PadHints.side("F") == 0 and PadHints.side("Shift") == 0 and ["LMB", "J", "M", "Up"].all(func(k): return PadHints.side(k) == 1))
	var long: Array = Data.blocks.filter(func(b): return str(b.get("hint", "")).length() > 24).map(func(b): return b.hint)
	ok.call("what a block says when one looks at it is short", long.is_empty(), str(long))
	ok.call("what a controller can't do isn't offered", Controls.words("[key:F] Talk   [key:F11] Whole screen") == "[pad:x] Talk", Controls.words("[key:F] Talk   [key:F11] Whole screen"))
	Controls.at = "menu"
	ok.call("a thing in the inventory tells the button for the hand", Controls.words("[key:RMB] throws it.", "foot") == "[pad:lt] throws it." and Controls.words("Press [key:RMB@foot].") == "Press [pad:lt].")
	ok.call("words for the controller", Controls.words("<<Drag to turn||[pad:rs] Turn>>") == "[pad:rs] Turn")
	Controls.at = "ship"
	var steps: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/tutorial.json")).steps
	ok.call("the first steps say how to walk, also in a ship", Controls.words(steps[0].text).begins_with("Climb out. [pad:ls] to walk, [pad:a] to jump"), Controls.words(steps[0].text))
	Controls.at = "menu"
	ok.call("and how to open the inventory while it is open", Controls.words(steps[2].text).begins_with("Open your inventory with [pad:y]."), Controls.words(steps[2].text))
	Controls.pad = false
	ok.call("and others for the keyboard", Controls.words("<<Drag to turn||[pad:rs] Turn>> [key:RMB@foot]") == "Drag to turn [key:RMB]")
	Controls.at = "foot"
	var hand := RegEx.create_from_string("(?i)\\b((left|right|middle)[ -]?click\\w*|(left|right) (mouse )?button|mouse button|mouse wheel|scroll wheel|(then|to|and|or|you) (click|scroll)|wasd|space ?bar|(press|hold|tap|hit) (the )?(esc|escape|enter|shift|ctrl|tab|space|[b-z])( key)?(?![\\w'\\]]))")
	var text := RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"")
	var flat := RegEx.create_from_string("Kit\\.(label|head|button)\\(\"[^\"]*\\[(key|pad|kb):")
	var bad := []
	var n := 0
	for f in _files("res://scripts", ".gd") + _files("res://data", ".json"):
		if f.ends_with("test.gd") or f.contains("/bots/") or f.get_file() in ["film.gd", "bench.gd", "controls.gd", "split.gd"]: continue # in split.gd somebody chooses the keyboard
		for line in FileAccess.get_file_as_string(f).split("\n"):
			if line.strip_edges().begins_with("#"): continue
			if flat.search(line): bad.append("%s: Kit.keys draws keys, not Kit.label: %s" % [f.get_file(), line.strip_edges().left(90)])
			for m in text.search_all(line):
				n += 1
				var t := Controls._sub(m.get_string(1), "<<.*?>>", func(_m): return "")
				var hit := hand.search(t) if t.contains(" ") else null
				if hit: bad.append("%s: \"%s\" in %s" % [f.get_file(), hit.get_string(), t.left(110)])
	ok.call("no text speaks of keys, clicks or the mouse in words", bad.is_empty() and n > 5000, "%d texts %s" % [n, "\n".join(bad)])

static func _split(ok: Callable) -> void:
	var wide := Rect2i(1920, 0, 2561, 1440)
	var l := Split.half(wide, 1)
	var r := Split.half(wide, 2)
	ok.call("the halves fill the screen without a gap", l.position == wide.position and l.end.x == r.position.x and r.end == wide.end and l.size.y == 1440)
	ok.call("on an upright screen they are above each other", Split.half(Rect2i(0, 0, 1080, 1920), 2) == Rect2i(0, 960, 1080, 960))
	ok.call("the other half finds the controller that was pressed at that moment", Split.match_press({0: 1000.0, 1: 5020.0, 2: 4700.0}, {}, 5000.0, "") == 1)
	ok.call("and none when nothing was pressed then", Split.match_press({0: 1000.0}, {}, 5000.0, "") == -1)
	ok.call("a controller of another kind is never it", Split.match_press({0: 5000.0, 1: 5100.0}, {0: "xbox", 1: "ps"}, 5000.0, "ps") == 1)
