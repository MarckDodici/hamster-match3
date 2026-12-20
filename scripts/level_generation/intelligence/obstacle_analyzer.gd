class_name ObstacleAnalyzer
extends RefCounted

var _registry: ObstacleRegistry
var _mechanic_registry: MechanicDefinitionRegistry

func _init(registry: ObstacleRegistry) -> void:
	_registry = registry
	_mechanic_registry = MechanicDefinitionRegistry.new()

func analyze(def: LevelDef) -> Dictionary:
	var counts: Dictionary = {}
	var weighted: float = 0.0
	var hp_total: int = 0
	var effort_total: int = 0
	var unknown: Array = []
	var all_obstacles: Array = def.obstacles.duplicate(true)
	for area in def.area_unlocks:
		all_obstacles.append_array(area.get("spawn_obstacles", []))
	for obstacle in all_obstacles:
		var kind: String = str(obstacle.get("kind", ""))
		if not _registry.has_obstacle(kind):
			unknown.append(kind)
			continue
		counts[kind] = int(counts.get(kind, 0)) + 1
		weighted += _registry.difficulty_weight(kind)
		var obstacle_hp: int = int(obstacle.get("hp", 1))
		hp_total += obstacle_hp
		effort_total += obstacle_hp
	for mechanic in def.mechanics:
		var id: String = str(mechanic.get("id", mechanic.get("kind", "")))
		var definition: Dictionary = _mechanic_registry.get_definition(id)
		if definition.is_empty():
			unknown.append(id)
			continue
		counts[id] = int(counts.get(id, 0)) + 1
		weighted += float(definition.get("difficulty_weight", 0.0))
		var mechanic_hp: int = int(mechanic.get("hp", definition.get("hp", 1)))
		hp_total += mechanic_hp
		effort_total += mechanic_hp * maxi(1, int(definition.get("progress_required", definition.get("charge_required", 1))))
	return {"counts": counts, "weighted_difficulty": weighted, "hp_total": hp_total, "effort_total": effort_total,
		"distinct_kinds": counts.size(), "unknown": unknown}
