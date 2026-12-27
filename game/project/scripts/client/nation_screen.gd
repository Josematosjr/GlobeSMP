class_name NationScreen
extends RefCounted
## The screen behind N: a nation, its land and its people, or one's own plot. Pages on the left, what they hold on
## the right. Everything here only asks: Net.act("nation", [...]), the server decides (server/nations.gd).

const W := 760.0 ## the page
const H := 470.0
const ALONE := [["join", "flag", "Nations"], ["found", "star", "Found a nation"], ["land", "map", "My land"], ["plot", "home", "My plot"], ["guard", "armor", "Defenses"], ["forts", "games", "Fortresses"]]
const PAGES := [["over", "flag", "Overview"], ["people", "people", "People"], ["land", "map", "Territory"], ["guests", "pass", "Visitors"], ["guard", "armor", "Defenses"], ["forts", "games", "Fortresses"], ["others", "hands", "Diplomacy"], ["rules", "gear", "Settings"], ["plot", "home", "My plot"]]
const JOIN := {"open": "Anyone may join", "ask": "People ask, officers answer", "invite": "By invitation only"}
const BORDER := ["Anybody may come in.", "Anybody may come in. Sensors report who does.", "Only visa holders, friends and allies may come in.", "Only citizens, diplomats and allies may come in."]
const RELATION := {"neutral": "Neutral", "friendly": "Friendly", "allied": "Allied", "embargo": "Embargo"}
const LOOKS := {"neutral": Kit.DIM, "friendly": Color(0.5, 0.88, 0.5), "allied": Color(0.36, 0.88, 1.0), "embargo": Color(1.0, 0.42, 0.42)}

static var page := ""
static var guard := "" ## whose defenses the page shows: "n:<nation>" or "p:<player>"

var c
var root: PanelContainer
var side: VBoxContainer
var body: VBoxContainer
var note: Label
var map: LandMap
var map_side: VBoxContainer
var draft := {"shape": 0, "a": 18, "b": 0, "name": "", "tag": "", "gov": "Republic"} ## a nation about to be founded

func _init(client) -> void: c = client

func open() -> void:
	map = null
	root = Kit.panel(14)
	side = Kit.col([], 4)
	side.custom_minimum_size = Vector2(196, 0)
	body = Kit.col([], 10)
	body.custom_minimum_size = Vector2(W, H)
	note = Kit.label("", 14, Kit.WARM, true)
	note.custom_minimum_size = Vector2(W, 38)
	note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var line := ColorRect.new()
	line.color = Color(Kit.LINE, 0.5)
	line.custom_minimum_size.x = 1
	root.add_child(Kit.row([side, line, Kit.col([body, note], 4)], 14))
	c.ui.center(root)
	c.ui.refresh = refresh
	_draw()

## News of the server while this screen is open. Whoever is writing in a field is not disturbed.
func refresh() -> void:
	var f: Control = root.get_viewport().gui_get_focus_owner()
	if f is LineEdit or f is TextEdit: return
	if page == "land" and map != null and is_instance_valid(map):
		_side()
		_land_side()
	else: _draw()

## The answer of the server to what was asked here.
func says(t: String) -> void:
	if is_instance_valid(note): note.text = t

func act(a: Array) -> void:
	root.get_viewport().gui_release_focus()
	note.text = ""
	Net.act("nation", a)

func nation() -> Dictionary: return c.my_nation()
func role() -> int: return Nations.ROLES.find(nation().get("members", {}).get(c.my_id, {}).get("role", ""))
func can(what: String) -> bool: return role() >= int(nation().get("perm", {}).get(what, Nations.DOES[what]))
func my_plot() -> int: return c.land.held("p:" + c.my_id)

func go(to: String) -> void:
	page = to
	if to == "guard": _ask_guard(guard)
	note.text = ""
	_draw()

func _draw() -> void:
	var n := nation()
	var pages: Array = ALONE if n.is_empty() else PAGES
	if not pages.any(func(q): return q[0] == page): page = pages[0][0]
	_side()
	map = null
	Kit.clear(body)
	call("_page_" + page, body)

func _side() -> void:
	Kit.clear(side)
	var n := nation()
	if n.is_empty(): side.add_child(Kit.sized(Kit.col([Kit.head("Nations", 20), Kit.label("You belong to none yet", 13, Kit.DIM)], 0), 196, 56))
	else:
		var names := Kit.col([Kit.label(n.name, 17), Kit.label("%s  %s" % [n.tag, n.members.get(c.my_id, {}).get("role", "")], 13, Kit.DIM)], 0)
		names.get_child(0).clip_text = true
		names.get_child(0).custom_minimum_size.x = 138
		side.add_child(Kit.sized(Kit.row([Kit.icon(Crest.tex_of(n), 46), names], 10), 196, 56))
	for q in (ALONE if n.is_empty() else PAGES):
		var on: bool = q[0] == page
		var t: String = q[2]
		var many := 0
		if q[0] == "people" and can("invite"): many = n.get("asks", {}).size()
		if q[0] == "join": many = c.nations.values().filter(func(o): return o.get("invited", {}).has(c.my_id)).size()
		var b := Button.new()
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(196, 38)
		b.add_theme_stylebox_override("normal", Kit.box(Color(0.12, 0.36, 0.78, 0.9) if on else Color(Kit.CARD, 0.05), 5, 6, Kit.ACCENT if on else Color.TRANSPARENT))
		b.add_theme_stylebox_override("hover", Kit.box(Color(0.1, 0.2, 0.42, 0.95), 5, 6, Kit.GLOW))
		b.add_theme_stylebox_override("focus", Kit.box(Color.TRANSPARENT, 5, 6, Kit.GLOW))
		var r: HBoxContainer = c.ui.full(Kit.row([Kit.icon(Glyph.tex(q[1]), 18), Kit.label(t, 15)], 10))
		r.offset_left = 10
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if many > 0:
			r.add_child(Kit.space())
			r.add_child(Kit.label("%d  " % many, 15, Kit.WARM))
		for k in r.get_children(): k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(r)
		b.pressed.connect(func(): go(q[0]))
		side.add_child(b)

