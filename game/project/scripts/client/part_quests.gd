extends ClientPart
## Quests on the player's side: the screen (key O), the notice boards, the line of the quest one follows, what people
## in towns have to say about them, and reputation. The rules: scripts/quests.gd. The server decides everything.

const W := 960.0
const H := 500.0
var open := {}
var done := {}
var count := 0
var paid := 0
var taken := {}
var track := ""
var pts := {} ## reputation
var show_rep := ""
var board := "" ## the notice board one reads
var tab := "mine"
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
	if c.ui.name_ == "quests" and c.ui.refresh.is_valid(): c.ui.refresh.call()

func _ended(d: Dictionary) -> void:
	count = d.count
	paid = d.paid
	if d.code: done[d.code] = true
	c.sfx.play("chime", -4)
	var got := []
	if d.pay > 0: got.append(Kit.money(d.pay))
	for i in d.items: got.append("%d x %s" % [d.items[i], Data.item_name(i)])
	for r in d.rep: got.append("%s +%d" % [Repute.paths[r].name, d.rep[r]])
	c.part("news").alert({"id": "done:" + d.id, "title": d.title, "text": str(d.text) + ("\n" if d.text else "") + ", ".join(got) + ("\nYou have earned a lot from jobs today, so they pay less until tomorrow." if d.less else ""), "icon": "check", "color": "#8fd66a", "seconds": 8.0})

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
	if b < 0 or Data.planets[b].kind == "station": b = int(c.home.get("b", 0))
	return Data.planets[clampi(b, 0, Data.planets.size() - 1)].id if b >= 0 else "earth"

func offers(where: String) -> Array:
	var slot := Quests.slot(c.view.time)
	var out := []
	if where == "radio":
		out = Quests.radio(me(), slot) + Quests.job_ids("@" + c.my_id.md5_text().left(8), _world(), slot, Quests.JOBS_RADIO)
	else: out = Quests.at_giver("place:" + where, me()) + Quests.job_ids(where, Quests.place(where).planet, slot, Quests.JOBS_BOARD)
	return out.filter(func(id): return not taken.has(id) and not open.has(id) and not Quests.get_quest(id, {"q": Quests.job(id)} if id.begins_with("job:") else {}).is_empty())

func quest(id: String) -> Dictionary: return Quests.job(id) if id.begins_with("job:") and not open.has(id) else Quests.get_quest(id, open.get(id, {}))

func _draw_screen() -> void:
	if tab == "board" and (board == "" or c.view.body < 0 or Quests.off(c.view.body, c.player.pos(), Quests.place(board)) > 60): tab = "mine" if not open.is_empty() else "radio"
	var p := Kit.panel()
	var body := Kit.sized(Kit.col([], 12), W)
	p.add_child(body)
	c.ui.center(p)
	c.ui.refresh = func():
		Kit.clear(body)
		body.add_child(c.ui.title("Quests", [Kit.label("%d finished" % count, 13, Kit.DIM), Kit.label(Kit.money(c.stats.get("credits", 0)), 17, Kit.WARM)]))
		var tabs := Kit.row([], 6)
		var list := [["mine", "My quests  %d" % open.size()], ["radio", "Radio"], ["rep", "Reputation"]]
		if board and tab == "board" or board and c.view.body >= 0 and Quests.off(c.view.body, c.player.pos(), Quests.place(board)) < 60: list.insert(1, ["board", "Notice board"])
		var more := {}
		for q in c.parts: for g in q.pages():
			list.append([g[0], g[1]])
			more[g[0]] = g[2]
		for t in list: tabs.add_child(Kit.sized(Kit.button(t[1], func(): tab = t[0]; chosen = ""; c.ui.refresh.call(), t[0] == tab), minf(150, (W + 6) / list.size() - 6), 36))
		body.add_child(tabs)
		if more.has(tab): body.add_child(more[tab].call())
		elif tab == "rep": body.add_child(_reputation())
		else: body.add_child(_two(offers("radio" if tab == "radio" else board) if tab != "mine" else open.keys()))
	c.ui.refresh.call()

