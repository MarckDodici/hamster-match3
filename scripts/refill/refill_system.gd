class_name RefillSystem
extends RefCounted
## Riempie le celle aperte vuote e genera la griglia iniziale senza match.


func refill(board: BoardState, source: TileSource) -> Array:
	var spawns: Array = []
	for x in board.cols:
		for y in board.rows:
			var c := Vector2i(x, y)
			if board.is_open(c) and not board.is_refill_blocked(c) and board.get_tile(c) == BoardState.EMPTY:
				var t: int = source.next_tile(c)
				board.set_tile(c, t)
				spawns.append({"cell": c, "color": t})
	return spawns


func fill_initial(board: BoardState, source: TileSource) -> void:
	for y in board.rows:
		for x in board.cols:
			var c := Vector2i(x, y)
			if not board.is_open(c) or board.is_refill_blocked(c):
				continue
			var t: int = source.next_tile(c)
			var tries: int = 0
			while MatchDetector.would_match(board, c, t) and tries < 50:
				t = source.next_tile(c)
				tries += 1
			if MatchDetector.would_match(board, c, t):
				for k in source.color_count:
					if not MatchDetector.would_match(board, c, k):
						t = k
						break
			board.set_tile(c, t)
