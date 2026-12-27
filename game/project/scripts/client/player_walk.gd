class_name PlayerWalk
extends PlayerAir
## On foot: walking, sprinting, sneaking, jumping, swimming and creative flight, with the camera and body on foot.

const WALK := 4.4
const SPRINT := 6.0
const SNEAK := 1.5
const JUMP := 8.35
const CLOSE := 2.35 ## the camera behind somebody with a weapon in the hand
const BESIDE := 0.8 ## and how far it is to the side, over the right shoulder
const NECK := 0.9 ## how far the head turns to the side before the body follows, about 50 degrees

var _space := false
var _jump := 0.0
var _off := 0.0 ## seconds since the feet left the ground
var _low := 0.0 ## crouching, smoothed
var _amp := 0.0 ## strength of the view bobbing, smoothed
var _lean := 0.0
var _dip := 0.0 ## the view gives a little on landing
var _dip_v := 0.0
var _far := 4.0
var _beside := 0.0 ## blocks between the head and the camera beside it
var _turning := false
var _was_swing := 0.0
var saved := [0.0, -9.0] ## the last fall that water broke: blocks and when
var vel_deck := Vector3.ZERO ## how fast they walk in the room of a ship
var _over_k := 0.0
var _open_k := 0.0 ## 0 to 1: the camera makes room for a wing

func anim() -> int:
	if bench >= 0: return Avatar.SIT
	if on_deck: return Avatar.WALK if Vector2(vel_deck.x, vel_deck.z).length() > 0.4 else Avatar.STAND
	if veh != "" or not sit.is_empty(): return sit.get("pose", Avatar.SIT) if veh == "" else Avatar.SIT
	if fly: return Avatar.FLY
	if aloft != "" and (aloft != "jet" or push > 0.2): return {"glider": Avatar.GLIDE, "chute": Avatar.CHUTE, "jet": Avatar.JET, "hook": Avatar.HOOK}[aloft]
	if falls and above > 3.0: return Avatar.FLIP if tumble > 0.0 else Avatar.FALL
	if in_water and not ground: return Avatar.DIVE if head_wet else Avatar.SWIM
	if not ground and _off > 0.09: return Avatar.AIR
	if crouching(): return Avatar.CROUCH
	var h := Vector2(vel.x, vel.z).length()
	return Avatar.STAND if h < 0.4 else (Avatar.RUN if h > 5.0 else Avatar.WALK)