# ------------------------------------------------------------------ small pieces
func _head(t: String, more := "") -> Control:
	var v := Kit.col([Kit.head(t, 20)], 0)
	if more != "": v.add_child(Kit.label(more, 14, Kit.DIM, true))
	for l in v.get_children(): l.custom_minimum_size.x = W
	return v
func _part(t: String) -> Label: return Kit.head(t, 14, Kit.ACCENT)

## A line with a card behind it.
func _line(items: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 5, 7))
	var r := Kit.row(items, 10)
	for i in items: i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(r)
	return p

## One of several, side by side. `now` is lit, choosing another one calls f(value).
func _choice(options: Array, now_: Variant, f: Callable, on := true) -> HBoxContainer:
	var r := Kit.row([], 4)
	for o in options:
		var b := Kit.button(str(o[1]), func(): if o[0] != now_: f.call(o[0]), o[0] == now_)
		b.disabled = not on and o[0] != now_
		r.add_child(b)
	return r

func _switch(t: String, now_: bool, f: Callable, on := true) -> HBoxContainer:
	return Kit.row([Kit.sized(Kit.label(t, 15), 420), Kit.space(), _choice([[false, "Off"], [true, "On"]], now_, f, on)])

func _tile(icon: Texture2D, big: String, small: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 5, 12))
	p.add_child(Kit.row([Kit.icon(icon, 30), Kit.col([Kit.label(big, 19), Kit.label(small, 13, Kit.DIM)], 0)], 12))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p

static func when(until: int) -> String:
	if until == 0: return "no end"
	var h := int((until - Time.get_unix_time_from_system()) / 3600.0)
	if h < 0: return "ended"
	return "%d hours left" % (h + 1) if h < 47 else "%d days left" % roundi(h / 24.0)

## People and names to pick from: who is online and not on the list yet.
func _online(but: Array) -> Array:
	var out := []
	for q in c.ents.people.values(): if q.has("card") and q.card.id not in but: out.append(q.card)
	return out

## A field for a name, with the names of those who are online behind a click.
func _who(hint: String, but: Array, buttons: Array) -> Control:
	var f := Kit.field(hint, "", 220)
	var r := Kit.row([f], 6)
	for b in buttons: r.add_child(Kit.button(b[0], func(): if f.text.strip_edges() != "": b[1].call(f.text.strip_edges()), b.size() > 2))
	var names := Kit.row([], 4)
	for q in _online(but).slice(0, 6): names.add_child(Kit.button(q.name, func(): f.text = q.name))
	return Kit.col([r, names], 6) if names.get_child_count() else r

func _emblem_picker(e: Dictionary, changed: Callable) -> Control:
	var big := Kit.icon(Crest.tex(e.shape, e.a, e.b, 8), 112)
	var shapes := HFlowContainer.new()
	shapes.custom_minimum_size.x = 540
	var all := []
	var show := func():
		big.texture = Crest.tex(e.shape, e.a, e.b, 8)
		for q in all: q[0].icon = Crest.tex(q[1], e.a, e.b)
	for i in Crest.SHAPES.size():
		var b := Kit.button("", func():
			e.shape = i
			show.call()
			changed.call())
		b.icon = Crest.tex(i, e.a, e.b)
		b.custom_minimum_size = Vector2(42, 42)
		b.expand_icon = true
		b.add_theme_stylebox_override("normal", Kit.box(Kit.CARD, 4, 4))
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		all.append([b, i])
		shapes.add_child(b)
	var v := Kit.col([shapes], 8)
	for k in [["a", "Field"], ["b", "Sign"]]:
		var row := Kit.row([Kit.sized(Kit.label(k[1], 13, Kit.DIM), 44)], 3)
		for i in Look.DYES.size():
			var b := Button.new()
			b.focus_mode = Control.FOCUS_ALL
			b.custom_minimum_size = Vector2(21, 24)
			for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, Kit.box(Color(Look.DYES[i]), 3, 0, Kit.GLOW if s == "hover" else Color(1, 1, 1, 0.15)))
			b.pressed.connect(func():
				e[k[0]] = i
				show.call()
				changed.call())
			row.add_child(b)
		v.add_child(row)
	return Kit.row([big, v], 16)

