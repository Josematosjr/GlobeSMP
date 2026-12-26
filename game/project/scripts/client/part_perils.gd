extends ClientPart
## Dangers of the land as a player meets them (perils.gd): the mark on the ground, the warning, the burst, its sound, and
## being thrown or carried. Harm comes from the server. All that flies is one pool of flecks, one draw call.

const FAR := [60.0, 80.0, 100.0, 120.0] ## per graphics level: blocks
const MOST := [5, 8, 10, 14] ## marks at once
const RATE := [0.55, 0.8, 1.0, 1.25]
const THROW := 15.0 ## blocks per second a geyser lifts at its foot
var pool := Flecks.new()
var known := {}
var body := -2
var here := [] ## the perils around, each with "node" and "was" (its last stage)
var nodes := {} ## square -> node
var _look := 0.0
var _due := {}
var _open := {} ## place -> nothing lies on it
var _turn := 0

func setup() -> void:
	pool.view = c.view
	c.view.add_child(pool)

func reset() -> void:
	for n in nodes.values(): n.queue_free()
	nodes.clear()
	known.clear()
	here.clear()
	body = -2

func step(dt: float) -> void:
	var v: View = c.view
	pool.follow()
	if v.body != body:
		reset()
		body = v.body
	if body < 0 or not Perils.data().lands.has(Data.planets[body].id): return
	_look -= dt
	if _look <= 0.0:
		_look = 0.5
		_find()
	for q in here: _one(q, dt)

func _find() -> void:
	var v: View = c.view
	var at: Array = c.player.pos()
	var far: float = FAR[Quality.level]
	var l := Perils.near(body, v.here(), at[0], at[2], far, known)
	var got := []
	for q in l:
		var d: float = v.loc([q.x, q.y, q.z]).distance_to(c.player.l)
		if d < far: got.append([d, q])
	got.sort_custom(func(a, b): return a[0] < b[0])
	here = got.slice(0, MOST[Quality.level]).map(func(g): return g[1])
	var keep := {}
	for q in here:
		var key := Vector2i(floori(q.x), floori(q.z))
		_open[key] = Perils.open(v.here(), q)
		if q.kind == "whirl" or not _open[key]: continue
		keep[key] = true
		if not nodes.has(key):
			nodes[key] = SpotArt.node("peril:" + q.kind)
			nodes[key].rotation.y = q.turn
			add_child(nodes[key])
	for key in nodes.keys(): if not keep.has(key):
		nodes[key].queue_free()
		nodes.erase(key)
	if _open.size() > 200: _open.clear()

func _often(q: Dictionary, what: String, per: float, dt: float) -> int: ## how many are due now
	var key := "%d:%d:%s" % [q.x, q.z, what]
	var t: float = _due.get(key, 0.0) + per * RATE[Quality.level] * dt
	_due[key] = t - floorf(t)
	if _due.size() > 100: _due.clear()
	return mini(int(t), 8)

func _one(q: Dictionary, dt: float) -> void:
	var v: View = c.view
	var key := Vector2i(floori(q.x), floori(q.z))
	var foot: Vector3 = v.loc([q.x, q.y, q.z])
	if nodes.has(key): nodes[key].position = foot
	if not _open.get(key, false): return
	var st := Perils.stage(q, v.time)
	var at: Vector3 = foot + Perils.off(q, v.time)
	if q.kind == "whirl" and st[0] != "":
		var w: Array = v.absolute(at)
		at.y += float(v.here().height(floori(w[0]), floori(w[2]))) + 1.0 - q.y
	var p: Player = c.player
	var d: Vector3 = p.l - at
	var dist := d.length()
	if q.get("was", "") != st[0]:
		q.was = st[0]
		if st[1] < 0.6: _sound(q.kind, st[0], dist)
	if st[0] == "": return
	var k := Perils.kind(q.kind)
	if st[0] == "warn":
		_warn(q, k, at, st[1] / float(k.warn), dt)
		if dist < 9.0 and q.kind in ["geyser", "embers"]: p.shake = maxf(p.shake, 0.012 + 0.03 * st[1] / float(k.warn))
		return
	_burst(q, k, at, st[1], dt)
	if p.veh == "" and not p.fly and p.aloft != "hook" and Perils.reaches(q, d) and v.here().sky_open(floori(p.pos()[0]), floori(p.l.y + 1.0), floori(p.pos()[2])): _carry(q, k, d, dt)

