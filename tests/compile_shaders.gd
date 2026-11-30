extends SceneTree

# Headless shader compile verification (from godot-shaders skill Pattern 4!)
func _initialize() -> void:
	var paths := _find("res://shaders", "gdshader")
	for path in paths:
		print("compiling ", path)
		var shader := load(path) as Shader
		if shader == null:
			printerr("SHADER ERROR: failed to load ", path)
			quit(1)
			return
		var uniforms := shader.get_shader_uniform_list()
		print("  -> OK (%d uniforms)" % uniforms.size())
	print("=== COMPILED %d SHADERS ===" % paths.size())
	quit(0)

func _find(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return found
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	return found