# ------------------------------------------------------------------ without a nation
func _page_join(v: VBoxContainer) -> void:
	v.add_child(_head("Nations", "People who hold land together, with their own rules, treasury and colours. Joining takes a moment."))
	var list := Kit.col([], 6)
	var all: Array = c.nations.values()
	all.sort_custom(func(a, b): return [int(a.get("invited", {}).has(c.my_id)), a.members.size()] > [int(b.get("invited", {}).has(c.my_id)), b.members.size()])
	for o in all:
		var asked: bool = o.get("invited", {}).has(c.my_id)
		var wait_: bool = o.get("asks", {}).has(c.my_id)
		var how: String = o.get("join", "ask")
		var names := Kit.col([Kit.label("%s  [%s]" % [o.name, o.tag], 16), Kit.label("%s, led by %s, %d %s" % [o.gov, o.members[o.leader].name, o.members.size(), "citizen" if o.members.size() == 1 else "citizens"], 13, Kit.DIM)], 0)
		var r := [Kit.icon(Crest.tex_of(o), 38), names, Kit.space()]
		if asked:
			r.append(Kit.label("Invites you", 14, Kit.WARM))
			r.append(Kit.button("Join", func(): act(["join", o.id]), true))
			r.append(Kit.button("Decline", func(): act(["decline", o.id])))
		elif wait_:
			r.append(Kit.label("They will answer", 14, Kit.DIM))
			r.append(Kit.button("Take back", func(): act(["unask", o.id])))
		elif how == "open": r.append(Kit.button("Join", func(): act(["ask", o.id]), true))
		elif how == "ask": r.append(Kit.button("Ask to join", func(): act(["ask", o.id]), true))
		else: r.append(Kit.label("By invitation only", 14, Kit.DIM))
		list.add_child(_line(r))
	if all.is_empty(): list.add_child(Kit.label("Nobody has founded a nation yet. You could be the first.", 15, Kit.DIM))
	v.add_child(Kit.scroll(list, W, H - 70))

func _page_found(v: VBoxContainer) -> void:
	var cost := int(Data.rules.nation_create_cost)
	v.add_child(_head("Found a nation", "It costs %s. Each citizen lets it hold 500 by 500 blocks more." % Kit.money(cost)))
	var nm := Kit.field("Name", draft.name, 260)
	var tag := Kit.field("Tag, 2 to 4 letters", draft.tag, 170)
	nm.max_length = int(Data.rules.nation_name_length[1])
	tag.max_length = int(Data.rules.nation_tag_length[1])
	nm.text_changed.connect(func(t): draft.name = t)
	tag.text_changed.connect(func(t): draft.tag = t)
	var gov := OptionButton.new()
	for g in Data.rules.government_labels: gov.add_item(g)
	gov.selected = maxi(0, Data.rules.government_labels.find(draft.gov))
	gov.item_selected.connect(func(i): draft.gov = gov.get_item_text(i))
	v.add_child(Kit.row([nm, tag, gov]))
	v.add_child(_part("Emblem"))
	v.add_child(_emblem_picker(draft, func(): pass))
	var have := int(c.stats.get("credits", 0))
	var go_ := Kit.button("Found for %s" % Kit.money(cost), func(): act(["create", draft.name, draft.tag, draft.gov, draft.shape, draft.a, draft.b]), true)
	go_.disabled = have < cost
	v.add_child(Kit.space())
	v.add_child(Kit.row([Kit.label("You have %s." % Kit.money(have) + ("" if have >= cost else " Trade, quests and finds earn more."), 14, Kit.DIM), Kit.space(), go_]))

# ------------------------------------------------------------------ the nation
func _page_over(v: VBoxContainer) -> void:
	var n := nation()
	var big := Kit.icon(Crest.tex_of(n, 8), 92)
	v.add_child(Kit.row([big, Kit.col([Kit.head(n.name, 26), Kit.label("%s led by %s" % [n.gov, n.members[n.leader].name], 15, Kit.DIM), Kit.label("Founded %s" % Time.get_date_string_from_unix_time(int(n.founded)), 13, Kit.DIM)], 2)], 18))
	v.add_child(Kit.row([
		_tile(Glyph.tex("people"), str(n.members.size()), "citizen" if n.members.size() == 1 else "citizens"),
		_tile(Glyph.tex("map"), "%d of %d" % [ceili(c.land.held("n:" + n.id) / 4.0), _room()], "plots of land"),
		_tile(Glyph.tex("trade"), Kit.money(int(n.treasury)), "in the treasury"),
		_tile(Glyph.tex("box"), "%d%%" % int(n.tax), "of trade on its land")], 8))
	var amount := Kit.field("Credits", "", 120)
	var r := Kit.row([Kit.label("You have %s" % Kit.money(int(c.stats.get("credits", 0))), 14, Kit.DIM), Kit.space(), amount, Kit.button("Give to the treasury", func(): act(["deposit", int(amount.text)]), true)])
	if can("spend"): r.add_child(Kit.button("Take out", func(): act(["withdraw", int(amount.text)])))
	v.add_child(r)
	v.add_child(_part("Laws and news"))
	var laws := TextEdit.new()
	laws.text = n.laws
	laws.editable = role() == 2
	laws.placeholder_text = "Nothing written yet." if role() < 2 else "Write what everybody in the nation should know."
	laws.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	laws.custom_minimum_size = Vector2(W, 120)
	v.add_child(Kit.grow(laws, true))
	if role() == 2: v.add_child(Kit.row([Kit.space(), Kit.button("Save", func(): act(["laws", laws.text]), true)]))

