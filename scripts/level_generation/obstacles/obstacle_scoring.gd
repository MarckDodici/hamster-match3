class_name ObstacleScoring
extends RefCounted

var _registry: ObstacleRegistry

func _init(registry: ObstacleRegistry) -> void:
	_registry = registry

func score(obstacles: Array, board_cells: int) -> Dictionary:
	var weight: float = 0.0
	var hp: int = 0
	var kinds: Dictionary = {}
	for obstacle in obstacles:
		var id: String = str(obstacle.get("kind", ""))
		kinds[id] = true
		weight += _registry.difficulty_weight(id)
		hp += int(obstacle.get("hp", 1))
	var density: float = float(obstacles.size()) / float(maxi(1, board_cells))
	var normalized: float = clampf(weight / maxf(1.0, float(board_cells) * 0.35) + float(hp) / maxf(1.0, float(board_cells) * 5.0), 0.0, 1.0)
	return {"weight": weight, "hp": hp, "density": density, "distinct_kinds": kinds.size(), "score": normalized}
