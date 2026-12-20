class_name ObstacleRegistry
extends RefCounted
## Registry data-driven: ogni ostacolo si descrive con un JSON indipendente.

static var _shared_base_definitions: Dictionary = {}
var definitions: Dictionary = {}


func _init(extra_definitions: Dictionary = {}) -> void:
	if _shared_base_definitions.is_empty():
		_load_directory("res://resources/obstacles/definitions")
		_shared_base_definitions = definitions.duplicate(true)
	else:
		definitions = _shared_base_definitions.duplicate(true)
		for key in definitions:
			var definition: Dictionary = definitions[key]
			ObstacleType.register_custom_type(str(key), bool(definition.get("blocks_movement", false)), bool(definition.get("locks_tile", false)), bool(definition.get("blocks_gravity", false)))
	for key in extra_definitions:
		var definition: Dictionary = extra_definitions[key].duplicate(true)
		definitions[str(key)] = definition
		ObstacleType.register_custom_type(str(key), bool(definition.get("blocks_movement", false)), bool(definition.get("locks_tile", false)), bool(definition.get("blocks_gravity", false)))


static func from_files() -> ObstacleRegistry:
	return ObstacleRegistry.new()


func _load_directory(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var files: Array[String] = []
	var file_name: String = dir.get_next()
	while not file_name.is_empty():
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			files.append(file_name)
		file_name = dir.get_next()
	dir.list_dir_end()
	files.sort()
	for json_name in files:
		var file := FileAccess.open(path.path_join(json_name), FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY and parsed.has("id"):
				var obstacle_id: String = str(parsed["id"])
				definitions[obstacle_id] = parsed
				ObstacleType.register_custom_type(obstacle_id, bool(parsed.get("blocks_movement", false)), bool(parsed.get("locks_tile", false)), bool(parsed.get("blocks_gravity", false)))


func has_obstacle(id: String) -> bool:
	return definitions.has(id)


func get_definition(id: String) -> Dictionary:
	return definitions.get(id, {}).duplicate(true)


func available_at(level_id: int) -> Array:
	var result: Array = []
	for id in definitions:
		if level_id >= int(definitions[id].get("unlock_level", 1)):
			result.append(id)
	result.sort()
	return result


func difficulty_weight(id: String) -> float:
	return float(definitions.get(id, {}).get("difficulty_weight", 0.0))


func is_compatible(a: String, b: String) -> bool:
	if a == b:
		return bool(definitions.get(a, {}).get("allow_same_cell_stack", false))
	var da: Dictionary = definitions.get(a, {})
	var db: Dictionary = definitions.get(b, {})
	if da.is_empty() or db.is_empty():
		return false
	var ia: Array = da.get("incompatible_with", [])
	var ib: Array = db.get("incompatible_with", [])
	var ca: Array = da.get("compatible_with", [])
	var cb: Array = db.get("compatible_with", [])
	if ia.has(b) or ib.has(a):
		return false
	if not ca.is_empty() and not ca.has(b):
		return false
	if not cb.is_empty() and not cb.has(a):
		return false
	return true


func can_layer(id: String) -> bool:
	return bool(definitions.get(id, {}).get("layerable", false))


func validate_definition(id: String) -> Array:
	var issues: Array = []
	if not definitions.has(id):
		return ["unknown_obstacle:%s" % id]
	var d: Dictionary = definitions[id]
	for required in ["id", "unlock_level", "difficulty_weight", "blocks_movement", "blocks_gravity", "layerable", "compatible_with", "incompatible_with", "runtime_supported"]:
		if not d.has(required):
			issues.append("missing_%s" % required)
	if float(d.get("difficulty_weight", -1.0)) < 0.0:
		issues.append("negative_difficulty_weight")
	for other in d.get("compatible_with", []):
		if not definitions.has(other):
			issues.append("unknown_compatible:%s" % other)
	return issues
