class_name RideScreen
extends RefCounted
## Where to? The page of the Work screen on which a taxi is called: friends, home, the station, the nearest office and
## places, with a field to search in, or a click on the map. On the way it chooses another place to go to.
## What stands in the list is {"id": what the server is asked for (server/part_ride.gd), "name", "text", "icon" (a name of Badge), "to": a stop}.

const LIST := 740.0
var c
var ride ## part_ride.gd
var work: JobsScreen
var list: VBoxContainer
var side: VBoxContainer
var scroll: ScrollContainer
var rows := [] ## what the list shows now
var pick := "" ## id
var search := ""
var call_: Button ## the one that calls the taxi

func draw(screen: JobsScreen, body: VBoxContainer) -> void:
	work = screen
	c = screen.c
	ride = c.part("ride")
	list = Kit.col([], 5)
	side = Kit.col([], 10)
	side.custom_minimum_size.x = 350
	var f := Kit.field("Where to?  A friend, a town, a place", search, 340)
	f.text_changed.connect(func(t):
		search = t
		_list())
	f.text_submitted.connect(func(_t): main())
	var map := Kit.button("Choose on the map", func(): c.ui.open("map"))
	map.icon = Glyph.tex("map")
	map.expand_icon = true
	map.custom_minimum_size.x = 200
	map.add_theme_constant_override("icon_max_width", 18)
	scroll = Kit.scroll(list, LIST, 450)
	body.add_child(Kit.row([Kit.col([Kit.row([Kit.grow(f), map], 8), scroll], 10), Kit.grow(side)], 18))
	_list()

# ------------------------------------------------------------------ what there is to choose
func here() -> Dictionary: return ride.from()

func _goals() -> Array:
	var at := here()
	var w: String = Data.planets[at.b].id
	var out := [["Friends", _friends()]]
	var own := []
	if c.home.has("pos"): own.append({"id": "home", "name": "Home", "text": "Where you wake up", "icon": "bed", "to": ride.spot("Home", int(c.home.b), c.home.pos)})
	if w != "meridian": own.append({"id": "station", "name": "Meridian Station", "text": "Shops, landing pads and gates to other worlds", "icon": "orbits", "to": Jobs.station()})
	var o := office()
	if not o.is_empty(): own.append(o)
	out.append(["For you", own])
	var l := []
	if w != "meridian":
		var near := Jobs.served(w).filter(func(p): return p.kind in ["town", "city", "settlement", "landmark"]).map(place)
		near.sort_custom(func(a, b): return Jobs.away(at, a.to) < Jobs.away(at, b.to))
		out.append(["Places close by", near.filter(func(q): return Jobs.away(at, q.to) > 300.0).slice(0, 8)])
	for id in Jobs.HOME: if id not in [w, "meridian"]:
		var towns := Jobs.served(id).filter(func(p): return p.kind in ["town", "city"])
		if towns.is_empty(): towns = Jobs.served(id)
		l.append_array(towns.slice(0, 3 if id in ["earth", "oruna"] else 1).map(place))
	out.append(["Other worlds", l])
	return out

func _friends() -> Array:
	var out := []
	for peer in c.mates:
		var m: Dictionary = c.mates[peer]
		var who: Dictionary = c.ents.people.get(peer, {})
		if not who.has("card") or m.has("last") and not c.is_mate(who.card): continue
		var q := {"id": "friend:" + who.card.id, "name": who.card.name, "icon": "friend", "color": c.FRIEND}
		if m.has("last"): q.no = "There is a bounty on them. Nobody knows where they are."
		elif m.b < 0: q.no = "Out in space. Try again when they have landed."
		elif Data.planets[m.b].kind == "belt": q.no = "On an asteroid. Taxis don't land there."
		else: q.to = ride.spot(who.card.name, m.b, m.pos)
		out.append(q)
	return out

## The way to work costs nothing on the same world.
func office() -> Dictionary:
	for q in work.part.offices():
		if q.far < 0.0 or q.o.has("at"): return {}
		var d: Dictionary = work.part.desk(q.o)
		return {"id": "office:" + q.o.id, "name": q.o.name, "text": "The nearest Meridian office: the way to work is free", "icon": "taxi", "free": true, "to": ride.spot(q.o.name, here().b, [d.x, 0.0, d.z])} if q.far > 80.0 else {}
	return {}

