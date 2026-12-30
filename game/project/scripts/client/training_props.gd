class_name TrainingProps
extends Node3D
## What stands in the training yard besides its blocks: the screens over the far wall, banners, racks full of weapons and
## a few people on the benches. The place: scripts/training.gd.

const CLOTHS := ["#A3202A", "#2C5A9E", "#3F7A4A", "#8A5A1E"] ## a colour for each court
const RACK := ["iron_sword", "iron_spear", "bow", "iron_axe", "iron_warhammer"]
const SCREEN := Vector2(13.0, 4.2)

var folk := ShaderMaterial.new()
var screens: Array = [] ## of each court: [name, points, line below]
var joy := 0.0

func _init() -> void:
	add_child(ArenaProps.crowd_on(Training.seats(), [36, 52, 60, 60][Quality.level], folk, func(_at): return 0.0))
	for i in Training.COURTS:
		var m := Training.mid(i)
		var list := []
		for x in [-9.0, -3.0, 3.0, 9.0]: list.append([m + Vector3(x, 3.6, -33.1), Vector2(2.0, 4.6), 0.0]) # between the niches
		for z in [-7.0, 0.0]: for x in [-1, 1]: list.append([m + Vector3(x * 11.44, 1.75, z), Vector2(1.5, 3.0), -x * PI / 2])
		add_child(ArenaProps.hang(list, ArenaProps.cloth(Color(CLOTHS[i]))))
		_screen(m)
		for x in [-1, 1]: _rack(m + Vector3(x * 10.7, 0, 8.0), -x * PI / 2)

func _screen(m: Vector3) -> void:
	var n := MeshInstance3D.new()
	var a := SCREEN * 0.5
	n.mesh = StowawayProps._mesh([
		[StowawayProps.mat(Color("#5A3A22")), [[Vector3(-a.x + 1.0, -a.y - 0.8, -0.3), Vector3(0.7, 2.4, 0.7)], [Vector3(a.x - 1.0, -a.y - 0.8, -0.3), Vector3(0.7, 2.4, 0.7)], [Vector3(0, 0, -0.3), Vector3(SCREEN.x + 0.9, SCREEN.y + 0.9, 0.5)]]],
		[StowawayProps.mat(Color("#E3B04B")), [[Vector3(0, a.y + 0.2, 0), Vector3(SCREEN.x + 0.5, 0.18, 0.2)], [Vector3(0, -a.y - 0.2, 0), Vector3(SCREEN.x + 0.5, 0.18, 0.2)], [Vector3(-a.x - 0.2, 0, 0), Vector3(0.18, SCREEN.y + 0.5, 0.2)], [Vector3(a.x + 0.2, 0, 0), Vector3(0.18, SCREEN.y + 0.5, 0.2)]]],
		[StowawayProps.mat(Color("#1A0F1E"), true), [[Vector3.ZERO, Vector3(SCREEN.x, SCREEN.y, 0.1)]]]])
	n.position = m + Vector3(0, 13.2, -35.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var out := []
	for e in [[1.25, 1.15, "#FFE2A8"], [-0.25, 2.1, "#FFC861"], [-1.6, 0.8, "#C9A5E8"]]:
		var l := Label3D.new()
		l.font = Kit.wide() if e[1] > 1.0 else Kit.bold()
		l.font_size = 64
		l.pixel_size = e[1] / 64.0
		l.outline_size = 0
		l.modulate = Color(e[2])
		l.position = Vector3(0, e[0], 0.1)
		n.add_child(l)
		out.append(l)
	screens.append(out)

func write(i: int, a: String, b: String, d: String) -> void:
	for q in [[0, a], [1, b], [2, d]]:
		var l: Label3D = screens[i][q[0]]
		if l.text == q[1]: continue
		l.text = q[1]
		l.font_size = Kit.fits(q[1], 64, (SCREEN.x - 0.5) / l.pixel_size, l.font)

func _rack(at: Vector3, turn: float) -> void:
	var n := MeshInstance3D.new()
	var wood := StowawayProps.mat(Color("#7A4E2C"))
	n.mesh = StowawayProps._mesh([
		[wood, [[Vector3(-1.7, 0.75, 0), Vector3(0.16, 1.5, 0.16)], [Vector3(1.7, 0.75, 0), Vector3(0.16, 1.5, 0.16)], [Vector3(-1.7, 0.08, 0.1), Vector3(0.2, 0.16, 0.8)], [Vector3(1.7, 0.08, 0.1), Vector3(0.2, 0.16, 0.8)], [Vector3(0, 0.3, 0.1), Vector3(3.5, 0.12, 0.34)]]],
		[StowawayProps.mat(Color("#5A3820")), [[Vector3(0, 1.3, 0.06), Vector3(3.5, 0.14, 0.16)]]]])
	n.position = at
	n.rotation.y = turn
	add_child(n)
	for i in RACK.size():
		if not Data.items.has(RACK[i]): continue
		var thing := Avatar.held_mesh(RACK[i], 0.62) # without the way it is held: it stands on its end and leans on the rail
		var up := Basis.from_scale(thing.transform.basis.get_scale())
		var size := Transform3D(up, Vector3.ZERO) * thing.mesh.get_aabb()
		thing.transform = Transform3D(Basis(Vector3.RIGHT, -0.1) * up, Vector3(-1.35 + i * 0.68, 0.38, 0.26) - Vector3(size.get_center().x, size.position.y, size.get_center().z))
		n.add_child(thing)

func cheer(k: float) -> void: joy = minf(1.0, joy + k)
func step(dt: float) -> void:
	joy = move_toward(joy, 0.12, dt * 0.3)
	folk.set_shader_parameter("joy", joy)
