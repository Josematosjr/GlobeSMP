class_name ItemCard
extends PanelContainer
## Describes the item under the mouse, on every screen. A control says what it holds with set_meta("item", id);
## slots answer for themselves. Nothing else is needed to get the card.

const WIDE := 270.0
const BIG := 48.0

var ui
var showing := "" ## what the card was built for
var bar_k := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60
	visible = false
	var s := Kit.box(Color(0.025, 0.04, 0.1, 0.97), 5, 12, Kit.LINE)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 8
	add_theme_stylebox_override("panel", s)

## [id, count, uses left] under the mouse, or null.
func under() -> Variant:
	if (ui.screen == null and ui.c.menu == null) or not ui.carry.is_empty() or not Controls.pointing(): return null
	var n: Node = Controls.pointed(get_viewport())
	for i in 4: # a label or picture inside a button counts as the button
		if n == null or n == ui.root: return null
		if n is Slot: return n.item()
		if n.has_meta("item"): return [n.get_meta("item"), 1, 0]
		n = n.get_parent()
	return null

func step() -> void:
	var s = under()
	if s == null or not Data.items.has(s[0]):
		visible = false
		return
	var key := "%s %d %s" % [s[0], s[2], ui.c.stats.get("mode") == "creative" or ui.c.role == "admin"]
	if key != showing:
		showing = key
		_build(s[0], int(s[2]))
	visible = true
	size = get_combined_minimum_size()
	var room: Vector2 = ui.root.size
	var m: Vector2 = Controls.mouse(ui.root)
	var on := Controls.pointed(get_viewport())
	if Controls.pad and on: m.x += on.size.x * 0.5 # beside what is chosen, not over it
	var p := m + Vector2(18, 14)
	if p.x + size.x > room.x - 6: p.x = m.x - size.x - 12 - (on.size.x if Controls.pad and on else 0.0)
	p.y = minf(p.y, room.y - size.y - (52 if Controls.pad else 6)) # a controller has a line with its buttons down there
	position = Vector2(maxf(6, p.x), maxf(6, p.y)).round()

func _build(id: String, left: int) -> void:
	for n in get_children():
		remove_child(n)
		n.queue_free()
	var it := Data.item(id)
	var names := Kit.col([Kit.sized(Kit.label(it.name, 16, Kit.TEXT, true), WIDE - BIG - 12), Kit.label(ItemInfo.kind(id), 12, Kit.ACCENT)], 0)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.get_child(0).add_theme_font_override("font", Kit.bold())
	var v := Kit.col([Kit.row([Kit.icon(Tex.icon(id), BIG), names], 12)], 8)
	var words := ItemInfo.about(id)
	if words != "": 
		var t := KeyText.new() # the buttons for when it is in the hand, not those of the inventory
		t.when = "foot"
		v.add_child(Kit.sized(t, WIDE))
		t.setup(words, 13, Kit.DIM, WIDE)
	var stats := ItemInfo.stats(id)
	if not stats.is_empty():
		var l := Kit.col([], 3)
		for s in stats: l.add_child(ItemInfo.line(s))
		v.add_child(l)
	if it.get("numbered", false) and left > 0: v.add_child(ItemInfo.line(["key", "Number %d" % left]))
	var full := int(it.get("durability", 0))
	if full > 0:
		if left < 0 or (left == 0 and not it.has("tank")): left = full
		bar_k = float(left) / full
		var bar := Kit.sized(Control.new(), WIDE, 4)
		bar.draw.connect(func():
			bar.draw_rect(Rect2(0, 0, WIDE, 4), Color(1, 1, 1, 0.12))
			bar.draw_rect(Rect2(0, 0, WIDE * bar_k, 4), Color.from_hsv(bar_k * 0.33, 0.75, 0.95)))
		v.add_child(Kit.col([ItemInfo.line(["fuel" if it.has("tank") else "durability", "%s left" % ItemInfo.amount(it, left) if it.has("tank") or it.has("gear") else ("%s of %s servings left" if it.has("serving") else "%s of %s uses left") % [Kit.commas(left), Kit.commas(full)]]), bar], 4))
	if ui.c.stats.get("mode") == "creative" or ui.c.role == "admin": v.add_child(Kit.label(id, 11, Color(Kit.DIM, 0.6)))
	_quiet(v)
	add_child(v)

## The card must never be what the mouse is over.
func _quiet(n: Node) -> void:
	if n is Control: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in n.get_children(): _quiet(q)
