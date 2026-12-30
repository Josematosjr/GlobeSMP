class_name Words
extends Translation
## Every text of the game in the player's language. The game, its data and the server speak English; a text is turned into
## another language only where it is shown. Labels and buttons do it by themselves, what is drawn by hand asks `Words.say(t)`.
## data/lang/<code>.json: "words" holds English -> translation. {} in the English stands for anything, {0} {1} in the
## translation put it back, {#} only for a number, {0=} exactly as it was (names of players). "keep" lists names that stay as they are. See CONTRACTS.md section 14.

const ALL := {"en": "English", "es": "Español"}
const ENDS := ["", "s", "es", "a", "an"] ## what a gap may hold besides words of its own: "{} block{}"
const CUTS := ["\n", "   ", " · ", "  ", " | ", ". ", "! ", "? ", ": ", ", "] ## where a text can be taken apart, the widest first
const KEEP := 6000

static var code := "en"
static var book := {} ## English -> translation
static var low := {} ## the same with small letters -> [English, translation]
static var gaps := {} ## the rarest word of a text with gaps -> [[pieces, translation, letters]...]
static var names := {} ## places, worlds, ships and the like, never translated
static var done := {} ## what was asked before
static var missing := {} ## with --words <file> or GLOBE_WORDS: what has no translation yet
static var _self: Words
static var _word: RegEx
static var _gap: RegEx
static var _note := ""

## "" is the language of the launcher or the computer.
static func use(want := "") -> void:
	if want == "": want = OS.get_environment("GLOBE_LANG")
	if not ALL.has(want): want = OS.get_locale_language()
	if not ALL.has(want): want = "en"
	var a := OS.get_cmdline_user_args()
	if a.has("--lang"): want = a[a.find("--lang") + 1]
	_note = a[a.find("--words") + 1] if a.has("--words") else OS.get_environment("GLOBE_WORDS")
	if want == code: return
	code = want
	for d in [book, low, gaps, done]: d.clear()
	if _self: TranslationServer.remove_translation(_self)
	_self = null
	if code != "en":
		_read("res://data/lang/%s.json" % code)
		_self = Words.new()
		_self.locale = code
		TranslationServer.add_translation(_self)
	TranslationServer.set_locale(code)
	Engine.get_main_loop().call_group("keytext", "again")

static func _read(path: String) -> void:
	_word = RegEx.create_from_string("[\\p{L}']+")
	_gap = RegEx.create_from_string("\\{#?\\}")
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	book = all.words
	var often := {}
	var open := []
	for k: String in book:
		if k.contains("{}") or k.contains("{#}"):
			open.append(k)
			for m in _word.search_all(k.to_lower()): often[m.get_string()] = often.get(m.get_string(), 0) + 1
		else: low[k.to_lower()] = [k, book[k]]
	for k: String in open:
		var best := ""
		var pieces := k.replace("{#}", "{}").split("{}")
		var counts := []
		for m in _gap.search_all(k): counts.append(m.get_string() == "{#}")
		for n in pieces.size(): for m in _word.search_all(pieces[n].to_lower()):
			var w := m.get_string()
			if n > 0 and m.get_start() == 0 or n < pieces.size() - 1 and m.get_end() == pieces[n].length(): continue # it may go on in the gap
			if best == "" or often[w] < often[best] or often[w] == often[best] and w.length() > best.length(): best = w
		if not gaps.has(best): gaps[best] = []
		gaps[best].append([pieces, book[k], k.length() - 2 * pieces.size() + 2, counts])
	names = {}
	for n: String in all.keep: names[n] = true
	for list in [Data.planets, Data.wonders]: for p in list: names[p.name] = true
	for list in Data.places.values(): for p in list: names[p.name] = true
	for n: String in names.keys(): names[n.to_lower()] = true

func _get_message(t: StringName, _context: StringName) -> StringName: return say(t)