func _room() -> int: return nation().members.size() * int(Data.rules.nation_plots_per_member)

func _page_people(v: VBoxContainer) -> void:
	var n := nation()
	v.add_child(_head("People"))
	var list := Kit.col([], 5)
	if can("invite") and not n.get("asks", {}).is_empty():
		list.add_child(_part("Ask to join"))
		for id in n.asks:
			list.add_child(_line([Kit.label(n.asks[id], 16), Kit.space(), Kit.button("Accept", func(): act(["accept", id]), true), Kit.button("Refuse", func(): act(["refuse", id]))]))
	list.add_child(_part("Citizens"))
	var ids: Array = n.members.keys()
	ids.sort_custom(func(a, b): return Nations.ROLES.find(n.members[a].role) > Nations.ROLES.find(n.members[b].role))
	for id in ids:
		var m: Dictionary = n.members[id]
		var here: bool = id == c.my_id or c.ents.people.values().any(func(q): return q.has("card") and q.card.id == id)
		var r := [Kit.icon(Glyph.tex("star" if m.role == "leader" else "armor" if m.role == "officer" else "people"), 20), Kit.label(m.name, 16), Kit.label(m.role + (", online" if here else ""), 13, Kit.GOOD if here else Kit.DIM), Kit.space()]
		if role() == 2 and id != c.my_id:
			r.append(Kit.button("Make citizen" if m.role == "officer" else "Make officer", func(): act(["role", id, "citizen" if m.role == "officer" else "officer"])))
			r.append(_sure("Make leader", func(): act(["role", id, "leader"])))
			r.append(_sure("Remove", func(): act(["role", id, "remove"])))
		list.add_child(_line(r))
	if can("invite"):
		list.add_child(_part("Invite somebody"))
		var but: Array = n.members.keys() + n.get("invited", {}).keys()
		for q in c.ents.people.values(): if q.has("card") and q.card.get("nation", "") != "": but.append(q.card.id)
		list.add_child(_who("Name of a player", but, [["Invite", func(t): act(["invite", t]), true]]))
		for id in n.get("invited", {}): list.add_child(_line([Kit.label(n.invited[id], 15), Kit.label("invited", 13, Kit.DIM), Kit.space(), Kit.button("Take back", func(): act(["uninvite", id]))]))
	v.add_child(Kit.scroll(list, W, H - 90))
	v.add_child(Kit.row([Kit.label(JOIN[n.get("join", "ask")] + ".", 14, Kit.DIM), Kit.space(), _sure("Leave %s" % n.name, func(): act(["leave"]))]))

## A button that asks once more before it does something that hurts.
func _sure(t: String, f: Callable) -> Button:
	var b := Kit.button(t, func(): pass)
	b.pressed.connect(func():
		if b.has_meta("sure"): f.call()
		else:
			b.set_meta("sure", true)
			b.text = "Really?"
			b.add_theme_color_override("font_color", Kit.BAD)
			b.get_tree().create_timer(3.0).timeout.connect(func():
				if not is_instance_valid(b): return
				b.remove_meta("sure")
				b.text = t
				b.remove_theme_color_override("font_color")))
	return b

func _page_guests(v: VBoxContainer) -> void:
	var n := nation()
	v.add_child(_head("Visitors", "Who may come to the land of %s, and what they may do there. Walking in makes nobody an enemy." % n.name))
	var lead := role() == 2
	var list := Kit.col([], 7)
	list.add_child(Kit.row([Kit.sized(Kit.label("Border", 15), 120), Kit.space(), _choice(range(4).map(func(i): return [i, Access.BORDERS[i]]), int(n.get("border", 0)), func(i): act(["set", "border", i]), lead)]))
	list.add_child(Kit.label(BORDER[int(n.get("border", 0))], 13, Kit.DIM))
	list.add_child(_switch("Active defense: turrets answer people who come in without leave", n.get("armed", false), func(on): act(["set", "armed", int(on)]), lead))
	for q in [["build", "Build and dig"], ["open", "Open chests and furnaces"], ["use", "Use doors and lamps"]]:
		var names := {Access.STRANGER: "Everybody", Access.GUEST: "Guests", Access.ALLY: "Allies", Access.MEMBER: "Citizens", Access.OFFICER: "Officers", Access.OWNER: "Leader"}
		list.add_child(Kit.row([Kit.sized(Kit.label(q[1], 15), 230), Kit.space(), _choice(Access.CHOICES[q[0]].map(func(l): return [l, names[l]]), Access.need("n:" + n.id, n, q[0]), func(l): act(["set", "perm", q[0], l]), lead)]))
	list.add_child(Kit.label("Guests: people with a visa and of friendly nations. Allies: diplomats and people of allied nations.", 13, Kit.DIM))
	if can("visa"):
		list.add_child(_part("Give a visa, or shut somebody out"))
		var days := {"n": 7}
		var pick := Kit.row([], 4)
		for d in [[1, "1 day"], [7, "7 days"], [30, "30 days"], [0, "No end"]]:
			var b := Kit.button(d[1], func(): pass)
			b.toggle_mode = true
			b.button_pressed = d[0] == days.n
			b.pressed.connect(func():
				days.n = d[0]
				for k in pick.get_children(): k.button_pressed = k == b)
			pick.add_child(b)
		var buttons := [["Give visa", func(t): act(["visa", t, days.n]), true], ["Ban", func(t): act(["ban", t])]]
		if lead: buttons.insert(1, ["Diplomat", func(t): act(["envoy", t])])
		list.add_child(pick)
		list.add_child(_who("Name of a player", n.members.keys(), buttons))
	for q in [["visas", "unvisa", "Visas", "End"], ["envoys", "unenvoy", "Diplomats", "End"], ["banned", "unban", "Not welcome", "Forgive"]]:
		if n.get(q[0], {}).is_empty(): continue
		list.add_child(_part(q[2]))
		for id in n[q[0]]:
			var e = n[q[0]][id]
			var r := [Kit.label(e.name if e is Dictionary else e, 15)]
			if e is Dictionary: r.append(Kit.label("%s, given by %s" % [when(int(e.until)), e.get("by", "")], 13, Kit.DIM))
			r.append(Kit.space())
			if can("visa") and (lead or q[0] != "envoys"): r.append(Kit.button(q[3], func(): act([q[1], id])))
			list.add_child(_line(r))
	v.add_child(Kit.scroll(list, W, H - 66))

