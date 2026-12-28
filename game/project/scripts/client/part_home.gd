extends ClientPart
## Furniture on the player's side: where a piece would stand, sitting down, doors that swing, the piano and the telescope.
## The server decides, see server/part_home.gd.

const SWING := 0.28 ## seconds a door takes
const LID := 0.45 ## and the lid of a chest

var seat := {} ## where we sit: {"x", "y", "z" in the world, "yaw", "out": the way one gets up}
var moving: Array = [] ## doors that swing right now
var lids := {} ## Vector3i -> a chest whose lid moves or is open, see _lid
var zoom := false
var note: AudioStreamWAV
var still := 0.0

func reset() -> void:
	_stand(false)
	for m in moving: m.node.queue_free()
	moving.clear()
	for k in lids: lids[k].node.queue_free()
	lids.clear()
	zoom = false

# ---------------------------------------------------------------- the right mouse button
func use(t: Dictionary, it: Dictionary) -> bool:
	var p: Player = c.player
	var b := Pieces.of(t.id) if t.has("x") else {}
	if not b.is_empty() and str(it.get("id", "")).ends_with("_dye") and b.has("dye"):
		_wave("soft")
		Net.act("apply", [t.x, t.y, t.z])
		return true
	if b.has("use") and not p.crouching():
		match b.use:
			"seat":
				if seat.is_empty(): Net.act("home_sit", [t.x, t.y, t.z])
				p.use_wait = 0.4
				return true
			"bed":
				p.use_wait = 0.4
				if seat.is_empty(): Net.act("use", [t.x, t.y, t.z])
				return true
			"piano":
				Net.act("home_note", [t.x, t.y, t.z, clampi(roundi(_along(t, b) * 24.0), 0, 24)])
				p.use_wait = 0.16
				p.hand_swing = 0.6
				return true
			"telescope":
				zoom = not zoom
				p.use_wait = 0.4
				return true
			"clock":
				var pl: Dictionary = p.planet()
				var h := Space.local_time(pl, t.x, c.view.time) * 24.0
				c.ui.tip("It is %02d:%02d here." % [int(h), int(fmod(h, 1.0) * 60)])
				p.use_wait = 0.5
				return true
			"door", "lamp": p.hand_swing = 0.7
		return false
	if not it.has("block") or not Data.blocks[it.block].get("piece", false): return false
	if t.has("x"): _place(t, Data.blocks[it.block])
	return true

## Whoever sits needs no hint to sit down.
func says(t: Dictionary, _it: Dictionary) -> String: return " " if not seat.is_empty() and t.has("x") and Data.blocks[t.id].has("seat") else ""

func _wave(sound: String) -> void:
	c.player.hand_swing = 1.0
	c.player.avatar.swing = 1.0
	c.sfx.play(sound, -4, 0.9)

## The place on the block one points at, from the corner of its cell.
func _spot(t: Dictionary) -> Vector3: return c.player.eye() + c.player.look() * float(t.dist) - t.at

func _place(t: Dictionary, b: Dictionary) -> void:
	var p: Player = c.player
	var w: GlobeWorld = p.world()
	var n: Vector3 = t.normal
	var at := Vector3i(t.x, t.y, t.z)
	var spot := _spot(t)
	var old: Dictionary = Data.blocks[t.id]
	var half: bool = b.has("slab") and old.get("of") == b.id and ((old.flipped == 0 and n.y > 0.5) or (old.flipped == 1 and n.y < -0.5))
	if not half and not Pieces.gives_way(t.id):
		at += Vector3i(n)
		spot -= n
		var beside: Dictionary = Data.blocks[maxi(0, w.get_block(at.x, at.y, at.z))]
		half = b.has("slab") and beside.get("of") == b.id
	var how := Pieces.stance(b, p.yaw, n, spot)
	if b.get("hold", false):
		how = Pieces.hold(w, b.id, at, how[0], how[1])
		if how.is_empty(): return
	var cells := Pieces.plan(b.id, at, how[0], how[1])
	if half: cells = [[at, Data.bid(b.cut)]]
	for q in cells:
		var o: Vector3i = q[0]
		if not half and not Pieces.gives_way(w.get_block(o.x, o.y, o.z)): return
		if Pieces.touches(q[1], p.l - Vector3(Space.wrap_dx(p.planet(), float(o.x) - c.view.ox), o.y, float(o.z) - c.view.oz)): return
	for q in cells: w.set_block(q[0].x, q[0].y, q[0].z, q[1])
	_wave("place")
	Net.act("home_place", [at.x, at.y, at.z, how[0], how[1]])

