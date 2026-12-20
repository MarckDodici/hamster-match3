class_name MechanicRuntime
extends RefCounted
## Runtime data-driven per ostacoli, oggetti, generatori, coperture e modificatori.
## Le animazioni restano responsabilita' della UI: qui vengono emessi eventi logici.

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
var registry: MechanicDefinitionRegistry
var obstacle_registry: ObstacleRegistry
var propagation := PropagationSystem.new()
var generators := GeneratorSystem.new()
var turn_index: int = 0
var last_interacted_cells: Dictionary = {}
var cleared_instance_keys: Dictionary = {}
var handlers: Dictionary = {}
var last_affected_cells: Dictionary = {}

func _init(p_registry: MechanicDefinitionRegistry = null) -> void:
	registry = p_registry if p_registry != null else MechanicDefinitionRegistry.new()
	obstacle_registry = ObstacleRegistry.from_files()

func reset() -> void:
	turn_index = 0
	last_interacted_cells.clear()
	cleared_instance_keys.clear()
	last_affected_cells.clear()

func place_level(board: BoardState, placements: Array, level_id: int = 0) -> Array:
	var issues: Array = []
	for placement in placements:
		if typeof(placement) != TYPE_DICTIONARY:
			issues.append("invalid_mechanic_placement")
			continue
		var pos: Array = placement.get("cell", [])
		if pos.size() < 2:
			issues.append("missing_mechanic_cell")
			continue
		var cell := Vector2i(int(pos[0]), int(pos[1]))
		var id: String = str(placement.get("id", placement.get("kind", ""))).to_lower()
		var definition := registry.get_definition(id)
		if definition.is_empty():
			issues.append("unknown_mechanic:" + id)
			continue
		if level_id > 0 and level_id < int(definition.get("unlock_level", 1)):
			issues.append("mechanic_not_unlocked:" + id)
			continue
		if not bool(definition.get("runtime_supported", false)):
			issues.append("mechanic_runtime_not_supported:" + id)
			continue
		var existing_mechanics: Array = board.get_mechanics(cell)
		var base_layers_valid: bool = true
		for existing_layer in board.get_obstacle_layers(cell):
			var existing_layer_name: String = ObstacleType.name_of(int(existing_layer.get("type", 0)))
			if obstacle_registry.has_obstacle(existing_layer_name) and not obstacle_registry.can_layer(existing_layer_name):
				base_layers_valid = false
		if not base_layers_valid:
			issues.append("mechanic_overlaps_obstacle:" + id)
			continue
		if not existing_mechanics.is_empty():
			var stack_valid: bool = bool(definition.get("layerable", false))
			for existing in existing_mechanics:
				var existing_def: Dictionary = registry.get_definition(str(existing.get("id", "")))
				stack_valid = stack_valid and bool(existing_def.get("layerable", false))
			if not stack_valid:
				issues.append("incompatible_mechanic_stack:" + id)
				continue
		if board.get_obstacle(cell) != ObstacleType.NONE and existing_mechanics.is_empty():
			var base_obstacle_name: String = ObstacleType.name_of(board.get_obstacle(cell))
			if not bool(definition.get("layerable", false)) or not obstacle_registry.can_layer(base_obstacle_name):
				issues.append("mechanic_overlaps_obstacle:" + id)
				continue
		var raw_state: Variant = placement.get("state", {})
		var initial_state: Dictionary = raw_state.duplicate(true) if typeof(raw_state) == TYPE_DICTIONARY else {}
		initial_state["match_tile_clears"] = bool(definition.get("match_tile_clears", false))
		initial_state["blocks_refill"] = bool(definition.get("blocks_refill", false))
		if not board.add_mechanic(cell, id, int(placement.get("hp", definition.get("hp", 1))), initial_state):
			issues.append("mechanic_placement_failed:" + id)
	return issues

