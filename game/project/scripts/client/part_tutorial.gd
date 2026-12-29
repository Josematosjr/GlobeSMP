extends ClientPart
## The tutorial on the screen: the marker to the next thing (server/part_tutorial.gd says where), and the lines of the card.

const NEAR := 3.5 ## no marker in front of one's nose

func marks() -> Array:
	var t = c.ui.tut
	if t == null or not t.has("at") or t.at[0] != c.view.body or c.player.veh != "": return []
	var at: Vector3 = c.view.loc([t.at[1] + 0.5, t.at[2] + 1.1, t.at[3] + 0.5])
	var far: float = at.distance_to(c.player.l)
	return [] if far < NEAR else [{"name": t.at[4], "at": at, "dist": far, "main": true, "color": Kit.WARM}]

## One line for everything the step takes: picture, name, how it is made, how much of it is there.
static func rows(t: Dictionary, wide: float, short := false) -> Control:
	var l := []
	for q in t.get("rows", []):
		var done: bool = q.have >= q.n
		var name_ := Kit.label(q.name, 14, Kit.DIM if done else Kit.TEXT)
		var words := [name_]
		if q.how != "" and not short: words.append(Kit.label(q.how, 12, Kit.DIM))
		var line := Kit.row([Kit.icon(Tex.icon(q.icon), 24), Kit.grow(Kit.col(words, 0)), Kit.label("%d / %d" % [q.have, q.n], 14, Kit.GOOD if done else Kit.WARM)], 8)
		if done: line.get_child(0).modulate.a = 0.55
		l.append(line)
	var v := Kit.col(l, 5)
	v.custom_minimum_size.x = wide
	return v