## How far along the front of a wide piece one points, 0 left to 1 right.
func _along(t: Dictionary, b: Dictionary) -> float:
	var o := Pieces.around(Vector3i(t.x, t.y, t.z) - Pieces.root(Vector3i(t.x, t.y, t.z), t.id), -int(b.turn))
	var local := Basis(Vector3.UP, -b.turn * PI / 2) * (_spot(t) - Vector3(0.5, 0, 0.5))
	return clampf((o.x + local.x + 0.5) / float(b.at.size()), 0, 1)

# ---------------------------------------------------------------- messages
func msg(kind: String, d: Variant) -> bool:
	match kind:
		"home_sit": if d[0] == c.view.body: _sit(d)
		"home_swing": if d[0] == c.view.body: _swing(d[1])
		"home_lid": if d[0] == c.view.body: lid(Vector3i(d[1], d[2], d[3]), d[4] == 1)
		"home_note": if d[0] == c.view.body: _play(d)
		_: return false
	return true

func _sit(d: Array) -> void:
	var b: Dictionary = Data.blocks[d[4]]
	var i: int = d[5]
	var o := Pieces.seat(b, i)
	var turn: float = (b.get("turn", 0) + (b.seat[i][3] if b.seat[i].size() > 3 else 0)) * PI / 2
	var pose: int = Avatar.POSES.get(b.get("pose", ""), Avatar.SIT)
	seat = {"b": d[0], "x": d[1] + o.x, "y": d[2] + o.y - 0.47, "z": d[3] + o.z, "yaw": wrapf(turn + PI, -PI, PI), "back": c.player.pos(), "cell": Vector3i(d[1], d[2], d[3]), "of": b.get("of", b.id), "sway": b.get("live", "") == "sway", "pose": pose}
	if d.size() > 6: seat.merge({"x": d[6], "y": d[7] - 0.47, "z": d[8], "yaw": d[9], "of": Data.base(maxi(0, c.view.here().get_block(d[1], d[2], d[3])))}, true) # no block, see seat_at() of the server
	c.player.sit = {"yaw": seat.yaw, "pose": pose}
	c.player.yaw = seat.yaw
	if pose in [Avatar.LIE, Avatar.FLOP, Avatar.RECLINE]: c.player.pitch = maxf(c.player.pitch, 0.45) # up, not at the own feet
	c.player.fly = false
	still = 0.25
	c.ui.tip("Walk or jump to get up.")

func _stand(tell := true) -> void:
	if seat.is_empty(): return
	var p: Player = c.player
	if tell:
		var here: Vector3 = p.l + Vector3(0, 0.47, 0)
		var front := Basis(Vector3.UP, seat.yaw) * Vector3.FORWARD
		var back: Array = seat.back
		var home: Vector3 = c.view.loc(back)
		var to := Vector3(p.l.x, float(seat.y) + 0.5, p.l.z)
		for q in [front * 0.85, front * 1.2, front.cross(Vector3.UP), -front.cross(Vector3.UP), home - here]:
			var at := Vector3(p.l.x + q.x, floorf(seat.y + 0.48) + 0.001, p.l.z + q.z)
			if not p.world().overlaps(c.view.ox, c.view.oz, at, Game.HALF - 0.01, Game.HEIGHT - 0.01):
				to = at
				break
		p.l = to
		p.vel = Vector3.ZERO
		p.peak = to.y
		Net.act("home_up", [])
	seat = {}
	p.sit = {}