func _walk(dt: float) -> void:
	var w := world()
	if w == null: return
	var pl := planet()
	var g: float = pl.gravity
	var ix := view.ox + int(floor(l.x))
	var iz := view.oz + int(floor(l.z))
	var ready := l.y > 256 or w.is_loaded(ix, iz)
	if not ready:
		vel = Vector3.ZERO
		return
	if w.overlaps(view.ox, view.oz, l, Game.HALF - 0.01, Game.HEIGHT - 0.01) and l.y < 256:
		l.y += minf(0.2, dt * 8) # never stay stuck inside blocks
		return
	var feet := liquid(l + Vector3(0, 0.1, 0))
	var mid := liquid(l + Vector3(0, 0.9, 0))
	if mid and not in_water and vel.y < -4: c.sfx.play("splash", -6)
	var wet := in_water
	in_water = mid or (feet and not ground)
	if in_water and not wet and vel.y < -2.5: # a splash, larger from higher up
		view.bits.pop(l + Vector3(0, 0.7, 0), Color(0.82, 0.94, 1.0), clampi(int(-vel.y * 1.1), 5, 16), "splash", l.y)
	head_wet = liquid(eye())
	var f := down(KEY_W) - down(KEY_S)
	var r := down(KEY_D) - down(KEY_A)
	var up := down(KEY_SPACE)
	var dn := down(KEY_SHIFT)
	if f <= 0: sprinting = false
	elif down(KEY_CTRL) > 0: sprinting = true
	var sneak := crouching() and not in_water
	var sp := SPRINT if sprinting else WALK
	if sneak: sp = SNEAK
	sp *= pace
	if c.stats.get("food", 20) <= 3 and sprinting and not can_fly: sp = WALK
	var dir := Basis(Vector3.UP, yaw) * Vector3(r, 0, -f)
	if dir.length() > 1: dir = dir.normalized()
	_air(dt)
	slip = maxf(slip - dt, 0.0) # also run out while flying or falling
	_rush_t = maxf(_rush_t - dt, 0.0)
	if aloft != "" and (fly or in_water or ground) and aloft != "hook": fold()
	if fly:
		sp = 34.0 if sprinting else 12.0
		var want := dir * sp + Vector3.UP * (up - dn) * sp * 0.8
		vel = vel.lerp(want, 1.0 - exp(-10 * dt))
	elif in_water and aloft != "hook":
		sp = (5.2 if head_wet else 4.4) if sprinting else 3.4
		# under water you swim where you look; at the surface you stay up unless you look well down
		if f > 0 and (head_wet or pitch < -0.55): dir = look() * f + Basis(Vector3.UP, yaw) * Vector3(r, 0, 0)
		var want := dir * sp
		if up > 0: want.y = 4.4 if head_wet or mid else 2.5
		elif dn > 0: want.y = -4.0
		elif head_wet: want.y += -0.35 if f <= 0 else 0.0
		elif dir.y > -0.1: # float with the head out, rocking a little
			want.y = clampf((1.0 if liquid(l + Vector3(0, 1.38, 0)) else (-1.0 if not liquid(l + Vector3(0, 1.22, 0)) else 0.0)) * 0.9 + sin(c.now * 2.1) * 0.12, -1, 1)
		vel = vel.lerp(want, 1.0 - exp(-5.0 * dt))
	elif busy_hands():
		_sail(dt, g, dir)
		if up > 0 and not _space and aloft == "glider": fold()
		elif _ladder(w): fold()
	elif aloft == "hook" and _reel(dt, dir, up > 0 and not _space): pass
	elif not _ladder(w) and _fall_free(dt, g, f, dir, dn > 0, up > 0):
		if up > 0 and not _space: _open()
	else:
		if aloft == "jet": sp = 8.5 if sprinting else 7.0
		var going := dir.length_squared() > 0.01
		var k := (12.0 if going else 15.0) if ground else (4.2 if going else 0.9) # keeps its momentum in the air
		if slip > 0.0: k = 2.5
		var hv := Vector3(vel.x, 0, vel.z).lerp(dir * sp * (1.12 if not ground and sprinting else 1.0), 1.0 - exp(-k * dt))
		if _rush_t > 0.0: hv = _rush
		vel.x = hv.x
		vel.z = hv.z
		vel.y = maxf(vel.y - GRAVITY * g * dt, -60.0)
		if aloft == "jet": _jet(dt, g, up, dir)
		if _ladder(w): # forward goes up, or down when looking down; crouching holds on
			vel.y = 0.0 if sneak else (2.9 * (-1.0 if f > 0 and pitch < -0.7 else 1.0) if f > 0 or up > 0 else maxf(vel.y, -2.6))
			peak = l.y
			_jump = 0.0
			_space = true
		# a jump still counts just after an edge, and just before landing
		if up > 0 and not _space:
			_jump = 0.13
			if not ground and _off > 0.12: _open()
		if (up > 0 or _jump > 0) and (ground or (_off < 0.1 and vel.y <= 0.0 and _jump > 0)):
			vel.y = JUMP * lerpf(1.0, sqrt(g), 0.25)
			ground = false
			_jump = 0.0
			_off = 1.0
	_space = up > 0
	_jump -= dt
	if not fly: for q in c.parts: q.push(self, dt)
	var before := l
	var m := (vel + current(dt, not fly) * (0.45 if ground else 1.0)) * dt # the current
	if sneak and ground and m.y <= 0: # keep feet on the edge
		for a in [0, 2]:
			var t := Vector3.ZERO
			t[a] = m[a]
			if m[a] != 0 and not w.overlaps(view.ox, view.oz, l + t + Vector3(0, -0.6, 0), Game.HALF - 0.01, 0.6):
				m[a] = 0
				vel[a] = 0
	_soften(g)
	var o := w.move(view.ox, view.oz, l, Game.HALF, Game.HEIGHT, m)
	l = Vector3(o[0], o[1], o[2])
	var was := ground
	ground = o[4] < 0
	if not ground and not fly and vel.y <= 0.0:
		for q in c.parts:
			var d: Dictionary = q.deck(self)
			if d.is_empty() or l.y > d.y + (0.5 if was else 0.05) or before.y < d.y - 1.6: continue
			l = Vector3(l.x, d.y, l.z) + d.move * Vector3(1, 0, 1)
			yaw += d.turn
			ground = true
	_off = 0.0 if ground else _off + dt
	if (o[3] != 0 or o[5] != 0) and in_water and up > 0 and not head_wet: vel.y = 7.4 # climb out onto the shore
	_bump(o[3] != 0, o[5] != 0, g)
	if o[3] != 0: vel.x = 0
	if o[4] != 0 or ground: vel.y = 0
	if o[5] != 0: vel.z = 0
	if fly and aloft == "hook": fold()
	if fly and ground and dn > 0 and not c.creative(): fly = false
	if fly or in_water: peak = l.y
	peak = maxf(peak, l.y)
	if ground:
		if not was: _dip_v -= clampf((peak - l.y) * 0.75, 0.25, 2.2)
		if not was and peak - l.y > 1.5 and liquid(l + Vector3(0, 0.1, 0)): # into water, even a puddle poured a moment ago
			saved = [peak - l.y, c.now]
			view.bits.pop(l + Vector3(0, 0.5, 0), Color(0.82, 0.94, 1.0), clampi(int((peak - l.y) * 1.2), 6, 18), "splash", l.y)
			c.sfx.play("splash", -4)
			peak = l.y
		if not was and peak - l.y > 3.2:
			c.sfx.play("soft", 2)
			shake = minf(0.35, (peak - l.y) * 0.03)
			if peak - l.y > 4 and not can_fly: Net.act("fall", [peak - l.y])
		if not was and peak - l.y > 0.8: _puff(w, clampi(int((peak - l.y) * 3.0), 3, 12))
		peak = l.y
		var moved := Vector2(l.x - before.x, l.z - before.z).length()
		stepped += moved
		bob += moved
		if stepped > 2.1:
			stepped = 0.0
			var u := w.get_block(view.ox + int(floor(l.x)), int(floor(l.y - 0.1)), view.oz + int(floor(l.z)))
			if u > 0: c.sfx.play(Sfx.block_sound(Data.blocks[u]), -18, 0.8)

