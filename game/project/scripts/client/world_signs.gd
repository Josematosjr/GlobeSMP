class_name WorldSigns
extends RefCounted
## Draws what `c.markers()` returns: a badge above every goal, vehicle, friend and world, with its name beside it,
## the same badges on the compass, and at the edge of the screen for friends one can't see from a ship.
## A marker is {"name", "at", "dist", "color"}, and if it likes "sign" (a name of Badge), "main" (what the player is busy
## with), "mate" (a friend) and "wide" (how large a world looks, as a sine: its sign stands above it, not on it).

const TIP := 1.34 ## from the middle of a badge to its point, in radii
const DIM := Color(0.8, 0.87, 0.98)

var c
var lifts := {} ## name -> how far its sign is raised now, because another one stands in front
var _seen := 0.0

func _init(client) -> void: c = client

static func sign_of(m: Dictionary) -> String: return Badge.of(m.get("sign", ""), "goal" if m.get("main", false) else "spot")
## Worlds have the colours of their own signs, everything else brings one.
static func ring(m: Dictionary) -> Color: return Color.TRANSPARENT if m.has("wide") and not m.get("main", false) else m.get("color", Color.TRANSPARENT)
static func rank(m: Dictionary) -> int: return 0 if m.get("main", false) else (1 if m.get("mate", false) else (3 if m.has("wide") else 2))
static func _first(a: Dictionary, b: Dictionary) -> bool: return rank(a) < rank(b) if rank(a) != rank(b) else (a.dist < b.dist if a.dist != b.dist else str(a.name) < str(b.name))

func draw(on: Control) -> void:
	Badge.smooth(on)
	var cam: Camera3D = c.view.cam
	var list: Array = c.markers()
	list.sort_custom(_first)
	var step := clampf((c.now - _seen) * 9.0, 0.0, 1.0)
	_seen = c.now
	var busy: Array[Rect2] = [] # badges and what is written beside them; nothing else goes there
	if c.player.veh != "" and c.player.dash: busy.append_array(c.player.dash.signs) # home and the job have theirs already
	var out := []
	var names := {}
	for m in list:
		var behind := cam.is_position_behind(m.at)
		var p := Vector2.INF if behind else cam.unproject_position(m.at)
		if behind or not Rect2(Vector2.ZERO, on.size).has_point(p):
			if m.get("mate", false) and not c.ui.compass.visible: _aside(on, m, busy, out)
			continue
		var r := 20.0 if m.get("main", false) else (18.0 if m.dist < 1000.0 or m.get("mate", false) else 16.0)
		if m.has("wide"): # above the world, or on it when that would be off the screen
			var up := minf(tan(asin(m.wide)) / tan(deg_to_rad(cam.fov) / 2) * on.size.y / 2, 130.0)
			p.y = maxf(p.y - up, minf(p.y, 70.0))
		# one above the other where they are in the same direction, on a longer stem each
		var lift := 0.0
		var box := Rect2()
		var free := false
		for i in 5:
			box = Rect2(p + Vector2(-r, -r * (TIP + 1.0) - lift), Vector2(r, r) * 2)
			free = not busy.any(func(o: Rect2) -> bool: return o.intersects(box))
			if free: break
			lift += r * 2 + 4
		if not free: continue
		busy.append(box)
		var key: String = str(m.name)
		if names.has(key): key += str(names.size())
		names[key] = true
		lifts[key] = lerpf(lifts.get(key, lift), lift, step)
		out.append({"m": m, "p": p, "at": p - Vector2(0, r * TIP + lifts[key]), "r": r, "way": Vector2.DOWN, "box": box})
	for key in lifts.keys(): if not names.has(key): lifts.erase(key)
	for q in out: _place_name(on, q, busy)
	out.reverse() # the important ones on top
	for q in out: _stem(on, q)
	for q in out: _sign(on, q)

