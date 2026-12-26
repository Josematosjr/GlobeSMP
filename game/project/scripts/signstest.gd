extends "res://scripts/hometest.gd"
## Signs: tools/test_signs.sh. Ann writes and owns land, Ben reads, writes on open land and must not on Ann's. Then the server
## dies without warning.

var words := {} ## key -> [key, lines, dyes, glows]
var cells := []
var edit := [] ## the last sign_edit
var shut := []
var said := []
func _ready() -> void:
	Net.message.connect(func(k, d):
		if k == "signs":
			if d[0].size(): cells = d[0]
			for q in d[1]:
				if q.size() > 1: words[q[0]] = q
				else: words.erase(q[0])
		if k == "sign_edit": edit = d
		if k == "sign_shut": shut.append(d)
		if k == "chat": said.append(d[1]))
	await super()

func k(x: int, y := 0, z := 0) -> String: return Signs.key(0, at.x + x, at.y + y, at.z + z)
func opens(x: int, y := 0, z := 0) -> bool:
	edit = []
	use(x, y, z)
	return await wait(func(): return edit.size() > 0 and edit[0] == k(x, y, z), 1.5)
func write(l: Array) -> void: Net.act("sign_write", [l])
func reads(x: int, side: int, l: Array, y := 0, z := 0, sec := 3.0) -> bool: return await wait(func(): return words.has(k(x, y, z)) and words[k(x, y, z)][1][side] == l, sec)
func set_up(x: int, turn := 0, flip := 0, y := 0, z := 0) -> bool:
	edit = []
	await put("oak_sign", x, y, z, turn, flip)
	return await wait(func(): return edit.size() > 0, 3)

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 6, at.y - 1, at.z - 6, at.x + 6, at.y - 1, at.z + 6])
	await go(0, 0, 3)
	await take("oak_sign", 12)
	ok("whoever puts up a sign writes on it at once", await set_up(0) and edit[1] == 0 and edit[3] == ["", "", "", ""], str(edit))
	var n := count("oak_sign")
	write(["Hello", "  world\u202e ", "x".repeat(300), 5])
	ok("the words arrive, cleaned", await reads(0, 0, ["Hello", "world", "x".repeat(20), ""]), str(words))
	write(["Again without asking"])
	await rest(0.5)
	ok("one opening, one change", words[k(0)][1][0][0] == "Hello", str(words))
	await go(0, 0, -3)
	ok("the back is a page of its own", await opens(0) and edit[1] == 1 and edit[3] == ["", "", "", ""], str(edit))
	write(["Behind"])
	ok("both sides stay", await reads(0, 1, ["Behind", "", "", ""]) and words[k(0)][1][0][0] == "Hello", str(words))
	await go(0, 0, 3)
	await take("red_dye", 3)
	Net.act("sign_dye", [at.x, at.y, at.z])
	ok("a dye colours one side", await wait(func(): return words.has(k(0)) and words[k(0)][2] == ["red", ""], 3) and await wait(func(): return count("red_dye") == 2, 2), str(words))
	Net.act("sign_dye", [at.x, at.y, at.z])
	await rest(0.4)
	ok("the same dye again costs nothing", count("red_dye") == 2)
	await take("lumite", 1)
	Net.act("sign_dye", [at.x, at.y, at.z])
	ok("lumite makes it glow", await wait(func(): return words[k(0)][3] == [true, false] and count("lumite") == 0, 3), str(words))
	# halfway between two turns, and on a wall
	ok("a sign stands at an angle", await set_up(2, 1, 2) and see(2, 0, 0) == "oak_sign~on~1", see(2, 0, 0))
	write(["Slanted"])
	cmd("setblock %d %d %d stone" % [at.x - 2, at.y, at.z])
	await rest(0.4)
	ok("and hangs on a wall", await set_up(-2, 0, 1, 0, 1) and see(-2, 0, 1) == "oak_sign~flip", see(-2, 0, 1))
	write(["Wall"])
	ok("with words", await reads(-2, 0, ["Wall", "", "", ""], 0, 1))
	n = count("oak_sign")
	await smash(-2, 0, 0)
	ok("without its wall it comes down, words and all", await wait(func(): return see(-2, 0, 1) == "air" and not words.has(k(-2, 0, 1)), 4), "%s %s" % [see(-2, 0, 1), words.keys()])
	Net.act("home_place", [at.x + 3, at.y + 3, at.z, 0, 0])
	await rest(0.4)
	ok("none in the air", see(3, 3, 0) == "air", see(3, 3, 0))
	# two at one sign
	await go(1, 0, 3)
	ok("she opens it again", await opens(0) and edit[3][0] == "Hello", str(edit))
	cmd("say she writes")
	ok("Ben asked to write there too", await wait(func(): return words.has(k(4)) and words[k(4)][1][0][0] == "wait", 40), str(words.keys()))
	write(["Hello", "Ben"])
	ok("Ben changes it after her", await reads(0, 0, ["Hi Ann", "", "", ""], 0, 0, 20), str(words.get(k(0))))
	# her own land
	Net.act("nation", ["plot"])
	ok("the land becomes hers", await wait(func(): return chat.any(func(t): return "is yours" in str(t)), 5), str(chat.slice(-3)))
	cmd("say land")
	ok("Ben tries his hand", await wait(func(): return said.any(func(t): return "he tried" in t), 40))
	ok("nothing of Ben's stays on her land", words[k(0)][1][0][0] == "Hi Ann", str(words[k(0)]))
	ok("she still writes there", await opens(0))
	write(["Ann's land", "keep out"])
	ok("and it is kept", await reads(0, 0, ["Ann's land", "keep out", "", ""]))
	await rest(2.5) # the save

