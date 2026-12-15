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
		board.set_obstacle(c, ObstacleType.from_name(o["kind"]), int(o["hp"]), int(o.get("color", -1)))