## A hard landing throws up a ring of dust in the colour of the ground. Dust from steps is in pops.gd.
func _puff(w: GlobeWorld, n: int) -> void:
	var u := w.get_block(view.ox + int(floor(l.x)), int(floor(l.y - 0.1)), view.oz + int(floor(l.z)))
	if u > 0: view.bits.pop(l + Vector3(0, 0.1, 0), Data.color_of(u).lightened(0.3), n, "puff")

func _ladder(w: GlobeWorld) -> bool:
	for h in [0.05, 0.9]:
		var id := w.get_block(view.ox + int(floor(l.x)), int(floor(l.y + h)), view.oz + int(floor(l.z)))
		if id > 0 and Data.blocks[id].get("climb", false): return true
	return false

## Where the camera is and how it is turned on foot: eyes, behind or in front.
func _walk_camera(dt: float) -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var n := ceili(dt / 0.01)
	for i in n: # a soft spring, so a landing settles instead of stopping dead
		_dip_v += (-_dip * 260.0 - _dip_v * 24.0) * dt / n
		_dip += _dip_v * dt / n
	_low = lerpf(_low, low(), 1.0 - exp(-14.0 * dt))
	var e := l + Vector3(0, Game.EYE - _low, 0)
	var flat := Vector2(vel.x, vel.z).length()
	_amp = lerpf(_amp, clampf(flat / 5.2, 0, 1.1) if ground and not fly and not in_water else 0.0, 1.0 - exp(-7.0 * dt))
	_lean = lerpf(_lean, clampf(vel.dot(b.x) / 6.0, -1, 1) if not fly else 0.0, 1.0 - exp(-6.0 * dt))
	var fight := third == 1 and Game.is_weapon(held()) and sit.is_empty()
	shoulder = lerpf(shoulder, 1.0 if fight else 0.0, 1.0 - exp(-7.0 * dt)) if third == 1 else 0.0
	_open_k = lerpf(_open_k, 1.0 if busy_hands() else (0.4 if aloft == "jet" else (0.55 if falls else 0.0)), 1.0 - exp(-4.0 * dt))
	if third > 0:
		var d := b.z * (1.0 if third == 1 else -1.0)
		var far := lerpf(4.0, CLOSE, shoulder) + 2.6 * _open_k
		e.y += 0.12 + 0.06 * shoulder
		_over_k = lerpf(_over_k, 1.0 if falls else (0.5 if aloft == "glider" else 0.0), 1.0 - exp(-3.0 * dt))
		if _over_k > 0.01: # from above, so one sees how the body lies on the air
			var up := world().raycast(view.ox, view.oz, e, b.y, 2.4, false)
			e += b.y * minf(1.9 * _over_k, maxf(0.0, up.dist - 0.4) if up.has("dist") else 9.0)
		if shoulder > 0.01: # first to the side, then back, and neither goes through a wall
			var side := world().raycast(view.ox, view.oz, e, b.x, BESIDE + 0.3, false)
			var wide: float = (clampf(side.dist - 0.3, 0.0, BESIDE) if side.has("dist") else BESIDE) * shoulder
			_beside = wide if wide < _beside else lerpf(_beside, wide, 1.0 - exp(-9.0 * dt))
			e += b.x * _beside
		else: _beside = 0.0
		var hit := world().raycast(view.ox, view.oz, e, d, far + 0.6, false)
		var room: float = clampf(hit.dist - 0.3, 0.4, far) if hit.has("dist") else far
		_far = room if room < _far else lerpf(_far, room, 1.0 - exp(-5.0 * dt)) # in at once, out gently
		e += d * _far
		if third == 2: b = Basis(Vector3.UP, yaw + PI) * Basis(Vector3.RIGHT, -pitch)
	elif c.opt.bob:
		var a := bob * 1.75
		e += b.x * sin(a) * 0.026 * _amp + Vector3.UP * ((0.5 - absf(cos(a))) * 0.04 * _amp + clampf(_dip, -0.16, 0.05))
		if in_water and not ground: e.y += sin(c.now * 1.7) * 0.03
		b = b * Basis(Vector3.BACK, -sin(a) * 0.0035 * _amp - _lean * 0.009) * Basis(Vector3.RIGHT, absf(cos(a)) * 0.003 * _amp)
	if not ground: b = _air_view(b)
	if aloft == "chute" and third == 0: e += Basis(Vector3.UP, yaw) * Vector3(sin(sway.a.x), 0, -sin(sway.a.y)) * 0.5
	return Transform3D(b, e)

