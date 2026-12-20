class_name GravitySystem
extends RefCounted
## Gravita' configurabile su quattro direzioni, con trasferimento attraverso portali.
## Le tessere vengono processate dal lato di uscita verso quello di ingresso.

const DIRECTIONS := [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]
const MAX_STEPS_FACTOR := 4
var last_collected: Array = []
var last_mechanic_moves: Array = []

func apply(board: BoardState) -> Array:
	var falls: Array = []
	last_collected.clear()
	last_mechanic_moves.clear()
	var direction: Vector2i = _normalized_direction(board.gravity_direction)
	var portal_network := PortalNetwork.new()
	portal_network.configure(board.portal_links)
	var ordered := _ordered_cells(board, direction)
	var max_steps: int = maxi(1, board.cols * board.rows * MAX_STEPS_FACTOR)
	var step: int = 0
	var changed := true
	while changed and step < max_steps:
		changed = false
		step += 1
		for cell in ordered:
			if not board.is_open(cell) or board.is_gravity_blocked(cell):
				continue
			var tile: int = board.get_tile(cell)
			if tile == BoardState.EMPTY:
				continue
			var next: Vector2i = cell + direction
			if not board.is_open(next) or board.is_gravity_blocked(next) or board.get_tile(next) != BoardState.EMPTY:
				continue
			var destination: Vector2i = next
			if portal_network.has_portal(next):
				var exit: Vector2i = portal_network.destination(next, direction)
				if exit.x >= 0:
					if not board.is_open(exit) or board.is_gravity_blocked(exit) or board.get_tile(exit) != BoardState.EMPTY:
						continue
					destination = exit
			board.move_tile(cell, destination)
			falls.append({"from": cell, "to": destination, "portal": destination != next})
			changed = true
	# Oggetti-obiettivo che seguono la gravita' e vengono raccolti alle uscite.
	var exit_cells: Dictionary = {}
	for raw_exit in board.goal_exits:
		if raw_exit is Vector2i:
			exit_cells[raw_exit] = true
		elif typeof(raw_exit) == TYPE_ARRAY and raw_exit.size() >= 2:
			exit_cells[Vector2i(int(raw_exit[0]), int(raw_exit[1]))] = true
	var mobile_objects: Array = []
	for cell in ordered:
		for instance in board.get_mechanics(cell):
			var mobile_id: String = str(instance.get("id", ""))
			if mobile_id in ["donuts", "feather"]:
				mobile_objects.append({"cell": cell, "id": mobile_id})
	for mobile in mobile_objects:
		var start_cell: Vector2i = mobile["cell"]
		var current_cell: Vector2i = start_cell
		var mobile_id: String = str(mobile["id"])
		var moved: bool = false
		var used_portal: bool = false
		for move_step in maxi(1, board.cols * board.rows):
			if mobile_id == "donuts" and exit_cells.has(current_cell):
				if board.remove_mechanic(current_cell, mobile_id):
					last_collected.append({"cell": current_cell, "id": mobile_id, "goal_key": mobile_id})
				break
			var next_cell: Vector2i = current_cell + direction
			if not board.is_open(next_cell) or board.is_gravity_blocked(next_cell):
				break
			var destination: Vector2i = next_cell
			if portal_network.has_portal(next_cell):
				var portal_exit: Vector2i = portal_network.destination(next_cell, direction)
				if portal_exit.x < 0:
					break
				destination = portal_exit
				used_portal = true
			if not board.is_open(destination) or board.is_gravity_blocked(destination) or not board.get_mechanics(destination).is_empty():
				break
			if not board.move_mechanic(current_cell, destination, mobile_id):
				break
			moved = true
			current_cell = destination
			if mobile_id == "donuts" and exit_cells.has(current_cell):
				if board.remove_mechanic(current_cell, mobile_id):
					last_collected.append({"cell": current_cell, "id": mobile_id, "goal_key": mobile_id})
				moved = false
				break
		if moved:
			last_mechanic_moves.append({"from": start_cell, "to": current_cell, "id": mobile_id, "portal": used_portal})
	return falls

func _normalized_direction(direction: Vector2i) -> Vector2i:
	if DIRECTIONS.has(direction):
		return direction
	return Vector2i(0, 1)

func _ordered_cells(board: BoardState, direction: Vector2i) -> Array:
	var cells: Array = []
	for y in board.rows:
		for x in board.cols:
			cells.append(Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var pa: int = a.x * direction.x + a.y * direction.y
			var pb: int = b.x * direction.x + b.y * direction.y
			return pa > pb
	)
	return cells
