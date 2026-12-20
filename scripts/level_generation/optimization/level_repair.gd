class_name LevelRepair
extends RefCounted
## Riparazioni conservative e deterministiche: corregge solo parametri del livello, mai regole gameplay.

func repair(def: LevelDef, issues: Array) -> LevelDef:
	var fixed: LevelDef = def.duplicate_def()
	if issues.has("no_moves"):
		fixed.moves = maxi(1, fixed.moves)
	if issues.has("empty_unlock_region") or issues.has("unlock_without_trigger") or issues.has("unlock_without_trigger_goal") or issues.has("unlock_gate_obstacle_missing") or issues.has("invalid_area_gate_cell") or issues.has("initial_region_too_small") or issues.has("gate_inside_locked_region_without_prerequisite") or issues.has("invalid_sequential_obstacle_trigger") or issues.has("invalid_obstacle_cleared_trigger_cell") or issues.has("area_prerequisite_not_preceding") or issues.has("duplicate_or_empty_area_id") or issues.has("unsupported_area_trigger") or issues.has("spawn_obstacle_outside_unlocked_area") or issues.has("unsupported_spawn_obstacle") or issues.has("unregistered_spawn_obstacle") or issues.has("spawn_obstacle_before_unlock") or issues.has("spawn_obstacle_runtime_not_supported") or issues.has("invalid_spawn_obstacle_hp"):
		_remove_unlock_system(fixed)
	if issues.has("invalid_gravity_direction"):
		fixed.gravity_direction = Vector2i(0, 1)
	if issues.has("invalid_portal_endpoint") or issues.has("portal_outside_shape_or_loop") or issues.has("duplicate_portal_entry") or issues.has("portal_overlaps_obstacle_or_locked_region"):
		fixed.portal_links.clear()
	if issues.has("too_many_blocked"):
		var cell_count: int = 0
		for row in fixed.shape_rows:
			cell_count += String(row).count("#")
		while cell_count > 0 and float(_count_blocked_cells(fixed)) / float(cell_count) > 0.30:
			var removed: bool = false
			var mechanic_registry := MechanicDefinitionRegistry.new()
			for index in range(fixed.mechanics.size() - 1, -1, -1):
				var mechanic: Dictionary = fixed.mechanics[index]
				var mechanic_id: String = str(mechanic.get("id", ""))
				var mechanic_definition: Dictionary = mechanic_registry.get_definition(mechanic_id)
				if ObstacleType.is_blocking(ObstacleType.from_name(mechanic_id)) or bool(mechanic_definition.get("blocks_refill", false)):
					fixed.mechanics.remove_at(index)
					removed = true
					break
			if not removed:
				for index in range(fixed.obstacles.size() - 1, -1, -1):
					var obstacle: Dictionary = fixed.obstacles[index]
					if ObstacleType.is_blocking(ObstacleType.from_name(str(obstacle.get("kind", "")))) and str(obstacle.get("role", "")) != "area_gate":
						fixed.obstacles.remove_at(index)
						removed = true
						break
			if not removed:
				_remove_unlock_system(fixed)
				break
	if issues.has("obstacle_outside_shape") or issues.has("obstacle_inside_locked_region") or issues.has("unknown_obstacle") or issues.has("obstacle_runtime_not_supported") or issues.has("invalid_obstacle_hp"):
		_remove_invalid_obstacles(fixed)
	if issues.has("incompatible_stack") or issues.has("too_many_obstacle_layers") or issues.has("incompatible_obstacle_layers"):
		_remove_invalid_layers(fixed)
	if _has_issue_prefix(issues, "mechanic_outside_shape") or issues.has("obstacle_inside_locked_region") or _has_issue_prefix(issues, "unknown_mechanic") or _has_issue_prefix(issues, "mechanic_runtime_not_supported") or _has_issue_prefix(issues, "mechanic_not_unlocked") or _has_issue_prefix(issues, "invalid_mechanic_hp") or _has_issue_prefix(issues, "mechanic_overlaps_obstacle") or _has_issue_prefix(issues, "missing_mechanic_target") or _has_issue_prefix(issues, "mechanic_target_outside_shape") or issues.has("incompatible_mechanic_stack"):
		_remove_invalid_mechanics(fixed)
	if issues.has("goal_exit_outside_shape") or issues.has("goal_exit_blocked") or issues.has("missing_goal_exit_for_mobile_objective"):
		fixed.goal_exits.clear()
		for index in range(fixed.mechanics.size() - 1, -1, -1):
			var mechanic_id: String = str(fixed.mechanics[index].get("id", ""))
			if mechanic_id in ["donuts", "donut_maker", "parrot"]:
				fixed.mechanics.remove_at(index)
	_recount_obstacle_goals(fixed)
	return fixed