func step(dt: float) -> void:
	var p: Player = c.player
	if not seat.is_empty():
		still -= dt
		var cell: Vector3i = seat.cell
		if p.veh != "" or c.view.body != seat.b or Vector3(Space.wrap_dx(p.planet(), p.pos()[0] - seat.x), p.pos()[1] - seat.y, p.pos()[2] - seat.z).length() > 4.0 and still < 0: _stand(false)
		elif Data.base(maxi(0, p.world().get_block(cell.x, cell.y, cell.z))) != seat.of: _stand()
		else:
			p.l = Vector3(Space.wrap_dx(p.planet(), seat.x - c.view.ox), seat.y, seat.z - c.view.oz)
			if seat.sway: p.l += c.part("cozy").swing(cell, p.l + Vector3(0, 0.47, 0))
			p.vel = Vector3.ZERO
			p.ground = true
			p.peak = p.l.y
			p.yaw = seat.yaw + clampf(angle_difference(seat.yaw, p.yaw), -1.9, 1.9)
			if still < 0 and c.playing() and [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE, KEY_SHIFT].any(func(k): return p.down(k) > 0): _stand()
	if zoom:
		if p.veh != "" or p.third > 0 or not c.playing() or [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE].any(func(k): return p.down(k) > 0): zoom = false
		else: c.view.cam.fov = 12.0
	for i in range(moving.size() - 1, -1, -1): if _turn(moving[i], dt): moving.remove_at(i)
	for k in lids.keys(): if _raise(k, lids[k], dt): lids.erase(k)

# ---------------------------------------------------------------- doors that swing
## The server is about to change these blocks. Until the door has turned, a block without a shape stands in its place.
func _swing(list: PackedInt32Array) -> void:
	var w: GlobeWorld = c.view.here()
	for i in range(0, list.size(), 4):
		var at := Vector3i(list[i], list[i + 1], list[i + 2])
		var to: Dictionary = Data.blocks[list[i + 3]]
		var from := Pieces.of(maxi(0, w.get_block(at.x, at.y, at.z)))
		if from.get("of") != to.get("of") or from.get("model", "") == "" or from.lit == to.lit: continue
		if i == 0: c.sfx.play("wood" if to.get("tool") == "axe" else "stone", -5, 1.15 if to.lit else 0.95)
		if c.view.detail.fine < 1 or moving.size() > 12: continue
		var spin := _pivot(to)
		if spin.is_empty(): continue
		var n := MeshInstance3D.new()
		n.mesh = Models.mesh(Pieces.with(from.num, 0), 0, w.light_near(at.x, at.y, at.z))
		n.material_override = c.view.mats[4]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		moving.append({"node": n, "at": at, "to": to.num, "b": c.view.body, "t": 0.0, "wait": 0, "on": to.lit == 1, "spin": spin})
		_turn(moving[-1], 0.0)

## Around what a door turns: [a point, an axis, how far], for turn 0, in blocks from the corner of the cell.
func _pivot(b: Dictionary) -> Array:
	if b.get("hinge", false): return [Vector3(14.5 if b.flipped else 1.5, 0, 14.5) / 16.0, Vector3.UP, -PI / 2 if b.flipped else PI / 2]
	if b.get("halves", false) and b.flipped == 0: return [Vector3(0, 1.5, 1.5) / 16.0, Vector3.RIGHT, -PI / 2]
	return []

func _turn(m: Dictionary, dt: float) -> bool:
	m.t += minf(dt, 0.05) / SWING # on a slow computer the door still swings instead of jumping
	var w: GlobeWorld = c.view.here()
	var at: Vector3i = m.at
	var gone: bool = w == null or c.view.body != m.b
	if m.t >= 1.0 or gone:
		if not gone:
			var id := w.get_block(at.x, at.y, at.z)
			if id == Data.bid("home_moving"): w.set_block(at.x, at.y, at.z, m.to)
			m.wait += 1
			if m.t < 1.5 or m.wait < 5: return false # until the land around it is drawn again
		m.node.queue_free()
		return true
	var now := w.get_block(at.x, at.y, at.z)
	if now == m.to: w.set_block(at.x, at.y, at.z, Data.bid("home_moving")) # the server's change has arrived
	elif m.t > 0.6 and now != Data.bid("home_moving"): m.t = 1.0 # it was refused or the door is gone
	var k := smoothstep(0.0, 1.0, m.t)
	if not m.on: k = 1.0 - k
	var spin := Basis(m.spin[1], m.spin[2] * k)
	var turn := Transform3D(Basis(Vector3.UP, Data.blocks[m.to].turn * PI / 2), Vector3.ZERO)
	var mid := Vector3(0.5, 0, 0.5)
	var o: Vector3 = c.view.loc([float(at.x), float(at.y), float(at.z)])
	m.node.transform = Transform3D(Basis(), o + mid) * turn * Transform3D(Basis(), m.spin[0] - mid) * Transform3D(spin, Vector3.ZERO) * Transform3D(Basis(), -m.spin[0])
	return false

