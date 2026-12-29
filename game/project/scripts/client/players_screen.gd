class_name PlayersScreen
extends RefCounted
## The players (key Tab): who is on the server, the own nation and friends on the left, and on the right the profile of
## the one that was chosen, with everything one can do with them. Key I opens it with one's own profile.

const MONEY := [1, 10, 100, 1000]

static var tab := "server"
static var chosen := "" ## "": oneself
static var answer := {} ## what the server said to the last money that was sent, {"id", "ok", "text"}

var c
var ui: Ui
var head: Control
var list: VBoxContainer
var page: VBoxContainer
var much := 0 ## credits to send
var giving := false ## the page shows how much to send
var sure := false ## and asks once more
static var own := "" ## what one looks at of oneself: "", "rep" or "fight"
var shown := "?" ## what the page was made from

func _init(client) -> void:
	c = client
	ui = c.ui
	answer = {}

func open() -> void:
	head = Kit.row([], 0)
	list = Kit.col([], 5)
	page = Kit.col([], 10)
	Kit.grow(page, true)
	var lp := Kit.panel(16)
	lp.add_child(Kit.col([head, Kit.grow(Kit.scroll(list, 372, 0), true)], 12))
	var rp := Kit.panel(18)
	rp.add_child(page)
	ui.center(Kit.row([lp, Kit.grow(rp)], 12))
	ui.refresh = fresh
	_ask()
	fresh()

func _ask() -> void:
	c.part("plate").who = {}
	if chosen == "" or not card(chosen).is_empty(): c.part("plate").look_up(chosen)

# ------------------------------------------------------------------ who there is
func card(id: String) -> Dictionary:
	for q in c.ents.people.values(): if q.has("card") and q.card.id == id: return q.card
	return {}
func friend(id: String) -> String: ## "friend", "asked", "wants" or ""
	for f in c.friends: if f[0] == id: return f[2]
	return ""
func mate(id: String) -> Dictionary: return c.mates.get(card(id).get("peer", 0), {})

func name_of(id: String) -> String:
	if id == "": return c.my_name
	var k := card(id)
	if k: return k.name
	for f in c.friends: if f[0] == id: return f[1]
	return c.my_nation().get("members", {}).get(id, {}).get("name", "Somebody")

func where(id: String) -> String:
	if card(id).is_empty(): return "Not here now"
	return "Online" if mate(id).is_empty() else c.mate_where(mate(id)).replace("last seen", "Last seen")

func people(of: String) -> Array: ## ids, those who are here first
	var out := []
	match of:
		"server": for q in c.ents.people.values(): if q.has("card"): out.append(q.card.id)
		"nation": for id in c.my_nation().get("members", {}): if id != c.my_id: out.append(id)
		"friends": for f in c.friends: out.append(f[0])
	var by := {}
	for id in out: by[id] = [0 if friend(id) == "wants" else 1, int(card(id).is_empty()), name_of(id).to_lower()]
	out.sort_custom(func(a, b): return by[a] < by[b])
	return out

# ------------------------------------------------------------------ the list
func fresh() -> void:
	for n in head.get_children(): n.queue_free()
	var asks: int = c.friends.filter(func(f): return f[2] == "wants").size()
	head.add_child(Kit.tabs([["server", "Server", null, c.ents.people.size() + 1], ["nation", "Nation", null, 0], ["friends", "Friends", null, asks]], tab, func(to: String):
		tab = to
		fresh()))
	Kit.clear(list)
	if tab != "friends": list.add_child(_line(""))
	var all := people(tab)
	for id in all: list.add_child(_line(id))
	if all.is_empty():
		var text: String = {"server": "Nobody else is here right now.", "nation": "Nobody else is in your nation yet." if c.my_nation() else "You belong to no nation.", "friends": "No friends yet. Choose somebody on the server and add them. Friends see each other on every map and compass."}[tab]
		list.add_child(Kit.sized(Kit.label(text, 14, Kit.DIM, true), 0, 60))
		if tab == "nation" and not c.my_nation(): list.add_child(Kit.button("Look at the nations", func(): ui.open("nation")))
	_page()

