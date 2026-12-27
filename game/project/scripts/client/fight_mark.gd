class_name FightMark
extends Control
## The marker by the crosshair: a sword that fills up after each hit. A hit does full damage once it is full.
## Also the health of what was hit last, how far a bow is drawn, ammunition, strength, effects, and where a blow came from.
## Damage itself is decided by the server (part_combat.gd), see Game.charge.

const SWORD := ["  #               ", "  ##              ", "################ ", "################", "################ ", "  ##              ", "  #               "]
const PX := 2.0 ## size of one pixel of the sword
const SHOWN := 2.5 ## seconds the health stays after a hit

var c
var foe := {} ## {id, hp, max, t}
var cross_t := 0.0 ## the little cross that says a hit has landed
var strong := false
var full_t := 9.0 ## seconds since the marker filled up
var last := []
var f ## part_combat.gd
var word := "" ## what became of a blow: "Parried"
var word_t := -9.0
var word_col := Color.WHITE
var no_t := 0.0 ## seconds a warning such as "No arrows" stays
var no_text := ""
var short := 0.0 ## the strength bar blinks: not enough of it
var blows: Array = [] ## [angle, when, colour] of what hit this player
var tired := 9.0 ## seconds since all strength was back
const WORDS := {"blocked": ["Blocked", Kit.DIM], "parried": ["Parried", Kit.GLOW], "broken": ["Guard broken", Kit.WARM], "dodged": ["Dodged", Kit.DIM]}

## From the server: [animal, damage, health left, full health, was it a full hit]
func hit(d: Array) -> void:
	foe = {"id": d[0], "hp": d[2], "max": maxf(1.0, d[3]), "was": foe.hp if foe.get("id") == d[0] else d[2] + d[1], "t": c.now}
	cross_t = 0.22
	strong = d[4] and d[5] not in ["blocked", "dodged", "parried"]
	if WORDS.has(d[5]): say(WORDS[d[5]][0], WORDS[d[5]][1])
	elif d[6]: say("Headshot", Kit.WARM)

func say(t: String, col: Color) -> void:
	word = t
	word_t = c.now
	word_col = col
func no(t: String) -> void:
	no_text = t
	no_t = 1.6
## Something hit this player from there.
func from(way: Vector3, how: String) -> void:
	if WORDS.has(how): say({"blocked": "Blocked", "parried": "Perfect block", "broken": "Guard broken"}.get(how, ""), WORDS[how][1])
	if way != Vector3.ZERO: blows.append([way, c.now, Kit.BAD if how in ["hit", "broken"] else Kit.GLOW])

func step(dt: float) -> void:
	var p: Player = c.player
	visible = p.veh == "" and c.ui.screen == null and p.view.body >= 0
	cross_t -= dt
	var k := p.charge()
	full_t = 0.0 if k < 1.0 else full_t + dt
	no_t = maxf(0.0, no_t - dt)
	short = maxf(0.0, short - dt)
	tired = 0.0 if f.vigor < Arms.WIND - 0.5 or f.guard else tired + dt
	while blows and c.now - blows[0][1] > 0.9: blows.pop_front()
	if not visible: return
	# drawn again only when something about it has changed
	var busy: bool = f.steady() or not f.lock.is_empty() or f.load or no_t > 0 or tired < 0.6 or blows or c.now - word_t < 1.0 or not f.fx.is_empty() or short > 0
	var now_ := [busy, p.held().get("id", ""), f.mag().n if p.held().has("ammo") else 0, c.inv.hash() if p.held().has("ammo") else 0, f.me.get("arrow"),snappedf(k, 0.02), full_t < 0.4, Game.is_weapon(p.held()), p.aim_ent.get("id", -1) if p.aim_ent.get("kind") in ["animal", "player"] else -1, cross_t > 0, not foe.is_empty() and c.now - foe.t < SHOWN]
	if now_ == last and not busy and cross_t <= 0 and not now_[-1] and full_t > 0.4: return
	last = now_
	queue_redraw()