## In the air the view moves with the body: it leans into turns, swings under a canopy, trembles in the wind of a fall,
## rolls with a tumble over the side and is thrown back by a jetpack. All but the leaning goes with the walking sway in the settings.
func _air_view(b: Basis) -> Basis:
	var own := 1.0 if third == 0 else 0.45
	if aloft == "glider": b = b * Basis(Vector3.BACK, lean * 0.45 * own)
	elif falls: b = b * Basis(Vector3.BACK, lean * 0.4 * own)
	if not c.opt.bob: return b
	if aloft == "chute": b = b * Basis(Vector3.BACK, sway.a.x * 0.55 * own) * Basis(Vector3.RIGHT, sway.a.y * 0.4 * own)
	if falls:
		var k := smoothstep(20.0, 60.0, vel.length()) * 0.006 * own
		b = b * Basis(Vector3.BACK, (sin(c.now * 27.0) + sin(c.now * 41.0)) * k) * Basis(Vector3.RIGHT, sin(c.now * 33.0) * k)
		if tumble > 0.0 and tumble_way.y != 0.0 and third == 0: b = b * Basis(Vector3.BACK, -tumble_way.y * TAU * smoothstep(1.0, 0.0, tumble / AirMoves.TUMBLE))
	return b * Basis(Vector3.RIGHT, recoil.x * own)