func _page_others(v: VBoxContainer) -> void:
	var n := nation()
	v.add_child(_head("Diplomacy", "People of friendly nations count as guests, people of allied ones as allies. Under an embargo visas rest."))
	var list := Kit.col([], 6)
	for o in c.nations.values():
		if o.id == n.id: continue
		var theirs: String = o.relations.get(n.id, "neutral")
		var names := Kit.col([Kit.label("%s  [%s]" % [o.name, o.tag], 16), Kit.label("They are %s towards us" % theirs, 13, LOOKS[theirs])], 0)
		list.add_child(_line([Kit.icon(Crest.tex_of(o), 34), names, Kit.space(), _choice(RELATION.keys().map(func(k): return [k, RELATION[k]]), n.relations.get(o.id, "neutral"), func(k): act(["relation", o.id, k]), role() == 2)]))
	if list.get_child_count() == 0: list.add_child(Kit.label("There is no other nation yet.", 15, Kit.DIM))
	v.add_child(Kit.scroll(list, W, H - 66))

func _page_rules(v: VBoxContainer) -> void:
	var n := nation()
	var lead := role() == 2
	v.add_child(_head("Settings", "" if lead else "Only the leader can change these."))
	var list := Kit.col([], 9)
	if lead:
		var e := Crest.of(n).duplicate()
		var save := Kit.button("Use this emblem", func(): act(["set", "emblem", e.shape, e.a, e.b]), true)
		save.disabled = true
		list.add_child(_emblem_picker(e, func(): save.disabled = false))
		list.add_child(Kit.row([Kit.space(), save]))
	list.add_child(Kit.row([Kit.sized(Kit.label("New people", 15), 150), Kit.space(), _choice([["open", "Anyone may join"], ["ask", "On request"], ["invite", "Only by invitation"]], n.get("join", "ask"), func(k): act(["set", "join", k]), lead)]))
	var top := int(Data.rules.tax_max_percent)
	list.add_child(Kit.row([Kit.sized(Kit.label("Tax on trade on our land", 15), 230), Kit.space(), _choice([0, 5, 10, 15, 20].filter(func(t): return t <= top).map(func(t): return [t, "%d%%" % t]), int(n.tax), func(t): act(["set", "tax", t]), lead)]))
	for q in [["claim", "Claim and give up land"], ["invite", "Invite people, answer requests"], ["visa", "Give visas and ban"], ["spend", "Take from the treasury"]]:
		list.add_child(Kit.row([Kit.sized(Kit.label(q[1], 15), 260), Kit.space(), _choice([[0, "Citizens"], [1, "Officers"], [2, "Leader"]], int(n.get("perm", {}).get(q[0], Nations.DOES[q[0]])), func(l): act(["set", "perm", q[0], l]), lead)]))
	var gov := OptionButton.new()
	for g in Data.rules.government_labels: gov.add_item(g)
	gov.selected = maxi(0, Data.rules.government_labels.find(n.gov))
	gov.disabled = not lead
	gov.item_selected.connect(func(i): act(["set", "gov", gov.get_item_text(i)]))
	list.add_child(Kit.row([Kit.sized(Kit.label("It calls itself a", 15), 230), Kit.space(), gov]))
	v.add_child(Kit.scroll(list, W, H - 50))

# ------------------------------------------------------------------ land
func _page_land(v: VBoxContainer) -> void:
	var n := nation()
	var b: int = c.view.body
	if b < 0 or Space.flat(Data.planets[b]):
		v.add_child(_head("Territory" if not n.is_empty() else "My land", "Land can be claimed on every world. Stand on the ground there and open this page again."))
		_land_list(v)
		return
	map = LandMap.new()
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Kit.box(Color(0.01, 0.02, 0.05), 4, 1, Kit.LINE))
	frame.custom_minimum_size = Vector2(W - 222, H)
	frame.clip_contents = true
	frame.add_child(map)
	map_side = Kit.col([], 8)
	map_side.custom_minimum_size = Vector2(210, H)
	v.add_child(Kit.row([frame, map_side], 12))
	map.open(c, Nations.MANY if not n.is_empty() and can("claim") else 1)
	map.picked.connect(_land_side)
	_land_side()

