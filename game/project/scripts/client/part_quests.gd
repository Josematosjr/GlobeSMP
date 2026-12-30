extends ClientPart
## Quests on the player's side: the screen (key O), the notice boards, the line of the quest one follows, what people
## in towns have to say about them, and reputation. The rules: scripts/quests.gd. The server decides everything.

var open := {}
var done := {}
var count := 0
var paid := 0
var taken := {}
var track := ""
var pts := {} ## reputation
var show_rep := ""
var board := "" ## the notice board one reads
var tab := "mine" ## "mine", "board", "radio", "found" or the id of a collection
var chosen := "" ## quest on the right
var news := "" ## what the line on the screen was made from
var look_at := 0.0

func setup() -> void:
	Quests.start()
	Repute.start()

func reset() -> void:
	for d in [open, done, taken, pts]: d.clear()
	track = ""
	board = ""
	news = ""
	tab = "mine"

func screens() -> Dictionary: return {"quests": {"draw": _draw_screen, "key": KEY_O, "tab": ["quest", "Quests", "O"]}}

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"quests":
			open = d.open
			track = d.track
			taken = d.taken
			count = d.count
			paid = d.paid
			done = {}
			for i in range(0, d.done.length(), 6): done[d.done.substr(i, 6)] = true
		"quest":
			if d[1] == null:
				open.erase(d[0])
				if track == d[0]: track = open.keys()[-1] if not open.is_empty() else ""
			else:
				open[d[0]] = d[1]
				if d.size() > 2:
					track = d[0]
					if str(d[0]).begins_with("job:"): taken[d[0]] = true
					c.sfx.play("chime", -12, 0.8)
				else: c.sfx.play("pop", -10, 1.2)
		"quest_done": _ended(d)
		"quests_board":
			board = d
			tab = "board"
			chosen = ""
			c.ui.open("quests")
		"rep":
			pts = d.pts
			show_rep = d.show
		_: return false
	_changed()
	if _said and (kind == "quest" and d[0] == _said and d[1] != null or kind == "quest_done" and d.id == _said): # the talk goes on
		_said = ""
		var talk = c.part("aliens").talk
		if is_instance_valid(talk): talk.go_on()
	return true

func _changed() -> void:
	news = ""
	if c.ui.name_ in ["quests", "players", "profile"] and c.ui.refresh.is_valid(): c.ui.refresh.call()

func _ended(d: Dictionary) -> void:
	count = d.count
	paid = d.paid
	if d.code: done[d.code] = true
	c.sfx.play("chime", -4)
	var got := []
	if d.pay > 0: got.append(Kit.money(d.pay))
	for i in d.items: got.append("%d x %s" % [d.items[i], Data.item_name(i)])
	for r in d.rep: got.append("%s +%d" % [Repute.paths[r].name, d.rep[r]])
	c.part("news").alert({"id": "done:" + d.id, "title": d.title, "text": str(d.text) + ("\n" if d.text else "") + ", ".join(got) + ("\nYou have earned a lot from jobs today, so they pay less until tomorrow." if d.less else ""), "icon": "check", "color": "#8fd66a", "seconds": 8.0, "keep": 1800})

# ------------------------------------------------------------------ the line on the screen
func have(q: Dictionary, e: Dictionary, i: int) -> int:
	var g: Dictionary = q.goals[i]
	if g.do != "bring" or e.n[i] >= Quests.need(g): return e.n[i]
	var k := 0
	for w in (g.what if g.what is Array else [g.what]): k += Game.count_of(c.inv, w) if not c.inv.is_empty() else 0
	return mini(Quests.need(g), e.n[i] + k)

func ready_to_give(q: Dictionary, e: Dictionary) -> bool: return Quests.open_goals(q, e.n).any(func(i): return q.goals[i].do == "bring" and have(q, e, i) >= Quests.need(q.goals[i]))