# ---------------------------------------------------------------- lids that open
## The lid of the chest at this place starts to open or close. While it moves or is open the block shows only the box
## below it, and the lid is a thing of its own. then: the block that stays when it is open for good, as with loot.
func lid(at: Vector3i, open: bool, then := 0) -> void:
	var w: GlobeWorld = c.view.here()
	var id := maxi(0, w.get_block(at.x, at.y, at.z))
	var b: Dictionary = Data.blocks[id]
	if lids.has(at):
		if lids[at].open != open: _creak(at, open)
		lids[at].open = open
		return
	if not open or not b.has("lid"): return
	_creak(at, true)
	var n := MeshInstance3D.new()
	n.mesh = Models.mesh(id, 0, w.light_near(at.x, at.y, at.z), b.lid)
	n.material_override = c.view.mats[4]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var p: Array = b.pivot
	lids[at] = {"node": n, "b": c.view.body, "open": true, "t": 0.0, "wait": 0, "shut": Pieces.with(id, 0), "box": Pieces.with(id, 1), "then": then, "turn": Pieces.facing(w, at, id), "pivot": Vector3(p[0], p[1], p[2]) / 16.0}
	_raise(at, lids[at], 0.0)

func _creak(at: Vector3i, open: bool) -> void:
	if c.view.loc([at.x + 0.5, at.y + 0.5, at.z + 0.5]).distance_to(c.view.cam.position) < 16.0: c.sfx.play("wood", -6, 0.8 if open else 0.65)

func _raise(at: Vector3i, m: Dictionary, dt: float) -> bool:
	var w: GlobeWorld = c.view.here()
	var gone: bool = w == null or c.view.body != m.b
	var now := 0 if gone else w.get_block(at.x, at.y, at.z)
	if gone or Data.blocks[maxi(0, now)].get("of", "") != Data.blocks[m.shut].of and now != m.then:
		m.node.queue_free() # somebody broke it, or it is far away
		return true
	m.t = clampf(m.t + minf(dt, 0.05) / LID * (1 if m.open else -1), 0, 1)
	var rest: int = m.shut if m.t <= 0 and not m.open else (m.then if m.t >= 1 and m.then else m.box) # what the land shows
	if now != rest: w.remote_block(at.x, at.y, at.z, rest)
	if rest != m.box:
		m.wait += 1 # until the land around it is drawn again
		if m.wait > 5:
			m.node.queue_free()
			return true
	else: m.wait = 0
	var k: float = m.t
	k = 1.0 + 2.2 * pow(k - 1.0, 3) + 1.2 * pow(k - 1.0, 2) if m.open else k * k # quick, a little too far, and back
	var mid := Vector3(0.5, 0, 0.5)
	m.node.transform = Transform3D(Basis(), c.view.loc([float(at.x), float(at.y), float(at.z)]) + mid) * Transform3D(Basis(Vector3.UP, m.turn * PI / 2), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, -Models.WIDE * k), m.pivot - mid) * Transform3D(Basis(), -m.pivot)
	return false

# ---------------------------------------------------------------- piano
func _play(d: Array) -> void:
	if note == null: note = _string()
	var at := AudioStreamPlayer3D.new()
	at.stream = note
	at.pitch_scale = pow(2.0, (d[4] - 12) / 12.0)
	at.bus = Sfx.music()
	at.unit_size = 6.0
	at.max_distance = 30.0
	at.volume_db = -4
	add_child(at)
	at.position = c.view.loc([d[1] + 0.5, d[2] + 1.0, d[3] + 0.5])
	at.play()
	at.finished.connect(at.queue_free)

## One struck string, 262 Hz.
func _string() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 2 * 2)
	for i in rate * 2:
		var t := float(i) / rate
		var v := 0.0
		for h in [1, 2, 3, 4, 5]: v += sin(TAU * 261.63 * h * t * (1.0 + 0.0004 * h * h)) * exp(-t * (2.2 + h * 1.1)) / (h * h * 0.7 + 0.3)
		data.encode_s16(i * 2, int(clampf(v * 0.42 * minf(1.0, t * 260.0) * minf(1.0, (2.0 - t) * 8.0), -1, 1) * 32000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s
