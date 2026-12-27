class_name GearView
extends Node3D
## Wing, canopy and flames of what is worn on the back while it is in use, for the player's own eyes and on others.
## Shapes are shared by everybody: one mesh with one small picture each, under 400 triangles. The origin is at the
## middle of the body, forward is -z.

const KINDS := ["glider", "chute", "jet"]
const DOT := 0.05
const WHITE := Color("#f3f5fa")
const GREY := Color("#b9c2d0")
const DARK := Color("#2c3444")
const NAVY := Color("#34507e")
const ORANGE := Color("#f28a2e")

static var _made := {} ## kind -> [mesh, material]
static var _fire: ArrayMesh ## both flames of a jetpack
static var _haze: ShaderMaterial

var kind := ""
var big: MeshInstance3D ## wing or canopy
var flame: MeshInstance3D
var haze: MeshInstance3D ## hot air under the flames, from High on
var glow: OmniLight3D
var eyes := false ## seen from right below: further ahead, so the bars don't fill the view
var wide := 0.0 ## 0 folded, 1 open
var hue := "" ## the colour of their nation
var far := 0.0 ## blocks from the camera
var _t := 0.0
var _age := 0.0 ## seconds since it was opened
var _load := 0.0 ## how far the wing tips bend
var _was_way := Vector3.ZERO

static func clear() -> void:
	_made.clear()
	_fire = null
	_haze = null

static func _flat(c: Color, glow := 0.0) -> Dictionary: return {"c": c, "tone": 0.04, "shine": [0.0, 0.3, glow]}

## hue: the colour of a nation for the cloth, "" is orange.
static func shape(k: String, hue := "") -> Shaper:
	var orange := Color(hue) if hue else ORANGE
	var s := Shaper.new()
	s.px = DOT
	s.unit = DOT * 0.5
	match k:
		"glider", "glider_own": # two swept panels on a dark spar, orange tips and stripes, a bar to hold on to
			for w in [-1.0, 1.0]:
				var ring := func(x: float, z: float, half: float, thick: float, y := 0.0) -> Array: return [Vector3(x * w, y + x * 0.07, z), half, thick, 0, 0, 0.0]
				s.loft(_flat(WHITE), [ring.call(0.12, 0.0, 0.78, 0.05), ring.call(1.15, 0.28, 0.62, 0.05), ring.call(2.1, 0.6, 0.44, 0.04)])
				s.loft(_flat(orange), [ring.call(2.08, 0.6, 0.46, 0.055), ring.call(2.62, 0.82, 0.3, 0.05), ring.call(2.95, 1.0, 0.1, 0.04)])
				s.loft(_flat(orange), [ring.call(0.86, 0.2, 0.7, 0.062), ring.call(1.1, 0.27, 0.65, 0.062)])
				s.loft(_flat(DARK), [ring.call(0.1, -0.72, 0.06, 0.08), ring.call(1.15, -0.3, 0.055, 0.075), ring.call(2.75, 0.52, 0.04, 0.055)])
				if k == "glider_own": s.box(_flat(DARK), Vector3(0.62 * w, -0.56, -0.3), Vector3(0.035, 1.22, 0.035), 0, Vector3(0.1, 0, 0.2 * w))
				else:
					s.box(_flat(DARK), Vector3(0.24 * w, -0.52, -0.3), Vector3(0.05, 1.12, 0.05), 0, Vector3(0.1, 0, 0.12 * w))
					s.box(_flat(DARK), Vector3(0.2 * w, -0.46, 0.34), Vector3(0.04, 1.0, 0.04), 0, Vector3(-0.35, 0, 0.1 * w))
			s.loft(_flat(NAVY), [Shaper.at(0, 0.02, -0.98, 0.1, 0.05), Shaper.at(0, 0.03, -0.6, 0.25, 0.1), Shaper.at(0, 0.03, 0.7, 0.2, 0.09), Shaper.at(0, 0.03, 1.05, 0.08, 0.05)])
			s.loft(_flat(orange), [Shaper.at(0, 0.13, 0.4, 0.03, 0.05), Shaper.at(0, 0.3, 1.0, 0.03, 0.2), Shaper.at(0, 0.36, 1.2, 0.03, 0.14)])
			var own := k == "glider_own" # wider and thinner before the own eyes
			s.box(_flat(GREY), Vector3(0, -1.16 if own else -1.06, -0.36), Vector3(1.6 if own else 0.86, 0.045 if own else 0.07, 0.045 if own else 0.07))
		"chute", "chute_own": # seven cushions on an arc, and lines down to the shoulders, wider and thinner before the own eyes
			var near := k == "chute_own"
			for i in 7:
				var a := (i - 3) * 0.33
				var at := Vector3(sin(a) * 2.35, 2.55 + cos(a) * 1.05 - 1.05, 0)
				var tilt := atan2(-sin(a) * 1.05, cos(a) * 2.35)
				s.box(_flat(orange if i % 2 else WHITE), at, Vector3(0.84, 0.24, 1.9 - 0.12 * absf(i - 3)), 0, Vector3(0, 0, tilt), {"bev": 0.35})
			for w in [-1.0, 1.0]: for f in [-0.7, 0.7]: for reach in [2.0, 1.0]:
				var top := Vector3(reach * w, 2.42 - (0.36 if reach > 1.5 else 0.08), f)
				var low := Vector3(0.72 * w, 0.3, 0.3 * signf(f)) if near else Vector3(0.26 * w, 0.42, 0.06 * signf(f))
				var d := top - low
				var b := Basis(Quaternion(Vector3.UP, d.normalized()))
				s.box(_flat(GREY), (top + low) * 0.5, Vector3(0.024 if near else 0.035, d.length(), 0.024 if near else 0.035), 0, b.get_euler())
		"claw": # the end of a grappling hook, pointing up
			s.box(_flat(GREY), Vector3(0, -0.06, 0), Vector3(0.07, 0.2, 0.07))
			for i in 3:
				var turned := Transform3D(Basis(Vector3.UP, i * TAU / 3.0), Vector3.ZERO)
				s.loft(_flat(orange if i == 0 else GREY), [Shaper.at(0, 0.02, 0.03, 0.022, 0.03), Shaper.at(0, 0.06, 0.13, 0.02, 0.028), Shaper.at(0, -0.02, 0.2, 0.014, 0.02), Shaper.at(0, -0.1, 0.19, 0.005, 0.008)], {"xf": turned})
	s.finish()
	return s