func interact(board: BoardState, cell: Vector2i, event_name: String, context: Dictionary = {}) -> Array:
	var events: Array = []
	if not board.is_active(cell):
		return events
	var instances: Array = board.get_mechanics(cell)
	if instances.is_empty():
		return events
	# Lo strato superiore riceve per primo l'interazione; alcuni overlay dichiarano passthrough.
	for index in range(instances.size() - 1, -1, -1):
		var instance: Dictionary = instances[index]
		var id: String = str(instance.get("id", ""))
		var definition := registry.get_definition(id)
		if handlers.has(id):
			var custom_result: Variant = handlers[id].call(board, cell, event_name, context)
			last_interacted_cells[cell] = true
			if typeof(custom_result) == TYPE_ARRAY:
				events.append_array(custom_result)
			elif typeof(custom_result) == TYPE_DICTIONARY and not custom_result.is_empty():
				events.append(custom_result)
			break
		if definition.is_empty() or not definition.get("interactions", []).has(event_name):
			if not bool(definition.get("interaction_passthrough", false)):
				break
			continue
		var before_state: Dictionary = instance.get("state", {}).duplicate(true)
		if event_name == "match_color":
			var expected_color: int = int(before_state.get("color", definition.get("required_color", -1)))
			if expected_color >= 0 and int(context.get("match_color", -1)) != expected_color:
				break
		if id == "phones" and not bool(before_state.get("active", true)):
			break
		if id in ["pinata", "bear_in_a_box"] and not bool(before_state.get("open", true)):
			break
		if id == "compass" and event_name == "match_adjacent":
			var match_cell: Vector2i = context.get("match_cell", Vector2i(-1, -1))
			var direction_index: int = int(before_state.get("direction", 0)) % DIRS.size()
			if match_cell - cell != DIRS[direction_index]:
				break
		var hp: int = int(instance.get("hp", definition.get("hp", 1)))
		var damage: int = maxi(1, int(context.get("hits", 1)))
		if definition.get("behavior", "damage") == "move":
			var move_event := _move_instance(board, cell, definition, before_state)
			if not move_event.is_empty():
				events.append(move_event)
				last_interacted_cells[cell] = true
				var leave_id: String = str(definition.get("leave_behind", ""))
				if not leave_id.is_empty():
					var leave_def: Dictionary = registry.get_definition(leave_id)
					if not leave_def.is_empty():
						board.add_mechanic(cell, leave_id, int(leave_def.get("hp", 1)))
						events.append({"type": "mechanic_spawn", "cell": cell, "id": leave_id})
			break
		if definition.get("behavior", "damage") == "charge_effect":
			var effect_charge: int = int(before_state.get("charge", 0)) + 1
			var effect_required: int = int(definition.get("charge_required", 3))
			before_state["charge"] = effect_charge
			if effect_charge >= effect_required:
				before_state["charge"] = 0
				before_state["notes_active"] = true
				board.set_all_notes(true)
			events.append({"type": "mechanic_state", "cell": cell, "id": id, "state": before_state})
			board.set_mechanic_state(cell, id, before_state)
			last_interacted_cells[cell] = true
			break
		if definition.get("behavior", "damage") == "charge_move":
			var move_charge: int = int(before_state.get("charge", 0)) + 1
			var move_required: int = int(definition.get("charge_required", 1))
			before_state["charge"] = move_charge
			if move_charge < move_required:
				board.set_mechanic_state(cell, id, before_state)
				events.append({"type": "mechanic_state", "cell": cell, "id": id, "state": before_state})
				break
			before_state["charge"] = 0
			board.set_mechanic_state(cell, id, before_state)
			var charged_move := _move_instance(board, cell, definition, before_state)
			if not charged_move.is_empty():
				events.append(charged_move)
			last_interacted_cells[cell] = true
			break
		if definition.get("behavior", "damage") == "generator":
			var generated_events: Array = generators.activate(board, cell, definition, turn_index)
			for generated_event in generated_events:
				events.append(generated_event)
			last_interacted_cells[cell] = true
			break
		if definition.get("behavior", "damage") == "charge":
			var charge: int = int(before_state.get("charge", 0)) + 1
			var required: int = int(definition.get("charge_required", 1))
			before_state["charge"] = charge
			if charge < required:
				board.set_mechanic_state(cell, id, before_state)
				events.append({"type": "mechanic_state", "cell": cell, "id": id, "state": before_state})
				break
			before_state["charge"] = 0
			board.set_mechanic_state(cell, id, before_state)
			damage = 1
		elif definition.get("behavior", "damage") == "progress":
			var progress: int = int(before_state.get("progress", 0)) + 1
			var required_progress: int = int(definition.get("progress_required", hp))
			before_state["progress"] = progress
			if progress < required_progress:
				board.set_mechanic_state(cell, id, before_state)
				events.append({"type": "mechanic_state", "cell": cell, "id": id, "state": before_state})
				break
			before_state["progress"] = 0
			board.set_mechanic_state(cell, id, before_state)
			damage = 1
		var result := board.damage_mechanic_id(cell, id, damage)
		if result.is_empty():
			break
		last_interacted_cells[cell] = true
		events.append({"type": "mechanic_hit", "cell": cell, "id": id, "hp": int(result.get("hp", 0)), "event": event_name})
		if bool(result.get("destroyed", false)):
			cleared_instance_keys["%s:%d:%d" % [id, cell.x, cell.y]] = true
			events.append_array(_on_destroy(board, cell, id, definition, context))
			events.append({"type": "mechanic_destroyed", "cell": cell, "id": id})
			if bool(definition.get("goal", false)):
				events.append({"type": "mechanic_goal", "key": str(definition.get("goal_key", id)), "amount": 1})
		elif bool(definition.get("move_after_stage", false)):
			var stage_move := _move_instance(board, cell, definition, before_state)
			if not stage_move.is_empty():
				events.append(stage_move)
		if not bool(definition.get("interaction_passthrough", false)):
			break
	return events

