class_name MatchDetector
extends RefCounted
## Trova run orizzontali/verticali (>=3) e blocchi 2x2 dello stesso colore.
## Match: {"cells": Array[Vector2i], "color": int, "horizontal": bool, "shape": "run"|"square"}
## Gruppo (find_groups): match sovrapposti uniti: {"cells": Dictionary-set, "color", "runs": Array, "has_square": bool}


func find_matches(board: BoardState, min_len: int = 3) -> Array:
	var result: Array = []
	for y in board.rows:
		_scan_line(board, result, min_len, true, y, board.cols)
	for x in board.cols:
		_scan_line(board, result, min_len, false, x, board.rows)
	_scan_squares(board, result)
	return result


func _scan_line(board: BoardState, result: Array, min_len: int, horizontal: bool, fixed: int, length: int) -> void:
	var i: int = 0
	while i < length:
		var start := Vector2i(i, fixed) if horizontal else Vector2i(fixed, i)
		var t: int = board.get_tile(start)
		var e: int = i + 1
		if t >= 0:
			while e < length:
				var c := Vector2i(e, fixed) if horizontal else Vector2i(fixed, e)
				if board.get_tile(c) != t:
					break
				e += 1
			if e - i >= min_len:
				var cells: Array[Vector2i] = []
				for k in range(i, e):
					cells.append(Vector2i(k, fixed) if horizontal else Vector2i(fixed, k))
				result.append({"cells": cells, "color": t, "horizontal": horizontal, "shape": "run"})
		i = e


func _scan_squares(board: BoardState, result: Array) -> void:
	for y in range(board.rows - 1):
		for x in range(board.cols - 1):
			var c := Vector2i(x, y)
			var t: int = board.get_tile(c)
			if t < 0:
				continue
			if board.get_tile(c + Vector2i(1, 0)) == t and board.get_tile(c + Vector2i(0, 1)) == t and board.get_tile(c + Vector2i(1, 1)) == t:
				var cells: Array[Vector2i] = [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i(1, 1)]
				result.append({"cells": cells, "color": t, "horizontal": false, "shape": "square"})


func find_groups(board: BoardState) -> Array:
	var pieces: Array = find_matches(board)
	var parent: Array = []
	for i in pieces.size():
		parent.append(i)
	var cell_owner: Dictionary = {}
	for i in pieces.size():
		for c in pieces[i]["cells"]:
			if cell_owner.has(c):
				_union(parent, i, cell_owner[c])
			else:
				cell_owner[c] = i
	var by_root: Dictionary = {}
	for i in pieces.size():
		var r: int = _find(parent, i)
		if not by_root.has(r):
			by_root[r] = {"cells": {}, "color": pieces[i]["color"], "runs": [], "has_square": false}
		var g: Dictionary = by_root[r]
		for c in pieces[i]["cells"]:
			g["cells"][c] = true
		if pieces[i]["shape"] == "square":
			g["has_square"] = true
		else:
			g["runs"].append(pieces[i])
	return by_root.values()


func _find(parent: Array, i: int) -> int:
	while parent[i] != i:
		parent[i] = parent[parent[i]]
		i = parent[i]
	return i


func _union(parent: Array, a: int, b: int) -> void:
	var ra: int = _find(parent, a)
	var rb: int = _find(parent, b)
	if ra != rb:
		parent[rb] = ra


func matched_cells(matches: Array) -> Dictionary:
	var set: Dictionary = {}
	for m in matches:
		for c in m["cells"]:
			set[c] = true
	return set


func has_any_match(board: BoardState) -> bool:
	return not find_matches(board).is_empty()


## True se mettere il colore t in c creerebbe subito un match (run o 2x2).
static func would_match(board: BoardState, c: Vector2i, t: int) -> bool:
	if t < 0:
		return false
	if 1 + _count_dir(board, c, t, Vector2i(-1, 0)) + _count_dir(board, c, t, Vector2i(1, 0)) >= 3:
		return true
	if 1 + _count_dir(board, c, t, Vector2i(0, -1)) + _count_dir(board, c, t, Vector2i(0, 1)) >= 3:
		return true
	for dx in [-1, 1]:
		for dy in [-1, 1]:
			if board.get_tile(c + Vector2i(dx, 0)) == t and board.get_tile(c + Vector2i(0, dy)) == t and board.get_tile(c + Vector2i(dx, dy)) == t:
				return true
	return false


static func _count_dir(board: BoardState, c: Vector2i, t: int, d: Vector2i) -> int:
	var n: int = 0
	var p: Vector2i = c + d
	while board.get_tile(p) == t:
		n += 1
		p += d
	return n
