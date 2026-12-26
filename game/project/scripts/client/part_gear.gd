extends ClientPart
## What the player sees and hears of the gear on their back and of motor tools: the wing over their own head, a small
## slot beside the bar while something is worn, sounds, and the word when to open it. Flying itself: player_air.gd.

var view_: GearView ## for the player's own eyes; from outside the avatar shows it
var gauge: Control
var motor: AudioStreamPlayer
var roar: AudioStreamPlayer
var rush: AudioStreamPlayer
var was := "" ## what was worn a moment ago
var puff := 0.0

func setup() -> void:
	view_ = GearView.new()
	view_.top_level = true
	view_.eyes = true
	add_child(view_)
	gauge = Control.new()
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	gauge.position = Vector2(-318, -70)
	gauge.size = Vector2(60, 56)
	gauge.draw.connect(_draw)
	c.ui.hud.add_child(gauge)
	motor = c.sfx.loop(c.sfx.make(0.5, func(t, r): return fposmod(t * 88.0, 1.0) * 0.5 - 0.25 + sin(t * TAU * 176.0) * 0.15 + r * 0.1, 0.5))
	roar = c.sfx.loop(c.sfx.make(1.0, func(t, r): return r * (0.75 + 0.15 * sin(t * TAU * 31.0)) + sin(t * TAU * 62.0) * 0.12, 0.22))
	rush = c.sfx.loop(c.sfx.make(2.0, func(t, r): return r * (0.7 + 0.2 * sin(t * TAU)), 0.12))

func reset() -> void:
	was = ""
	view_.visible = false
	for a in [motor, roar, rush]: a.volume_db = -80

func _draw() -> void:
	var s = c.player.worn()
	gauge.draw_style_box(Kit.box(Color(c.ui.ground, 0.72), 5, 0, c.ui.edge), Rect2(0, 0, 60, 56))
	var on: bool = c.player.aloft != ""
	var r := Rect2(4, 4, 52, 48)
	gauge.draw_style_box(Kit.box(Color(0.31, 0.66, 1.0, 0.2) if on else Color(0.02, 0.035, 0.09, 0.55), 4, 0, Color(c.ui.edge, 0.5)), r)
	Slot.paint(gauge, r, s)

func _hum(a: AudioStreamPlayer, k: float, loud: float, pitch: float, dt: float) -> void:
	a.volume_db = lerpf(a.volume_db, lerpf(-46.0, loud, sqrt(k)) if k > 0.01 else -80.0, 1.0 - exp(-14.0 * dt))
	a.pitch_scale = lerpf(a.pitch_scale, pitch, 1.0 - exp(-8.0 * dt))

func step(dt: float) -> void:
	var p: Player = c.player
	var kind := Gear.kind_of(p.worn())
	if p.aloft != "" and (p.veh != "" or not p.sit.is_empty() or (p.aloft != "chute" and kind != p.aloft)): p.fold()
	if kind != was:
		if kind != "" and c.playing(): c.ui.tip({"chute": "Press [key:Space] again while you fall to open your parachute.", "glider": "Jump off something high and press [key:Space] again to glide.", "jet": "Press [key:Space] again in the air and hold it to climb."}[kind])
		was = kind
	gauge.visible = kind != "" and p.veh == ""
	if gauge.visible: gauge.queue_redraw()
	# the player's own wing or flames, only without an avatar around them
	var shows: bool = p.aloft != "" and p.third == 0 and p.veh == "" and not c.hide_ui
	view_.step(dt, p.aloft if shows else "", p.vel.rotated(Vector3.UP, -p.yaw), p.lean, p.push)
	if view_.visible: view_.transform = Transform3D(Basis(Vector3.UP, p.yaw), p.l + Vector3(0, 1.02, 0))
	var digs: bool = p.digs and p.rig.kind in ToolArt.MOTOR
	_hum(motor, 1.0 if digs else 0.0, -15.0, (1.15 if p.rig.kind == "saw" else 0.8) - 0.12 * float(p.dig > 0.05), dt)
	_hum(roar, p.push if p.aloft == "jet" else 0.0, -9.0, 0.9 + 0.2 * p.push, dt)
	_hum(rush, clampf((p.vel.length() - 5.0) / 22.0, 0.0, 1.0) if p.busy_hands() else 0.0, -7.0, 0.7 + p.vel.length() * 0.018, dt)
	puff -= dt
	if p.aloft == "jet" and p.push > 0.5 and puff <= 0 and p.above < 5.0: # dust where the flames hit the ground
		puff = 0.09
		p._puff(p.world(), 3) if p.ground else c.view.bits.pop(p.l - Vector3(0, p.above - 0.1, 0), Color(0.85, 0.87, 0.9), 2, "puff")

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"gear_left": if c.player.worn(): c.player.worn()[2] = int(d)
		"gear_no": c.player.aloft = ""
		"gear_filled": c.sfx.play("click", -4, 0.6)
		_: return false
	return true

func says(_t: Dictionary, _it: Dictionary) -> String:
	var p: Player = c.player
	if p.aloft == "glider" and p.open_t < 5.0: return "Look down for speed, up for height   [key:Space] Fold"
	if p.aloft != "" or p.ground or p.in_water or p.fly or p.vel.y > -5.0 or p.above < 7.0 or not Gear.ready(p.worn(), p.planet()): return ""
	return {"chute": "[key:Space] Open your parachute", "glider": "[key:Space] Glide", "jet": "Hold [key:Space] Jetpack"}[Gear.kind_of(p.worn())]
