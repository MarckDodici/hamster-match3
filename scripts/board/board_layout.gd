class_name BoardLayout
extends RefCounted
## Crea una BoardState da una maschera di stringhe: '#' = cella attiva, altro = inattiva.


static func from_rows(rows: Array) -> BoardState:
	var b := BoardState.new(rows[0].length(), rows.size())
	for y in rows.size():
		for x in rows[y].length():
			b.set_active(Vector2i(x, y), rows[y][x] == "#")
	return b


static func load_shape(name: String, path: String = "res://resources/levels/shapes.json") -> BoardState:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY or not data.has(name):
		return null
	return from_rows(data[name])


static func apply_obstacles(board: BoardState, obstacles: Array) -> void:
	for o in obstacles:
		var c := Vector2i(int(o["cell"][0]), int(o["cell"][1]))
		var kind: int = ObstacleType.from_name(str(o["kind"]))
		var layer_name: String = str(o.get("layer", "main"))
		if layer_name == "underlay":
			board.add_obstacle_layer(c, kind, int(o["hp"]), int(o.get("color", -1)), "underlay")
		else:
			board.add_obstacle_layer(c, kind, int(o["hp"]), int(o.get("color", -1)), layer_name)


static func configure_level(board: BoardState, def: LevelDef) -> void:
	board.gravity_direction = def.gravity_direction
	board.portal_links = def.portal_links.duplicate(true)	
	board.goal_exits = def.goal_exits.duplicate(true)


static func apply_mechanics(board: BoardState, mechanics: Array, level_id: int = 0) -> Array:
	if mechanics.is_empty():
		return []
	var runtime := MechanicRuntime.new()
	return runtime.place_level(board, mechanics, level_id)
