class_name AreaUnlockEvaluator
extends RefCounted
## Valuta condizioni ricorsive per sblocchi singoli o concatenati.
## Tipi: goal, obstacle_goal, obstacle_cleared, area_unlocked, all, any, never.

static func evaluate(condition: Dictionary, goals: Dictionary, unlocked_areas: Dictionary, cleared_obstacles: Dictionary = {}) -> bool:
	var kind: String = str(condition.get("type", "never"))
	match kind:
		"goal", "obstacle_goal":
			var key: Variant = condition.get("key", condition.get("kind", ""))
			if typeof(key) == TYPE_STRING and String(key).is_valid_int():
				key = int(key)
			return int(goals.get(key, 0)) <= int(condition.get("remaining", 0))
		"obstacle_cleared":
			var cell: Array = condition.get("cell", [])
			if cell.size() < 2:
				return false
			return bool(cleared_obstacles.get(Vector2i(int(cell[0]), int(cell[1])), false))
		"area_unlocked":
			return bool(unlocked_areas.get(str(condition.get("id", "")), false))
		"all":
			var conditions: Array = condition.get("conditions", [])
			if conditions.is_empty():
				return false
			for child in conditions:
				if typeof(child) != TYPE_DICTIONARY or not AreaUnlockEvaluator.evaluate(child, goals, unlocked_areas, cleared_obstacles):
					return false
			return true
		"any":
			for child in condition.get("conditions", []):
				if typeof(child) == TYPE_DICTIONARY and AreaUnlockEvaluator.evaluate(child, goals, unlocked_areas, cleared_obstacles):
					return true
			return false
	return false
