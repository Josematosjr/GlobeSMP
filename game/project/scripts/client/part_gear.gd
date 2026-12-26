extends ClientPart
## What the player sees and hears of the gear on their back and of motor tools: the wing over their own head, a small
## slot beside the bar while something is worn, sounds, warm air that rises, and the word when to open it. Flying itself:
## player_air.gd. Wind, trails and ropes: air_fx.gd.

var view_: GearView ## for the player's own eyes; from outside the avatar shows it
var gauge: Control
var motor: AudioStreamPlayer
var roar: AudioStreamPlayer
var rush: AudioStreamPlayer
var fx: AirFx
var gale: AudioStreamPlayer ## the wind of a fall
var reel: AudioStreamPlayer
var held := false ## the right button is still down after a throw
var was := "" ## what was worn a moment ago
var puff := 0.0

func setup() -> void:
	view_ = GearView.new()
	view_.top_level = true
	view_.eyes = true
	add_child(view_)
	fx = AirFx.new()
	fx.setup(c)
	add_child(fx)
	gauge = Control.new()
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	gauge.position = Vector2(-318, -70)
	gauge.size = Vector2(60, 56)
	gauge.draw.connect(_draw)
	c.ui.hud.add_child(gauge)
	motor = c.sfx.loop(c.sfx.make(0.5, func(t, r): return fposmod(t * 88.0, 1.0) * 0.5 - 0.25 + sin(t * TAU * 176.0) * 0.15 + r * 0.1, 0.5))
	roar = c.sfx.loop(c.sfx.make(1.0, func(t, r): return r * (0.75 + 0.15 * sin(t * TAU * 31.0)) + sin(t * TAU * 62.0) * 0.2 + sin(t * TAU * 44.0) * 0.14, 0.22))
	rush = c.sfx.loop(c.sfx.make(2.0, func(t, r): return r * (0.7 + 0.2 * sin(t * TAU)), 0.12))
	gale = c.sfx.loop(c.sfx.make(2.0, func(t, r): return r * (0.8 + 0.12 * sin(t * TAU * 2.0) + 0.1 * sin(t * TAU * 3.5)), 0.3))
	reel = c.sfx.loop(c.sfx.make(0.5, func(t, r): return (fposmod(t * 34.0, 1.0) - 0.5) * 0.25 * (0.5 + r) + sin(t * TAU * 210.0) * 0.12, 0.7))
	c.sfx.lib.ignite = c.sfx.make(0.7, func(t, r): return (r * exp(-t * 6.0) + sin(t * 330.0 * exp(-t * 2.0)) * exp(-t * 7.0) * 0.8) * 0.85, 0.3)
	c.sfx.lib.cough = c.sfx.make(0.9, func(t, r): return r * (0.6 + 0.4 * signf(sin(t * TAU * 9.0))) * exp(-t * 3.2) * 0.8, 0.4)
	c.sfx.lib.clank = c.sfx.make(0.25, func(t, r): return (sin(t * 6900.0) + sin(t * 9400.0) * 0.6) * exp(-t * 26.0) * 0.35 + r * exp(-t * 70.0) * 0.5)
	c.sfx.lib.canopy = c.sfx.make(0.6, func(t, r): return r * minf(1.0, t * 40.0) * (exp(-t * 14.0) + 0.25 * exp(-t * 4.0) * absf(sin(t * 60.0))), 0.35)

func reset() -> void:
	was = ""
	view_.visible = false
	fx.reset()
	for a in [motor, roar, rush, gale, reel]: a.volume_db = -80

func _draw() -> void:
	var s = c.player.worn()
	gauge.draw_style_box(Kit.box(Color(c.ui.ground, 0.72), 5, 0, c.ui.edge), Rect2(0, 0, 60, 56))
	var on: bool = c.player.aloft != ""
	var r := Rect2(4, 4, 52, 48)
	gauge.draw_style_box(Kit.box(Color(0.31, 0.66, 1.0, 0.2) if on else Color(0.02, 0.035, 0.09, 0.55), 4, 0, Color(c.ui.edge, 0.5)), r)
	Slot.paint(gauge, r, s)
	if Gear.kind_of(s) == "jet" and c.player.heat > 0.02: # how hot it is, up the side
		var h: float = c.player.heat
		var col := Color("#ffb347").lerp(Color("#ff4b33"), smoothstep(0.5, 1.0, h))
		if c.player.hot: col = Color("#ff4b33") if fposmod(c.now * 5.0, 1.0) < 0.6 else Color("#ffd27a")
		gauge.draw_style_box(Kit.box(Color(0.02, 0.035, 0.09, 0.75), 3), Rect2(-11, 2, 8, 52))
		gauge.draw_style_box(Kit.box(col, 2), Rect2(-9, 4 + 48 * (1.0 - h), 4, 48 * h))

func _hum(a: AudioStreamPlayer, k: float, loud: float, pitch: float, dt: float) -> void:
	a.volume_db = lerpf(a.volume_db, lerpf(-46.0, loud, sqrt(k)) if k > 0.01 else -80.0, 1.0 - exp(-14.0 * dt))
	a.pitch_scale = maxf(0.05, lerpf(a.pitch_scale, pitch, 1.0 - exp(-8.0 * dt)))

