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
static var _fire: StandardMaterial3D
static var _cone: Mesh

var kind := ""
var big: MeshInstance3D ## wing or canopy
var flames: Array[MeshInstance3D] = []
var eyes := false ## seen from right below: further ahead, so the bars don't fill the view
var wide := 0.0 ## 0 folded, 1 open
var _t := 0.0

static func clear() -> void:
	_made.clear()
	_fire = null
	_cone = null

static func _flat(c: Color, glow := 0.0) -> Dictionary: return {"c": c, "tone": 0.04, "shine": [0.0, 0.3, glow]}

static func shape(k: String) -> Shaper:
	var s := Shaper.new()
	s.px = DOT
	s.unit = DOT * 0.5
	match k:
		"glider", "glider_own": # two swept panels on a dark spar, orange tips and stripes, a bar to hold on to
			for w in [-1.0, 1.0]:
				var ring := func(x: float, z: float, half: float, thick: float, y := 0.0) -> Array: return [Vector3(x * w, y + x * 0.07, z), half, thick, 0, 0, 0.0]
				s.loft(_flat(WHITE), [ring.call(0.12, 0.0, 0.78, 0.05), ring.call(1.15, 0.28, 0.62, 0.05), ring.call(2.1, 0.6, 0.44, 0.04)])
				s.loft(_flat(ORANGE), [ring.call(2.08, 0.6, 0.46, 0.055), ring.call(2.62, 0.82, 0.3, 0.05), ring.call(2.95, 1.0, 0.1, 0.04)])
				s.loft(_flat(ORANGE), [ring.call(0.86, 0.2, 0.7, 0.062), ring.call(1.1, 0.27, 0.65, 0.062)])
				s.loft(_flat(DARK), [ring.call(0.1, -0.72, 0.06, 0.08), ring.call(1.15, -0.3, 0.055, 0.075), ring.call(2.75, 0.52, 0.04, 0.055)])
				s.box(_flat(DARK), Vector3(0.24 * w, -0.52, -0.3), Vector3(0.05, 1.12, 0.05), 0, Vector3(0.1, 0, 0.12 * w))
				if k == "glider": s.box(_flat(DARK), Vector3(0.2 * w, -0.46, 0.34), Vector3(0.04, 1.0, 0.04), 0, Vector3(-0.35, 0, 0.1 * w))
			s.loft(_flat(NAVY), [Shaper.at(0, 0.02, -0.98, 0.1, 0.05), Shaper.at(0, 0.03, -0.6, 0.25, 0.1), Shaper.at(0, 0.03, 0.7, 0.2, 0.09), Shaper.at(0, 0.03, 1.05, 0.08, 0.05)])
			s.loft(_flat(ORANGE), [Shaper.at(0, 0.13, 0.4, 0.03, 0.05), Shaper.at(0, 0.3, 1.0, 0.03, 0.2), Shaper.at(0, 0.36, 1.2, 0.03, 0.14)])
			s.box(_flat(GREY), Vector3(0, -1.06, -0.36), Vector3(0.86, 0.07, 0.07))
		"chute": # seven cushions on an arc, and lines down to the shoulders
			for i in 7:
				var a := (i - 3) * 0.33
				var at := Vector3(sin(a) * 2.35, 2.55 + cos(a) * 1.05 - 1.05, 0)
				var tilt := atan2(-sin(a) * 1.05, cos(a) * 2.35)
				s.box(_flat(ORANGE if i % 2 else WHITE), at, Vector3(0.84, 0.24, 1.9 - 0.12 * absf(i - 3)), 0, Vector3(0, 0, tilt), {"bev": 0.35})
			for w in [-1.0, 1.0]: for f in [-0.7, 0.7]: for reach in [2.0, 1.0]:
				var top := Vector3(reach * w, 2.42 - (0.36 if reach > 1.5 else 0.08), f)
				var low := Vector3(0.26 * w, 0.42, 0.06 * signf(f))
				var d := top - low
				var b := Basis(Quaternion(Vector3.UP, d.normalized()))
				s.box(_flat(GREY), (top + low) * 0.5, Vector3(0.035, d.length(), 0.035), 0, b.get_euler())
	s.finish()
	return s

static func get_shape(k: String) -> Array:
	if not _made.has(k):
		var s := shape(k)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/beast.gdshader")
		mat.set_shader_parameter("coat", ImageTexture.create_from_image(Coat.new().paint(s)))
		_made[k] = [Shaper.mesh(s.arrays(false)), mat]
	return _made[k]

func _show(k: String) -> void:
	kind = k
	wide = 0.0
	if big: big.queue_free()
	for f in flames: f.queue_free()
	big = null
	flames.clear()
	if k == "jet":
		if _fire == null:
			_fire = StandardMaterial3D.new()
			_fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_fire.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			_fire.albedo_color = Color(0.32, 0.72, 1.0, 0.85)
			_fire.disable_receive_shadows = true
			var c := CylinderMesh.new()
			c.top_radius = 0.1
			c.bottom_radius = 0.0
			c.height = 0.95
			c.radial_segments = 6
			c.rings = 0
			_cone = c
		for w in [-1.0, 1.0]:
			for q in [1.0, 0.55]: # a white-hot core inside the blue
				var m := MeshInstance3D.new()
				m.mesh = _cone
				m.material_override = _fire
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				m.position = Vector3(0.14 * w, 0.0, 0.33)
				m.set_meta("size", q)
				add_child(m)
				flames.append(m)
	elif k != "":
		big = MeshInstance3D.new()
		var made := get_shape("glider_own" if eyes and k == "glider" else k) # the back bars would hang right before the eyes
		big.mesh = made[0]
		big.material_override = made[1]
		big.visibility_range_end = 160.0 # somebody is flying with it
		add_child(big)

## Every frame. k: what is open, "" for nothing. way: speed in this body's frame. bend: how far it leans into a turn.
func step(dt: float, k: String, way: Vector3, bend: float, push := 1.0) -> void:
	_t += dt
	if k != kind and k != "": _show(k)
	wide = move_toward(wide, 1.0 if k != "" else 0.0, dt * (4.0 if k != "" else 6.0))
	visible = wide > 0.0
	if k == "" and wide <= 0.0 and kind != "": return _show("")
	if not visible: return
	var e := 1.0 - pow(1.0 - wide, 3.0)
	match kind:
		"glider":
			var climb := clampf(atan2(way.y + 1.5, maxf(4.0, Vector2(way.x, way.z).length())), -1.1, 0.7)
			big.basis = (Basis(Vector3.BACK, bend) * Basis(Vector3.RIGHT, climb)).scaled_local(Vector3(maxf(0.15, e), 1.0, 0.6 + 0.4 * e))
			big.position = Basis(Vector3.BACK, bend) * Vector3(0, 1.12, -0.12) + Vector3.UP * sin(_t * 9.0) * 0.012 + (Vector3(0, 0.3, -0.75) if eyes else Vector3.ZERO)
		"chute":
			big.basis = Basis.from_euler(Vector3(sin(_t * 1.3) * 0.05 - way.z * 0.015, 0, bend - way.x * 0.02)).scaled_local(Vector3(maxf(0.12, e), 0.4 + 0.6 * e, maxf(0.2, e)))
			big.position = Vector3(0, 0.05, 0.12)
		"jet":
			for f in flames:
				var q: float = f.get_meta("size")
				var long := (0.55 + 0.3 * sin(_t * 47.0 + f.position.x * 9.0) * 0.4 + 0.2) * push * q * e
				f.scale = Vector3(q, maxf(0.01, long), q)
				f.position.y = 0.06 - 0.475 * long
				f.visible = push > 0.05