## Right of the badge, or left of it where there is more room. Without room only the picture stays.
func _place_name(on: Control, q: Dictionary, busy: Array[Rect2]) -> void:
	var far: String = Ui.dist_text(q.m.dist)
	q.w = maxf(_wide(q.m.name, 14), _wide(far, 12))
	for right in ([true, false] if q.box.get_center().x + q.r + q.w + 20 < on.size.x else [false]):
		var x: float = q.box.end.x + 6 if right else q.box.position.x - 6 - q.w
		var box := Rect2(x, q.box.get_center().y - 16, q.w, 32)
		if x < 6 or busy.any(func(o: Rect2) -> bool: return o.intersects(box)): continue
		busy.append(box)
		q.right = right
		return

static func _wide(t: String, px: int) -> float: return Kit.bold().get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

## Signs never stand in the way of what one aims at.
func _clear(on: Control, at: Vector2) -> float: return lerpf(0.4, 1.0, smoothstep(24.0, 56.0, at.distance_to(on.size / 2))) if c.player.afoot() else 1.0

func _stem(on: Control, q: Dictionary) -> void:
	var from: Vector2 = q.at + Vector2(0, q.r * TIP - 3)
	if not q.has("p") or q.p.y - from.y < 6.0: return
	var a := _clear(on, q.at)
	on.draw_line(from, q.p, Color(0.02, 0.04, 0.11, 0.5 * a), 5.0, true)
	on.draw_line(from, q.p, Color(1, 1, 1, a), 2.5, true)

func _sign(on: Control, q: Dictionary) -> void:
	var m: Dictionary = q.m
	var at: Vector2 = q.at
	var a := _clear(on, at)
	if m.get("main", false):
		var t := fposmod(c.now * 0.7, 1.0)
		on.draw_arc(at, q.r * (1.05 + 0.6 * t), 0, TAU, 40, Color(m.get("color", Kit.WARM), (1.0 - t) * 0.9 * a), 3.0, true)
	Badge.draw(on, sign_of(m), at, q.r, ring(m), a, q.way)
	if not q.has("right"): return
	write(on, m.name, Ui.dist_text(m.dist), at, q.r, q.right, a)

## The name of a sign and how far it is, right or left of it.
static func write(on: Control, name_: String, far: String, at: Vector2, r: float, right := true, a := 1.0) -> void:
	var f := Kit.bold()
	for l in [[name_, 14, -1.0, Color.WHITE], [far, 12, 13.0, DIM]]:
		var o := Vector2(at.x + r + 6 if right else at.x - r - 6 - _wide(l[0], l[1]), at.y + l[2]).round()
		on.draw_string_outline(f, o, Words.say(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, l[1], 6, Color(0.02, 0.04, 0.11, 0.75 * a))
		on.draw_string(f, o, Words.say(l[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, l[1], Color(l[3], a))

## In a ship there is no compass: a badge at the edge of the screen, with its point the way to turn for a friend.
func _aside(on: Control, m: Dictionary, busy: Array[Rect2], out: Array) -> void:
	var r := 18.0
	var d: Vector3 = (m.at - c.view.cam.position) * c.view.cam.basis
	var way := Vector2(d.x, -d.y).normalized() if Vector2(d.x, d.y).length() > 0.01 else Vector2.DOWN
	var half: Vector2 = on.size / 2 - Vector2(40, 110)
	var p: Vector2 = on.size / 2 + way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	var hints = c.ui.pad_list.get("areas") # the corners with the buttons
	var full: Array = busy + (hints if hints is Array else [])
	var box := Rect2()
	for i in 14:
		box = Rect2(p - Vector2(r, r), Vector2(r, r) * 2)
		var hit := full.filter(func(o: Rect2) -> bool: return o.intersects(box.grow(4)))
		if hit.is_empty(): break
		p.y = hit[0].position.y - r - 6
	busy.append(box)
	out.append({"m": m, "at": p, "r": r, "way": way, "box": box})

## On the lower edge of the compass. `place` says where on it a direction is.
func on_compass(on: Control, place: Callable) -> void:
	Badge.smooth(on)
	var list: Array = c.markers()
	list.sort_custom(_first)
	list.reverse()
	for m in list:
		var d: Vector3 = m.at - c.view.cam.position
		var r := 11.0 if m.get("main", false) else 9.5
		Badge.draw(on, sign_of(m), Vector2(clampf(place.call(atan2(d.x, -d.z)), 10, on.size.x - 10), 31), r, ring(m))