## What it does to somebody's steps.
func _carry(q: Dictionary, k: Dictionary, d: Vector3, dt: float) -> void:
	var p: Player = c.player
	match q.kind:
		"geyser":
			if p.aloft != "": return # the wind below a wing does it, see wind()
			var up := THROW * sqrt(maxf(0.0, 1.0 - d.y / float(k.high)))
			p.vel.y = maxf(p.vel.y, lerpf(p.vel.y, up, 1.0 - exp(-14.0 * dt)))
			p.ground = false
		"frost": p.rush(Perils.blows(q), 7.5, 0.12)
		"whirl":
			var out := Vector3(d.x, 0, d.z)
			var side := Vector3(-d.z, 0, d.x).normalized()
			p.rush(side * 7.0 - out * 2.2, 7.0, 0.12)
			if p.aloft == "": p.vel.y = maxf(p.vel.y, lerpf(p.vel.y, 5.5 * (1.0 - d.y / 7.0), 1.0 - exp(-9.0 * dt)))

func wind(at: Vector3) -> Vector3:
	var out := Vector3.ZERO
	for q in here:
		if q.kind not in ["geyser", "whirl"] or Perils.stage(q, c.view.time)[0] != "on": continue
		var d: Vector3 = at - c.view.loc([q.x, q.y, q.z]) - Perils.off(q, c.view.time)
		if Vector2(d.x, d.z).length() < 4.0 and d.y > -2.0 and d.y < 26.0: out.y += 13.0 * (1.0 - d.y / 26.0)
	return out

func _sound(kind: String, stage: String, dist: float) -> void:
	if dist > 46.0: return
	var soft := -3.0 - dist * 0.55
	if stage == "warn":
		match kind:
			"geyser", "embers": c.sfx.play("creak", soft - 3.0, 0.5)
			"spores": c.sfx.play("soft", soft, 0.45)
			"sparks": c.sfx.play("ting", soft - 6.0, 1.3)
			"frost", "whirl": c.sfx.play("swish", soft - 4.0, 0.3)
	elif stage == "on":
		match kind:
			"geyser":
				c.sfx.play("splash", soft + 2.0, 0.6)
				c.sfx.play("boom", soft - 8.0, 1.5)
			"embers": c.sfx.play("boom", soft - 4.0, 1.7)
			"spores": c.sfx.play("swish", soft, 0.55)
			"sparks": c.sfx.play("zap", soft + 2.0, 0.8)
			"frost": c.sfx.play("splash", soft - 2.0, 0.35)

func _r(n: float) -> float: return randf_range(-n, n)

