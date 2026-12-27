class_name DishView
extends Control
## The menu of a restaurant, held by somebody who just sat down at one of its tables. A press on a line orders it.

var c
var house := {}
var rows := [] ## the buttons, one for each dish

func open(client, h: Dictionary, waiter: String) -> void:
	c = client
	house = h
	set_anchors_preset(PRESET_FULL_RECT)
	var list := Kit.col([], 6)
	var menu := Dine.menu(h.id)
	var money: int = c.stats.get("credits", 0)
	for i in menu.size():
		var d: Array = menu[i]
		var can: bool = c.creative() or money >= int(d[2])
		var words := Kit.col([Kit.label(d[0], 17), Kit.label(d[4], 13, Kit.DIM)], 1)
		var line := Kit.row([Kit.icon(Tex.icon(d[1]), 40), Kit.grow(words), Kit.label("+%d" % int(d[3]), 14, Kit.GOOD), Kit.icon(Glyph.tex("food"), 18), Kit.sized(Kit.label(Kit.money(int(d[2])), 17, Kit.WARM if can else Kit.DIM), 62)], 12)
		var b := Kit.button("", _order.bind(i))
		b.custom_minimum_size = Vector2(560, 58)
		b.disabled = not can
		b.set_meta("id", d[0])
		words.size_flags_vertical = SIZE_SHRINK_CENTER
		line.set_anchors_preset(PRESET_FULL_RECT)
		line.offset_left = 14
		line.offset_right = -14
		b.add_child(line)
		for n in [line, words] + line.get_children() + words.get_children(): n.mouse_filter = MOUSE_FILTER_IGNORE
		list.add_child(b)
		rows.append(b)
	var p := Kit.panel(20)
	p.add_child(Kit.col([Kit.row([Kit.head(h.name.to_upper(), 21, Kit.WARM), Kit.space(), Kit.keys("[key:Esc] Close", 14, Kit.DIM)], 14),
		Kit.label("%s brings it to your table." % waiter if waiter else str(h.text), 15, Kit.DIM), list, Kit.row([Kit.label("You have %s" % Kit.money(money), 15, Kit.WARM), Kit.space()])], 12))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.add_child(p)
	add_child(cc)

func _order(i: int) -> void:
	Net.act("dine_order", [i])
	c.sfx.play("pop", -8)
	c.show_menu(null)

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or (e.physical_keycode if e.physical_keycode else e.keycode) not in [KEY_ESCAPE, KEY_E]: return
	get_viewport().set_input_as_handled()
	c.show_menu(null)