func _two(ids: Array) -> Control:
	if chosen not in ids: chosen = track if track in ids else (ids[0] if not ids.is_empty() else "")
	var left := Kit.col([], 5)
	var heads := {"radio": "Heard on the radio. Something new every 20 minutes.", "board": Quests.place(board).get("name", ""), "mine": ""}
	if heads[tab]: left.add_child(Kit.label(heads[tab], 13, Kit.DIM, true))
	if ids.is_empty(): left.add_child(Kit.label({"mine": "Nothing yet. The radio always knows somebody who needs a hand, and every town and ruin has a notice board.", "radio": "Quiet on every channel. Try again in a while.", "board": "Somebody has taken every note down."}[tab], 14, Kit.DIM, true))
	for id in ids: left.add_child(_line(id))
	var right := Kit.col([], 10)
	if chosen: _detail(right, chosen)
	return Kit.row([Kit.scroll(left, 360, H), Kit.scroll(right, W - 380, H)], 20)

func _line(id: String) -> Control:
	var q := quest(id)
	var on := id == chosen
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_stylebox_override("normal", Kit.box(Color(0.12, 0.36, 0.78, 0.55) if on else Kit.CARD, 4, 6, Kit.ACCENT if on else Color(Kit.LINE, 0.4)))
	b.add_theme_stylebox_override("hover", Kit.box(Kit.CARD_HI, 4, 6, Kit.ACCENT))
	var small := _reward_text(q) if not open.has(id) else _progress(q, open[id])
	var words := Kit.col([Kit.label(q.title, 15), Kit.label(small, 12, Kit.WARM if not open.has(id) else Kit.DIM)], 0)
	for l in words.get_children(): l.clip_text = true
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var r := Kit.row([Kit.icon(_picture(q), 28), Kit.grow(words)] + ([Kit.icon(Glyph.tex("pin"), 14)] if id == track else []), 10)
	c.ui.full(r)
	r.offset_left = 10; r.offset_right = -10
	b.add_child(r)
	b.pressed.connect(func(): chosen = id; c.ui.refresh.call())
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
	if e.is_empty(): row.add_child(Kit.sized(Kit.button("Accept", func(): Net.act("quests_take", [id]); tab = "mine"; chosen = id, true), 160, 40))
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

func _reputation() -> Control:
	var v := Kit.col([Kit.label("Earned by what you do, never sold. Choose which one stands beside your name.", 14, Kit.DIM)], 7)
	for k in Repute.paths:
		var p: Dictionary = Repute.paths[k]
		var have_: float = pts.get(k, 0.0)
		var n := Repute.level(have_)
		var bar := Control.new()
		bar.custom_minimum_size = Vector2(230, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.draw.connect(func():
			bar.draw_style_box(Kit.box(Color(1, 1, 1, 0.09), 4), Rect2(Vector2.ZERO, bar.size))
			var w := bar.size.x * Repute.part(have_)
			if w > 3: bar.draw_style_box(Kit.box(Color(p.color), 4), Rect2(0, 0, w, bar.size.y)))
		var worn: bool = show_rep == k
		var end: Control = Kit.sized(Control.new(), 130) if n == 0 else Kit.sized(Kit.button("Worn" if worn else "Wear", func(): show_rep = "" if worn else k; Net.act("rep_show", [show_rep]); c.ui.refresh.call(), worn), 130, 32)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 8, Color(Kit.LINE, 0.4)))
		var icon := Kit.icon(Glyph.tex(p.icon), 30)
		if n == 0: icon.modulate = Color(0.5, 0.55, 0.7, 0.5)
		box.add_child(Kit.row([icon, Kit.sized(Kit.label(p.name, 16, Color(p.color) if n else Kit.DIM), 150), Kit.sized(Kit.label("Lv. %d" % n if n else "", 15), 60), bar, Kit.grow(Kit.label(p.about, 13, Kit.DIM)), end], 14))
		v.add_child(box)
	return Kit.scroll(v, W, H)