static func say(t: String) -> String:
	if code == "en" or t == "": return t
	var had = done.get(t)
	if had != null: return had
	if done.size() > KEEP: done.clear()
	var r := _turn(t, 0)
	done[t] = r[0]
	if r[1] and not book.has(r[0]): done[r[0]] = r[0] # some texts come by twice: worked out by hand, then shown by a label
	if _note != "" and not r[1] and not missing.has(t):
		missing[t] = true
		var f := FileAccess.open(_note, FileAccess.READ_WRITE if FileAccess.file_exists(_note) else FileAccess.WRITE)
		f.seek_end()
		f.store_line(JSON.stringify(t))
	return r[0]

static func _has_letters(t: String) -> bool: return t.to_lower() != t.to_upper()

## [text, whether all of it is known]
static func _turn(t: String, deep: int) -> Array:
	if not _has_letters(t): return [t, true]
	var a := t.length() - t.strip_edges(true, false).length()
	var core := t.strip_edges()
	if core.length() < t.length():
		var r := _turn(core, deep)
		return [t.left(a) + r[0] + t.substr(a + core.length()), r[1]]
	if book.has(t): return [book[t], true]
	if names.has(t): return [t, true]
	var near = low.get(t.to_lower())
	if near != null: return [_like(t, near[0], near[1]), true]
	if names.has(t.to_lower()): return [t, true]
	for e in ["s", "es"]: # "3 copper ingots"
		near = low.get(t.to_lower().trim_suffix(e)) if t.ends_with(e) else null
		if near != null and code == "es": return [_many(_like(t, near[0], near[1])), true]
	var open := _fill(t, deep) if deep < 4 else []
	if open and open[1] and open[2]: return open
	var cut := _cut(t, deep) if deep < 6 else []
	if cut and cut[1]: return cut
	if open and open[1]: return open
	var edge := _edges(t, deep)
	if edge and edge[1]: return edge
	for r in [open, cut, edge]: if r: return [r[0], false]
	return [t, false]

## Several of them in Spanish: "lingote de cobre" is "lingotes de cobre", "roca roja" is "rocas rojas".
static func _many(t: String) -> String:
	var l := t.split(" ")
	for i in l.size():
		var w := l[i]
		if w in ["de", "del", "con", "en", "para", "a", "sin"]: break
		var end := w.right(1).to_lower()
		if end in ["a", "e", "i", "o", "u", "é", "á", "ó"]: l[i] = w + "s"
		elif end == "z": l[i] = w.left(-1) + "ces"
		elif w.to_lower().ends_with("ón"): l[i] = w.left(-2) + "ones"
		elif end != "s": l[i] = w + "es"
	return " ".join(l)

## The translation with the big and small letters of what was asked.
static func _like(t: String, was: String, to: String) -> String:
	if t == t.to_upper() and was != was.to_upper(): return _loud(to)
	if t[0] != was[0]: return (to[0].to_lower() if t[0] == t[0].to_lower() else to[0].to_upper()) + to.substr(1)
	return to

static func _loud(t: String) -> String: # not the names of keys
	var out := ""
	var i := 0
	while i < t.length():
		var k := t.find("[", i)
		var e := t.find("]", k) if k >= 0 else -1
		if e < 0: return out + t.substr(i).to_upper()
		out += t.substr(i, k - i).to_upper() + t.substr(k, e + 1 - k)
		i = e + 1
	return out