func step(dt: float) -> void:
	look_at -= dt
	if look_at > 0: return
	look_at = 0.3
	var line := {}
	if open.has(track):
		var e: Dictionary = open[track]
		var q := Quests.get_quest(track, e)
		if not q.is_empty():
			var o := Quests.open_goals(q, e.n)
			line = {"title": q.title, "icon": "quest"}
			var g := {}
			if o.is_empty():
				g = {"do": "back"}
				line.text = "Choose how it ends: [O]" if q.has("choose") and not Quests.back(q) else "Go back to " + Quests.giver(q)
			else:
				g = q.goals[o[0]]
				var n := have(q, e, o[0])
				line.text = Quests.goal_text(g)
				if Quests.need(g) > 1:
					line.have = n
					line.count = Quests.need(g)
				if g.do == "bring" and n >= Quests.need(g): line.text = "Hand it in: open Quests with O" if Quests.desk(q, g) == "" else "Bring it to " + Quests.leads(q, g).get("name", "them")
			if e.has("until"): line.seconds = maxi(0, int(e.until - Time.get_unix_time_from_system()))
			var to := Quests.leads(q, g)
			if not to.is_empty():
				if to.b != c.view.body: line.text += "  (%s)" % Data.planets[to.b].name
				else:
					var real: Dictionary = c.part("aliens").whereabouts(to.person) if to.has("person") else c.part("spots").there.get(to.get("id", ""), {})
					if not real.is_empty(): line.at = [to.b, real.x, real.y + 3.0, real.z]
					else: line.at = [to.b, to.x, maxf(c.view.here().height(int(to.x), int(to.z)), Space.SEA) + 5.0, to.z]
					line.mark = to.name
					if to.has("person") and not real.is_empty(): # in the same town the name says enough
						line.mark = to.name.get_slice(", ", 0)
						line.text = line.text.replace(to.name, line.mark)
	var is_ := str([line.get("title"), line.get("text"), line.get("have"), line.get("at")])
	if is_ == news: return
	news = is_
	c.part("news").track("quest", line)

# ------------------------------------------------------------------ people in towns and on the station (alien_talk.gd asks)
var hearing := "" ## the quest somebody is just telling about
var _said := "" ## the quest just answered for; until the server has heard it, nobody asks again
func _say(kind: String, a: Array) -> void:
	_said = a[0]
	hearing = ""
	Net.act(kind, a)
	c.get_tree().create_timer(2.0).timeout.connect(func(): if _said == a[0]: _said = "")
func _from(who: Dictionary) -> String: return "person:" + who.id
func over(who: Dictionary) -> String:
	for id in open:
		var q := Quests.get_quest(id, open[id])
		if q.get("from") == _from(who) and Quests.complete(q, open[id].n) or not _for(who, id).is_empty(): return "?"
	return "!" if not Quests.at_giver(_from(who), me()).is_empty() else ""
## Which goals of this quest can be done with somebody now: a word to say, a thing to hand over.
func _for(who: Dictionary, id: String) -> Array:
	var q := Quests.get_quest(id, open[id])
	return Quests.open_goals(q, open[id].n).filter(func(i):
		var g: Dictionary = q.goals[i]
		return g.what == who.id if g.do == "talk" else g.do == "bring" and Quests.desk(q, g) == _from(who) and have(q, open[id], i) >= Quests.need(g))
func ask(who: Dictionary) -> Array: ## the lines are asked for again after each of them
	var out := []
	if hearing in Quests.at_giver(_from(who), me()):
		var q: Dictionary = Quests.all[hearing]
		return [["I will do it.", func(): _say("quests_take", [q.id]); return q.get("yes", "Good. I will be here."), true, true], ["Not now.", func(): hearing = ""; return "As you like.", false, true]]
	for id in open:
		var q := Quests.get_quest(id, open[id])
		if id == _said: continue
		var now := _for(who, id)
		if Quests.complete(q, open[id].n):
			if q.get("from") != _from(who): continue
			if q.has("choose"): for i in q.choose.size(): out.append([q.choose[i].text, func(): _say("quests_end", [id, i]); return q.choose[i].get("thanks", q.get("thanks", "")), true])
			else: out.append(["About \"%s\": it is done." % q.title, func(): _say("quests_end", [id, -1]); return q.get("thanks", "Thank you."), true])
		elif now.size():
			var g: Dictionary = q.goals[now[0]]
			var says_: String = g.get("say", q.get("thanks", "Thank you.") if Quests.open_goals(q, open[id].n).size() == 1 and now[0] == q.goals.size() - 1 else "Thank you.")
			if g.do == "talk": out.append([g.get("ask", "Somebody sent me: \"%s\"." % q.title), func(): _say("quests_tell", [id, now[0]]); return says_, true])
			else: out.append([g.get("ask", "I brought what you asked for." if q.get("from") == _from(who) else "I have something for you."), func(): _say("quests_give", [id]); return says_, true])
	for id in Quests.at_giver(_from(who), me()).filter(func(q): return q != _said).slice(0, 2):
		var q: Dictionary = Quests.all[id]
		out.append([q.get("ask", "Tell me about \"%s\"." % q.title), func(): hearing = id; return q.text, true])
	return out