func _walk_fov() -> float:
	if aloft == "glider": return 6.0 + clampf((wing.length() - 11.0) * 0.85, 0.0, 13.0)
	if falls: return remap(clampf(vel.length(), 14.0, 60.0), 14.0, 60.0, 2.0, 22.0)
	if aloft == "jet": return 7.0 * push
	if aloft == "chute": return -3.0
	if aloft == "hook": return clampf(vel.length() * 0.6, 0.0, 8.0)
	return (6.0 if sprinting and Vector2(vel.x, vel.z).length() > 4.2 else 0.0) - (4.0 if head_wet else 0.0)

## The eyes lead. Standing still, the head turns first and the body only follows once it has to, all the way until the
## head is straight again. Moving, the body faces the way it walks while the head keeps looking.
func _turn_body(dt: float) -> float:
	var was := body_yaw
	if falls or aloft in ["glider", "chute", "hook"]: # the whole body flies where the eyes look
		body_yaw = lerp_angle(body_yaw, yaw, 1.0 - exp(-6.0 * dt))
		return angle_difference(was, body_yaw) / maxf(dt, 0.001)
	if not sit.is_empty():
		body_yaw = sit.yaw
		return 0.0
	var side := angle_difference(body_yaw, yaw)
	var set_: bool = fight != null and fight.bits() & Arms.READY != 0 # ready to fight: the chest faces where they look
	var flat := Vector2(vel.x, vel.z).length()
	if flat > 0.7 or fly or (in_water and not ground):
		var v := vel.rotated(Vector3.UP, -yaw)
		var off := clampf(atan2(v.x, absf(v.z) + 0.25 * flat) * smoothstep(0.7, 2.0, flat), -0.8, 0.8)
		off *= (0.25 if set_ else 1.0) * (1.0 - 0.6 * shoulder) # with a weapon up, the chest stays towards the crosshair
		body_yaw = lerp_angle(body_yaw, yaw - (off if v.z < 0.3 * flat else -off), 1.0 - exp(-11.0 * dt))
		_turning = false
	else:
		if absf(side) > (0.06 if set_ else (NECK if avatar.swing <= 0.0 and shoulder < 0.5 else 0.3)): _turning = true
		if _turning:
			body_yaw = lerp_angle(body_yaw, yaw, 1.0 - exp(-7.5 * dt))
			if absf(side) < 0.05: _turning = false
	side = angle_difference(body_yaw, yaw)
	if absf(side) > 1.25: body_yaw = yaw - signf(side) * 1.25
	body_yaw = wrapf(body_yaw, -PI, PI)
	return angle_difference(was, body_yaw) / maxf(dt, 0.001)

func _bench_yaw() -> float: return Deck.seats(c.ents.ships[veh].item)[bench][1] if c.ents.ships.has(veh) else 0.0

## The player's own body, seen from outside.
func _body(dt: float) -> void:
	if veh != "": body_yaw = _bench_yaw() if bench >= 0 else head.x if on_deck else yaw
	var turn := _turn_body(dt) if veh == "" else 0.0
	if avatar.swing > _was_swing + 0.01: swings = (swings + 1) & 255
	var seat := BoatShape.seat(c.ents.ships.get(veh, {}), c.me) if veh != "" else -1
	avatar.visible = (veh == "" or seat >= 0) and third > 0
	if seat >= 0 and third > 0: # at the wheel or on the bench of an open boat
		avatar.transform = Transform3D(Basis(q), l) * BoatShape.sits(seat)
		avatar.hold("")
		avatar.animate(dt, Avatar.SIT, 0.0, {"vel": Vector3.ZERO, "head": 0.0, "turn": 0.0})
	elif avatar.visible:
		avatar.transform = Transform3D(Basis(Vector3.UP, body_yaw), l)
		avatar.hold(in_hand())
		avatar.eating = meal > 0.0
		avatar.animate(dt, anim(), pitch, {"vel": vel.rotated(Vector3.UP, -body_yaw), "head": angle_difference(body_yaw, yaw), "turn": turn, "lean": lean, "push": push})
	else: avatar.swing = maxf(0.0, avatar.swing - dt * 4.5)
	_was_swing = avatar.swing
