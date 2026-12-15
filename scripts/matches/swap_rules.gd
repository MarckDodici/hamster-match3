class_name SwapRules
extends RefCounted
## Regole di validita' dello scambio (usate da engine e shuffle, nessuna duplicazione).


static func is_colorlike(sp: int) -> bool:
	return sp == SpecialType.COLOR_BOMB or sp == SpecialType.GOLDEN


## Scambio che attiva power-up invece di cercare match.
static func is_activation(sa: int, sb: int) -> bool:
	return is_colorlike(sa) or is_colorlike(sb) or (sa != SpecialType.NONE and sb != SpecialType.NONE)


static func is_valid(board: BoardState, a: Vector2i, b: Vector2i, detector: MatchDetector) -> bool:
	if absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return false
	var ta: int = board.get_tile(a)
	var tb: int = board.get_tile(b)
	if ta == BoardState.EMPTY or tb == BoardState.EMPTY:
		return false
	if board.is_locked(a) or board.is_locked(b):
		return false
	if is_activation(board.get_special(a), board.get_special(b)):
		return true
	if ta == tb:
		return false
	board.swap_tiles(a, b)
	var r: bool = detector.has_any_match(board)
	board.swap_tiles(a, b)
	return r
