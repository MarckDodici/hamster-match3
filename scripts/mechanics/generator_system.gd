class_name GeneratorSystem
extends RefCounted
## Risoluzione generica dei generatori basata su output dichiarati nella definizione.

func activate(board: BoardState, cell: Vector2i, definition: Dictionary, turn_index: int) -> Array:
	var outputs: Array = []
	var state: Dictionary = board.get_mechanic_state(cell, str(definition.get("id", "")))
	var max_count: int = int(definition.get("max_generations", -1))
	var generated: int = int(state.get("generated", 0))
	if max_count >= 0 and generated >= max_count:
		return outputs
	for output in definition.get("outputs", []):
		if typeof(output) != TYPE_DICTIONARY:
			continue
		var kind: String = str(output.get("kind", "tile"))
		var count: int = maxi(1, int(output.get("count", 1)))
		for i in count:
			var target := _find_output_cell(board, cell, output)
			if target.x < 0:
				break
			if kind == "tile" or kind == "special":
				var color: int = int(output.get("color", -1))
				if color < 0:
					color = int((cell.x + cell.y + turn_index + generated) % maxi(1, board.color_count))
				board.set_tile(target, color)
				if kind == "special":
					var special_id: int = int(output.get("special", SpecialType.BOMB))
					board.set_special(target, special_id)
					outputs.append({"type": "spawn_special", "cell": target, "color": color, "special": special_id, "source": cell})
				else:
					outputs.append({"type": "spawn", "cell": target, "color": color, "source": cell})
			elif kind == "mechanic":
				var id: String = str(output.get("id", ""))
				var output_def: Dictionary = MechanicDefinitionRegistry.new().get_definition(id)
				var raw_output_state: Variant = output.get("state", {})
				var output_state: Dictionary = raw_output_state.duplicate(true) if typeof(raw_output_state) == TYPE_DICTIONARY else {}
				output_state["match_tile_clears"] = bool(output_def.get("match_tile_clears", false))
				output_state["blocks_refill"] = bool(output_def.get("blocks_refill", false))
				if board.add_mechanic(target, id, int(output.get("hp", 1)), output_state):
					outputs.append({"type": "mechanic_spawn", "cell": target, "id": id, "source": cell})
					if bool(output_def.get("goal", false)):
						outputs.append({"type": "mechanic_goal_add", "key": str(output_def.get("goal_key", id)), "amount": 1})
			generated += 1
	state["generated"] = generated
	board.set_mechanic_state(cell, str(definition.get("id", "")), state)
	return outputs

func _find_output_cell(board: BoardState, origin: Vector2i, output: Dictionary) -> Vector2i:
	var directions: Array = output.get("directions", [[0, 1], [1, 0], [-1, 0], [0, -1]])
	for raw in directions:
		if raw.size() < 2:
			continue
		var cell := origin + Vector2i(int(raw[0]), int(raw[1]))
		if board.is_open(cell) and not board.is_locked(cell) and board.get_tile(cell) == BoardState.EMPTY and board.get_mechanics(cell).is_empty():
			return cell
	return Vector2i(-1, -1)