# ------------------------------------------------------------------ the screen
func me() -> Dictionary:
	var rep := {}
	for k in pts: rep[k] = Repute.level(pts[k])
	return {"id": c.my_id, "done": done, "open": open, "seen": c.seen, "rep": rep, "known": c.part("aliens").known}

func _world() -> String:
	var b: int = c.view.body
	if b < 0 or Space.flat(Data.planets[b]): b = int(c.home.get("b", 0))
	return Data.planets[clampi(b, 0, Data.planets.size() - 1)].id if b >= 0 else "earth"

func offers(where: String) -> Array:
	var slot := Quests.slot(c.view.time)
	var out := []
	if where == "radio":
		out = Quests.radio(me(), slot) + Quests.job_ids("@" + c.my_id.md5_text().left(8), _world(), slot, Quests.JOBS_RADIO)
	else: out = Quests.at_giver("place:" + where, me()) + Quests.job_ids(where, Quests.place(where).planet, slot, Quests.JOBS_BOARD)
	return out.filter(func(id): return not taken.has(id) and not open.has(id) and not Quests.get_quest(id, {"q": Quests.job(id)} if id.begins_with("job:") else {}).is_empty())

func quest(id: String) -> Dictionary: return Quests.job(id) if id.begins_with("job:") and not open.has(id) else Quests.get_quest(id, open.get(id, {}))

## The notice board the player stands at, or read a moment ago. "" away from every board.
func near_board() -> String:
	if board != "" and _by(board): return board
	for id in c.part("spots").there: if str(id).begins_with("board:") and _by(str(id).substr(6)): return str(id).substr(6)
	return ""
func _by(id: String) -> bool: return c.view.body >= 0 and Quests.off(c.view.body, c.player.pos(), Quests.place(id)) < 60

const ART := {"stories": "Diaries in forgotten camps.", "maps": "A cross, a shovel and a clue.", "guide": "Animals and places on your photographs.", "fish": "What bit, and how long it was.",
	"museum": "Six stands to fill together.", "records": "Records and the songs of old stones.", "minerals": "What was hidden in geodes.", "places": "Ruins, towns and wonders you have seen."}
var radio := false ## the radio was switched on
var root: VBoxContainer

## Two pages: what one does now, and what one has found. Tab says which, or which collection is open.
func _draw_screen() -> void:
	radio = tab == "radio"
	if tab == "radio": tab = "mine"
	var p := Kit.panel()
	root = Kit.col([], 12)
	p.add_child(root)
	c.ui.center(p)
	c.ui.refresh = _fresh
	_fresh()

func _fresh() -> void:
	for n in root.get_children():
		root.remove_child(n)
		n.queue_free()
	var found := _collections()
	var inside: bool = found.has(tab)
	var now := "found" if inside or tab == "found" else "mine"
	var bar := Kit.tabs([["mine", "Quests", Glyph.tex("quest"), open.size()], ["found", "Discoveries", Glyph.tex("star")]], now, go)
	bar.add_child(Kit.space())
	if inside:
		var e: Array = found[tab]
		bar.add_child(Kit.head(e[1], 16))
		if int(e[4]) > 0: bar.add_child(Kit.label("%d of %d" % [e[3], e[4]], 14, Kit.DIM))
		bar.add_child(Kit.button("All discoveries", go.bind("found")))
	elif now == "mine": bar.add_child(Kit.label("%d finished" % count, 13, Kit.DIM))
	for n in bar.get_children(): n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	root.add_child(bar)
	root.add_child(Kit.grow(found[tab][2].call() if inside else _found(found) if now == "found" else _mine(), true))
	if c.ui.screen:
		if inside: c.ui.screen.set_meta("back", go.bind("found"))
		elif c.ui.screen.has_meta("back"): c.ui.screen.remove_meta("back")