func repair_from_report(def: LevelDef, issues: Array) -> LevelDef:
	var fixed: LevelDef = def.duplicate_def()
	if issues.has("too_hard") or issues.has("impossible") or issues.has("insufficient_moves") or issues.has("expert_win_rate_below_target") or issues.has("average_win_rate_below_target") or issues.has("unbalanced_goals"):
		fixed.moves += maxi(2, ceili(float(fixed.moves) * 0.10))
	elif issues.has("too_easy") or issues.has("average_win_rate_above_target"):
		fixed.moves = maxi(1, fixed.moves - maxi(1, ceili(float(fixed.moves) * 0.05)))
	return fixed


func _has_issue_prefix(issues: Array, prefix: String) -> bool:
	for issue in issues:
		if str(issue).begins_with(prefix):
			return true
	return false

func _count_blocked_cells(def: LevelDef) -> int:
	var mechanic_registry := MechanicDefinitionRegistry.new()
	var cells: Dictionary = {}
	for obstacle in def.obstacles:
		if not ObstacleType.is_blocking(ObstacleType.from_name(str(obstacle.get("kind", "")))):
			continue
		var obstacle_pos: Array = obstacle.get("cell", [])
		if obstacle_pos.size() >= 2:
			cells["%d:%d" % [int(obstacle_pos[0]), int(obstacle_pos[1])]] = true
	for mechanic in def.mechanics:
		var mechanic_id: String = str(mechanic.get("id", ""))
		var mechanic_definition: Dictionary = mechanic_registry.get_definition(mechanic_id)
		if not ObstacleType.is_blocking(ObstacleType.from_name(mechanic_id)) and not bool(mechanic_definition.get("blocks_refill", false)):
			continue
		var mechanic_pos: Array = mechanic.get("cell", [])
		if mechanic_pos.size() >= 2:
			cells["%d:%d" % [int(mechanic_pos[0]), int(mechanic_pos[1])]] = true
	return cells.size()


func _remove_unlock_system(def: LevelDef) -> void:
	for index in range(def.obstacles.size() - 1, -1, -1):
		if str(def.obstacles[index].get("role", "")) == "area_gate":
			def.obstacles.remove_at(index)
	def.area_unlocks.clear()
	def.special["locked_cells"] = []
	def.special["gate_cell"] = []
	def.special["gate_cells"] = []


func _remove_invalid_obstacles(def: LevelDef) -> void:
	var shape_cells: Dictionary = {}
	for y in def.shape_rows.size():
		for x in String(def.shape_rows[y]).length():
			if String(def.shape_rows[y]).substr(x, 1) == "#":
				shape_cells["%d:%d" % [x, y]] = true
	var locked: Dictionary = {}
	for cell in def.special.get("locked_cells", []):
		locked["%d:%d" % [int(cell[0]), int(cell[1])]] = true
	for index in range(def.obstacles.size() - 1, -1, -1):
		var obstacle: Dictionary = def.obstacles[index]
		var key: String = "%d:%d" % [int(obstacle["cell"][0]), int(obstacle["cell"][1])]
		var kind: String = str(obstacle.get("kind", ""))
		if not shape_cells.has(key) or locked.has(key) or ObstacleType.from_name(kind) == ObstacleType.NONE or int(obstacle.get("hp", 0)) <= 0:
			def.obstacles.remove_at(index)


func _remove_invalid_layers(def: LevelDef) -> void:
	var seen: Dictionary = {}
	for index in range(def.obstacles.size() - 1, -1, -1):
		var obstacle: Dictionary = def.obstacles[index]
		var key: String = "%d:%d" % [int(obstacle["cell"][0]), int(obstacle["cell"][1])]
		var kind: String = str(obstacle.get("kind", ""))
		if seen.has(key):
			if kind == "carpet":
				def.obstacles.remove_at(index)
			else:
				def.obstacles.remove_at(seen[key])
				seen[key] = index
		else:
			seen[key] = index


