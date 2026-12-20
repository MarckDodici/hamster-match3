class_name LevelCatalog
extends RefCounted
## Catalogo JSON opzionale generato offline; il generatore deterministico resta il fallback.

var _levels: Dictionary = {}
var source_path: String = ""


static func load_from_file(path: String) -> LevelCatalog:
	var catalog := LevelCatalog.new()
	catalog.source_path = path
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return catalog
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return catalog
	for item in parsed.get("levels", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var def: LevelDef = LevelDef.from_dict(item)
		if def.id > 0:
			catalog._levels[def.id] = def
	return catalog


func has_level(level_id: int) -> bool:
	return _levels.has(level_id)


func get_level(level_id: int) -> LevelDef:
	if not _levels.has(level_id):
		return null
	var def: LevelDef = _levels[level_id]
	return def.duplicate_def()


func size() -> int:
	return _levels.size()
