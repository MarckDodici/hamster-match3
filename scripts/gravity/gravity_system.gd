class_name GravitySystem
extends RefCounted
## Gravita' per segmenti verticali. Celle inattive, ostacoli bloccanti e tessere in gabbia
## fanno da barriera. Ritorna [{"from": Vector2i, "to": Vector2i}].


func apply(board: BoardState) -> Array:
	var falls: Array = []
	for x in board.cols:
		var dest: int = board.rows - 1
		for y in range(board.rows - 1, -1, -1):
			var c := Vector2i(x, y)
			if not board.is_open(c) or board.is_locked(c):
				dest = y - 1
				continue
			var t: int = board.get_tile(c)
			if t == BoardState.EMPTY:
				continue
			if dest != y:
				var to := Vector2i(x, dest)
				var sp: int = board.get_special(c)
				board.set_tile(to, t)
				board.set_special(to, sp)
				board.set_tile(c, BoardState.EMPTY)
				falls.append({"from": c, "to": to})
			dest -= 1
	return falls