func place(p: Dictionary) -> Dictionary: return {"id": p.id, "name": p.name, "text": MapView.WORDS.get(p.kind, "Place"), "icon": Badge.of(p.kind, "nature" if p.get("natural", false) else "monument"), "to": Jobs.stop(p)}

func _found() -> Array:
	var t := search.strip_edges().to_lower()
	var hit := func(q): return t in str(q.name).to_lower()
	var out := []
	for g in _goals().slice(0, 2): out.append_array(g[1].filter(hit))
	var at := here()
	var l := []
	for id in Jobs.HOME: if id != "meridian": l.append_array(Jobs.served(id).filter(hit).map(place))
	for q in l: q.sort = [int(q.to.b) != int(at.b), Jobs.away(at, q.to)]
	l.sort_custom(func(a, b): return a.sort < b.sort)
	return [["Found" if out or l else "Nothing by that name. Try the map.", out + l.slice(0, 30)]]

func _list() -> void:
	Kit.clear(list)
	rows = []
	for g in (_goals() if search.strip_edges() == "" else _found()):
		if g[1].is_empty() and g[0] in ["For you", "Other worlds", "Places close by"]: continue
		list.add_child(Kit.head(g[0], 13, Kit.ACCENT))
		if g[1].is_empty() and g[0] == "Friends": list.add_child(Kit.label("Nobody is around right now. Friends and people of your nation are listed here.", 13, Kit.DIM, true))
		for q in g[1]:
			rows.append(q)
			list.add_child(_row(q))
	if not rows.any(func(q): return q.id == pick): pick = next((func(q): return not q.has("no"))) if ride.state() != "ride" or search.strip_edges() else "" # on the way nothing changes by itself
	_mark()
	_side()

func next(ok: Callable) -> String:
	for q in rows: if ok.call(q): return q.id
	return ""
func chosen() -> Dictionary:
	for q in rows: if q.id == pick: return q
	return {}

func _row(q: Dictionary) -> Button:
	var b := Kit.button("", func():
		if q.has("no"): work.no(q.no)
		else: _choose(q.id))
	b.custom_minimum_size = Vector2(0, 50)
	var far := ""
	if q.has("to"): far = Ui.dist_text(Jobs.away(here(), q.to)) if int(q.to.b) == int(here().b) else (str(Data.planets[int(q.to.b)].name) if q.id != "station" else "")
	var sub: String = q.get("no", ", ".join([q.get("text", ""), far].filter(func(t): return t != "")))
	var words := Kit.col([Kit.label(q.name, 15, q.get("color", Kit.TEXT)), Kit.label(sub, 12, Kit.DIM)], 0)
	for l in words.get_children(): l.clip_text = true
	var line := Kit.row([Badge.icon(q.icon, 34), Kit.grow(words), Kit.label("" if q.has("no") else price(q), 15, Kit.GOOD if q.has("free") else Kit.WARM)], 12)
	b.add_child(c.ui.full(line))
	line.offset_left = 14
	line.offset_right = -14
	line.offset_top = 5
	for n in [line, words] + line.get_children() + words.get_children(): n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("id", q.id)
	return b

func cost(q: Dictionary) -> int: return 0 if q.get("free", false) else ride.fare(q.to)
func price(q: Dictionary) -> String: return "Free" if cost(q) == 0 else Kit.money(cost(q))

func _choose(id: String) -> void:
	pick = id
	c.sfx.play("click", -10)
	work.note.text = ""
	_mark()
	_side()
	if Controls.pad: _to_button.call_deferred()

## With a controller a choice in the list leads on to the button that calls, so the next press does it.
func _to_button() -> void:
	await c.get_tree().process_frame
	if is_instance_valid(call_) and call_.is_visible_in_tree(): c.controls.pointer.choose(call_)

func _mark() -> void:
	for b in list.get_children(): if b is Button:
		b.set_meta("first", b.get_meta("id") == pick)
		if b.get_meta("id") == pick: b.add_theme_stylebox_override("normal", Kit.box(Kit.CARD_HI, 6, 8, Kit.GLOW))
		else: b.remove_theme_stylebox_override("normal")

