class_name PropagationSystem
extends RefCounted
## Propagazione deterministica a fronte di turno. Le sorgenti vengono ordinate
## per coordinate e ciascuna propagazione produce al massimo una nuova cella.

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

func spread(board: BoardState, registry: MechanicDefinitionRegistry, turn_index: int, cleared_ids: Dictionary = {}) -> Array:
	var created: Array = []
	var sources: Array = []
	for y in board.rows:
		for x in board.cols:
			var cell := Vector2i(x, y)
			for instance in board.get_mechanics(cell):
				var def := registry.get_definition(str(instance.get("id", "")))
				var id: String = str(instance.get("id", ""))
				var instance_key: String = "%s:%d:%d" % [id, x, y]
				var state: Dictionary = instance.get("state", {})
				var max_spread: int = int(def.get("max_spread", 0))
				if bool(def.get("propagates", false)) and not cleared_ids.has(instance_key) and (max_spread <= 0 or int(state.get("spread_count", 0)) < max_spread):
					sources.append({"cell": cell, "id": id, "def": def, "state": state.duplicate(true)})
	for source in sources:
		var origin: Vector2i = source["cell"]
		var definition: Dictionary = source["def"]
		var candidates: Array = []
		for direction in DIRS:
			var target: Vector2i = origin + direction
			if board.is_open(target) and board.get_tile(target) != BoardState.EMPTY and board.get_mechanics(target).is_empty() and board.get_obstacle(target) == ObstacleType.NONE:
				candidates.append(target)
		if candidates.is_empty():
			continue
		# Nessun RNG globale: la scelta deriva dalla cella e dal turno.
		var seed_value: int = int(str(source["id"]).hash()) ^ (origin.x * 73856093) ^ (origin.y * 19349663) ^ (turn_index * 83492791)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var target: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		var spread_id: String = str(definition.get("spread_as", source["id"]))
		var spread_def := registry.get_definition(spread_id)
		if spread_def.is_empty():
			continue
		var spread_state: Dictionary = {"created_turn": turn_index, "match_tile_clears": bool(spread_def.get("match_tile_clears", false)), "blocks_refill": bool(spread_def.get("blocks_refill", false))}
		if board.add_mechanic(target, spread_id, int(spread_def.get("hp", 1)), spread_state):
			created.append({"cell": target, "id": spread_id, "source": origin, "goal": bool(spread_def.get("goal", false)), "goal_key": str(spread_def.get("goal_key", spread_id))})
			var source_state: Dictionary = source.get("state", {}).duplicate(true)
			source_state["spread_count"] = int(source_state.get("spread_count", 0)) + 1
			board.set_mechanic_state(origin, str(source["id"]), source_state)
	return created
