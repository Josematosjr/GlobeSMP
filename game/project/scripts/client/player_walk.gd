class_name PlayerWalk
extends PlayerCore
## On foot: walking, sprinting, sneaking, jumping, swimming and creative flight, with the camera and body on foot.

const WALK := 4.4
const SPRINT := 6.0
const SNEAK := 1.5
const JUMP := 8.35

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
	in_water = mid or (feet and not ground)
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
	if c.stats.get("food", 20) <= 3 and sprinting and not can_fly: sp = WALK
	var dir := Basis(Vector3.UP, yaw) * Vector3(r, 0, -f)
	if dir.length() > 1: dir = dir.normalized()
	if fly:
		sp = 34.0 if sprinting else 12.0
		var want := dir * sp + Vector3.UP * (up - dn) * sp * 0.8
		vel = vel.lerp(want, 1.0 - exp(-10 * dt))
	elif in_water:
		sp = 5.2 if sprinting and head_wet else 3.4
		if head_wet and f > 0: dir = look() * f + Basis(Vector3.UP, yaw) * Vector3(r, 0, 0)
		var want := dir * sp
		if up > 0: want.y = 4.4 if head_wet or mid else 2.5
		elif dn > 0: want.y = -4.0
		elif not head_wet or f <= 0: want.y = -0.9 if head_wet else -0.5
		vel = vel.lerp(want, 1.0 - exp(-5.0 * dt))
	else:
		var k := 13.0 if ground else 2.6
		var hv := Vector3(vel.x, 0, vel.z).lerp(dir * sp * (1.12 if not ground and sprinting else 1.0), 1.0 - exp(-k * dt))
		vel.x = hv.x
		vel.z = hv.z
		vel.y = maxf(vel.y - GRAVITY * g * dt, -60.0)
		if up > 0 and ground:
			vel.y = JUMP * lerpf(1.0, sqrt(g), 0.25)
			ground = false
	var before := l
	var m := (vel + current(dt, l + Vector3(0, 0.5, 0), feet and not fly) * (0.45 if ground else 1.0)) * dt # the current
	if sneak and ground and m.y <= 0: # keep feet on the edge
		for a in [0, 2]:
			var t := Vector3.ZERO
			t[a] = m[a]
			if m[a] != 0 and not w.overlaps(view.ox, view.oz, l + t + Vector3(0, -0.6, 0), Game.HALF - 0.01, 0.6):
				m[a] = 0
				vel[a] = 0
	var o := w.move(view.ox, view.oz, l, Game.HALF, Game.HEIGHT, m)
	l = Vector3(o[0], o[1], o[2])
	var was := ground
	ground = o[4] < 0
	if (o[3] != 0 or o[5] != 0) and in_water and up > 0 and not head_wet: vel.y = 7.4 # climb out onto the shore
	if o[3] != 0: vel.x = 0
	if o[4] != 0: vel.y = 0
	if o[5] != 0: vel.z = 0
	if fly and ground and dn > 0 and not c.creative(): fly = false
	if fly or in_water: peak = l.y
	peak = maxf(peak, l.y)
	if ground:
		if not was and peak - l.y > 3.2:
			c.sfx.play("soft", 2)
			shake = minf(0.35, (peak - l.y) * 0.03)
			if peak - l.y > 4 and not can_fly: Net.act("fall", [peak - l.y])
		peak = l.y
		var moved := Vector2(l.x - before.x, l.z - before.z).length()
		stepped += moved
		bob += moved
		if stepped > 2.1:
			stepped = 0.0
			var u := w.get_block(view.ox + int(floor(l.x)), int(floor(l.y - 0.1)), view.oz + int(floor(l.z)))
			if u > 0: c.sfx.play(Sfx.block_sound(Data.blocks[u]), -18, 0.8)

## Where the camera is and how it is turned on foot: eyes, behind or in front.
func _walk_camera(_dt: float) -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var e := eye()
	if third > 0:
		var d := b.z * (1.0 if third == 1 else -1.0)
		var hit := world().raycast(view.ox, view.oz, e, d, 4.2, false)
		e += d * (maxf(0.4, hit.dist - 0.25) if hit.has("dist") else 4.0)
		if third == 2: b = Basis(Vector3.UP, yaw + PI) * Basis(Vector3.RIGHT, -pitch)
	elif c.opt.bob and ground and not fly:
		var a: float = clampf(Vector2(vel.x, vel.z).length() / 5.0, 0, 1) * 0.035
		e += b.x * sin(bob * 1.9) * a + Vector3.UP * absf(cos(bob * 1.9)) * a
	return Transform3D(b, e)

func _walk_fov() -> float:
	return (7.0 if sprinting and Vector2(vel.x, vel.z).length() > 5 else 0.0) - (5.0 if head_wet else 0.0)

## The player's own body, seen from outside.
func _body(dt: float) -> void:
	avatar.visible = veh == "" and third > 0
	if avatar.visible:
		avatar.transform = Transform3D(Basis(Vector3.UP, yaw), l)
		avatar.animate(dt, anim(), pitch)
		avatar.hold(c.inv[slot][0] if c.inv.size() and c.inv[slot] else "")
