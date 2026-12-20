class_name RegionGenerator
extends RefCounted
## Genera una o due aree bloccate. Il secondo gate viene materializzato solo
## dopo lo sblocco della prima regione, evitando obiettivi irraggiungibili.

func create_unlock_plan(rows: Array, level_id: int, seed_value: int, min_cells: int = 12) -> Dictionary:
	var result := {"area_unlocks": [], "locked_cells": [], "gate_cell": Vector2i(-1, -1), "gate_cells": []}
	if level_id < 501 or rows.is_empty():
		return result
	var width: int = String(rows[0]).length()
	var height: int = rows.size()
	if width < 6:
		return result
	var split_one: int = clampi(int(floor(float(width) * 0.42)), 2, width - 2)
	var left_count: int = 0
	var middle_cells: Array = []
	var right_cells: Array = []
	var first_gates: Array = []
	var second_gates: Array = []
	for y in height:
		var line: String = String(rows[y])
		for x in line.length():
			if line.substr(x, 1) != "#":
				continue
			if x < split_one:
				left_count += 1
			if x >= split_one and x < width:
				middle_cells.append([x, y])
			# Candidate di gate: cella nella zona accessibile con collegamento orizzontale.
			if x == split_one - 1 and x + 1 < line.length() and line.substr(x + 1, 1) == "#":
				if _has_two_neighbours(rows, Vector2i(x, y), split_one):
					first_gates.append(Vector2i(x, y))
	if left_count < min_cells or first_gates.is_empty():
		return result
	# La seconda area e' opzionale: viene attivata solo se la geometria offre
	# una seconda soglia attraversabile e abbastanza celle in entrambe le regioni.
	var split_two: int = clampi(int(floor(float(width) * 0.72)), split_one + 2, width - 1)
	middle_cells.clear()
	right_cells.clear()
	for y in height:
		var line: String = String(rows[y])
		for x in line.length():
			if line.substr(x, 1) != "#":
				continue
			if x >= split_one and x < split_two:
				middle_cells.append([x, y])
			elif x >= split_two:
				right_cells.append([x, y])
			if x == split_two - 1 and x + 1 < line.length() and line.substr(x + 1, 1) == "#":
				if _has_two_neighbours(rows, Vector2i(x, y), split_two):
					second_gates.append(Vector2i(x, y))
	var rng := RandomNumberGenerator.new()
	rng.seed = SeedStreams.derive(seed_value, 0xA2EA)
	var first_gate: Vector2i = first_gates[rng.randi_range(0, first_gates.size() - 1)]
	var first_area := {
		"id": "region_2",
		"cells": middle_cells.duplicate(true),
		"trigger": {"type": "obstacle_goal", "kind": "crate", "remaining": 0},
		"gate_cell": [first_gate.x, first_gate.y]
	}
	var locked: Array = middle_cells.duplicate(true)
	var gates: Array = [[first_gate.x, first_gate.y]]
	if middle_cells.size() >= 5 and right_cells.size() >= 5 and not second_gates.is_empty():
		var second_gate: Vector2i = second_gates[rng.randi_range(0, second_gates.size() - 1)]
		# Il secondo gate viene creato solo quando la regione intermedia diventa attiva.
		first_area["spawn_obstacles"] = [{"cell": [second_gate.x, second_gate.y], "kind": "crate", "hp": 1, "color": -1, "goal_key": "crate"}]
		var second_area := {
			"id": "region_3",
			"cells": right_cells.duplicate(true),
			"prerequisite_areas": ["region_2"],
			"trigger": {"type": "obstacle_cleared", "cell": [second_gate.x, second_gate.y]},
			"gate_cell": [second_gate.x, second_gate.y]
		}
		first_area["cells"] = middle_cells.duplicate(true)
		locked.append_array(right_cells)
		result["area_unlocks"] = [first_area, second_area]
		gates.append([second_gate.x, second_gate.y])
	else:
		middle_cells.append_array(right_cells)
		first_area["cells"] = middle_cells.duplicate(true)
		locked = middle_cells.duplicate(true)
		result["area_unlocks"] = [first_area]
	result["locked_cells"] = locked
	result["gate_cell"] = first_gate
	result["gate_cells"] = gates
	return result


func _has_two_neighbours(rows: Array, cell: Vector2i, x_limit: int) -> bool:
	var count: int = 0
	for delta in [Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
		var p: Vector2i = cell + delta
		if p.x >= 0 and p.x < x_limit and p.y >= 0 and p.y < rows.size() and String(rows[p.y]).substr(p.x, 1) == "#":
			count += 1
	return count >= 2
