class_name TestHelper
extends RefCounted

var passed: int = 0
var failed: int = 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: ", msg)


func eq(a: Variant, b: Variant, msg: String) -> void:
	check(a == b, "%s (got %s, expected %s)" % [msg, str(a), str(b)])


## Sorgente deterministica con coda di colori, per scenari di test.
class ScriptedSource extends TileSource:
	var queue: Array = []
	var i: int = 0

	func _init(p_queue: Array) -> void:
		queue = p_queue

	func next_tile(_cell: Vector2i) -> int:
		var v: int = queue[i % queue.size()]
		i += 1
		return v


static func board_from(rows_data: Array) -> BoardState:
	var b := BoardState.new(rows_data[0].size(), rows_data.size())
	for y in rows_data.size():
		for x in rows_data[y].size():
			b.set_tile(Vector2i(x, y), rows_data[y][x])
	return b