func _on_destroy(board: BoardState, cell: Vector2i, id: String, definition: Dictionary, context: Dictionary) -> Array:
	var events: Array = []
	var effect: Dictionary = definition.get("on_destroy", {})
	var effect_type: String = str(effect.get("type", ""))
	if effect_type == "spread":
		var target_id: String = str(effect.get("id", ""))
		var target_def := registry.get_definition(target_id)
		for direction in DIRS:
			var target: Vector2i = cell + direction
			if not board.is_open(target) or not board.get_mechanics(target).is_empty():
				continue
			var spread_state: Dictionary = {"match_tile_clears": bool(target_def.get("match_tile_clears", false)), "blocks_refill": bool(target_def.get("blocks_refill", false))}
			if not target_def.is_empty() and board.add_mechanic(target, target_id, int(target_def.get("hp", 1)), spread_state):
				events.append({"type": "mechanic_spawn", "cell": target, "id": target_id})
				if bool(target_def.get("goal", false)):
					events.append({"type": "mechanic_goal_add", "key": str(target_def.get("goal_key", target_id)), "amount": 1})
	elif effect_type == "collect":
		events.append({"type": "mechanic_goal", "key": str(effect.get("goal_key", id)), "amount": int(effect.get("amount", 1))})
	elif effect_type == "spawn_outputs":
		events.append_array(generators.activate(board, cell, definition, turn_index))
	elif effect_type == "clear_random_color":
		var colors: Dictionary = {}
		for y in board.rows:
			for x in board.cols:
				var color: int = board.get_tile(Vector2i(x, y))
				if color >= 0:
					colors[color] = true
		if not colors.is_empty():
			var available: Array = colors.keys()
			available.sort()
			var rng := RandomNumberGenerator.new()
			rng.seed = turn_index * 104729 + cell.x * 31 + cell.y * 101
			var chosen_color: int = int(available[rng.randi_range(0, available.size() - 1)])
			events.append({"type": "mechanic_effect", "effect": "clear_color", "color": chosen_color, "source": cell})
	return events

func on_powerup_cells(board: BoardState, cells: Dictionary, goals: Dictionary, include_adjacent: bool = true) -> Array:
	var events: Array = []
	var visited: Dictionary = {}
	for cell_value in cells.keys():
		var cell: Vector2i = cell_value
		var targets: Array = [cell]
		if include_adjacent:
			targets.append_array([cell + Vector2i(1, 0), cell + Vector2i(-1, 0), cell + Vector2i(0, 1), cell + Vector2i(0, -1)])
		for target in targets:
			var key: String = "%d:%d" % [target.x, target.y]
			if visited.has(key):
				continue
			visited[key] = true
			last_affected_cells[target] = true
			events.append_array(interact(board, target, "powerup_hit", {"goals": goals, "hits": 1, "source_cells": cells.keys()}))
	return events

func on_match(board: BoardState, matched_cells: Dictionary, cleared_cells: Dictionary, activated_cells: Array, goals: Dictionary, matched_colors: Dictionary = {}) -> Array:
	var events: Array = []
	last_interacted_cells.clear()
	for affected_cell in matched_cells.keys():
		last_affected_cells[affected_cell] = true
	for affected_cell in cleared_cells.keys():
		last_affected_cells[affected_cell] = true
	var adjacent_done: Dictionary = {}
	var color_done: Dictionary = {}
	for cell_value in matched_cells.keys():
		var cell: Vector2i = cell_value
		var match_color: int = int(matched_colors.get(cell, -1))
		var direct_context: Dictionary = {"goals": goals, "hits": 1, "match_cell": cell, "match_color": match_color}
		events.append_array(interact(board, cell, "match_on_cell", direct_context))
		events.append_array(interact(board, cell, "match_color", direct_context))
		for direction in DIRS:
			var neighbor: Vector2i = cell + direction
			if matched_cells.has(neighbor):
				continue
			var key: String = "%d:%d" % [neighbor.x, neighbor.y]
			if adjacent_done.has(key):
				continue
			adjacent_done[key] = true
			var context: Dictionary = {"goals": goals, "hits": 1, "match_cell": cell, "match_color": match_color}
			events.append_array(interact(board, neighbor, "match_adjacent", context))
			var color_key: String = "%d:%d:%d" % [neighbor.x, neighbor.y, match_color]
			if not color_done.has(color_key):
				color_done[color_key] = true
				events.append_array(interact(board, neighbor, "match_color", context))
	var powerup_done: Dictionary = {}
	for cell_value in cleared_cells.keys():
		var cell: Vector2i = cell_value
		if matched_cells.has(cell) and activated_cells.is_empty():
			continue
		for target in [cell, cell + Vector2i(1, 0), cell + Vector2i(-1, 0), cell + Vector2i(0, 1), cell + Vector2i(0, -1)]:
			var key: String = "%d:%d" % [target.x, target.y]
			if powerup_done.has(key):
				continue
			powerup_done[key] = true
			events.append_array(interact(board, target, "powerup_hit", {"goals": goals, "hits": 1, "activated": activated_cells}))
	return events

