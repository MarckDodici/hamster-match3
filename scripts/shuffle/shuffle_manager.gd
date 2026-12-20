class_name ShuffleManager
extends RefCounted
## Rileva mosse valide e rimescola le tessere mobili (determinismo da seed).
## Colore e power-up di una tessera si muovono insieme.
## Se nessun tentativo riesce, la griglia originale viene ripristinata e ok=false.

var max_attempts: int = 200
var _detector := MatchDetector.new()


func _init(p_max_attempts: int = 200) -> void:
	max_attempts = p_max_attempts


func find_valid_moves(board: BoardState) -> Array:
	var moves: Array = []
	for y in board.rows:
		for x in board.cols:
			var a := Vector2i(x, y)
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if SwapRules.is_valid(board, a, b, _detector):
					moves.append({"a": a, "b": b})
	return moves


func has_valid_move(board: BoardState) -> bool:
	for y in board.rows:
		for x in board.cols:
			var a := Vector2i(x, y)
			if SwapRules.is_valid(board, a, a + Vector2i(1, 0), _detector) or SwapRules.is_valid(board, a, a + Vector2i(0, 1), _detector):
				return true
	return false


## Ritorna {"needed": bool, "ok": bool, "attempts": int}
func ensure_playable(board: BoardState, seed: int, force: bool = false) -> Dictionary:
	if not force and not _detector.has_any_match(board) and has_valid_move(board):
		return {"needed": false, "ok": true, "attempts": 0}
	var cells: Array[Vector2i] = []
	var colors: Array[int] = []
	var specials: Array[int] = []
	var notes: Array[bool] = []
	for y in board.rows:
		for x in board.cols:
			var c := Vector2i(x, y)
			if board.is_active(c) and board.get_tile(c) != BoardState.EMPTY and not board.is_locked(c):
				cells.append(c)
				colors.append(board.get_tile(c))
				specials.append(board.get_special(c))
				notes.append(board.has_note(c))
	for i in max_attempts:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed * 1000003 + i
		var perm: Array[int] = []
		for k in cells.size():
			perm.append(k)
		for k in range(perm.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, k)
			var tmp: int = perm[k]
			perm[k] = perm[j]
			perm[j] = tmp
		for k in cells.size():
			board.set_tile(cells[k], colors[perm[k]])
			board.set_special(cells[k], specials[perm[k]])
			board.set_note(cells[k], notes[perm[k]])
		if not _detector.has_any_match(board) and has_valid_move(board):
			return {"needed": true, "ok": true, "attempts": i + 1}
	for k in cells.size():
		board.set_tile(cells[k], colors[k])
		board.set_special(cells[k], specials[k])
		board.set_note(cells[k], notes[k])
	return {"needed": true, "ok": false, "attempts": max_attempts}