func go(to: String) -> void:
	tab = to
	chosen = ""
	c.sfx.play("click", -14)
	_fresh()

# ------------------------------------------------------------------ what one does now
func _mine() -> Control:
	var at := near_board()
	var lists := [] # [head, [ids], what it says without any]
	if at != "": lists.append(["Notice board, " + Quests.place(at).get("name", ""), offers(at), "Somebody has taken every note down."])
	if tab == "board": lists.append(["Your quests", open.keys(), ""])
	else: lists.push_front(["Your quests", open.keys(), ""])
	var hears := radio or open.is_empty() and at == ""
	if hears: lists.append(["On the radio", offers("radio").slice(0, 8 if radio else 3), "Quiet on every channel. Try again in a while."])
	var all := []
	for l in lists: all += l[1]
	if chosen not in all: chosen = track if track in all and tab != "board" else (all[0] if all.size() else "")
	var left := Kit.col([], 5)
	for l in lists:
		if l[1].is_empty() and l[2] == "": continue
		if left.get_child_count(): left.add_child(Kit.sized(Control.new(), 0, 4))
		left.add_child(Kit.head(l[0], 12, Kit.DIM))
		if l[1].is_empty(): left.add_child(Kit.label(l[2], 14, Kit.DIM, true))
		for id in l[1]: left.add_child(_line(id))
	if not radio: left.add_child(Kit.button("Hear all of the radio" if hears else "Listen to the radio", func():
		radio = true
		_fresh()))
	var right := Kit.col([], 12)
	if chosen: _detail(right, chosen)
	else: right.add_child(Kit.empty(Glyph.tex("quest"), "Nothing to do yet", "People on the radio and in towns need a hand, and every town and ruin has a notice board."))
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_right", 14)
	room.add_child(right)
	var side := Kit.card(14, Kit.LINE, Color(0.02, 0.035, 0.09, 0.5))
	side.add_child(Kit.scroll(room, 0, 0))
	return Kit.row([Kit.scroll(left, 372, 0), Kit.grow(side)], 16)

func _line(id: String) -> Control:
	var q := quest(id)
	var small := _reward_text(q) if not open.has(id) else _progress(q, open[id])
	var words := Kit.col([Kit.label(q.title, 15), Kit.label(small, 12, Kit.WARM if not open.has(id) else Kit.DIM)], 0)
	for l in words.get_children(): l.clip_text = true
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var b := Kit.pick(Kit.row([Kit.icon(_picture(q), 28), Kit.grow(words)] + ([Kit.icon(Glyph.tex("pin"), 14)] if id == track else []), 10), id == chosen, func():
		chosen = id
		_fresh(), 8)
	b.custom_minimum_size.y = 50
	if id == chosen: b.set_meta("first", true)
	return b

# ------------------------------------------------------------------ what one has found
func _collections() -> Dictionary: ## id -> [id, name, page, how many, of how many]
	var out := {}
	for q in c.parts: for g in q.pages(): out[g[0]] = g
	return out

func _found(all: Dictionary) -> Control:
	var g := GridContainer.new()
	g.columns = 4
	for k in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 12)
	var seen: int = c.seen.keys().filter(func(k): return k.begins_with("place:")).size()
	for id in ART:
		if id == "places": g.add_child(_picture_card("places", "Places", seen, 0, func(): c.ui.open("map")))
		elif all.has(id): g.add_child(_picture_card(id, all[id][1], all[id][3], all[id][4], go.bind(id)))
	for id in all: if not ART.has(id): g.add_child(_picture_card(id, all[id][1], all[id][3], all[id][4], go.bind(id)))
	return g

func _picture_card(id: String, name_: String, n: int, of: int, f: Callable) -> Button:
	var art := TextureRect.new()
	art.texture = load("res://pictures/%s.jpg" % id) if ResourceLoader.exists("res://pictures/%s.jpg" % id) else null
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size.y = 146
	if n == 0: art.modulate = Color(0.5, 0.56, 0.72) # nothing of it yet
	var count_ := Kit.label("%d of %d" % [n, of] if of > 0 else str(n), 14, Kit.WARM if n else Kit.DIM)
	var words := Kit.col([Kit.row([Kit.grow(Kit.label(name_, 16)), count_]), Kit.label(ART.get(id, ""), 12, Kit.DIM, true), Kit.space()], 3)
	if of > 0: words.add_child(Kit.bar(float(n) / of, Kit.GOOD if n >= of else Kit.ACCENT, 5))
	var pad := MarginContainer.new()
	for k in ["left", "right"]: pad.add_theme_constant_override("margin_" + k, 10)
	pad.add_theme_constant_override("margin_bottom", 8)
	pad.add_child(words)
	var b := Kit.pick(Kit.col([art, Kit.grow(pad, true)], 8), false, f, 2)
	b.custom_minimum_size = Vector2(0, 240)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("says", name_)
	return b