func _warn(q: Dictionary, k: Dictionary, at: Vector3, t: float, dt: float) -> void:
	var col := Color(k.color)
	var l := maxf(pool.light(at + Vector3.UP), 0.3)
	match q.kind:
		"geyser": for i in _often(q, "w", 3.0 + 16.0 * t, dt): pool.add(Flecks.PUFF if i % 2 else Flecks.SPARK, at + Vector3(_r(0.7), 0.3, _r(0.7)), col, l, randf_range(0.25, 0.5), 5.0, Vector3(_r(0.5), randf_range(0.8, 1.5 + 2.5 * t), _r(0.5)), randf() * TAU, 0.9)
		"embers": for i in _often(q, "w", 3.0 + 14.0 * t, dt): pool.add(Flecks.SPARK, at + Vector3(_r(0.5), 0.8, _r(0.5)), Color("#ffd35a") if i % 2 else col, 1.2, randf_range(0.07, 0.13), 1.0, Vector3(_r(0.6), randf_range(1.0, 3.0), _r(0.6)), randf() * TAU, 1.0)
		"spores": for i in _often(q, "w", 2.0 + 8.0 * t, dt): pool.add(Flecks.STAR, at + Vector3(_r(1.2), 1.9 + _r(0.3), _r(1.2)), col, 1.0, randf_range(0.12, 0.2), 0.0, Vector3(0, 0.6, 0))
		"sparks": for i in _often(q, "w", 4.0 + 18.0 * t, dt): pool.add(Flecks.STAR, at + Vector3(_r(0.8), randf_range(0.5, 2.9), _r(0.8)), col.lightened(randf() * 0.6), 1.2, randf_range(0.2, 0.3 + 0.25 * t))
		"frost": for i in _often(q, "w", 3.0 + 12.0 * t, dt): pool.add(Flecks.PUFF, at + Perils.blows(q) * 0.8 + Vector3(_r(0.8), randf_range(0.3, 1.2), _r(0.8)), col, l, randf_range(0.2, 0.4), 0.0, Perils.blows(q) * randf_range(1.0, 2.0), 0.0, 1.0)
		"whirl": _spin(q, at, 14.0 * t, dt, l)

func _burst(q: Dictionary, k: Dictionary, at: Vector3, t: float, dt: float) -> void:
	var col := Color(k.color)
	var l := maxf(pool.light(at + Vector3.UP), 0.35)
	var left := smoothstep(float(k.lasts), float(k.lasts) - 0.7, t)
	match q.kind:
		"geyser":
			for i in _often(q, "a", 60.0 * left, dt): pool.add(Flecks.PUFF, at + Vector3(_r(0.45), randf_range(0.2, 1.6), _r(0.45)), Color.WHITE if i % 3 else Color("#bfe9f7"), l * 1.12, randf_range(0.9, 1.7), 0.0, Vector3(_r(1.5), randf_range(7.0, 18.0), _r(1.5)), 0.0, randf_range(1.0, 1.5))
			for i in _often(q, "b", 26.0 * left, dt): pool.add(Flecks.SPARK, at + Vector3(_r(0.4), 1.0, _r(0.4)), Color("#d9f4ff"), l, randf_range(0.16, 0.26), 15.0, Vector3(_r(3.6), randf_range(11.0, 17.0), _r(3.6)), randf() * TAU, 1.7)
			for i in _often(q, "c", 12.0 * left, dt): pool.add(Flecks.PUFF, at + Vector3(_r(1.2), 0.2, _r(1.2)), col, l, randf_range(0.6, 1.0), 0.0, Vector3(_r(3.0), 0.7, _r(3.0)), 0.0, 0.9)
		"embers":
			for i in _often(q, "a", 60.0 * left, dt): pool.add(Flecks.SPARK, at + Vector3(_r(0.3), 0.9, _r(0.3)), Color("#ffd35a") if i % 2 else Color("#ff6a1c"), 1.25, randf_range(0.14, 0.26), 13.0, Vector3(_r(4.0), randf_range(6.0, 12.0), _r(4.0)), randf() * TAU, 1.5)
			for i in _often(q, "b", 12.0 * left, dt): pool.add(Flecks.PUFF, at + Vector3(_r(0.4), 1.4, _r(0.4)), Color("#4c434c") if i % 2 else Color("#6b5f66"), l, randf_range(0.7, 1.3), 0.4, Vector3(_r(0.8), randf_range(3.0, 6.0), _r(0.8)), 0.0, 2.4)
		"spores":
			for i in _often(q, "a", 22.0 * left, dt): pool.add(Flecks.PUFF, at + Vector3(_r(0.8), 1.8, _r(0.8)), [col, Color("#c8ee6a"), Color("#86b83c")][randi() % 3], l, randf_range(0.6, 1.25), 0.05, Vector3(_r(4.4), _r(1.6), _r(4.4)), 0.0, randf_range(2.0, 3.2))
			for i in _often(q, "b", 8.0, dt): pool.add(Flecks.STAR, at + Vector3(_r(3.6), randf_range(0.4, 3.0), _r(3.6)), Color("#eaffb0"), 1.1, 0.16, 0.0, Vector3(0, 0.2, 0))
		"sparks": if t < 0.35: for i in _often(q, "a", 60.0, dt): pool.add(Flecks.SPARK, at + Vector3(_r(0.4), 2.7, _r(0.4)), Color("#e8fdff") if i % 2 else col, 1.3, randf_range(0.1, 0.2), 6.0, Vector3(_r(6.0), _r(5.0) + 2.0, _r(6.0)), randf() * TAU, 0.7)
		"frost":
			var way := Perils.blows(q)
			var side := Vector3(way.z, 0, -way.x)
			for i in _often(q, "a", 48.0 * left, dt): pool.add(Flecks.PUFF, at + side * _r(0.9) + Vector3(0, randf_range(0.3, 1.7), 0), col if i % 3 else Color.WHITE, l, randf_range(0.5, 1.0), 0.0, way * randf_range(9.0, 18.0) + side * _r(1.6) + Vector3(0, _r(0.8), 0), 0.0, randf_range(0.9, 1.3))
			for i in _often(q, "b", 16.0 * left, dt): pool.add(Flecks.STAR, at + way * randf_range(1.0, 10.0) + side * _r(1.6) + Vector3(0, randf_range(0.2, 2.4), 0), Color.WHITE, 1.1, randf_range(0.16, 0.28), 0.0, Vector3.ZERO)
		"whirl": _spin(q, at, 140.0 * left, dt, l)

