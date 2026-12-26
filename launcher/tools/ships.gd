extends Node
## Writes the finished ship meshes for the launcher. Per vertex 16 bytes: position (3 x int16, 1/2000 block), normal (3 x int8),
## kind (uint8: 255 plate, 128 glass, 0 lamp), colour (3 x uint8), 0, and which way the plates run is worked out from the normal.
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/shipout")
	Hull.plates().get_image().save_png("/tmp/shipout/plates.png")
	var info := {}
	for item in ["ship_wren", "ship_heron", "ship_pelican"]:
		var s := Vehicle._shape(item)
		var m: ArrayMesh = s.body
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		assert(a[Mesh.ARRAY_INDEX] == null or a[Mesh.ARRAY_INDEX].is_empty())
		var b := StreamPeerBuffer.new()
		var worst := 0.0
		for i in v.size():
			for k in 3: b.put_16(roundi(v[i][k] * 2000.0))
			for k in 3: b.put_8(roundi(n[i][k] * 127.0))
			b.put_u8(roundi(c[i].a * 255.0))
			b.put_u8(roundi(c[i].r * 255.0)); b.put_u8(roundi(c[i].g * 255.0)); b.put_u8(roundi(c[i].b * 255.0)); b.put_u8(0)
			var q := n[i].abs()
			var w := v[i]
			var uv := (Vector2(w.z, w.y) if q.x > q.y and q.x > q.z else (Vector2(w.x, w.z) if q.y > q.z else Vector2(w.x, w.y))) * 0.25
			worst = maxf(worst, uv.distance_to(u[i]))
		var f := FileAccess.open("/tmp/shipout/%s.bin" % item, FileAccess.WRITE)
		f.store_buffer(b.data_array)
		f.close()
		var box := m.get_aabb()
		var jets := []
		for j in s.jets: jets.append([j[0].x, j[0].y, j[0].z, j[1]])
		info[item] = {"jets": jets, "min": [box.position.x, box.position.y, box.position.z], "max": [box.end.x, box.end.y, box.end.z]}
		print(item, " vertices ", v.size(), " uv error ", worst)
	print(JSON.stringify(info))
	get_tree().quit()