func _picture(q: Dictionary) -> Texture2D:
	for g in q.goals:
		var w = g.get("what", "")
		if w is Array: w = w[0]
		if str(w).begins_with("#") and Data.groups.has(w): w = Data.groups[w][0]
		if Data.items.has(w): return Tex.icon(w)
	return Glyph.tex({"visit": "map", "stay": "time", "find": "box", "photo": "camera", "slay": "damage", "discover": "map", "catch": "fish", "talk": "people"}.get(q.goals[0].do, "quest"))

func _progress(q: Dictionary, e: Dictionary) -> String:
	var o := Quests.open_goals(q, e.n)
	return "Done, go back" if o.is_empty() else Quests.goal_text(q.goals[o[0]]) + ("  %d / %d" % [have(q, e, o[0]), Quests.need(q.goals[o[0]])] if Quests.need(q.goals[o[0]]) > 1 else "")

func _reward_text(q: Dictionary) -> String:
	if q.has("choose"): return "It depends"
	var l := []
	if q.get("pay", 0) > 0: l.append(Kit.money(q.pay))
	for i in q.get("items", {}): l.append(Data.item_name(i))
	for r in q.get("rep", {}): l.append(Repute.paths[r].name)
	return "   ".join(l)

func _detail(v: VBoxContainer, id: String) -> void:
	var q := quest(id)
	var e: Dictionary = open.get(id, {})
	v.add_child(Kit.head(q.title, 18))
	var f: String = q.get("from", "radio")
	v.add_child(Kit.label(("Heard on the radio" if f == "radio" else "Notice board, " + Quests.place(f.substr(6)).get("name", "") if f.begins_with("place:") else str(q.get("who", Quests.giver(q)))) + ("   Random job" if q.has("job") else ""), 13, Kit.DIM))
	v.add_child(Kit.label(q.text, 16, Kit.TEXT, true))
	var goals := Kit.col([], 7)
	var o := Quests.open_goals(q, e.n) if e.has("n") else []
	for i in q.goals.size():
		var g: Dictionary = q.goals[i]
		var n := have(q, e, i) if e.has("n") else 0
		var over: bool = e.has("n") and e.n[i] >= Quests.need(g)
		var line := Kit.label(Quests.goal_text(g), 15, Kit.DIM if over or (e.has("n") and i not in o) else Kit.TEXT, true)
		var bits := [Kit.icon(Glyph.tex("check"), 16) if over else Kit.sized(Kit.label("%d" % (i + 1), 13, Kit.ACCENT), 16), Kit.grow(line)]
		if Quests.need(g) > 1 and e.has("n") and not over: bits.append(Kit.label("%d / %d" % [n, Quests.need(g)], 14, Kit.GOOD if n >= Quests.need(g) else Kit.WARM))
		var to := Quests.leads(q, g)
		if not to.is_empty() and not over: bits.append(Kit.label(_far(to), 13, Kit.DIM))
		goals.add_child(Kit.row(bits, 10))
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 12, Color(Kit.LINE, 0.4)))
	box.add_child(goals)
	v.add_child(box)
	if q.has("choose"):
		v.add_child(Kit.label("How it ends is up to you.", 13, Kit.DIM))
		if e.has("n") and o.is_empty(): for i in q.choose.size(): v.add_child(Kit.row([Kit.grow(Kit.button(q.choose[i].text, func(): Net.act("quests_end", [id, i]), true)), Kit.label(_reward_text(q.choose[i]), 13, Kit.WARM)], 10))
	else: v.add_child(_rewards(q))
	var desk := Quests.desk(q)
	if e.has("n"): for i in o: if q.goals[i].do == "bring" and have(q, e, i) > e.n[i]: desk = Quests.desk(q, q.goals[i])
	var row := Kit.row([], 8)
	if e.is_empty(): row.add_child(Kit.sized(Kit.button("Accept", func(): Net.act("quests_take", [id]); tab = "mine"; radio = false; chosen = id, true), 160, 40))
	else:
		if ready_to_give(q, e) or Quests.open_goals(q, e.n).any(func(i): return q.goals[i].do == "bring" and have(q, e, i) > e.n[i]):
			row.add_child(Kit.sized(Kit.button("Hand in", func(): Net.act("quests_give", [id]), true), 150, 40))
			if desk: v.add_child(Kit.label(("Hand it over to " if desk.begins_with("person:") else "Hand it in at ") + Quests.leads(q, {"do": "bring", "to": desk}).get("name", Quests.giver(q)) + ".", 13, Kit.DIM))
			else: v.add_child(Kit.label("A small drone comes for it, wherever you are.", 13, Kit.DIM))
		elif o.is_empty() and Quests.back(q) and not q.has("choose"): row.add_child(Kit.sized(Kit.button("It is done", func(): Net.act("quests_end", [id, -1]), true), 150, 40))
		if track != id: row.add_child(Kit.button("Follow", func(): track = id; Net.act("quests_track", [id]); _changed()))
		row.add_child(Kit.button("Drop", func(): Net.act("quests_drop", [id])))
	v.add_child(row)

