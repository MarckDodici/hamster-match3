class_name JsonSaveBackend
extends SaveBackend
## Salvataggio su file JSON con scrittura atomica (tmp + rename) e copia .bak. Backend PROVVISORIO.

var path: String


func _init(p_path: String = "user://save.json") -> void:
	path = p_path


func _read_file(p: String) -> String:
	var f := FileAccess.open(p, FileAccess.READ)
	return f.get_as_text() if f != null else ""


func read() -> String:
	return _read_file(path)


func read_backup() -> String:
	return _read_file(path + ".bak")


func write(text: String) -> bool:
	var tmp: String = path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	var g_path: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(g_path, ProjectSettings.globalize_path(path + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), g_path) == OK
