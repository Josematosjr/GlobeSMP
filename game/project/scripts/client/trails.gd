class_name Trails
extends MeshInstance3D
## Ribbons of light behind ships whose owner had a trail built in (fit.trail, the colours are in data/space.json).
## One mesh and one draw for all of them, made anew every frame; nothing at all while no such ship is under way near.

const LAST := 1.5 ## seconds a ribbon is seen
const BEAT := 0.07 ## between two places of it
const SEEN := 1500.0

var c ## the client
var ways := {} ## ship id -> {"b", "next", "at": [[time, [places in the world, one for every engine]], ...]}, the newest first
var _mesh := ImmediateMesh.new()
var _on := false ## something was drawn into it this frame

func setup(client) -> void:
	c = client
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/trail.gdshader")
	material_override = m

func step(dt: float) -> void:
	_mesh.clear_surfaces()
	_on = false
	for id in ways.keys(): if not c.ents.ships.has(id) or c.ents.ships[id].node.trail == "": ways.erase(id)
	for id in c.ents.ships:
		var s: Dictionary = c.ents.ships[id]
		var node: Vehicle = s.node
		if node.trail == "": continue
		if s.b != c.view.body or not node.is_visible_in_tree() and id != c.player.veh or node.position.length() > SEEN * 4.0 or node.position.distance_to(c.view.cam.position) > SEEN:
			ways.erase(id)
			continue
		var w: Dictionary = ways.get_or_add(id, {"b": s.b, "next": 0.0, "at": []})
		if w.b != s.b: w.merge({"b": s.b, "next": 0.0, "at": []}, true)
		var jets: Array = Vehicle.built[node.kind].get("jets", [])
		w.next -= dt
		if w.next <= 0.0 and node.push > 0.12:
			w.next = BEAT
			var places := jets.map(func(j: Array) -> Array: return c.view.absolute(node.transform * (j[0] as Vector3)))
			if w.at and Space.dist(w.at[0][1][0], places[0]) > 6000.0: w.at.clear() # it was put somewhere else
			w.at.push_front([c.now, places])
		while w.at and c.now - float(w.at[-1][0]) > LAST: w.at.pop_back()
		if w.at.size() < 2: continue
		for j in jets.size(): _ribbon(w.at, j, node.transform * (jets[j][0] as Vector3), float(jets[j][1]), Refit.looks("trail")[node.trail])
	if _on: _mesh.surface_end()

func _ribbon(at: Array, j: int, start: Vector3, r: float, look: Dictionary) -> void:
	var one := Color(look.color).srgb_to_linear()
	var two := Color(look.get("end", look.color)).srgb_to_linear()
	var eye: Vector3 = c.view.cam.position
	var was := start
	var last := []
	for i in at.size() + 1:
		var here: Vector3 = start if i == 0 else c.view.loc(at[i - 1][1][j])
		var old := 0.0 if i == 0 else clampf((c.now - float(at[i - 1][0])) / LAST, 0.0, 1.0)
		var go := was - here
		if i == 0: go = start - (c.view.loc(at[0][1][j]) as Vector3)
		if go.length() < 0.05: continue
		var to := here - eye
		var wide := go.cross(to).normalized() * maxf(r * lerpf(0.8, 0.25, old), to.length() * 0.0012)
		var a := pow(1.0 - old, 1.6) * smoothstep(0.0, 6.0, to.length()) # thin where it would fill the view
		var col := Color(one.lerp(two, old), a)
		if last and not _on:
			_on = true
			_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		if last: for q in [[last, 0], [last, 1], [[here - wide, here + wide, col], 1], [last, 0], [[here - wide, here + wide, col], 1], [[here - wide, here + wide, col], 0]]:
			_mesh.surface_set_color(q[0][2])
			_mesh.surface_set_uv(Vector2(q[1] * 2.0 - 1.0, 0.0))
			_mesh.surface_add_vertex(q[0][q[1]])
		last = [here - wide, here + wide, col]
		was = here