# ------------------------------------------------------------------ the driver, the fare and the button
func _side() -> void:
	Kit.clear(side)
	if ride.state() != "": side.add_child(_driver())
	var q := chosen()
	var why: String = ride.cant()
	if not q.is_empty() and q.has("to") and ride.state() in ["", "ride"]:
		var riding: bool = ride.state() == "ride"
		var min_ := ceili(ride.time(q.to) / 60.0)
		var more := maxi(0, cost(q) - int(ride.now.get("pay", 0))) if riding else cost(q)
		var info := [Kit.label("To", 13, Kit.DIM), Kit.label(q.name, 21, Kit.TEXT, true), Kit.label(Data.planets[int(q.to.b)].name, 14, Kit.DIM), work._rule(),
			work._sum("trade", "Extra fare" if riding else "Fare", ("Nothing" if riding else "Free") if more == 0 else Kit.money(more)), work._sum("time", "On the way", "about %d min" % min_)]
		if more > int(c.stats.get("credits", 0)) and why == "": why = "You have %s." % Kit.money(int(c.stats.get("credits", 0)))
		side.add_child(work._box(info, 350.0))
		var b := Kit.sized(Kit.button("Go there instead" if riding else "Call a taxi", main, true), 0, 48) as Button
		call_ = b
		b.disabled = why != ""
		side.add_child(Kit.row([work._cap("Enter"), Kit.grow(b)], 10))
		if why: side.add_child(Kit.label(why, 14, Kit.WARM, true))
		elif not riding: side.add_child(Kit.label("It picks you up right where you are. A player on duty may take the call, otherwise Meridian sends a driver.", 13, Kit.DIM, true))
	if q.is_empty() and ride.state() == "ride": side.add_child(Kit.label("Somewhere else after all? Choose another place on the left or on the map, your driver turns around.", 14, Kit.DIM, true))
	if is_instance_valid(work.note):
		if work.note.get_parent(): work.note.get_parent().remove_child(work.note)
		side.add_child(work.note)

func _driver() -> Control:
	var d: Dictionary = ride.now
	var text: String = {"ask": "Players on duty are asked first.", "come": "is on the way to you.", "here": "is here and waits for you.", "ride": "drives you.", "there": "You have arrived."}[d.state]
	var out := []
	if d.has("who"):
		var words := Kit.col([Kit.label(d.who.name, 17), Kit.label(text, 14, Kit.DIM, true)], 2)
		out.append(Kit.row(([Bust.of(TaxiRide.look(d.who), 84, 84)] if d.who.has("species") else []) + [Kit.grow(words)], 12))
	else: out.append(Kit.label(text, 15, Kit.TEXT, true))
	if d.has("to"): out.append(work._sum("taxi", "To " + d.to.name, "Free" if int(d.pay) == 0 else Kit.money(int(d.pay))))
	var foot := Kit.row([], 8)
	if d.state == "here" and d.get("npc", false): foot.add_child(Kit.row([work._cap("Enter"), Kit.sized(Kit.button("Get in", main, true), 120, 42)], 8))
	if d.state in ["ask", "come", "here"]: foot.add_child(Kit.row([work._cap("X"), Kit.button("Call it off", off)], 8))
	if foot.get_child_count(): out.append(foot)
	return work._box(out, 350.0, Kit.WARM)

func off() -> void: if ride.state() in ["ask", "come", "here"]: Net.act("jobs_unhail", [])

func main() -> void:
	var q := chosen()
	match ride.state():
		"here":
			if ride.now.get("npc", false):
				Net.act("ride_in", [])
				c.ui.close()
		"", "ride":
			if q.has("to") and ride.cant() == "": ride.call_to(q.id)

func key(k: Key) -> bool:
	if k in [KEY_ENTER, KEY_KP_ENTER]: main()
	elif k in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
		var l := rows.filter(func(q): return not q.has("no"))
		if l.is_empty(): return true
		var i := posmod(l.map(func(q): return q.id).find(pick) + (1 if k in [KEY_DOWN, KEY_S] else -1), l.size())
		_choose(l[i].id)
		for b in list.get_children(): if b is Button and b.get_meta("id") == pick: scroll.ensure_control_visible(b)
	elif k == KEY_X: off()
	else: return false
	return true