func _spin(q: Dictionary, at: Vector3, per: float, dt: float, l: float) -> void:
	var w: Array = c.view.absolute(at)
	var under: int = maxi(0, c.view.here().get_block(floori(w[0]), floori(w[1]) - 1, floori(w[2])))
	var col := Color(Data.blocks[under].get("color_top", Data.blocks[under].color)) if under else Color(Perils.kind("whirl").color)
	for i in _often(q, "s", per, dt):
		_turn += 1
		var h := fmod(_turn * 0.618, 1.0)
		var a: float = _turn * 2.4 + c.now * 5.0
		var r := 0.5 + h * h * 2.6
		var o := Vector3(cos(a), 0, sin(a))
		pool.add(Flecks.PUFF, at + o * r + Vector3(0, h * 8.5, 0), col.lightened(0.09 * float(_turn % 3)), l, 0.55 + h * 0.8, 0.0, Vector3(-o.z, 0, o.x) * (4.5 + r * 2.2) - o * r * 1.6 + Vector3(0, 2.2, 0), 0.0, 0.75)

func msg(kind: String, d: Variant) -> bool:
	if kind != "peril_spark": return false
	if body < 0: return true
	var a: Vector3 = c.view.loc(d[0]) + Vector3(0, 2.7, 0) # a bolt from the tip of the crystal to whoever was struck
	var b: Vector3 = c.view.loc(d[1]) + Vector3(0, 1.0, 0)
	var n := 18
	for i in n + 1: for j in 2: pool.add(Flecks.STAR, a.lerp(b, float(i) / n) + Vector3(_r(0.2), _r(0.25), _r(0.2)) * float(i > 0 and i < n), Color("#f2feff") if j else Color("#7fe9ff"), 1.4, 0.34 if j else 0.5, 0.0, Vector3.ZERO, 0.0, 0.5, j * 0.08)
	return true

## For films: this kind bursts without end, on this screen only.
func hold(kind: String) -> void: Perils.kind(kind).merge({"warn": 0.0, "lasts": Perils.kind(kind).every}, true)