func _line(id: String) -> Button:
	var k := card(id)
	var here := id == "" or not k.is_empty()
	var how := friend(id)
	var n: Dictionary = c.my_nation() if id == "" or c.my_nation().get("members", {}).has(id) else c.nations.get(k.get("nation", ""), {})
	var name_ := Kit.label(name_of(id), 15, Kit.ACCENT if id == "" else c.FRIEND if how == "friend" else Kit.TEXT if here else Kit.DIM)
	name_.clip_text = true
	var note := "You" if id == "" else "Wants to be friends" if how == "wants" else where(id)
	if tab == "nation" and id != "": note = "%s, %s" % [str(n.get("members", {}).get(id, {}).get("role", "")).capitalize(), note.to_lower() if note in ["Online", "Not here now"] else note]
	var under := Kit.label(note, 12, Kit.WARM if how == "wants" else Kit.DIM)
	under.clip_text = true
	var pic := Kit.icon(Crest.tex_of(n) if not n.is_empty() else Glyph.tex("people"), 28)
	pic.modulate.a = 1.0 if here else 0.45
	var dot := Control.new() # green: here now
	dot.custom_minimum_size = Vector2(8, 8)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func(): dot.draw_circle(Vector2(4, 4), 4, Kit.GOOD if here else Color(1, 1, 1, 0.14)))
	var words := Kit.col([name_, under], -2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var b := Kit.pick(Kit.row([pic, Kit.grow(words), dot], 11), id == chosen, func(): choose(id), 8)
	b.custom_minimum_size.y = 50
	if id == chosen: b.set_meta("first", true)
	return b

func own_page(to: String) -> void:
	own = to
	shown = "?"
	_page()

func choose(id: String) -> void:
	chosen = id
	own = ""
	giving = false
	sure = false
	much = 0
	answer = {}
	c.sfx.play("click", -14)
	_ask()
	fresh()

# ------------------------------------------------------------------ the one who was chosen
func _page() -> void:
	var who: Dictionary = c.part("plate").who
	var now := str([chosen, own, c.part("quests").show_rep, c.part("ways").d if own == "fight" else {}, who, friend(chosen), mate(chosen).is_empty(), card(chosen), c.my_nation().get("id", ""), giving, sure, much, answer, int(c.stats.get("credits", 0)) if giving else 0])
	if now == shown: return
	shown = now
	for n in page.get_children():
		page.remove_child(n)
		n.queue_free()
	var me := chosen == ""
	if me and own != "":
		page.add_child(Kit.row([Kit.head({"rep": "Badge and reputation", "fight": "Fighting style and title"}[own], 16), Kit.space(), Kit.button("Back", func(): own_page(""))], 10))
		page.add_child(Kit.grow(c.part("quests").reputation() if own == "rep" else c.part("ways").page(), true))
		return
	var k := card(chosen)
	var known: bool = who.has("facts") and who.id == (c.my_id if me else chosen)
	var top := {"id": c.my_id if me else chosen, "name": name_of(chosen), "tag": "", "rep": k.get("rep", [])}
	if me and known and who.show[1] > 0: top.rep = who.show
	top.title = c.part("ways").title() if me else k.get("title", [])
	var n: Dictionary = c.my_nation() if me or c.my_nation().get("members", {}).has(chosen) else c.nations.get(k.get("nation", ""), {})
	top.nation = n.get("id", "")
	var left := Kit.sized(Kit.col([], 10), 236)
	if me or k: left.add_child(Kit.sized(ui._portrait(k), 236, 250))
	left.add_child(c.part("plate").face(top))
	left.add_child(ui._with_badge(n, Kit.label(n.get("name", "Belongs to no nation"), 14, Kit.DIM)))
	if not me:
		var at := Kit.label(where(chosen), 14, Kit.DIM, true)
		left.add_child(at)
	left.add_child(Kit.space())
	for b in _buttons(me, n):
		b.custom_minimum_size.y = 38
		left.add_child(b)
	var right: Control
	if giving: right = _money()
	elif known: right = _facts(who, me)
	elif me or k: right = Kit.label("One moment...", 15, Kit.DIM)
	else: right = Kit.empty(Glyph.tex("time"), "Not here now", "What they have done shows while they are on the server.")
	page.add_child(Kit.grow(Kit.row([left, Kit.grow(right)], 22), true))

func _buttons(me: bool, n: Dictionary) -> Array:
	if me: return [Kit.button("Badge and reputation", func(): own_page("rep")), Kit.button("Fighting style and title", func(): own_page("fight"))]
	var out := []
	var how := friend(chosen)
	var may: bool = card(chosen) or how == "friend" or not n.is_empty() and n.get("id", "") == c.my_nation().get("id", "-")
	if how == "wants": out += ui._friend_buttons(chosen, how).filter(func(b): return b is Button)
	if may and not giving: out.append(Kit.button("Send money", func():
		giving = true
		answer = {}
		_page(), how != "wants"))
	out += ui._taxi_to(chosen, name_of(chosen), mate(chosen))
	if how != "wants": out += ui._friend_buttons(chosen, how).filter(func(b): return b is Button)
	return out

func _money() -> Control:
	var have := int(c.stats.get("credits", 0))
	var v := Kit.col([Kit.head("Send money to " + name_of(chosen), 16), Kit.label("You have " + Kit.money(have), 15, Kit.WARM)], 14)
	if answer.get("id", "") == chosen:
		v.add_child(Kit.row([Kit.icon(Glyph.tex("check" if answer.ok else "sos"), 24), Kit.grow(Kit.label(answer.text, 16, Kit.GOOD if answer.ok else Kit.BAD, true))], 10))
		v.add_child(Kit.row([Kit.sized(Kit.button("Send more" if answer.ok else "Try again", func():
			answer = {}
			_page()), 170, 42), Kit.sized(Kit.button("Done", _stop, true), 170, 42)], 8))
		return v
	var field := Kit.field("How much", str(much) if much else "", 236)
	field.max_length = 7
	field.add_theme_font_size_override("font_size", 24)
	var go := Kit.button("", func():
		if not sure:
			sure = true
		else:
			Net.act("send_money", [chosen, much])
			sure = false
			much = 0
			answer = {"id": chosen, "ok": true, "text": "Sending..."}
		_page(), true)
	var word := func():
		go.text = ("Yes, send %s to %s" if sure else "Send %s to %s") % [Kit.money(much), name_of(chosen)] if much > 0 else "Choose how much"
		go.disabled = much < 1 or much > have
	field.text_changed.connect(func(t: String):
		much = clampi(int(t), 0, 1000000)
		sure = false
		word.call())
	v.add_child(field)
	var more := Kit.row([], 6)
	for m in MONEY: more.add_child(Kit.sized(Kit.button("+" + Kit.commas(m), func():
		much = mini(much + m, mini(have, 1000000))
		sure = false
		_page()), 84, 42))
	more.add_child(Kit.sized(Kit.button("Clear", func():
		much = 0
		sure = false
		_page()), 84, 42))
	v.add_child(more)
	word.call()
	go.set_meta("first", sure)
	v.add_child(Kit.row([Kit.grow(Kit.sized(go, 0, 46)), Kit.sized(Kit.button("Back", _stop), 110, 46)], 8))
	v.add_child(Kit.label("It leaves your account at once and can't be taken back." + ("" if card(chosen) else " They get it when they come back."), 13, Kit.DIM, true))
	return v

func _stop() -> void:
	giving = false
	sure = false
	much = 0
	answer = {}
	_page()

func _facts(who: Dictionary, me: bool) -> Control:
	var facts := GridContainer.new()
	facts.columns = 2
	for k in ["h_separation", "v_separation"]: facts.add_theme_constant_override(k, 6)
	for f in who.facts:
		var box := Kit.card(8)
		var words := Kit.col([Kit.label(str(f[2]), 16), Kit.label(f[1], 12, Kit.DIM)], -2)
		box.add_child(Kit.row([Kit.icon(Glyph.tex(f[0] if Glyph.ART.has(f[0]) else "star"), 24), words], 11))
		facts.add_child(Kit.grow(box))
	var known := Kit.col([], 7)
	for k in Repute.paths:
		var at := int(who.rep.get(k, 0))
		if at < 1: continue
		var q: Dictionary = Repute.paths[k]
		known.add_child(Kit.row([Kit.icon(Glyph.tex(q.icon), 24), Kit.sized(Kit.label(q.name, 15, Color(q.color)), 120), c.part("plate")._steps(at, Color(q.color)), Kit.label("Lv. %d" % at, 14)], 11))
	if known.get_child_count() == 0: known.add_child(Kit.label("Not known for anything yet. Quests, discoveries, photographs and helping others change that.", 14, Kit.DIM, true))
	var v := Kit.col([Kit.head("Known as", 14), known, Kit.sized(Control.new(), 0, 2), Kit.head("What you have done" if me else "What they have done", 14), facts], 9)
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_right", 12)
	room.add_child(v)
	return Kit.scroll(room, 0, 0)