func _far(to: Dictionary) -> String:
	if to.b != c.view.body: return Data.planets[to.b].name
	var p: Array = c.player.pos()
	return c.ui.dist_text(Vector2(Space.wrap_dx(Data.planets[to.b], to.x - p[0]), to.z - p[2]).length())

func _rewards(q: Dictionary) -> Control:
	var r := Kit.row([Kit.label("You get", 13, Kit.DIM)], 14)
	if q.get("pay", 0) > 0: r.add_child(Kit.label(Kit.money(q.pay), 17, Kit.WARM))
	for i in q.get("items", {}):
		var one := Kit.row([Kit.icon(Tex.icon(i), 26), Kit.label("%d x %s" % [q.items[i], Data.item_name(i)], 13)], 5)
		one.mouse_filter = Control.MOUSE_FILTER_STOP
		one.set_meta("item", i)
		r.add_child(one)
	for k in q.get("rep", {}): r.add_child(Kit.row([Kit.icon(Glyph.tex(Repute.paths[k].icon), 20), Kit.label("%s +%d" % [Repute.paths[k].name, q.rep[k]], 13, Color(Repute.paths[k].color))], 5))
	return r

## The page behind "Choose the badge" on one's own profile.
func reputation() -> Control:
	var v := Kit.col([Kit.label("Earned by what you do, never sold. Choose which one stands beside your name.", 14, Kit.DIM)], 7)
	for k in Repute.paths:
		var p: Dictionary = Repute.paths[k]
		var have_: float = pts.get(k, 0.0)
		var n := Repute.level(have_)
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(150, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.draw.connect(func():
			bar.draw_style_box(Kit.box(Color(1, 1, 1, 0.09), 4), Rect2(Vector2.ZERO, bar.size))
			var w := bar.size.x * Repute.part(have_)
			if w > 3: bar.draw_style_box(Kit.box(Color(p.color), 4), Rect2(0, 0, w, bar.size.y)))
		var worn: bool = show_rep == k
		var end: Control = Kit.sized(Control.new(), 92) if n == 0 else Kit.sized(Kit.button("Worn" if worn else "Wear", func(): show_rep = "" if worn else k; Net.act("rep_show", [show_rep]); c.ui.refresh.call(), worn), 92, 32)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 8, Color(Kit.LINE, 0.4)))
		var icon := Kit.icon(Glyph.tex(p.icon), 30)
		if n == 0: icon.modulate = Color(0.5, 0.55, 0.7, 0.5)
		box.add_child(Kit.row([icon, Kit.sized(Kit.label(p.name, 16, Color(p.color) if n else Kit.DIM), 130), Kit.sized(Kit.label("Lv. %d" % n if n else "", 15), 46), bar, Kit.grow(Kit.label(p.about, 13, Kit.DIM, true)), end], 14))
		v.add_child(box)
	return Kit.scroll(v, 0, 0)