func _remove_invalid_mechanics(def: LevelDef) -> void:
	var registry := MechanicDefinitionRegistry.new()
	var obstacle_registry := ObstacleRegistry.from_files()
	var obstacle_cells: Dictionary = {}
	for obstacle in def.obstacles:
		var obstacle_pos: Array = obstacle.get("cell", [])
		if obstacle_pos.size() >= 2:
			var obstacle_key: String = "%d:%d" % [int(obstacle_pos[0]), int(obstacle_pos[1])]
			if not obstacle_cells.has(obstacle_key):
				obstacle_cells[obstacle_key] = []
			obstacle_cells[obstacle_key].append(str(obstacle.get("kind", "")))
	var shape_cells: Dictionary = {}
	for y in def.shape_rows.size():
		for x in String(def.shape_rows[y]).length():
			if String(def.shape_rows[y]).substr(x, 1) == "#":
				shape_cells["%d:%d" % [x, y]] = true
	var locked: Dictionary = {}
	for cell in def.special.get("locked_cells", []):
		locked["%d:%d" % [int(cell[0]), int(cell[1])]] = true
	for index in range(def.mechanics.size() - 1, -1, -1):
		var mechanic: Dictionary = def.mechanics[index]
		var mechanic_pos: Array = mechanic.get("cell", [])
		var id: String = str(mechanic.get("id", ""))
		if mechanic_pos.size() < 2:
			def.mechanics.remove_at(index)
			continue
		var key: String = "%d:%d" % [int(mechanic_pos[0]), int(mechanic_pos[1])]
		var definition: Dictionary = registry.get_definition(id)
		var raw_state: Variant = mechanic.get("state", {})
		var state: Dictionary = raw_state if typeof(raw_state) == TYPE_DICTIONARY else {}
		var target_valid: bool = true
		if id in ["ball_of_yarn", "vacuums"]:
			var raw_target: Variant = state.get("target", definition.get("target", []))
			if raw_target is Vector2i:
				target_valid = shape_cells.has("%d:%d" % [raw_target.x, raw_target.y])
			elif typeof(raw_target) == TYPE_ARRAY and raw_target.size() >= 2:
				target_valid = shape_cells.has("%d:%d" % [int(raw_target[0]), int(raw_target[1])])
			else:
				target_valid = false
		var overlap_valid: bool = true
		for obstacle_kind in obstacle_cells.get(key, []):
			if not bool(definition.get("layerable", false)) or not obstacle_registry.can_layer(str(obstacle_kind)):
				overlap_valid = false
		if not shape_cells.has(key) or locked.has(key) or definition.is_empty() or not overlap_valid or not target_valid or not bool(definition.get("runtime_supported", false)) or def.id < int(definition.get("unlock_level", 1)) or int(mechanic.get("hp", definition.get("hp", 1))) <= 0:
			def.mechanics.remove_at(index)
	var seen_cells: Dictionary = {}
	for index in range(def.mechanics.size() - 1, -1, -1):
		var mechanic: Dictionary = def.mechanics[index]
		var stacked_pos: Array = mechanic.get("cell", [])
		var key: String = "%d:%d" % [int(stacked_pos[0]), int(stacked_pos[1])]
		var id: String = str(mechanic.get("id", ""))
		var definition: Dictionary = registry.get_definition(id)
		if seen_cells.has(key) and (not bool(definition.get("layerable", false)) or not bool(registry.get_definition(str(seen_cells[key])).get("layerable", false))):
			def.mechanics.remove_at(index)
		else:
			seen_cells[key] = id

func _recount_obstacle_goals(def: LevelDef) -> void:
	var counts: Dictionary = {}
	for obstacle in def.obstacles:
		var kind: String = str(obstacle.get("kind", ""))
		counts[kind] = int(counts.get(kind, 0)) + 1
	var mechanic_registry := MechanicDefinitionRegistry.new()
	for mechanic in def.mechanics:
		var id: String = str(mechanic.get("id", ""))
		var definition: Dictionary = mechanic_registry.get_definition(id)
		if bool(definition.get("goal", false)):
			var key: String = str(definition.get("goal_key", id))
			counts[key] = int(counts.get(key, 0)) + 1
	for key in def.goals.keys():
		if typeof(key) == TYPE_STRING:
			if int(counts.get(key, 0)) > 0:
				def.goals[key] = int(counts[key])
			else:
				def.goals.erase(key)
	for key in counts:
		def.goals[key] = int(counts[key])