func _draw() -> void:
	var p: Player = c.player
	var m := size / 2
	var k := p.charge()
	var it := p.held()
	var weapon := Game.is_weapon(it)
	var on_foe: bool = p.aim_ent.get("kind") in ["animal", "player"]
	# tools and bare hands only show it while they get ready, weapons always
	var alpha := 1.0 if k < 1.0 or on_foe else maxf(0.4 if weapon else 0.0, 1.0 - full_t * 2.5)
	if it.has("ammo") or Arms.throws(it): alpha = 0.0 # these have their own ring
	if k < 1.0 and not weapon and not on_foe and c.now - foe.get("t", -9.0) > 2.0: alpha = 0.0
	if alpha > 0.01: _sword(m + Vector2(-SWORD[2].length() * PX / 2, 13), k, alpha, on_foe)
	if on_foe and (k >= 1.0 or it.has("ammo")):
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: # corners close in: ready
			var o: Vector2 = m + s * (11.0 + 5.0 * maxf(0.0, 1.0 - full_t * 6.0))
			draw_line(o, o - Vector2(s.x * 5, 0), Kit.WARM, 2.0)
			draw_line(o, o - Vector2(0, s.y * 5), Kit.WARM, 2.0)
	if cross_t > 0:
		var col := Color(Kit.WARM if strong else Color.WHITE, clampf(cross_t * 8, 0, 1))
		var r := 7.0 if strong else 5.0
		for i in 4: draw_line(m + Vector2(4, 4).rotated(i * PI / 2), m + Vector2(4 + r, 4 + r).rotated(i * PI / 2), col, 2.5 if strong else 1.5)
	if not foe.is_empty() and c.now - foe.t < SHOWN and (not on_foe or p.aim_ent.id == foe.id): _health(m + Vector2(0, 45))
	_ring(m)
	_lock()
	_strength()
	_ammo(it)
	_ills()
	_from(m)
	var age: float = c.now - word_t
	if age < 1.0: _text(m + Vector2(0, 74 - 12.0 * minf(age * 5.0, 1.0)), word, 16, Color(word_col, clampf((1.0 - age) * 3.0, 0, 1)))
	if no_t > 0.0: _text(m + Vector2(0, 74), no_text, 16, Color(Kit.WARM, clampf(no_t * 2.0, 0, 1)))

func _sword(at: Vector2, k: float, alpha: float, hot: bool) -> void:
	var w: int = SWORD[2].length()
	var edge := k * w
	var col := (Kit.WARM if hot else Kit.TEXT) if k >= 1.0 else Kit.GLOW
	for pass_ in 2: # a dark rim first, so it can be read against snow and sky
		for y in SWORD.size():
			var x := 0
			while x < SWORD[y].length():
				if SWORD[y][x] != "#":
					x += 1
					continue
				var e := x
				while e < SWORD[y].length() and SWORD[y][e] == "#": e += 1
				var r := Rect2(at + Vector2(x, y) * PX, Vector2(e - x, 1) * PX)
				if pass_ == 0: draw_rect(r.grow(1.0), Color(0, 0, 0, 0.4 * alpha))
				else:
					draw_rect(r, Color(0.16, 0.2, 0.32, 0.8 * alpha))
					if edge > x: draw_rect(Rect2(r.position, Vector2(minf(edge, e) - x, 1) * PX), Color(col, alpha))
				x = e

func _health(at: Vector2) -> void:
	var age: float = c.now - foe.t
	var a := clampf((SHOWN - age) * 2.0, 0, 1)
	var box := Rect2(at - Vector2(45, 0), Vector2(90, 6))
	draw_rect(box.grow(1.5), Color(0, 0, 0, 0.55 * a))
	var now_: float = float(foe.hp) / foe.max
	var was: float = lerpf(float(foe.was) / foe.max, now_, clampf(age * 3.0 - 0.5, 0, 1))
	draw_rect(Rect2(box.position, Vector2(box.size.x * was, 6)), Color(1, 1, 1, 0.75 * a))
	draw_rect(Rect2(box.position, Vector2(box.size.x * now_, 6)), Color(Kit.BAD.lerp(Kit.GOOD, now_), a))

func _text(at: Vector2, t: String, big: int, col: Color, side := 0) -> void: # side: 0 in the middle, 1 to the right of it
	var font := Kit.bold()
	if side == 0: at.x -= font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x * 0.5
	draw_string_outline(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 5, Color(0, 0, 0, 0.65 * col.a))
	draw_string(font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, big, col)

## Four corners around whoever the eyes are kept on.
func _lock() -> void:
	if f.lock.is_empty(): return
	var at: Array = f._feet(f.lock)
	var cam: Camera3D = c.view.cam
	if at.is_empty() or cam.is_position_behind(at[0]): return
	var mid := cam.unproject_position(at[0] + Vector3(0, at[1] * 0.55, 0))
	var tall := absf(cam.unproject_position(at[0] + Vector3(0, at[1] * 1.05, 0)).y - cam.unproject_position(at[0]).y)
	var r := clampf(tall * 0.5, 14.0, 240.0)
	var arm := clampf(r * 0.25, 6.0, 20.0)
	for q in [[4.0, Color(0, 0, 0, 0.4)], [2.0, Kit.WARM]]:
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var o: Vector2 = mid + s * Vector2(r * 0.8, r)
			draw_polyline(PackedVector2Array([o - Vector2(s.x * arm, 0), o, o - Vector2(0, s.y * arm)]), q[1], q[0])

