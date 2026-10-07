extends GutTest
## El import de Godot no compila los scripts sin class_name: un error de parseo o de tipos solo
## aparece al cargarlos. Este test carga todos los .gd de src/ para que el gate lo detecte.

const ROOT: String = "res://src"


func test_all_source_scripts_compile() -> void:
	var paths: PackedStringArray = _collect_scripts(ROOT)
	assert_gt(paths.size(), 0, "hay scripts que revisar")
	for path: String in paths:
		var script: GDScript = load(path) as GDScript
		assert_true(script != null and script.can_instantiate(), "%s compila" % path)


func _collect_scripts(dir_path: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.get_extension() == "gd":
			found.append(dir_path.path_join(file_name))
	for sub_dir: String in DirAccess.get_directories_at(dir_path):
		found.append_array(_collect_scripts(dir_path.path_join(sub_dir)))
	return found
