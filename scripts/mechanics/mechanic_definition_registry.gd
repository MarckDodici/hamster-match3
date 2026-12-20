class_name MechanicDefinitionRegistry
extends RefCounted
## Catalogo data-driven delle meccaniche Match-3.

static var _shared_definitions: Dictionary = {}
var definitions: Dictionary = {}

func _init() -> void:
	if not _shared_definitions.is_empty():
		definitions = _shared_definitions
		return
	load_directory("res://resources/mechanics/definitions")
	_shared_definitions = definitions

func load_directory(path: String) -> void:
	definitions.clear()
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var files: Array[String] = []
	var file_name := dir.get_next()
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
				var definition: Dictionary = parsed
				var key := str(definition["id"]).to_lower()
				definitions[key] = definition
				ObstacleType.register_custom_type(key, bool(definition.get("blocks_movement", false)), bool(definition.get("locks_tile", false)), bool(definition.get("blocks_gravity", false)))

func has(id: String) -> bool:
	return definitions.has(id.to_lower())

func get_definition(id: String) -> Dictionary:
	return definitions.get(id.to_lower(), {}).duplicate(true)

func available_at(level_id: int) -> Array:
	var result: Array = []
	for id in definitions:
		if level_id >= int(definitions[id].get("unlock_level", 1)):
			result.append(id)
	result.sort()
	return result

func validate(id: String) -> Array:
	var issues: Array = []
	if not has(id):
		return ["unknown_mechanic:" + id]
	var d: Dictionary = definitions[id.to_lower()]
	for key in ["id", "categories", "interactions", "runtime_supported", "blocks_movement", "locks_tile", "blocks_gravity", "blocks_refill", "layerable", "goal", "goal_key", "unlock_level"]:
		if not d.has(key):
			issues.append("missing_" + key + ":" + id)
	if int(d.get("hp", 1)) < 1:
		issues.append("invalid_hp:" + id)
	var allowed_interactions: Array = ["match_on_cell", "match_adjacent", "match_color", "powerup_hit", "cell_freed"]
	for interaction in d.get("interactions", []):
		if not allowed_interactions.has(str(interaction)):
			issues.append("unsupported_interaction:" + str(interaction) + ":" + id)
	var allowed_behaviors: Array = ["damage", "charge", "progress", "move", "generator", "charge_move", "charge_effect"]
	if not allowed_behaviors.has(str(d.get("behavior", "damage"))):
		issues.append("unsupported_behavior:" + id)
	if not d.has("fidelity_status") or not d.has("fidelity_notes"):
		issues.append("missing_fidelity_metadata:" + id)
	return issues
