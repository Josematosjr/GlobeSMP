class_name WordsTest
## `--selftest words`: the other languages. `--say file.txt` prints what becomes of each line of a file (Spanish, ! = not all of it known).

static func run(ok: Callable) -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--say"):
		Words.use("es")
		for l in FileAccess.get_file_as_string(a[a.find("--say") + 1]).split("\n", false):
			var r := Words._turn(l.replace("⏎", "\n"), 0)
			print("%s%s  =>  %s" % ["" if r[1] else "! ", l, r[0].replace("\n", "⏎")])
		return
	for id in Words.ALL:
		if id == "en": continue
		Words.use(id)
		var bad := []
		for k: String in Words.book:
			var to: String = Words.book[k]
			var n := k.count("{}") + k.count("{#}")
			for m in RegEx.create_from_string("\\{(\\d+)=?\\}").search_all(to): if int(m.get_string(1)) >= n: bad.append(k)
			if to.contains("{}") or to == "": bad.append(k)
			for mark in ["[key:", "[pad:", "[kb:", "<<"]: if k.count(mark) != to.count(mark): bad.append(k)
		ok.call(id + ": every gap and key is still in its place", bad.is_empty(), str(bad.slice(0, 5)))
		var miss := []
		for list in [Data.items.values(), Data.blocks, Data.animals]:
			for q in list: if q.get("name", "") and not Words._turn(q.name, 0)[1]: miss.append(q.name)
		for q in Data.items.values(): if q.get("info", "") and not Words._turn(q.info, 0)[1]: miss.append(q.info)
		for q in Data.tutorial: for k in ["title", "text"]:
			var said: String = RegEx.create_from_string("\\{[a-z_]+\\}").sub(q[k], "Earth", true)
			if not Words._turn(said, 0)[1]: miss.append(said)
		ok.call(id + ": all things, animals and lessons have words", miss.is_empty(), "%d missing: %s" % [miss.size(), miss.slice(0, 5)])
	Words.use("es")
	for q in [["Stone", "Piedra"], ["STONE", "PIEDRA"], ["+3  Stone", "+3  Piedra"], ["Settings", "Ajustes"], ["", ""], ["12:05", "12:05"], ["Mirel", "Mirel"]]:
		ok.call("%s is %s" % q, Words.say(q[0]) == q[1], Words.say(q[0]))
	var t := Time.get_ticks_usec()
	for i in 300: Words.say("You are %d blocks away from Stone %d" % [i, i])
	ok.call("a new text costs little", Time.get_ticks_usec() - t < 300 * 1500, "%d us each" % ((Time.get_ticks_usec() - t) / 300))
	Words.use("en")
	ok.call("English again", Words.say("Stone") == "Stone")
