class_name StartBoosters
extends RefCounted
## Piazza all'inizio del livello i power-up scelti (bomba, razzo, volante, criceto speciale/dorato) su tessere esistenti.
## I power-up non hanno colore: la tessera diventa BoardState.ANY.


static func place(board: BoardState, items: Dictionary, seed: int, golden: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var cands: Array = []
	for y in board.rows:
		for x in board.cols:
			var c := Vector2i(x, y)
			if board.is_open(c) and not board.is_locked(c) and board.get_tile(c) >= 0 and board.get_special(c) == SpecialType.NONE:
				cands.append(c)
	for i in range(cands.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = cands[i]
		cands[i] = cands[j]
		cands[j] = tmp
	var placed: Array = []
	# "plane" in fondo: l'ordine dei tipi esistenti (e quindi i livelli gia' riproducibili) non cambia
	for kind in ["bomb", "rocket", "special", "plane"]:
		for i in int(items.get(kind, 0)):
			if cands.is_empty():
				return placed
			var c: Vector2i = cands.pop_back()
			var sp: int
			if kind == "bomb":
				sp = SpecialType.BOMB
			elif kind == "rocket":
				sp = SpecialType.ROCKET_H if rng.randi() % 2 == 0 else SpecialType.ROCKET_V
			elif kind == "plane":
				sp = SpecialType.FLYING
			else:
				sp = SpecialType.GOLDEN if golden else SpecialType.COLOR_BOMB
			board.set_tile(c, BoardState.ANY)
			board.set_special(c, sp)
			placed.append({"cell": c, "special": sp})
	return placed
