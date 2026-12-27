extends ClientPart
## What one sees and hears of the territorial defense. The server says how a turret is and whom it means, this turns
## its head. While a turret is near, the land shows only its tower and the head is a thing of its own.

const TURNS := 5.0 ## radians a second towards somebody
const LOOKS := 0.5 ## and when it only looks around
const FAR := 90.0

var turrets := {} ## Vector3i -> {"node", "b", "state", "target", "hp", "ammo", "yaw", "pitch", "kick", "look"}
var on := {} ## the last answer to act "defense": what stands where, and the book
var tick := 0.0

func setup() -> void:
	c.sfx.lib.siren = c.sfx.make(1.5, func(t, _r): return (sin(t * TAU * (620.0 if fmod(t, 0.5) < 0.25 else 470.0)) * 0.3 + sin(t * TAU * (1240.0 if fmod(t, 0.5) < 0.25 else 940.0)) * 0.08) * minf(1.0, (1.5 - t) * 8.0))
	c.sfx.lib.hum = c.sfx.make(0.45, func(t, r): return (sin(t * TAU * (150.0 + t * 260.0)) * 0.3 + sin(t * TAU * (301.0 + t * 520.0)) * 0.12 + r * 0.04) * sin(minf(t / 0.45, 1.0) * PI))
	c.sfx.lib.servo = c.sfx.make(0.3, func(t, r): return (sin(t * TAU * 420.0) * 0.12 + r * 0.08) * sin(minf(t / 0.3, 1.0) * PI), 0.6)

func reset() -> void:
	for at in turrets: turrets[at].node.queue_free()
	turrets.clear()
	on = {}

func _far(b: int, at: Vector3i) -> float: return 1e6 if b != c.view.body else c.view.loc([at.x + 0.5, at.y + 1.0, at.z + 0.5]).distance_to(c.view.cam.position)
func _play(k: String, b: int, at: Vector3i, loud: float, pitch := 1.0) -> void:
	var d := _far(b, at)
	if d < 48.0: c.sfx.play(k, loud - d * 0.6, pitch)

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"turret": _turret(d)
		"barrier": _play("hum" if d[2] != "down" else "glass", d[0], d[1], -9.0 if d[2] != "down" else -2.0, {"open": 1.25, "close": 0.85}.get(d[2], 0.7))
		"siren": _play("siren", d[0], d[1], -4.0)
		"defense":
			on = d
			var n: NationScreen = c.part("land").screen
			if d.open:
				NationScreen.page = "guard"
				NationScreen.guard = d.of
				if c.ui.name_ != "nation": c.ui.open("nation")
				else: n.refresh()
			elif c.ui.name_ == "nation" and n != null and NationScreen.page == "guard": n.refresh()
		_: return false
	return true

func says(t: Dictionary, it: Dictionary) -> String:
	if not Defense.CELLS.has(it.get("id", "")) or not t.has("x") or Data.blocks[t.id].get("of", "") != Defense.TURRET: return ""
	var q: Dictionary = turrets.get(Pieces.root(Vector3i(t.x, t.y, t.z), t.id), {})
	return "[key:RMB] Load %d shots (%d of %d)" % [Defense.CELLS[it.id], q.get("ammo", 0), Defense.MAX_AMMO]

# ---------------------------------------------------------------- the heads
func _turret(d: Array) -> void: # [body, place, state, target, health, shots]
	var at: Vector3i = d[1]
	if d[2] < 0 or d[0] != c.view.body: return _drop(at)
	if not turrets.has(at):
		var n := MeshInstance3D.new()
		n.material_override = c.view.mats[4]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		turrets[at] = {"node": n, "b": d[0], "state": -1, "target": 0, "hp": 1.0, "ammo": 0, "yaw": 0.0, "pitch": 0.0, "kick": 0.0, "look": "", "home": INF}
	var q: Dictionary = turrets[at]
	if d[3] != 0 and q.target != d[3]: _play("servo", d[0], at, -6.0)
	if d[2] == Defense.BROKEN and q.state >= 0 and q.state != Defense.BROKEN:
		_play("boom", d[0], at, -10.0, 1.6)
	if d[5] < q.ammo and d[3] != 0: q.kick = 1.0
	q.state = d[2]
	q.target = d[3]
	q.hp = d[4]
	q.ammo = d[5]

func _drop(at: Vector3i) -> void:
	if not turrets.has(at): return
	turrets[at].node.queue_free()
	turrets.erase(at)

func step(dt: float) -> void:
	if turrets.is_empty(): return
	tick -= dt
	var slow := tick <= 0.0
	if slow: tick = 0.25
	var w: GlobeWorld = c.view.here()
	for at in turrets.keys():
		var q: Dictionary = turrets[at]
		if w == null or q.b != c.view.body or _far(q.b, at) > FAR:
			if w != null and q.b == c.view.body: _stand(w, at, 0)
			_drop(at)
			continue
		if slow or q.home == INF: if not _stand(w, at, 1): continue
		_aim(at, q, dt)
		var look := "turret_head_off" if q.state != Defense.READY else "turret_head_hot" if q.target != 0 else "turret_head"
		if q.look != look or slow and q.get("lit") != w.light_near(at.x, at.y + 1, at.z):
			q.look = look
			q.lit = w.light_near(at.x, at.y + 1, at.z)
			q.node.mesh = Models.mesh(Data.bid(Defense.TURRET), 0, q.lit, look)

## The land shows the whole turret (on 0) or only its tower (1). False: there is none any more, or not yet.
func _stand(w: GlobeWorld, at: Vector3i, on_: int) -> bool:
	var id := maxi(0, w.get_block(at.x, at.y, at.z))
	var b: Dictionary = Data.blocks[id]
	var q: Dictionary = turrets[at]
	if b.get("of", "") != Defense.TURRET:
		q.node.visible = false
		return false
	if q.home == INF:
		q.home = b.turn * PI / 2
		q.yaw = q.home
	if b.lit != on_: w.remote_block(at.x, at.y, at.z, Pieces.with(id, on_))
	q.node.visible = true
	return true

func _aim(at: Vector3i, q: Dictionary, dt: float) -> void:
	var mid: Vector3 = c.view.loc([at.x + 0.5, at.y + Defense.EYE, at.z + 0.5])
	var want := Vector2(q.home + sin(c.now * 0.35 + at.x) * 0.9, sin(c.now * 0.5 + at.z) * 0.06)
	var fast := LOOKS
	if q.state != Defense.READY: want = Vector2(q.yaw, -0.45 if q.state != Defense.JAMMED else 0.3)
	elif q.target != 0:
		var to := _where(q.target)
		if to != Vector3.INF:
			want = Defense.aim(to - mid)
			fast = TURNS
	q.yaw = rotate_toward(q.yaw, want.x, fast * dt)
	q.pitch = move_toward(q.pitch, clampf(want.y, -0.6, 1.1), maxf(fast, 1.2) * dt)
	q.kick = move_toward(q.kick, 0.0, dt * 5.0)
	var turn := Basis(Vector3.UP, q.yaw) * Basis(Vector3.RIGHT, -q.pitch)
	q.node.transform = Transform3D(turn, mid + turn * (Vector3(-0.5, -Defense.EYE, -0.5) + Vector3.FORWARD * q.kick * 0.12))

func _where(t: int) -> Vector3:
	if t == c.me: return c.player.l + Vector3(0, 1, 0)
	var e: Dictionary = c.ents.people.get(t, {}) if t > 0 else c.ents.beasts.get(-t, {})
	return e.node.position + Vector3(0, 0.9, 0) if e.has("node") and is_instance_valid(e.node) else Vector3.INF
