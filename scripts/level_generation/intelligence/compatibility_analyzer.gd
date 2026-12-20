class_name CompatibilityAnalyzer
extends RefCounted

var _registry: ObstacleRegistry

func _init(registry: ObstacleRegistry) -> void:
	_registry = registry


func validate(def: LevelDef) -> Array:
	var issues: Array = []
	var by_cell: Dictionary = {}
	for obstacle in def.obstacles:
		var cell: String = "%d:%d" % [int(obstacle["cell"][0]), int(obstacle["cell"][1])]
		var kind: String = str(obstacle["kind"])
		if not _registry.has_obstacle(kind):
			issues.append("unknown_obstacle:%s" % kind)
			continue
		if by_cell.has(cell):
			for previous in by_cell[cell]:
				if not _registry.is_compatible(previous, kind):
					issues.append("incompatible_stack:%s:%s" % [previous, kind])
			by_cell[cell].append(kind)
		else:
			by_cell[cell] = [kind]
	return issues
