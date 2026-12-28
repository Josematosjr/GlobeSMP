class_name ChatLine
extends PanelContainer
## Makes a field work like a terminal: Up and Down bring back what was sent before, Tab completes commands. While a command
## is written, what fits stands in a small list above the field. `ChatLine.on(field, c, "chat")`; the words: command_words.gd.

const KEEP := 100 ## lines remembered
const ROWS := 7 ## of the list at a time

static var sent := {} ## name of the field -> what was sent from it, the oldest first. Stays until the game is closed.

var c
var e: LineEdit
var id := ""
var at := 0 ## which line is shown, the number of lines: the one being written
var draft := "" ## the line being written, while an older one is shown
var turn := {} ## Tab goes through these: {"from", "list", "i", "tail"}
var made := "" ## the text and caret Tab left behind. Anything else means somebody wrote on.
var seen := "?" ## what the list was drawn for
var found := {} ## what fits now, see CommandWords.next

static func on(field: LineEdit, client, id_: String) -> ChatLine:
	var l := ChatLine.new()
	l.e = field
	l.c = client
	l.id = id_
	field.add_child(l)
	field.set_meta("line", l)
	return l

func _ready() -> void:
	at = lines().size()
	visible = false
	top_level = true
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Kit.box(Color(Kit.BG, 1.0), 6, 8, Color(Kit.LINE, 0.6)))
	e.gui_input.connect(_key)

func lines() -> Array: return sent.get_or_add(id, [])

## Call it with everything that is sent.
func add(t: String) -> void:
	t = t.strip_edges()
	if t != "" and (lines().is_empty() or lines()[-1] != t): lines().append(t)
	if lines().size() > KEEP: lines().pop_front()
	at = lines().size()
	draft = ""

func _key(ev: InputEvent) -> void:
	if not ev is InputEventKey or not ev.pressed: return
	match ev.keycode if ev.keycode else ev.physical_keycode:
		KEY_UP: step(-1)
		KEY_DOWN: step(1)
		KEY_TAB: complete(-1 if ev.shift_pressed else 1)
		_: return
	e.accept_event() # also when there is nothing to do: neither key may leave the field

## An older (-1) or newer (1) line. After the newest comes what was being written.
func step(by: int) -> void:
	var to := clampi(at + by, 0, lines().size())
	if to == at: return
	if at == lines().size(): draft = e.text
	at = to
	put(draft if at == lines().size() else lines()[at])

func put(t: String, caret := -1) -> void:
	e.text = t
	e.caret_column = caret if caret >= 0 else t.length()

func _now() -> String: return "%d %s" % [e.caret_column, e.text]

func words() -> Dictionary: return CommandWords.next(e.text.left(e.caret_column), id == "console", c.role == "admin", names())

func names() -> Array:
	var out := []
	for q in c.ents.people.values(): if q.has("card"): out.append(q.card.name)
	out.sort_custom(func(a, b): return a.naturalnocasecmp_to(b) < 0)
	return out + [c.my_name]

## As far as it is clear what is meant. Pressed again, it goes through everything that fits.
func complete(by := 1) -> void:
	if turn and made == _now():
		turn.i = posmod(turn.i + by, turn.list.size())
		_write(turn.list[turn.i])
		return
	turn = {}
	var w := words()
	if w.list.is_empty(): return
	turn = {"from": w.from, "list": w.list, "i": -1, "tail": e.text.substr(e.caret_column)}
	if w.list.size() == 1:
		_write(w.list[0] + ("" if turn.tail.begins_with(" ") else " "))
		turn = {}
		return
	var s := CommandWords.shared(w.list)
	if s.length() > w.word.length():
		_write(s)
		turn = {}
		return
	turn.i = 0 if by > 0 else w.list.size() - 1
	if w.list[turn.i] == w.word: turn.i = posmod(turn.i + by, w.list.size())
	_write(w.list[turn.i])

func _write(word: String) -> void:
	var t: String = e.text.left(turn.from) + word
	put(t + turn.tail, t.length())
	made = _now()

func _process(_dt: float) -> void:
	if turn and made != _now(): turn = {}
	var now := _now()
	if now != seen:
		seen = now
		found = {"list": turn.list, "cmd": found.get("cmd", ""), "i": turn.i} if turn else words()
		_draw_list()
	if not visible: return
	var letters: Typing = c.controls.pointer.typing # with a controller the letters stand where the list would be
	var over: Control = letters.get_child(0) if letters and letters.visible else e
	var r := over.get_global_rect()
	size = get_combined_minimum_size()
	global_position = Vector2(r.position.x, r.position.y - size.y - 6)

func _draw_list() -> void:
	for n in get_children(): n.free()
	var l: Array = found.list
	var commands: bool = not e.text.left(e.caret_column).strip_edges(true, false).contains(" ")
	var help: Array = Commands.HELP.get(found.cmd, [])
	var plain: bool = commands and not turn and e.text.strip_edges() == ""
	visible = not plain and (l.size() > 0 or help.size() > 0 and (commands or help[0] != ""))
	if not visible: return
	var v := Kit.col([], 3)
	var i: int = found.get("i", -1)
	var first := clampi(i - ROWS / 2, 0, maxi(0, l.size() - ROWS))
	if not (commands and l.size() == 1): # one command: its line of help says it all
		for q in range(first, mini(first + ROWS, l.size())):
			var row := Kit.row([Kit.label(("/" if commands else "") + l[q], 14, Kit.ACCENT if q == i else Kit.TEXT)], 12)
			if commands: row.add_child(Kit.label(Commands.HELP[l[q]][1], 13, Kit.DIM))
			v.add_child(row)
		if l.size() > ROWS: v.add_child(Kit.label("%d of %d" % [i + 1, l.size()] if i >= 0 else "and %d more" % (l.size() - ROWS), 12, Kit.DIM))
	elif help.is_empty(): help = Commands.HELP[l[0]]
	if help and not (commands and l.size() > 1) and (commands or help[0] != ""):
		v.add_child(Kit.label(("/%s %s" % [found.cmd if found.cmd else l[0], help[0]]).strip_edges(), 13, Kit.WARM))
		if commands: v.add_child(Kit.label(help[1], 13, Kit.DIM))
	add_child(v)
