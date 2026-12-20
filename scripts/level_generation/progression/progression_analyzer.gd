class_name ProgressionAnalyzer
extends RefCounted

var _registry: ObstacleRegistry
var _mechanic_registry: MechanicDefinitionRegistry

func _init(registry: ObstacleRegistry) -> void:
	_registry = registry
	_mechanic_registry = MechanicDefinitionRegistry.new()


func validate_level(def: LevelDef) -> Array:
	var issues: Array = []
	var seen_areas: Dictionary = {}
	for obstacle in def.obstacles:
		var kind: String = str(obstacle.get("kind", ""))
		if not _registry.has_obstacle(kind):
			issues.append("unregistered_obstacle:%s" % kind)
			continue
		var meta: Dictionary = _registry.get_definition(kind)
		if def.id < int(meta.get("unlock_level", 1)):
			issues.append("obstacle_before_unlock:%s" % kind)
		if not bool(meta.get("runtime_supported", false)):
			issues.append("obstacle_runtime_not_supported:%s" % kind)
	for mechanic in def.mechanics:
		var mechanic_id: String = str(mechanic.get("id", ""))
		var mechanic_meta: Dictionary = _mechanic_registry.get_definition(mechanic_id)
		if mechanic_meta.is_empty():
			issues.append("unregistered_mechanic:%s" % mechanic_id)
			continue
		if def.id < int(mechanic_meta.get("unlock_level", 1)):
			issues.append("mechanic_before_unlock:%s" % mechanic_id)
		if not bool(mechanic_meta.get("runtime_supported", false)):
			issues.append("mechanic_runtime_not_supported:%s" % mechanic_id)
	for area in def.area_unlocks:
		var area_id: String = str(area.get("id", ""))
		if area_id.is_empty() or seen_areas.has(area_id):
			issues.append("duplicate_or_empty_area_id")
			continue
		for prerequisite in area.get("prerequisite_areas", []):
			if not seen_areas.has(str(prerequisite)):
				issues.append("area_prerequisite_not_preceding:%s:%s" % [area_id, str(prerequisite)])
		var trigger: Dictionary = area.get("trigger", {})
		var trigger_type: String = str(trigger.get("type", ""))
		if trigger_type == "obstacle_goal":
			var kind: String = str(trigger.get("kind", ""))
			if int(def.goals.get(kind, 0)) <= 0:
				issues.append("unlock_without_trigger_goal:%s" % kind)
			var gate_found: bool = false
			for obstacle in def.obstacles:
				if str(obstacle.get("kind", "")) == kind and str(obstacle.get("role", "")) == "area_gate":
					gate_found = true
			if not gate_found:
				issues.append("unlock_gate_obstacle_missing:%s" % kind)
		elif trigger_type == "obstacle_cleared":
			var cell: Array = trigger.get("cell", [])
			if cell.size() < 2 or area.get("prerequisite_areas", []).is_empty():
				issues.append("invalid_sequential_obstacle_trigger:%s" % area_id)
		elif trigger_type == "goal":
			var goal_key: Variant = trigger.get("key", "")
			if typeof(goal_key) == TYPE_STRING and String(goal_key).is_valid_int():
				goal_key = int(goal_key)
			if not def.goals.has(goal_key):
				issues.append("unlock_without_trigger_goal:%s" % area_id)
		elif not ["area_unlocked", "all", "any", "never"].has(trigger_type):
			issues.append("unsupported_area_trigger:%s" % trigger_type)
		for spawned in area.get("spawn_obstacles", []):
			var spawned_kind: String = str(spawned.get("kind", ""))
			if not _registry.has_obstacle(spawned_kind):
				issues.append("unregistered_spawn_obstacle:%s" % spawned_kind)
				continue
			var spawned_meta: Dictionary = _registry.get_definition(spawned_kind)
			if def.id < int(spawned_meta.get("unlock_level", 1)):
				issues.append("spawn_obstacle_before_unlock:%s" % spawned_kind)
			if not bool(spawned_meta.get("runtime_supported", false)):
				issues.append("spawn_obstacle_runtime_not_supported:%s" % spawned_kind)
		seen_areas[area_id] = true
	return issues
