class_name StationView
extends Node3D
## The station as seen from open space. Up close the real blocks take its place.

func _init() -> void:
	var wall := Vehicle.mat(Color(0.85, 0.87, 0.9), 0.3, 0.5)
	var floor_ := Vehicle.mat(Color(0.36, 0.38, 0.43), 0.5, 0.5)
	var trim := Vehicle.mat(Color(0.94, 0.5, 0.18), 0.2, 0.5)
	var add := func(mesh: Mesh, m: Material, pos: Vector3) -> void:
		var i := MeshInstance3D.new()
		i.mesh = mesh; i.material_override = m; i.position = pos
		add_child(i)
	for m in [[wall, 0.12], [floor_, 0.1], [trim, 0.9]]:
		m[0].emission_enabled = true
		m[0].emission = m[0].albedo_color * m[1]
	add.call(Vehicle.cyl(44, 40, 3), floor_, Vector3(0, -0.6, 0))
	add.call(Vehicle.cyl(38, 10, 6), wall, Vector3(0, -4.5, 0))
	var dome := SphereMesh.new()
	dome.radius = 44; dome.height = 58; dome.is_hemisphere = true
	dome.height = 29.5
	var lit := Vehicle.glass()
	lit.emission_enabled = true
	lit.emission = Color(0.12, 0.3, 0.34)
	add.call(dome, lit, Vector3(0, 1, 0))
	for r in [Vector3(184, 2, 13), Vector3(13, 2, 184)]:
		var b := BoxMesh.new()
		b.size = r
		add.call(b, floor_, Vector3(0, -0.2, 0))
	for a in 4:
		var d := Vector3(92, 0, 0).rotated(Vector3.UP, a * PI / 2)
		add.call(Vehicle.cyl(18.5, 18.5, 2), floor_, d + Vector3(0, -0.1, 0))
		add.call(Vehicle.cyl(18.8, 18.8, 1), trim, d + Vector3(0, -0.2, 0))
