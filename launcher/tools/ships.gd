extends Node
## Copies the ships' finished meshes from the game to the launcher. Put this file in the game project with a scene that has it on
## its root node, then: godot --headless --path game/project res://ships.tscn -- /path/to/launcher/src/ui/ships
## 14 bytes per vertex: position (3 x int16, 1/2000 block), normal (3 x int8), kind (255 plate, 128 glass, 0 lamp), colour (3 x uint8), 0.
func _ready() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	Hull.plates().get_image().save_png(to + "/plates.png")
	for item in ["ship_wren", "ship_heron", "ship_pelican", "taxi_cab", "taxi_liner", "post_courier", "post_freighter", "medic_ambulance", "repair_tug", "survey_scout"]:
		var s := Vehicle._shape(item)
		var m: ArrayMesh = s.body
		var a := m.surface_get_arrays(0)
		var b := StreamPeerBuffer.new()
		for i in a[Mesh.ARRAY_VERTEX].size():
			var c: Color = a[Mesh.ARRAY_COLOR][i]
			for k in 3: b.put_16(roundi(a[Mesh.ARRAY_VERTEX][i][k] * 2000.0))
			for k in 3: b.put_8(roundi(a[Mesh.ARRAY_NORMAL][i][k] * 127.0))
			for k in [c.a, c.r, c.g, c.b, 0.0]: b.put_u8(roundi(k * 255.0))
		var jets := []
		for j in s.jets: jets.append(_short([j[0].x, j[0].y, j[0].z, j[1]]))
		var box := m.get_aabb()
		var f := FileAccess.open("%s/%s.js" % [to, item], FileAccess.WRITE)
		f.store_string("// Made by tools/ships.gd from the game's own model. Don't edit.\nexport const jets = [%s], min = %s, max = %s;\nexport const mesh = '%s';\n" % [", ".join(jets),
			_short([box.position.x, box.position.y, box.position.z]), _short([box.end.x, box.end.y, box.end.z]), Marshalls.raw_to_base64(b.data_array)])
	get_tree().quit()

func _short(v: Array) -> String: return "[%s]" % ", ".join(v.map(func(x: float) -> String: return str(snappedf(x, 0.001))))