## Around the crosshair: how far something is drawn, or a weapon filled.
func _ring(m: Vector2) -> void:
	var k := 0.0
	var col := Kit.TEXT
	if f.load:
		k = clampf((c.now - f.load.from) / maxf(0.1, f.load.to - f.load.from), 0.0, 1.0)
		col = Kit.ACCENT
	elif f.draw > 0.0:
		k = f.drawn()
		if k >= 1.0: col = Kit.WARM
	if f.calm or c.now < f.riposte:
		var w := Color(Ways.of(f.way()).color)
		draw_arc(m, 24.0 + 2.0 * sin(c.now * 8.0), 0, TAU, 40, w, 2.5, true)
	if k <= 0.0: return
	draw_arc(m, 19.0, 0, TAU, 40, Color(0, 0, 0, 0.35), 5.0, true)
	draw_arc(m, 19.0, -PI / 2, -PI / 2 + TAU * k, 40, col, 3.0, true)

## A thin bar over the hot bar, only while some of it is gone.
func _strength() -> void:
	if tired > 0.6: return
	var k: float = clampf(f.vigor / Arms.WIND, 0.0, 1.0)
	var a := clampf((0.6 - tired) * 4.0, 0.0, 1.0)
	var box := Rect2(size.x / 2 - 110, size.y - 82, 220, 5)
	var col := Kit.BAD if k < 0.25 or short > 0.0 and fmod(short, 0.2) > 0.1 else (Kit.GLOW if f.guard else Kit.TEXT)
	draw_rect(box.grow(1.5), Color(0, 0, 0, 0.55 * a))
	draw_rect(Rect2(box.position + Vector2(box.size.x * (1.0 - k) * 0.5, 0), Vector2(box.size.x * k, 5)), Color(col, 0.95 * a))

## What is in the weapon and in the bag, right of the hot bar.
func _ammo(it: Dictionary) -> void:
	if not it.has("ammo") and not Arms.throws(it): return
	var at := Vector2(size.x / 2 + 262, size.y - 66)
	var bow := Arms.bow(it)
	var id: String = it.id if Arms.throws(it) else (f._any(it) if bow else (f.mag().ammo if f.mag().ammo != "" else f._any(it)))
	if id == "": id = it.ammo[0]
	draw_style_box(Kit.box(Color(c.ui.ground, 0.72), 5, 0, c.ui.edge), Rect2(at, Vector2(132, 48)))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect(Tex.icon(id), Rect2(at + Vector2(8, 8), Vector2(32, 32)), false)
	var have: int = Game.count_of(c.inv, id)
	var big := str(have)
	var small := ""
	if c.creative(): big = "-"
	elif Arms.shoots(it):
		big = str(f.mag().n)
		small = "/ %d" % (have * int(Data.item(id).get("rounds", 1)) + int(f.me.over.get(id, 0)))
	var low: bool = not c.creative() and (f.mag().n if Arms.shoots(it) else have) == 0
	_text(at + Vector2(48, 34), big, 24, Kit.BAD if low else Kit.TEXT, 1)
	if small: _text(at + Vector2(54 + Kit.bold().get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, 33), small, 14, Kit.DIM, 1)

## Fire, poison and the like, with the time that is left.
func _ills() -> void:
	var x: float = size.x / 2 - 250
	for e in f.fx:
		var k := Arms.effect(e)
		if k.is_empty(): continue
		var t: String = k.name
		var w := Kit.bold().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 30
		var r := Rect2(x, size.y - 148, w, 22)
		draw_style_box(Kit.box(Color(c.ui.ground, 0.72), 5, 0, Color(k.color)), r)
		draw_rect(Rect2(r.position + Vector2(7, 7), Vector2(8, 8)), Color(k.color))
		draw_string(Kit.bold(), r.position + Vector2(21, 16), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Kit.TEXT)
		x += w + 6

## A wedge on the side a blow came from.
func _from(m: Vector2) -> void:
	for b in blows:
		var way: Vector3 = b[0]
		var a: float = atan2(way.x, -way.z) + c.player.yaw - PI / 2
		var age: float = c.now - b[1]
		var out := 74.0 + 10.0 * minf(age * 6.0, 1.0)
		draw_arc(m, out, a - 0.32, a + 0.32, 14, Color(b[2], clampf((0.9 - age) * 2.0, 0, 0.85)), 7.0, true)
