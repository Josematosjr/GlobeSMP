extends SceneTree
## Compiles every shader, those of the ground also the way Low uses them. Needs a (virtual) screen: see tools/test_shaders.sh.

func _init() -> void:
	var made := []
	for f in DirAccess.get_files_at("res://shaders"):
		if f.get_extension() != "gdshader": continue
		var n := f.get_basename()
		var kinds := [load("res://shaders/" + f)]
		if "#ifdef SIMPLE" in kinds[0].code:
			var low := Shader.new() # the same as View.ground_shader, which needs the whole game
			low.code = kinds[0].code.replace("shader_type spatial;", "shader_type spatial;\n#define SIMPLE").replace("#include \"", "#include \"res://shaders/")
			kinds.append(low)
		for s in kinds:
			var m := ShaderMaterial.new()
			m.shader = s
			made.append(m)
			if RenderingServer.get_shader_parameter_list(s.get_rid()).is_empty() and "\nuniform " in s.code: print("FAILED ", n)
	print("compiled ", made.size(), " shaders")
	quit()