static func get_shape(k: String, hue := "") -> Array:
	var id := k + hue
	if not _made.has(id):
		var s := shape(k, hue)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/cloth.gdshader")
		mat.set_shader_parameter("canopy", 1.0 if k.begins_with("chute") else 0.0)
		mat.set_shader_parameter("coat", ImageTexture.create_from_image(Coat.new().paint(s)))
		_made[id] = [Shaper.mesh(s.arrays(false)), mat]
	return _made[id]

func _show(k: String) -> void:
	kind = k
	wide = 0.0
	_age = 0.0
	for q in [big, flame, haze, glow]: if q: q.queue_free()
	big = null
	flame = null
	haze = null
	glow = null
	if k == "jet":
		if _fire == null: _fire = Vehicle._beam_mesh([[Vector3(-0.155, 0, 0.33), 0.115], [Vector3(0.155, 0, 0.33), 0.115]], true)
		flame = _part(_fire, Vehicle.glow)
		flame.position.y = 0.08
		if Quality.level >= 1:
			glow = OmniLight3D.new()
			glow.light_color = Color(0.45, 0.75, 1.0)
			glow.omni_range = 5.0
			glow.omni_attenuation = 1.4
			glow.light_energy = 0.0
			glow.position = Vector3(0, -0.5, 0.45)
			add_child(glow)
		if Quality.level >= 2:
			if _haze == null:
				_haze = ShaderMaterial.new()
				_haze.shader = preload("res://shaders/heat.gdshader")
				_haze.render_priority = 1
			var m := QuadMesh.new()
			m.size = Vector2(1.5, 2.6)
			haze = _part(m, _haze)
			haze.position = Vector3(0, -1.15, 0.33)
	elif k != "":
		var made := get_shape(k + "_own" if eyes else k, hue) # the back bars would hang right before the eyes
		big = _part(made[0], made[1])
		big.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		big.visibility_range_end = 160.0 # somebody is flying with it

