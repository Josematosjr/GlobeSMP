class_name FightMark
extends Control
## The marker by the crosshair: a sword that fills up after each hit. A hit does full damage once it is full.
## Also the health of what was hit last. Damage itself is decided by the server (act_hit), see Game.charge.

const SWORD := ["  #               ", "  ##              ", "################ ", "################", "################ ", "  ##              ", "  #               "]
const PX := 2.0 ## size of one pixel of the sword
const SHOWN := 2.5 ## seconds the health stays after a hit

var c
var foe := {} ## {id, hp, max, t}
var cross_t := 0.0 ## the little cross that says a hit has landed
var strong := false
var full_t := 9.0 ## seconds since the marker filled up
var last := []

## From the server: [animal, damage, health left, full health, was it a full hit]
func hit(d: Array) -> void:
	foe = {"id": d[0], "hp": d[2], "max": maxf(1.0, d[3]), "was": foe.hp if foe.get("id") == d[0] else d[2] + d[1], "t": c.now}
	cross_t = 0.22
	strong = d[4]

func step(dt: float) -> void:
	var p: Player = c.player
	visible = p.veh == "" and c.ui.screen == null and p.view.body >= 0
	cross_t -= dt
	var k := p.charge()
	full_t = 0.0 if k < 1.0 else full_t + dt
	if not visible: return
	# drawn again only when something about it has changed
	var now_ := [snappedf(k, 0.02), full_t < 0.4, Game.is_weapon(p.held()), p.aim_ent.get("id", -1) if p.aim_ent.get("kind") == "animal" else -1, cross_t > 0, not foe.is_empty() and c.now - foe.t < SHOWN]
	if now_ == last and cross_t <= 0 and not now_[5] and full_t > 0.4: return
	last = now_
	queue_redraw()

func _draw() -> void:
	var p: Player = c.player
	var m := size / 2
	var k := p.charge()
	var it := p.held()
	var weapon := Game.is_weapon(it)
	var on_foe: bool = p.aim_ent.get("kind") == "animal"
	# tools and bare hands only show it while they get ready, weapons always
	var alpha := 1.0 if k < 1.0 or on_foe else maxf(0.4 if weapon else 0.0, 1.0 - full_t * 2.5)
	if k < 1.0 and not weapon and not on_foe and c.now - foe.get("t", -9.0) > 2.0: alpha = 0.0
	if alpha > 0.01: _sword(m + Vector2(-SWORD[2].length() * PX / 2, 13), k, alpha, on_foe)
	if k >= 1.0 and on_foe:
		for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: # corners close in: ready
			var o: Vector2 = m + s * (11.0 + 5.0 * maxf(0.0, 1.0 - full_t * 6.0))
			draw_line(o, o - Vector2(s.x * 5, 0), Kit.WARM, 2.0)
			draw_line(o, o - Vector2(0, s.y * 5), Kit.WARM, 2.0)
	if cross_t > 0:
		var col := Color(Kit.WARM if strong else Color.WHITE, clampf(cross_t * 8, 0, 1))
		var r := 7.0 if strong else 5.0
		for i in 4: draw_line(m + Vector2(4, 4).rotated(i * PI / 2), m + Vector2(4 + r, 4 + r).rotated(i * PI / 2), col, 2.5 if strong else 1.5)
	if not foe.is_empty() and c.now - foe.t < SHOWN and (not on_foe or p.aim_ent.id == foe.id): _health(m + Vector2(0, 45))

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