func step(dt: float) -> void:
	var p: Player = c.player
	var kind := Gear.kind_of(p.worn())
	if p.aloft != "" and (p.veh != "" or not p.sit.is_empty() or (p.aloft == "hook" and not p.held().has("hook")) or (p.aloft in ["glider", "jet"] and kind != p.aloft)): p.fold()
	held = held and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if kind != was:
		if kind != "" and c.playing(): c.ui.tip({"chute": "Press [key:Space] again while you fall to open your parachute.", "glider": "Jump off something high and press [key:Space] again to glide.", "jet": "Press [key:Space] again in the air for a kick and hold it to climb. Mind the heat."}[kind])
		was = kind
	gauge.visible = kind != "" and p.veh == ""
	if gauge.visible: gauge.queue_redraw()
	# the player's own wing or flames, only without an avatar around them
	var shows: bool = p.aloft in ["glider", "chute", "jet"] and p.third == 0 and p.veh == "" and not c.hide_ui
	view_.hue = p.avatar.hue
	view_.step(dt, p.aloft if shows else "", p.vel.rotated(Vector3.UP, -p.yaw), Vector2(p.lean, p.sway.a.y if p.aloft == "chute" else 0.0), p.push)
	if view_.visible: view_.transform = Transform3D(Basis(Vector3.UP, p.yaw), p.l + Vector3(0, 1.02, 0))
	var digs: bool = p.digs and p.rig.kind in ToolArt.MOTOR
	_hum(motor, 1.0 if digs else 0.0, -15.0, (1.15 if p.rig.kind == "saw" else 0.8) - 0.12 * float(p.dig > 0.05), dt)
	_hum(roar, p.push if p.aloft == "jet" else 0.0, -5.0, (0.6 if p.hot else 0.85) + 0.3 * p.push + p.vel.y * 0.006, dt)
	_hum(rush, clampf((p.vel.length() - 5.0) / 22.0, 0.0, 1.0) if p.busy_hands() else 0.0, -7.0, 0.7 + p.vel.length() * 0.018, dt)
	_hum(gale, smoothstep(12.0, 58.0, p.vel.length()) if p.falls else 0.0, -2.0, 0.55 + p.vel.length() * 0.016, dt)
	_hum(reel, 1.0 if p.aloft == "hook" and p.vel.length() > 2.0 else 0.0, -13.0, 0.8 + p.vel.length() * 0.03, dt)
	if p.aloft == "chute" and p.open_t > 0.25 and p.open_t - dt <= 0.25: # the cloth fills
		c.sfx.play("canopy", 2)
		p.shake = maxf(p.shake, 0.12)
	fx.step(dt)
	puff -= dt
	if p.aloft == "jet" and p.push > 0.5 and puff <= 0 and p.above < 5.0: # dust where the flames hit the ground
		puff = 0.09
		p._puff(p.world(), 3) if p.ground else c.view.bits.pop(p.l - Vector3(0, p.above - 0.1, 0), Color(0.85, 0.87, 0.9), 2, "puff")

## Warm air rises in some places over open land, and a wing can circle in it.
func wind(at: Vector3) -> Vector3:
	var off := fx.warm_off(at)
	return Vector3.UP * Gear.rising(off, c.player.above) if off < Gear.WARM.x else Vector3.ZERO

func use(target: Dictionary, item: Dictionary) -> bool:
	if not item.has("hook") or (target.has("x") and Data.blocks[target.id].has("use") and not c.player.crouching()): return false
	if held or c.player.planet().get("kind", "station") == "station": return true
	held = true
	c.player.hand_swing = 1.0
	c.player.avatar.swing = 1.0
	c.player.throw_hook()
	return true

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"gear_left": if c.player.worn(): c.player.worn()[2] = int(d)
		"gear_no": c.player.aloft = ""
		"hook_no": if c.player.aloft == "hook": c.player.fold()
		"hook": fx.ropes[d[0]] = {"b": d[1], "pos": [d[2], d[3], d[4]], "t": 0.0}
		"gear_filled": c.sfx.play("click", -4, 0.6)
		_: return false
	return true

func says(_t: Dictionary, it: Dictionary) -> String:
	var p: Player = c.player
	if p.aloft == "glider": return "Look down for speed, up for height   [key:Space] Fold" if p.open_t < 5.0 else ""
	if p.aloft == "hook": return "[key:Space] Let go"
	if p.aloft == "jet": return "Too hot, let it cool" if p.hot else ""
	if p.falls and p.above > 24.0 and Gear.kind_of(p.worn()) == "" and p.falls_t < 6.0: return "[key:W] and look down to dive   [key:Shift] Slow   [key:Space] Flip"
	if it.has("hook") and p.aloft == "": return ("[key:RMB] Pull yourself there" if fx.in_reach() else "")
	if p.aloft != "" or p.ground or p.in_water or p.fly or p.vel.y > -5.0 or p.above < 7.0 or not Gear.ready(p.worn(), p.planet()): return ""
	return {"chute": "[key:Space] Open your parachute", "glider": "[key:Space] Glide", "jet": "Hold [key:Space] Jetpack"}[Gear.kind_of(p.worn())]