func one_ben() -> void:
	await go(3, 0, 3)
	ok("Ben reads what Ann wrote", await reads(0, 0, ["Hello", "world", "x".repeat(20), ""], 0, 0, 40), str(words))
	await take("oak_sign", 6)
	await wait(func(): return said.any(func(t): return "she writes" in t), 40)
	ok("not while Ann writes", not await opens(0) and said.any(func(t): return "writing on this sign" in t), str(said))
	write(["sneaky"])
	Net.act("sign_write", [null])
	Net.act("sign_dye", ["a", {}, null])
	Net.act("sign_dye", [at.x + 900, at.y, at.z])
	await set_up(4)
	write(["wait"])
	ok("then it is his turn", await reads(0, 0, ["Hello", "Ben", "", ""], 0, 0, 20) and await opens(0), str(words.get(k(0))))
	write(["Hi Ann"])
	await reads(0, 0, ["Hi Ann", "", "", ""])
	ok("he opens his own", await opens(4))
	await go(40, 0, 3)
	ok("walking away ends it", await wait(func(): return k(4) in shut, 4), str(shut))
	await go(3, 0, 3)
	await wait(func(): return said.any(func(t): return "land" in t), 30)
	ok("no writing on somebody's land", not await opens(0), str(edit))
	write(["mine now"])
	await take("blue_dye", 1)
	Net.act("sign_dye", [at.x, at.y, at.z])
	await rest(0.5)
	ok("and no colour", words[k(0)][2][0] == "red" and count("blue_dye") == 1, str(words[k(0)]))
	cmd("say he tried")
	await rest(0.5)

func two_ben() -> void:
	ok("the words are still there", await reads(0, 0, ["Ann's land", "keep out", "", ""], 0, 0, 6) and words[k(0)][1][1][0] == "Behind" and words[k(0)][2] == ["red", ""] and words[k(0)][3] == [true, false], str(words))
	var had := cells.duplicate()
	await go(700, 0, 0)
	ok("elsewhere other squares count", await wait(func(): return cells != had and not cells.has(Signs.cell_of(k(0))), 4), str(cells))
	words.clear()
	await go(0, 0, 3)
	ok("back again they are told again", await reads(0, 0, ["Ann's land", "keep out", "", ""], 0, 0, 5))
	cmd("setblock %d %d %d air" % [at.x, at.y, at.z])
	ok("no sign, no words", await wait(func(): return not words.has(k(0)), 4))