func on_cell_freed(board: BoardState, cleared_cells: Array, goals: Dictionary) -> Array:
	var events: Array = []
	var visited: Dictionary = {}
	for raw_cell in cleared_cells:
		var cell: Vector2i = raw_cell
		for direction in DIRS:
			var neighbor: Vector2i = cell + direction
			var key: String = "%d:%d" % [neighbor.x, neighbor.y]
			if visited.has(key) or last_interacted_cells.has(neighbor):
				continue
			visited[key] = true
			events.append_array(interact(board, neighbor, "cell_freed", {"goals": goals, "freed_cell": cell, "hits": 1}))
	return events

func register_handler(id: String, handler: Callable) -> bool:
	var key: String = id.strip_edges().to_lower()
	if key.is_empty() or not handler.is_valid():
		return false
	handlers[key] = handler
	return true

func unregister_handler(id: String) -> void:
	handlers.erase(id.strip_edges().to_lower())

func end_turn(board: BoardState, had_match: bool, _cleared_ids: Dictionary = {}) -> Array:
	turn_index += 1
	var events: Array = []
	var moving: Array = []
	var tick_updates: Array = []
	var notes_active: bool = false
	for y in board.rows:
		for x in board.cols:
			var cell := Vector2i(x, y)
			for instance in board.get_mechanics(cell):
				var id: String = str(instance.get("id", ""))
				var definition := registry.get_definition(id)
				if definition.is_empty():
					continue
				var state: Dictionary = instance.get("state", {}).duplicate(true)
				if id == "gramophone" and bool(state.get("notes_active", false)):
					notes_active = true
				if bool(definition.get("turn_tick", false)):
					var counter: int = int(state.get("turns", 0)) + 1
					state["turns"] = counter
					if id == "phones":
						state["active"] = (counter % 4) < int(definition.get("turn_window", 2))
					elif id in ["pinata", "bear_in_a_box"]:
						state["open"] = (counter % 2) == 0
					elif id == "compass":
						state["direction"] = (int(state.get("direction", 0)) + 1) % 4
					tick_updates.append({"cell": cell, "id": id, "state": state, "turns": counter})
				if bool(definition.get("move_on_turn", false)):
					moving.append({"cell": cell, "id": id, "definition": definition, "state": state})
	for update in tick_updates:
		board.set_mechanic_state(update["cell"], update["id"], update["state"])
		events.append({"type": "mechanic_tick", "cell": update["cell"], "id": update["id"], "turns": update["turns"]})
	if notes_active:
		board.set_all_notes(true)
		var changed_notes: Array = board.cycle_noted_tiles()
		events.append({"type": "notes_cycle", "cells": changed_notes})
	for item in moving:
		var moving_cell: Vector2i = item["cell"]
		if str(item["id"]) == "parrot" and not _is_goal_exit(board, moving_cell):
			var affected_below: bool = false
			for row in range(moving_cell.y + 1, board.rows):
				if last_affected_cells.has(Vector2i(moving_cell.x, row)):
					affected_below = true
					break
			if affected_below:
				continue
		var moved := _move_instance(board, item["cell"], item["definition"], item["state"])
		if not moved.is_empty():
			events.append(moved)
	if had_match:
		var spread_events: Array = propagation.spread(board, registry, turn_index, cleared_instance_keys)
		for item in spread_events:
			events.append({"type": "mechanic_spread", "cell": item["cell"], "id": item["id"], "source": item["source"]})
			if bool(item.get("goal", false)):
				events.append({"type": "mechanic_goal_add", "key": str(item.get("goal_key", item["id"])), "amount": 1})
	cleared_instance_keys.clear()
	last_affected_cells.clear()
	return events