func _key(col: Color, t: String) -> HBoxContainer:
	var q := Panel.new()
	q.add_theme_stylebox_override("panel", Kit.box(Color(col, 0.4), 2, 0, col))
	q.custom_minimum_size = Vector2(16, 16)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Kit.row([q, Kit.label(t, 13, Kit.DIM)], 8)

func _land_side() -> void:
	if map == null or not is_instance_valid(map): return
	Kit.clear(map_side)
	var v := map_side
	var n := nation()
	var me: String = "p:" + c.my_id
	var b: int = c.view.body
	var wide := func(l: Label) -> Label:
		l.custom_minimum_size.x = 210
		return l
	if n.is_empty(): v.add_child(Kit.head("My land", 18))
	else:
		v.add_child(Kit.head("Territory", 18))
		v.add_child(wide.call(Kit.label("%d of %d plots. 500 by 500 blocks for each citizen." % [ceili(c.land.held("n:" + n.id) / 4.0), _room()], 13, Kit.DIM, true)))
		v.add_child(_key(Color(n.color).lightened(0.15), n.name))
	v.add_child(_key(Kit.GOOD, "Your own plot"))
	v.add_child(_key(Kit.WARM, "Somebody else's"))
	var free := []
	var ours := []
	var mine := []
	var taken := ""
	for k in map.chosen:
		var o: String = c.land.of_plot(b, k)
		var no := _never(b, k)
		if o == me: mine.append(k)
		elif not n.is_empty() and (o == "n:" + n.id or "n:" + n.id in c.land.shared(b, k)): ours.append(k)
		elif o != "" or c.land.shared(b, k) != Plots.NOBODY: taken = "Belongs to %s." % c.holder(o).get("name", "somebody else") if o != "" else "Part of this plot is taken."
		elif no != "": taken = no
		else: free.append(k)
	v.add_child(Kit.space())
	var r := map.rect()
	if map.chosen.is_empty():
		v.add_child(wide.call(Kit.label("Mark a plot, or drag over several. Every plot is 64 by 64 blocks." if map.most > 1 else "Mark a plot. It is 64 by 64 blocks.", 14, Kit.TEXT, true)))
		v.add_child(Kit.keys("<<[key:RMB] move the map||>>", 13, Kit.DIM))
	if taken != "": v.add_child(wide.call(Kit.label(taken, 14, Kit.WARM, true)))
	if not n.is_empty() and can("claim"):
		if not free.is_empty():
			var held := ceili(c.land.held("n:" + n.id) / 4.0)
			var cost := maxi(0, free.size() - maxi(0, int(Data.rules.nation_free_plots) - held)) * int(Data.rules.plot_cost)
			v.add_child(wide.call(Kit.label("%s for %s" % ["1 free plot" if free.size() == 1 else "%d free plots" % free.size(), "nothing" if cost == 0 else Kit.money(cost) + " from the treasury (%s)" % Kit.money(int(n.treasury))], 14, Kit.TEXT, true)))
			v.add_child(Kit.button("Expand here", func(): act(["claim"] + r), true))
		if not ours.is_empty(): v.add_child(_sure("Give up %s" % ("this plot" if ours.size() == 1 else "%d plots" % ours.size()), func(): act(["unclaim"] + r)))
	if free.size() == 1 and map.chosen.size() == 1 and my_plot() == 0: v.add_child(Kit.button("Take as my own plot", func(): act(["plot"] + r.slice(0, 2)), n.is_empty()))
	elif free.size() == 1 and n.is_empty() and my_plot() > 0: v.add_child(wide.call(Kit.label("You have your plot. To move, give it up first. A nation can hold more.", 13, Kit.DIM, true)))
	if not mine.is_empty() or (map.chosen.is_empty() and my_plot() > 0):
		if not n.is_empty(): v.add_child(_sure("Give my plot to %s" % n.name, func(): act(["give"])))
		v.add_child(_sure("Give up my plot", func(): act(["unplot"])))
	for q in v.get_children(): if q is Button: q.clip_text = true

func _never(b: int, k: int) -> String:
	for i in 4:
		var no := Places.no_claim(b, Plots.px(k) * 64 + (i & 1) * 32 + 16, Plots.pz(k) * 64 + (i >> 1) * 32 + 16)
		if no != "": return no
	return ""

## Where all of it lies, for looking at it from the station.
func _land_list(v: VBoxContainer) -> void:
	for o in ["p:" + c.my_id, "n:" + nation().get("id", "")]:
		for b in Data.planets.size():
			var ks: PackedInt32Array = c.land.land(o, b)
			if not ks.is_empty(): v.add_child(_line([Kit.label("Your plot" if o[0] == "p" else nation().name, 15), Kit.space(), Kit.label("%s, %d %s" % [Data.planets[b].name, ks.size(), "plot" if ks.size() == 1 else "plots"], 14, Kit.DIM)]))

