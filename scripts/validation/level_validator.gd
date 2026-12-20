class_name LevelValidator
extends RefCounted
## Validazione strutturale, spaziale, ostacoli e statistiche di simulazione.

var _cfg: Dictionary
var _registry: ObstacleRegistry
var _spatial: SpatialValidator
var _compatibility: CompatibilityAnalyzer
var _progression: ProgressionAnalyzer


func _init(cfg: Dictionary, registry: ObstacleRegistry = null) -> void:
	_cfg = cfg
	_registry = registry if registry != null else ObstacleRegistry.from_files()
	_spatial = SpatialValidator.new()
	_compatibility = CompatibilityAnalyzer.new(_registry)
	_progression = ProgressionAnalyzer.new(_registry)


func validate_structure(def: LevelDef) -> Array:
	var issues: Array = []
	var cells: int = 0
	var shape_cells: Dictionary = {}
	if def.shape_rows.is_empty():
		return ["empty_shape"]
	var width: int = String(def.shape_rows[0]).length()
	if def.shape_rows.size() < int(_cfg.get("min_rows", 1)) or def.shape_rows.size() > int(_cfg.get("max_rows", 100)):
		issues.append("row_count_out_of_range")
	if width < int(_cfg.get("min_cols", 1)) or width > int(_cfg.get("max_cols", 100)):
		issues.append("column_count_out_of_range")
	for y in def.shape_rows.size():
		if String(def.shape_rows[y]).length() != width:
			issues.append("non_rectangular_shape")
		for x in String(def.shape_rows[y]).length():
			if def.shape_rows[y][x] == "#":
				cells += 1
				shape_cells[Vector2i(x, y)] = true
	if cells < int(_cfg.get("min_cells", 12)):
		issues.append("too_few_cells")
	if def.moves <= 0:
		issues.append("no_moves")
	if def.goals.is_empty():
		issues.append("no_goals")
	var counts: Dictionary = {}
	var mechanic_registry := MechanicDefinitionRegistry.new()
	var used: Dictionary = {}
	var blocked_cells: Dictionary = {}
	for obstacle in def.obstacles:
		var cell := Vector2i(int(obstacle["cell"][0]), int(obstacle["cell"][1]))
		var kind: String = str(obstacle.get("kind", ""))
		if not shape_cells.has(cell):
			issues.append("obstacle_outside_shape")
		if not used.has(cell):
			used[cell] = []
		used[cell].append(kind)
		counts[kind] = int(counts.get(kind, 0)) + 1
		if not _registry.has_obstacle(kind):
			issues.append("unknown_obstacle:%s" % kind)
		elif not bool(_registry.get_definition(kind).get("runtime_supported", false)):
			issues.append("obstacle_runtime_not_supported:%s" % kind)
		elif ObstacleType.is_blocking(ObstacleType.from_name(kind)):
			blocked_cells[cell] = true
		if int(obstacle.get("hp", 0)) <= 0:
			issues.append("invalid_obstacle_hp:%s" % kind)
	for cell_key in used:
		var stack: Array = used[cell_key]
		for i in stack.size():
			for j in range(i + 1, stack.size()):
				if not _registry.is_compatible(str(stack[i]), str(stack[j])):
					issues.append("incompatible_obstacle_layers")
	var mechanic_cells: Dictionary = {}
	for mechanic in def.mechanics:
		var mechanic_cell_data: Array = mechanic.get("cell", [])
		if mechanic_cell_data.size() < 2:
			issues.append("invalid_mechanic_cell")
			continue
		var mechanic_cell := Vector2i(int(mechanic_cell_data[0]), int(mechanic_cell_data[1]))
		var mechanic_id: String = str(mechanic.get("id", mechanic.get("kind", ""))).to_lower()
		if not shape_cells.has(mechanic_cell):
			issues.append("mechanic_outside_shape:" + mechanic_id)
		if not mechanic_registry.has(mechanic_id):
			issues.append("unknown_mechanic:" + mechanic_id)
		elif def.id < int(mechanic_registry.get_definition(mechanic_id).get("unlock_level", 1)):
			issues.append("mechanic_not_unlocked:" + mechanic_id)
		elif not bool(mechanic_registry.get_definition(mechanic_id).get("runtime_supported", false)):
			issues.append("mechanic_runtime_not_supported:" + mechanic_id)
		if int(mechanic.get("hp", mechanic_registry.get_definition(mechanic_id).get("hp", 1))) <= 0:
			issues.append("invalid_mechanic_hp:" + mechanic_id)
		if mechanic_cells.has(mechanic_cell):
			var previous_id: String = str(mechanic_cells[mechanic_cell])
			var previous_definition: Dictionary = mechanic_registry.get_definition(previous_id)
			var current_definition: Dictionary = mechanic_registry.get_definition(mechanic_id)
			if not bool(previous_definition.get("layerable", false)) or not bool(current_definition.get("layerable", false)):
				issues.append("incompatible_mechanic_stack")
		mechanic_cells[mechanic_cell] = mechanic_id
		var mechanic_definition: Dictionary = mechanic_registry.get_definition(mechanic_id)
		if not mechanic_definition.is_empty():
			for definition_issue in mechanic_registry.validate(mechanic_id):
				issues.append(definition_issue)
		for output in mechanic_definition.get("outputs", []):
			if str(output.get("kind", "")) == "mechanic":
				var output_id: String = str(output.get("id", ""))
				var output_definition: Dictionary = mechanic_registry.get_definition(output_id)
				if output_definition.is_empty() or not bool(output_definition.get("runtime_supported", false)):
					issues.append("unsupported_mechanic_output:%s:%s" % [mechanic_id, output_id])
			elif str(output.get("kind", "")) == "special":
				var output_special: int = int(output.get("special", SpecialType.NONE))
				if output_special < SpecialType.FLYING or output_special > SpecialType.GOLDEN:
					issues.append("invalid_special_output:" + mechanic_id)
		var raw_mechanic_state: Variant = mechanic.get("state", {})
		var mechanic_state: Dictionary = raw_mechanic_state if typeof(raw_mechanic_state) == TYPE_DICTIONARY else {}
		if mechanic_id in ["ball_of_yarn", "vacuums"]:
			var raw_target: Variant = mechanic_state.get("target", mechanic_definition.get("target", []))
			if raw_target is Vector2i:
				if not shape_cells.has(raw_target):
					issues.append("mechanic_target_outside_shape:" + mechanic_id)
			elif typeof(raw_target) == TYPE_ARRAY and raw_target.size() >= 2:
				if not shape_cells.has(Vector2i(int(raw_target[0]), int(raw_target[1]))):
					issues.append("mechanic_target_outside_shape:" + mechanic_id)
			else:
				issues.append("missing_mechanic_target:" + mechanic_id)
		if bool(mechanic_definition.get("blocks_movement", false)) or bool(mechanic_definition.get("blocks_refill", false)):
			blocked_cells[mechanic_cell] = true
		if bool(mechanic_definition.get("goal", false)):
			var mechanic_goal_key: String = str(mechanic_definition.get("goal_key", mechanic_id))
			counts[mechanic_goal_key] = int(counts.get(mechanic_goal_key, 0)) + 1
		if used.has(mechanic_cell):
			for obstacle_kind in used[mechanic_cell]:
				if not bool(mechanic_definition.get("layerable", false)) or not _registry.can_layer(str(obstacle_kind)):
					issues.append("mechanic_overlaps_obstacle:" + mechanic_id)
	if cells > 0 and float(blocked_cells.size()) / float(cells) > float(_cfg.get("max_blocked_fraction", 0.35)):
		issues.append("too_many_blocked")
	for key in def.goals:
		if typeof(key) == TYPE_INT:
			if key < 0 or key >= def.colors:
				issues.append("goal_color_out_of_range")
			if int(def.goals[key]) < 0:
				issues.append("negative_goal")
		elif counts.get(str(key), 0) != int(def.goals[key]):
			issues.append("goal_obstacle_mismatch")
	var locked_seen: Dictionary = {}
	for area in def.area_unlocks:
		for item in area.get("cells", []):
			var cell := Vector2i(int(item[0]), int(item[1]))
			if not shape_cells.has(cell):
				issues.append("unlock_cell_outside_shape")
			if used.has(cell) or mechanic_cells.has(cell):
				issues.append("obstacle_inside_locked_region")
			if locked_seen.has(cell):
				issues.append("duplicate_locked_cell")
			locked_seen[cell] = true
		var gate_data: Array = area.get("gate_cell", [])
		if gate_data.size() >= 2:
			var gate := Vector2i(int(gate_data[0]), int(gate_data[1]))
			if not shape_cells.has(gate):
				issues.append("invalid_area_gate_cell")
			elif locked_seen.has(gate) and area.get("prerequisite_areas", []).is_empty():
				issues.append("gate_inside_locked_region_without_prerequisite")
		var area_trigger: Dictionary = area.get("trigger", {})
		if str(area_trigger.get("type", "")) == "obstacle_cleared":
			var trigger_cell: Array = area_trigger.get("cell", [])
			if trigger_cell.size() < 2 or not shape_cells.has(Vector2i(int(trigger_cell[0]), int(trigger_cell[1]))):
				issues.append("invalid_obstacle_cleared_trigger_cell")
		for spawned in area.get("spawn_obstacles", []):
			var spawn_cell_data: Array = spawned.get("cell", [])
			if spawn_cell_data.size() < 2:
				issues.append("invalid_spawn_obstacle_cell")
				continue
			var spawn_cell := Vector2i(int(spawn_cell_data[0]), int(spawn_cell_data[1]))
			if not shape_cells.has(spawn_cell) or not area.get("cells", []).has(spawn_cell_data):
				issues.append("spawn_obstacle_outside_unlocked_area")
			var spawn_kind: String = str(spawned.get("kind", ""))
			if not _registry.has_obstacle(spawn_kind) or not bool(_registry.get_definition(spawn_kind).get("runtime_supported", false)):
				issues.append("unsupported_spawn_obstacle:%s" % spawn_kind)
			if int(spawned.get("hp", 0)) <= 0:
				issues.append("invalid_spawn_obstacle_hp:%s" % spawn_kind)
	var has_exit_objective: bool = false
	for mechanic in def.mechanics:
		var mechanic_id_for_exit: String = str(mechanic.get("id", mechanic.get("kind", "")))
		if mechanic_id_for_exit in ["donuts", "parrot"]:
			has_exit_objective = true
		var mechanic_def_for_exit: Dictionary = mechanic_registry.get_definition(mechanic_id_for_exit)
		for output in mechanic_def_for_exit.get("outputs", []):
			if str(output.get("id", "")) == "donuts":
				has_exit_objective = true
	for raw_exit in def.goal_exits:
		var exit_cell := Vector2i(-1, -1)
		if raw_exit is Vector2i:
			exit_cell = raw_exit
		elif typeof(raw_exit) == TYPE_ARRAY and raw_exit.size() >= 2:
			exit_cell = Vector2i(int(raw_exit[0]), int(raw_exit[1]))
		if not shape_cells.has(exit_cell):
			issues.append("goal_exit_outside_shape")
		elif used.has(exit_cell) or (mechanic_cells.has(exit_cell) and not ["donuts", "parrot"].has(str(mechanic_cells[exit_cell]))):
			issues.append("goal_exit_blocked")
	if has_exit_objective and def.goal_exits.is_empty():
		issues.append("missing_goal_exit_for_mobile_objective")
	if not [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)].has(def.gravity_direction):
		issues.append("invalid_gravity_direction")
	var portal_entries: Dictionary = {}
	for link in def.portal_links:
		var from_data: Array = link.get("from", [])
		var to_data: Array = link.get("to", [])
		if from_data.size() < 2 or to_data.size() < 2:
			issues.append("invalid_portal_endpoint")
			continue
		var from_cell := Vector2i(int(from_data[0]), int(from_data[1]))
		var to_cell := Vector2i(int(to_data[0]), int(to_data[1]))
		if from_cell == to_cell or not shape_cells.has(from_cell) or not shape_cells.has(to_cell):
			issues.append("portal_outside_shape_or_loop")
		if used.has(from_cell) or used.has(to_cell) or mechanic_cells.has(from_cell) or mechanic_cells.has(to_cell) or locked_seen.has(from_cell) or locked_seen.has(to_cell):
			issues.append("portal_overlaps_obstacle_or_locked_region")
		if portal_entries.has(from_cell):
			issues.append("duplicate_portal_entry")
		portal_entries[from_cell] = true
	for issue in _spatial.validate(def):
		issues.append(issue)
	for issue in _compatibility.validate(def):
		issues.append(issue)
	for issue in _progression.validate_level(def):
		issues.append(issue)
	return issues


