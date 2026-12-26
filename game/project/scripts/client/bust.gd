class_name Bust
extends SubViewportContainer
## Head and shoulders of somebody, alive, for cards and screens. Drawn 12 times a second: small, and only while it is seen.

var stage := SubViewport.new()
var who := Avatar.new()
var _wait := 0.0

static func of(look: Dictionary, wide := 96.0, high := 96.0) -> Bust:
	var b := Bust.new()
	b.custom_minimum_size = Vector2(wide, high)
	b.who.wear(look)
	return b

func _init() -> void:
	stretch = true
	mouse_filter = MOUSE_FILTER_IGNORE
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	stage.add_child(who)
	who.rotation.y = -0.35
	var cam := Camera3D.new()
	cam.fov = 24
	cam.transform = Transform3D(Basis(), Vector3(0, 1.66, -2.7)).looking_at(Vector3(0, 1.52, 0))
	stage.add_child(cam)
	for q in [[Vector3(0.45, -0.5, 0.9), 1.3, Color(1, 0.94, 0.86)], [Vector3(-0.9, -0.1, 0.4), 0.7, Color(0.45, 0.65, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.transform.basis = Basis.looking_at(q[0], Vector3.UP)
		l.light_energy = q[1]
		l.light_color = q[2]
		stage.add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.56, 0.74)
	stage.add_child(we)

func _process(dt: float) -> void:
	_wait += dt
	if _wait < 0.08 or not is_visible_in_tree(): return
	who.animate(_wait, 0, 0.0)
	_wait = 0.0
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
