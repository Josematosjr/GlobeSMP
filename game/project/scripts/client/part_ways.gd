extends ClientPart
## Fighting styles on this side: the page "Fighting" of the journal, where one chooses a style, a title and the light of
## one's weapons. What a style does while fighting: part_combat.gd. Rules: scripts/ways.gd.

const NONE := {"way": "", "title": "", "look": "", "today": 0, "f": {"pts": {}, "cups": 0, "rate": Ranks.START, "games": 0, "golds": 0}}
var d := NONE

func reset() -> void: _wear(NONE)
func msg(kind: String, x: Variant) -> bool:
	if kind != "way": return false
	_wear(x)
	c.part("quests")._changed()
	return true

func _wear(x: Dictionary) -> void:
	d = x
	var l := []
	for q in Ways.looks(d.f): if q[0] == d.look and q[4]: l = [q[0], q[5]]
	c.player.avatar.set_shine(l)
	var rig = c.player.rig
	var col := Ways.color(d.look if l else "")
	rig.shine_long = l and l[1]
	if rig.shine == col: return
	rig.shine = col
	rig.take(rig.tool_id)

func title() -> Array:
	for t in Ways.titles(d.f): if t[0] == d.title: return [t[1], t[2]]
	return []

# ------------------------------------------------------------------ the page
func pages() -> Array: return [["fight", "Fighting", _page]]

func _page() -> Control:
	var v := Kit.col([Kit.label("A style changes how you fight, never how hard you hit. Each has a gift and a price, and you may change whenever you are not in a fight.", 14, Kit.DIM, true)], 10)
	var g := GridContainer.new()
	g.columns = 3
	for k in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 8)
	for w in Ways.LIST: g.add_child(_card(w))
	v.add_child(g)
	v.add_child(_choices("Title over your head", [["", "None", "#A9B4D0", "", true]] + Ways.titles(d.f).map(func(t): return [t[0], t[1], t[2], "", true]), d.title, "way_title", "Earned with practice, in tournaments, in the ranking and with six gold medals."))
	v.add_child(_choices("Light and ribbon of your weapons", [["", "That of the metal", "#A9B4D0", "", true]] + Ways.looks(d.f), d.look, "way_look", ""))
	return Kit.scroll(v, 1050, 520)

func _card(w: Dictionary) -> Control:
	var on: bool = d.way == w.id
	var col := Color(w.color)
	var pts: float = d.f.pts.get(w.id, 0)
	var n := Ways.level(pts)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Color(col, 0.2) if on else Kit.CARD, 6, 10, col if on else Color(Kit.LINE, 0.5)))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 6)
	bar.draw.connect(func():
		var a: float = Ways.LEVELS[n - 1] if n > 0 else 0.0
		var k: float = 1.0 if n >= Ways.LEVELS.size() else (pts - a) / (Ways.LEVELS[n] - a)
		bar.draw_rect(Rect2(Vector2.ZERO, bar.size), Color(1, 1, 1, 0.1))
		bar.draw_rect(Rect2(0, 0, bar.size.x * k, 6), col))
	var words := Kit.col([
		Kit.row([Kit.icon(Tex.icon(w.icon), 30), Kit.grow(Kit.col([Kit.head(w.name, 15, col.lightened(0.25)), Kit.label(Ways.NAMES[n], 12, Kit.DIM)], 0)), Kit.button("Chosen" if on else "Choose", func(): Net.act("way", ["" if on else w.id]), not on)], 8),
		_line("+", Kit.GOOD, w.gift), _line("-", Kit.WARM, w.price),
		Kit.label(w.how, 12, Kit.DIM, true), bar,
		Kit.label("%s: %d%s" % [w.act, int(pts), " of %d" % Ways.LEVELS[n] if n < Ways.LEVELS.size() else ""] + ("   Enough for today" if on and d.today >= Ways.DAILY else ""), 11, Kit.DIM, true)], 5)
	p.add_child(Kit.sized(words, 318))
	return p

func _line(mark: String, col: Color, t: String) -> Control:
	var m := Kit.sized(Kit.label(mark, 15, col), 10)
	m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return Kit.row([m, Kit.grow(Kit.label(t, 13, Kit.TEXT, true))], 6)

func _choices(head: String, list: Array, now: String, what: String, hint: String) -> Control:
	var line := HFlowContainer.new()
	for k in ["h_separation", "v_separation"]: line.add_theme_constant_override(k, 6)
	for q in list:
		var b := Kit.button(q[1], func(): Net.act(what, [q[0]]), q[0] == now)
		b.disabled = not q[4]
		b.tooltip_text = q[3]
		if q[4] and q[0] != now: b.add_theme_color_override("font_color", Color(q[2]))
		line.add_child(b)
	return Kit.col([Kit.head(head, 13, Kit.DIM), line] + ([Kit.label(hint, 12, Kit.DIM, true)] if hint else []), 5)