func _page_plot(v: VBoxContainer) -> void:
	var h: Dictionary = c.homes.get(c.my_id, {})
	var has := my_plot() > 0
	v.add_child(_head("My plot", "Your own land, with or without a nation. These people may build there and open your chests." if has else "One plot of 64 by 64 blocks is yours for free, anywhere that is not protected. Only you and people you trust can build there."))
	if not has:
		v.add_child(Kit.row([Kit.button("Choose it on the map", func(): go("land"), true), Kit.button("Take the plot I stand on", func(): act(["plot"]))]))
		return
	for b in Data.planets.size():
		var ks: PackedInt32Array = c.land.land("p:" + c.my_id, b)
		if not ks.is_empty(): v.add_child(Kit.label("%s, at %d, %d" % [Data.planets[b].name, Plots.at(ks[0]).x + 32, Plots.at(ks[0]).y + 32], 14, Kit.DIM))
	var list := Kit.col([], 7)
	list.add_child(_switch("All my friends may build here", h.get("friends", false), func(on): act(["pset", "friends", int(on)])))
	list.add_child(Kit.row([Kit.sized(Kit.label("Border", 15), 120), Kit.space(), _choice(range(4).map(func(i): return [i, Access.BORDERS[i]]), int(h.get("border", 0)), func(i): act(["pset", "border", i]))]))
	list.add_child(_switch("Active defense: turrets answer people who come in without leave", h.get("armed", false), func(on): act(["pset", "armed", int(on)])))
	list.add_child(_part("Trust somebody, or shut them out"))
	list.add_child(_who("Name of a player", [c.my_id] + h.get("trust", {}).keys(), [["Trust", func(t): act(["trust", t]), true], ["Shut out", func(t): act(["pban", t])]]))
	for q in [["trust", "untrust", "Trusted"], ["banned", "punban", "Shut out"]]:
		if h.get(q[0], {}).is_empty(): continue
		list.add_child(_part(q[2]))
		for id in h[q[0]]: list.add_child(_line([Kit.label(h[q[0]][id], 15), Kit.space(), Kit.button("Remove", func(): act([q[1], id]))]))
	v.add_child(Kit.scroll(list, W, H - 140))
	var foot := Kit.row([Kit.space()])
	if not nation().is_empty(): foot.add_child(_sure("Give it to %s and take a new one" % nation().name, func(): act(["give"])))
	foot.add_child(_sure("Give it up", func(): act(["unplot"])))
	v.add_child(foot)

# ------------------------------------------------------------------ defenses
func _ask_guard(o: String) -> void:
	var n := nation()
	guard = o if o != "" and (o == "p:" + c.my_id and my_plot() > 0 or not n.is_empty() and o == "n:" + n.id) else "p:" + c.my_id if n.is_empty() else "n:" + n.id
	Net.act("defense", [guard[0]])

func _page_guard(v: VBoxContainer) -> void:
	var n := nation()
	if guard == "": _ask_guard("")
	v.add_child(_head("Defenses", "Turrets, barriers and sensors stand on your land and mind only people without leave. They warn before they shoot."))
	var mine_: bool = guard[0] == "p"
	if not n.is_empty() and my_plot() > 0: v.add_child(_choice([["n:" + n.id, n.name], ["p:" + c.my_id, "My plot"]], guard, _guard_of))
	var d: Dictionary = c.part("defense").on
	if d.get("of", "") != guard:
		v.add_child(Kit.label("Nothing has answered yet. People who may build on this land can see its defenses.", 14, Kit.DIM, true))
		return
	var list: Array = d.list
	var few := func(k: String) -> int: return list.filter(func(q): return q[0] == k).size()
	v.add_child(Kit.row([
		_tile(Glyph.tex("damage"), str(few.call(Defense.TURRET)), "turrets"),
		_tile(Glyph.tex("light"), str(few.call(Defense.SENSOR)), "sensors"),
		_tile(Glyph.tex("armor"), str(int(d.walls)), "barriers"),
		_tile(Glyph.tex("fuel"), str(list.reduce(func(k, q): return k + int(q[4]), 0)), "shots loaded")], 8))
	var r: Dictionary = c.holder(guard)
	v.add_child(_switch("Active defense: turrets answer people who come in without leave", r.get("armed", false), func(on): act(["pset" if mine_ else "set", "armed", int(on)]), mine_ or role() == 2))
	var all := Kit.col([], 5)
	if list.is_empty() and d.walls == 0: all.add_child(Kit.label("Nothing stands here yet. Craft an auto turret, energy barriers or a sensor beacon at a workbench and put them on your land.", 14, Kit.DIM, true))
	for q in list:
		var state: int = q[5]
		var row := [Kit.icon(Tex.icon(q[0]), 26), Kit.sized(Kit.label(Data.blocks[Data.bid(q[0])].name, 15), 130), Kit.sized(Kit.label("%s, %d, %d" % [Data.planets[q[1]].name, q[2].x, q[2].z], 13, Kit.DIM), 170), Kit.space()]
		if q[0] == Defense.TURRET: row.append(Kit.label("%d shots" % q[4], 14, Kit.TEXT if q[4] > 0 else Kit.WARM))
		row.append(_share(q[3]))
		row.append(Kit.sized(Kit.label(Defense.STATE[state], 14, Kit.GOOD if state == Defense.READY else Kit.WARM), 110))
		all.add_child(_line(row))
	all.add_child(_part("What happened"))
	if d.book.is_empty(): all.add_child(Kit.label("All quiet. Sensors and turrets write down here who came.", 14, Kit.DIM))
	for e in d.book: all.add_child(Kit.row([Kit.sized(Kit.label(ago(int(e[0])), 13, Kit.DIM), 110), Kit.label(e[2], 14, {"down": Kit.BAD, "shot": Kit.WARM, "empty": Kit.WARM}.get(e[1], Kit.TEXT))], 10))
	v.add_child(Kit.scroll(all, W, H - (232 if not n.is_empty() and my_plot() > 0 else 192)))

