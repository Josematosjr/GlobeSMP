class_name CommandWords
extends RefCounted
## What may stand next in a command, for Tab in the chat and the console. It reads the lines of help in server/commands.gd,
## so a new command needs nothing here: "a|b|c" are words to choose from, and what <...> and [...] mean stands in _named().

const NOT_WORDS := ["minutes"] ## stands between words in a line of help, but is a number

## text: what stands in front of the caret. free: the slash may be missing, as in the console. names: who is here, oneself last.
## Gives {"from": where the word begins, "word": what is there of it, "list": [what fits], "cmd": the command, if it is one}.
static func next(text: String, free: bool, admin: bool, names: Array) -> Dictionary:
	var none := {"from": text.length(), "word": "", "list": [], "cmd": ""}
	var lead := text.length() - text.strip_edges(true, false).length()
	if text.substr(lead, 1) == "/": lead += 1
	elif not free: return none
	var from := maxi(lead, text.rfind(" ") + 1)
	var word := text.substr(from)
	var before := Array(text.substr(lead, from - lead).split(" ", false))
	if before.is_empty():
		var all := Commands.HELP.keys().filter(func(k): return admin or k in Commands.OPEN)
		return {"from": from, "word": word, "list": _fit(all, word, false), "cmd": word.to_lower() if word.to_lower() in all else ""}
	var cmd: String = before.pop_front().to_lower()
	if not Commands.HELP.has(cmd) or not (admin or cmd in Commands.OPEN): return none
	var out := []
	for form in Commands.HELP[cmd][0].split(" | "):
		var parts := _parts(form)
		if before.size() >= parts.size(): continue
		if range(before.size()).any(func(i): return _plain(parts[i]) and before[i].to_lower() != parts[i]): continue
		for w in _words(cmd, parts[before.size()], names): if w not in out: out.append(w)
	return {"from": from, "word": word, "list": _fit(out, word), "cmd": cmd}

## The longest beginning all of them share.
static func shared(l: Array) -> String:
	var s: String = l[0] if l else ""
	for w in l: while not w.to_lower().begins_with(s.to_lower()): s = s.left(-1)
	return s

static func _fit(all: Array, word: String, inside := true) -> Array:
	var w := word.to_lower()
	var out := all.filter(func(q): return q.to_lower().begins_with(w))
	if inside and w.length() > 1: out += all.filter(func(q): return q.to_lower().find(w) > 0 and q not in out) # "pickaxe" finds iron_pickaxe
	return out

static func _parts(form: String) -> Array:
	var out := []
	for m in RegEx.create_from_string("<[^>]*>|\\[[^\\]]*\\]|\\S+").search_all(form): out.append(m.get_string())
	return out

static func _plain(part: String) -> bool: return part[0] not in ["<", "["] and not part.contains("|")

static func _words(cmd: String, part: String, names: Array) -> Array:
	if part.contains("|") or _plain(part):
		return Array(part.trim_prefix("[").trim_suffix("]").split("|")).filter(func(w): return w not in NOT_WORDS and not w.begins_with("<"))
	return _named(cmd, part.substr(1, part.length() - 2), names)

static func _named(cmd: String, what: String, names: Array) -> Array:
	match what:
		"player": return names.slice(0, -1) if cmd == "pay" else names # nobody pays themselves
		"item": return Data.items.keys()
		"block": return Data.block_id.keys()
		"planet": return Data.planet_index.keys()
		"belt": return Data.belts.belts.map(func(q): return q.id)
		"creature": return Data.animals.map(func(q): return q.id)
		"shop": return Trade.data().shops.map(func(q): return q.id)
		"town": return Data.read_json("towns").towns.map(func(q): return q.id)
		"kind": return Fishes.by_id.keys() if cmd == "fish" else _shots()
		"name": return Data.read_json("events").events.map(func(q): return q.id) if cmd == "event" else Data.read_json("calls").calls.map(func(q): return q.id) if cmd == "call" else []
	return []

static func _shots() -> Array:
	Arms.shot("")
	return Arms.book.shots.keys()