func _move_instance(board: BoardState, from: Vector2i, definition: Dictionary, state: Dictionary) -> Dictionary:
	var id: String = str(definition.get("id", ""))
	if _is_goal_exit(board, from) and id in ["parrot", "ball_of_yarn", "vacuums"]:
		board.remove_mechanic(from, id)
		return {"type": "mechanic_goal", "key": str(definition.get("goal_key", id)), "amount": 1, "cell": from, "id": id}
	var movement_mode: String = str(definition.get("movement_mode", ""))
	var target: Vector2i = Vector2i(-1, -1)
	if movement_mode == "seek_target":
		var raw_target: Variant = state.get("target", definition.get("target", []))
		if raw_target is Vector2i:
			target = raw_target
		elif typeof(raw_target) == TYPE_ARRAY and raw_target.size() >= 2:
			target = Vector2i(int(raw_target[0]), int(raw_target[1]))
		if target.x < 0 or target.y < 0:
			return {}
		if from == target:
			board.remove_mechanic(from, id)
			return {"type": "mechanic_goal", "key": str(definition.get("goal_key", id)), "amount": 1, "cell": from, "id": id}
		var first_step: Vector2i = _next_path_step(board, from, target)
		if first_step.x < 0:
			return {}
		if board.move_mechanic(from, first_step, id):
			if first_step == target:
				board.remove_mechanic(first_step, id)
				return {"type": "mechanic_goal", "key": str(definition.get("goal_key", id)), "amount": 1, "cell": first_step, "id": id}
			return {"type": "mechanic_move", "from": from, "to": first_step, "id": id}
		return {}
	if movement_mode == "conditional_upward":
		var upward_target := from + Vector2i(0, -1)
		if not board.is_open(upward_target) or board.is_gravity_blocked(upward_target) or not board.get_mechanics(upward_target).is_empty():
			return {}
		if board.move_mechanic(from, upward_target, id):
			if _is_goal_exit(board, upward_target):
				board.remove_mechanic(upward_target, id)
				return {"type": "mechanic_goal", "key": str(definition.get("goal_key", id)), "amount": 1, "cell": upward_target, "id": id}
			return {"type": "mechanic_move", "from": from, "to": upward_target, "id": id}
		return {}
	if bool(definition.get("move_random_adjacent", false)):
		var candidates: Array = []
		for direction in DIRS:
			var candidate: Vector2i = from + direction
			if board.is_open(candidate) and not board.is_gravity_blocked(candidate) and board.get_mechanics(candidate).is_empty():
				candidates.append(candidate)
		if candidates.is_empty():
			return {}
		var rng := RandomNumberGenerator.new()
		rng.seed = turn_index * 7919 + from.x * 31 + from.y * 101
		var random_target: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		if board.move_mechanic(from, random_target, id):
			return {"type": "mechanic_move", "from": from, "to": random_target, "id": id}
		return {}
	var direction_data: Array = definition.get("move_direction", [0, 1])
	if direction_data.size() < 2:
		return {}
	var target_cell := from + Vector2i(int(direction_data[0]), int(direction_data[1]))
	if not board.is_open(target_cell) or board.is_gravity_blocked(target_cell) or not board.get_mechanics(target_cell).is_empty():
		return {}
	if board.move_mechanic(from, target_cell, id):
		return {"type": "mechanic_move", "from": from, "to": target_cell, "id": id}
	return {}

func _next_path_step(board: BoardState, from: Vector2i, target: Vector2i) -> Vector2i:
	if not board.is_open(target) or board.is_gravity_blocked(target) or not board.get_mechanics(target).is_empty():
		return Vector2i(-1, -1)
	var queue: Array = [from]
	var previous: Dictionary = {from: from}
	var found: bool = false
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		if current == target:
			found = true
			break
		for direction in DIRS:
			var next: Vector2i = current + direction
			if previous.has(next) or not board.is_open(next) or board.is_gravity_blocked(next) or not board.get_mechanics(next).is_empty():
				continue
			previous[next] = current
			queue.append(next)
	if not found:
		return Vector2i(-1, -1)
	var step: Vector2i = target
	while previous.get(step, from) != from:
		step = previous[step]
	return step

func _is_goal_exit(board: BoardState, cell: Vector2i) -> bool:
	for raw_exit in board.goal_exits:
		if raw_exit is Vector2i and raw_exit == cell:
			return true
		if typeof(raw_exit) == TYPE_ARRAY and raw_exit.size() >= 2 and Vector2i(int(raw_exit[0]), int(raw_exit[1])) == cell:
			return true
	return false