func _guard_of(o: String) -> void:
	_ask_guard(o)
	_draw()

## Health as a short bar.
func _share(k: float) -> Control:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.max_value = 1.0
	p.value = k
	p.custom_minimum_size = Vector2(80, 8)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("background", Kit.box(Color(0, 0, 0, 0.45), 3))
	p.add_theme_stylebox_override("fill", Kit.box(Kit.GOOD if k > 0.5 else Kit.WARM if k > 0.2 else Kit.BAD, 3))
	return p

static func ago(t: int) -> String:
	var m := int((Time.get_unix_time_from_system() - t) / 60.0)
	return "just now" if m < 1 else "%d min ago" % m if m < 60 else "%d h ago" % (m / 60) if m < 2880 else "%d days ago" % (m / 1440)

# ------------------------------------------------------------------ fortresses, server/part_fort.gd
func _page_forts(v: VBoxContainer) -> void:
	v.add_child(_head("Fortresses", "A nation raises a war banner on its land, others may storm it. They fight over a copy with lent weapons: nobody loses land, blocks or belongings."))
	var n := nation()
	var ask := func(a: Array) -> void: Net.act("fort", a)
	var list := Kit.col([], 6)
	if n.has("fort"):
		list.add_child(_part("Your fortress"))
		var war: Dictionary = n.get("war", {})
		var more := Fort.left(war)
		list.add_child(Kit.row([_tile(Glyph.tex("armor"), str(int(war.get("held", 0))), "sieges held"), _tile(Glyph.tex("flag"), str(int(war.get("taken", 0))), "fortresses taken"), _tile(Glyph.tex("star"), Fort.title(war), "%d more for the next name" % more if more else "there is no higher name")], 8))
		var row := [Kit.icon(Crest.tex_of(n), 38), _twins(n.name, "Open to challenges" if n.fort.get("open", true) else "Takes no challenges"), Kit.space()]
		if can("claim"): row.append(Kit.button("Close it" if n.fort.get("open", true) else "Open it", func(): ask.call(["open", not n.fort.get("open", true)])))
		row.append(Kit.button("Drill against raiders", func(): ask.call(["drill"]), true))
		list.add_child(_line(row))
		var won := Kit.row([], 8)
		for q in war.get("prizes", []): if int(q.until) > Time.get_unix_time_from_system(): won.add_child(Kit.row([Kit.icon(Crest.tex(int(q.emblem.shape), int(q.emblem.a), int(q.emblem.b)), 24), Kit.label("%s, %s" % [q.name, when(int(q.until))], 13, Kit.DIM)], 6))
		if won.get_child_count(): list.add_child(Kit.row([Kit.label("Won crests on your banner:", 13, Kit.DIM), won], 10))
	elif not n.is_empty(): list.add_child(_line([Kit.icon(Glyph.tex("flag"), 26), _twins("Your nation has no fortress yet", "Make a War Banner at a crafting table and raise it on your nation's land.")]))
	list.add_child(_part("To storm"))
	list.add_child(_line([Kit.icon(Crest.tex(Fort.KEEP_CREST.shape, Fort.KEEP_CREST.a, Fort.KEEP_CREST.b), 38), _twins(Fort.KEEP, "Belongs to nobody. Alone or together against its guards, or in two teams."), Kit.space(), Kit.button("Play", func(): ask.call(["keep"]), true)]))
	var all: Array = c.nations.values().filter(func(o): return o.has("fort") and o.id != n.get("id", ""))
	all.sort_custom(func(a, b): return Fort.worth(a.get("war", {})) > Fort.worth(b.get("war", {})))
	for o in all:
		var war: Dictionary = o.get("war", {})
		var here: int = c.ents.people.values().filter(func(q): return q.has("card") and q.card.get("nation", "") == o.id).size()
		var r := [Kit.icon(Crest.tex_of(o), 38), _twins("%s  [%s]" % [o.name, o.tag], "%s, %d held, %d taken. %s" % [Fort.title(war), int(war.get("held", 0)), int(war.get("taken", 0)), "%d online to defend it" % here if here else "Only guards are there now"]), Kit.space()]
		if o.fort.get("open", true): r.append(Kit.button("Challenge", func(): ask.call(["challenge", o.id]), true))
		else: r.append(Kit.label("Takes no challenges", 14, Kit.DIM))
		list.add_child(_line(r))
	if all.is_empty(): list.add_child(Kit.label("No other nation has a fortress yet.", 14, Kit.DIM))
	v.add_child(Kit.scroll(list, W, H - 90))

func _twins(big: String, small: String) -> VBoxContainer: return Kit.col([Kit.label(big, 16), Kit.label(small, 13, Kit.DIM)], 0)