static func _fill(t: String, deep: int) -> Array:
	var best := []
	var score := -1
	var tried := {}
	var small := t.to_lower()
	var ways: Array = gaps.get("", []).duplicate()
	for m in _word.search_all(small):
		var w := m.get_string()
		if gaps.has(w) and not tried.has(w): ways.append_array(gaps[w])
		tried[w] = true
	for g in ways:
		var got = _fits(small, g[0])
		if got == null or range(got.size()).any(func(i): return g[3][i] and _has_letters(t.substr(got[i][0], got[i][1]))): continue
		var all := true
		var out: String = g[1]
		var raw := []
		var said := []
		for i in got.size():
			var x := t.substr(got[i][0], got[i][1])
			raw.append(x)
			if x in ENDS or out.contains("{%d=}" % i): said.append(x)
			else:
				var r := _turn(x, deep + 1)
				all = all and r[1]
				said.append(r[0])
		var clean := not raw.any(func(x): return x.contains(". ") or x.contains("! ") or x.contains("? ") or x.contains("\n")) # else better one sentence after the other
		var s: int = g[2] + (10000 if all else 0) + (5000 if clean else 0) + g[3].count(true)
		if s <= score or not all and g[0][0].to_lower() in ["a ", "an ", "the "]: continue
		score = s
		var made := ""
		var at := 0
		while at < out.length(): # by hand: what stands in a gap may have brackets of its own
			var o := out.find("{", at)
			var e := out.find("}", o) if o >= 0 else -1
			if e < 0: break
			var n := out.substr(o + 1, e - o - 1)
			made += out.substr(at, o - at) + (raw[int(n)] if n.ends_with("=") else said[int(n)])
			at = e + 1
		made += out.substr(at)
		if t == t.to_upper(): made = _loud(made)
		elif g[0][0] != "" and t[0] != g[0][0][0] and made != "" or g[0][0].to_lower() in ["a ", "an ", "the "]:
			made = (made[0].to_lower() if t[0] == t[0].to_lower() else made[0].to_upper()) + made.substr(1)
		best = [made, all, clean]
	return best

## Where the gaps of a text are: [[from, length]...], or null.
static func _fits(t: String, pieces: PackedStringArray) -> Variant:
	var last := pieces.size() - 1
	if pieces[0].length() < 5 and pieces[last] == "" and last == 1 and (t.contains(", ") or t.contains(". ")): return null # "the {}" is about one thing
	var first := pieces[0].to_lower()
	var end := pieces[last].to_lower()
	if not t.begins_with(first) or not t.ends_with(end) or t.length() < first.length() + end.length(): return null
	var got := []
	var at := first.length()
	var stop := t.length() - end.length()
	for i in range(1, last):
		var p := pieces[i].to_lower()
		if p == "": p = " "
		var f := t.find(p, at)
		if f < 0 or f + p.length() > stop: return null
		got.append([at, f - at])
		at = f + (p.length() if pieces[i] != "" else 0)
	got.append([at, stop - at])
	return got

static func _cut(t: String, deep: int) -> Array:
	for c in CUTS:
		if not t.contains(c): continue
		var out := []
		var all := true
		var some := false
		var parts := t.split(c)
		for i in parts.size():
			var x := parts[i]
			var mark: String = c.strip_edges() if c.length() == 2 and c in [". ", "! ", "? "] and i < parts.size() - 1 else ""
			var r := _turn(x + mark, deep + 1)
			var said: String = r[0]
			if mark != "" and said.ends_with(mark): said = said.left(-1)
			all = all and r[1]
			some = some or r[1] and _has_letters(x)
			out.append(said)
		if some: return [c.join(out), all]
	if t.contains("[key:") or t.contains("[pad:"): # what stands between pictures of keys
		var out := ""
		var all := true
		var i := 0
		while i < t.length():
			var k := t.find("[", i)
			var e := t.find("]", k) if k >= 0 else -1
			if e < 0: k = t.length()
			var r := _turn(t.substr(i, k - i), deep + 1) if k > i else ["", true]
			out += r[0]
			all = all and r[1]
			if e < 0: break
			out += t.substr(k, e + 1 - k)
			i = e + 1
		return [out, all]
	return []

## Numbers and signs around something known: "3 Planks", "Planks x3", "(Planks)".
static func _edges(t: String, deep: int) -> Array:
	var a := 0
	var b := t.length()
	while a < b and not _has_letters(t[a]): a += 1
	while b > a and not _has_letters(t[b - 1]): b -= 1
	if a == 0 and b == t.length(): return []
	if t.substr(a - 1, 5) in ["[key:", "[pad:"]: return []
	var r := _turn(t.substr(a, b - a), deep + 1)
	return [t.left(a) + r[0] + t.substr(b), r[1]] if r[1] else []