## reports: {"expert": report, "average": report} (da SimulationEngine).
func validate(def: LevelDef, reports: Dictionary) -> Dictionary:
	var issues: Array = validate_structure(def)
	if not reports.has("expert") or not reports.has("average"):
		issues.append("missing_simulation_reports")
		return {"ok": false, "issues": issues}
	var ex: Dictionary = reports["expert"]
	var av: Dictionary = reports["average"]
	if int(ex.get("n", 0)) < int(_cfg.get("min_games", 1)):
		issues.append("insufficient_samples")
	if float(ex.get("win_rate", 0.0)) <= float(_cfg.get("impossible_expert_win_max", 0.0)):
		issues.append("impossible")
	elif float(ex.get("win_rate", 0.0)) < float(_cfg.get("too_hard_expert_win_below", 0.15)):
		issues.append("too_hard")
	if def.tier != "intro" and float(av.get("win_rate", 0.0)) > float(_cfg.get("too_easy_average_win_above", 0.97)) and float(av.get("avg_moves_left_ratio", 0.0)) > float(_cfg.get("too_easy_moves_left_above", 0.5)):
		issues.append("too_easy")
	if float(ex.get("win_rate", 0.0)) < float(_cfg.get("insufficient_moves_win_below", 0.5)) and float(ex.get("avg_goal_completion", 0.0)) >= float(_cfg.get("insufficient_moves_completion_min", 0.8)):
		issues.append("insufficient_moves")
	var gc: Dictionary = ex.get("goal_completion", {})
	if gc.size() >= 2:
		var lo: float = 2.0
		var hi: float = -1.0
		for key in gc:
			lo = minf(lo, float(gc[key]))
			hi = maxf(hi, float(gc[key]))
		if hi > 0.0 and lo / hi < float(_cfg.get("goal_imbalance_ratio", 0.5)):
			issues.append("unbalanced_goals")
	if int(ex.get("stuck", 0)) > 0:
		issues.append("stuck_games")
	return {"ok": issues.is_empty(), "issues": issues}
