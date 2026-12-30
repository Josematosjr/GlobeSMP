class_name GearMeters
extends Control
## What is left of the gear in use, in numbers and bars over the middle of the hotbar: fuel and heat of a jetpack, how long
## a glider still holds, height and speed on the way down, fuel of motor tools. Only while it matters.

const W := 300.0
const LINE := 21.0

var c ## the client
var rows: Array = [] ## [glyph, name, value, 0 to 1 or -1 without a bar, color]
var last := 0.0 ## seconds it still stays after landing
var show_ := 0.0

func setup(client) -> void:
	c = client
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_CENTER_BOTTOM)
	draw.connect(_paint)
	c.ui.hud.add_child(self)

## Seconds as somebody reads them.
static func clock(s: float) -> String: return "%d s" % ceili(s) if s < 90.0 else "%d min" % roundi(s / 60.0)

## How many more fillings are in the bag.
static func spare(inv: Array, it: Dictionary) -> int:
	var n := 0
	for cell in it.get("tank", {}): n += Game.count_of(inv, cell)
	return n

## Everything there is to know about it now. falling: blocks per second down, above: blocks of air under the feet.
static func read(worn: Variant, aloft: String, heat: float, hot: bool, vel: Vector3, above: float, inv: Array, free: bool) -> Array:
	var out := []
	var kind := Gear.kind_of(worn)
	if kind == "jet":
		var it: Dictionary = Data.item(worn[0])
		var k := clampf(float(worn[2]) / float(it.durability), 0.0, 1.0)
		var more := spare(inv, it)
		var t := "Empty" if int(worn[2]) <= 0 and not free else clock(float(worn[2]) / Gear.BURN)
		out.append(["fuel", "Fuel", t + ("   +%d %s" % [more, "cell" if more == 1 else "cells"] if more else ""), k, Kit.BAD if k < 0.2 else Kit.WARM])
		out.append(["light", "Heat", "Too hot" if hot else "%d%%" % roundi(heat * 100), heat, Kit.BAD if hot or heat > 0.8 else Kit.ACCENT])
	elif kind == "glider":
		var k := clampf(float(worn[2]) / float(Data.item(worn[0]).durability), 0.0, 1.0)
		out.append(["durability", "Wing", clock(float(worn[2])) + " of flight", k, Kit.BAD if k < 0.15 else Kit.GOOD])
	if aloft in ["glider", "chute"] or aloft == "" and kind != "jet":
		out.append(["speed", "Speed", "%d m/s%s" % [roundi(vel.length()), "   %s %d" % ["up" if vel.y > 0.0 else "down", roundi(absf(vel.y))] if absf(vel.y) >= 1.0 else ""], -1.0, Kit.TEXT])
	if aloft != "": out.append(["arrow", "Height", "%d m" % roundi(above) if above < 64.0 else "over 64 m", -1.0, Kit.TEXT])
	return out

## The tool in the hand that runs on cells.
static func tool_(s: Variant, inv: Array) -> Array:
	if s == null or not Data.item(s[0]).has("tank") or Gear.kind_of(s) != "": return []
	var it: Dictionary = Data.item(s[0])
	var k := clampf(float(s[2]) / float(it.durability), 0.0, 1.0)
	var more := spare(inv, it)
	return [["fuel", "Fuel", ("%d blocks" % int(s[2]) if int(s[2]) > 0 else "Empty") + ("   +%d %s" % [more, "cell" if more == 1 else "cells"] if more else ""), k, Kit.BAD if k < 0.2 else Kit.WARM]]

func step(dt: float, busy: bool) -> void:
	var p: Player = c.player
	var up: bool = p.veh == "" and (p.aloft in ["glider", "chute", "jet"] or p.falls and Gear.kind_of(p.worn()) != "")
	var kind := Gear.kind_of(p.worn())
	last = 3.0 if up else maxf(0.0, last - dt)
	var now_ := []
	if p.veh == "" and not busy and c.ui.hot.visible:
		if up or last > 0.0 and kind in ["jet", "glider"] or kind == "jet" and p.heat > 0.02: now_ = read(p.worn(), p.aloft, p.heat, p.hot, p.vel, p.above, c.inv, c.creative())
		else: now_ = tool_(c.inv[p.slot] if c.inv.size() > p.slot else null, c.inv)
	show_ = move_toward(show_, 1.0 if now_ else 0.0, dt * 5.0)
	visible = show_ > 0.0
	modulate.a = show_
	if now_: rows = now_
	if visible: queue_redraw()

func _paint() -> void:
	var f := get_theme_default_font()
	var h := rows.size() * LINE + 10.0
	var at := Vector2(-W / 2.0, -130.0 - h)
	draw_style_box(Kit.box(Color(c.ui.ground, 0.78), 5, 0, c.ui.edge), Rect2(at, Vector2(W, h)))
	for i in rows.size():
		var r: Array = rows[i]
		var y := at.y + 5.0 + i * LINE
		draw_texture_rect(Glyph.tex(r[0]), Rect2(at.x + 8, y + 2, 16, 16), false)
		draw_string(f, Vector2(at.x + 32, y + 15), Words.say(r[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.DIM)
		draw_string(f, Vector2(at.x + 82, y + 15), Words.say(r[2]), HORIZONTAL_ALIGNMENT_RIGHT, W - 92, 13, r[4] if r[4] == Kit.BAD else Kit.TEXT)
		if r[3] >= 0.0:
			draw_rect(Rect2(at.x + 82, y + 6, 88, 8), Color(0.02, 0.035, 0.09, 0.8))
			draw_rect(Rect2(at.x + 83, y + 7, 86 * r[3], 6), r[4])