func _part(m: Mesh, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i

## Cloth that catches the wind goes a little too far and settles.
static func burst(t: float) -> float: return 0.0 if t <= 0.0 else 1.0 - exp(-4.6 * t) * cos(7.5 * t)

## Every frame. k: what is open, "" for nothing. way: speed in this body's frame. swing: how far it leans to the side and
## how far it swings forwards or backwards.
func step(dt: float, k: String, way: Vector3, swing: Vector2, push := 1.0) -> void:
	_t += dt
	if k != kind and k != "": _show(k)
	var shut := 1.1 if kind == "chute" else 6.0 # a canopy sinks down behind them
	wide = move_toward(wide, 1.0 if k != "" else 0.0, dt * (4.0 if k != "" else shut))
	_age = _age + dt if k != "" else _age
	visible = wide > 0.0
	if k == "" and wide <= 0.0 and kind != "": return _show("")
	if not visible: return
	var e := 1.0 - pow(1.0 - wide, 3.0)
	var jolt := (way - _was_way) / maxf(dt, 0.004)
	_was_way = way
	match kind:
		"glider":
			var speed := way.length()
			var climb := clampf(atan2(way.y + 1.5, maxf(4.0, Vector2(way.x, way.z).length())), -1.1, 0.7)
			var bank := Basis(Vector3.BACK, swing.x)
			_load = lerpf(_load, clampf(0.1 + absf(swing.x) * 0.45 + clampf(jolt.y, -20, 20) * 0.02, -0.25, 0.65), 1.0 - exp(-7.0 * dt))
			big.set_instance_shader_parameter("load", _load * e)
			big.set_instance_shader_parameter("flutter", 0.35 + smoothstep(13.0, 26.0, speed) + smoothstep(8.0, 5.0, speed) * 1.5)
			big.basis = (bank * Basis(Vector3.RIGHT, climb)).scaled_local(Vector3(maxf(0.15, e), 1.0, 0.6 + 0.4 * e))
			big.position = bank * Vector3(0, 1.12, -0.12) + Vector3.UP * sin(_t * 9.0) * 0.012 + (Vector3(0, 0.3, -0.75) if eyes else Vector3.ZERO)
		"chute": # first the lines run out, then the cloth fills with a bang
			var lines := smoothstep(0.0, 0.22, _age)
			var full := burst(_age - 0.18)
			var gone := 1.0 - wide if k == "" else 0.0
			var side := maxf(0.13, full) * (1.0 - gone * 0.35)
			big.set_instance_shader_parameter("flutter", 0.4 + 2.2 * exp(-2.0 * _age) + gone * 3.0)
			big.set_instance_shader_parameter("load", 0.25 * (1.0 - full) + gone * 1.2)
			big.basis = (Basis(Vector3.BACK, swing.x) * Basis(Vector3.RIGHT, swing.y + gone * 1.1)).scaled_local(Vector3(side, maxf(0.1, lines * (1.25 - 0.25 * minf(full, 1.0)) * (1.0 - gone * 0.55)), side))
			big.position = Vector3(0, 0.05 - gone * 0.8, 0.12 + gone * 1.2)
		"jet":
			var on := push * e * (0.9 + 0.1 * sin(_t * 47.0))
			flame.visible = push > 0.04
			flame.set_instance_shader_parameter("size", 3.0 + 11.0 * on)
			flame.set_instance_shader_parameter("power", 2.8 * minf(1.0, on * 1.6))
			flame.set_instance_shader_parameter("hot", smoothstep(0.55, 0.3, push)) # too hot, it coughs orange
			if glow:
				glow.visible = flame.visible and far < 40.0
				glow.light_energy = 1.7 * on
			if haze:
				haze.visible = flame.visible and far < 28.0
				haze.set_instance_shader_parameter("power", minf(1.0, on * 1.4))
