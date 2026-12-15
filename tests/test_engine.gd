extends RefCounted


func _scenario(queue: Array, moves: int, goals: Dictionary) -> GameEngine:
	var b: BoardState = TestHelper.board_from([
		[1, 2, 1, 2],
		[2, 1, 2, 1],
		[0, 0, 1, 0],
		[3, 2, 3, 2]])
	var e := GameEngine.new()
	e.setup(b, TestHelper.ScriptedSource.new(queue), moves, goals)
	return e


func run(t: TestHelper) -> void:
	# scambio non valido: nessuna mossa consumata, griglia invariata
	var e: GameEngine = _scenario([4, 4, 5], 5, {0: 3})
	var before: PackedInt32Array = e.board.tiles.duplicate()
	var ev: Array = e.try_swap(Vector2i(0, 0), Vector2i(1, 0))
	t.eq(ev[0]["type"], "rejected", "scambio rifiutato")
	t.eq(e.moves_left, 5, "mosse invariate")
	t.check(e.board.tiles == before, "griglia invariata")
	t.check(not e.is_valid_swap(Vector2i(0, 0), Vector2i(2, 2)), "non adiacenti")

	# scambio valido con vittoria
	e = _scenario([4, 4, 5], 5, {0: 3})
	t.check(e.is_valid_swap(Vector2i(2, 2), Vector2i(3, 2)), "scambio valido")
	ev = e.try_swap(Vector2i(2, 2), Vector2i(3, 2))
	t.eq(e.moves_left, 4, "mossa consumata")
	t.eq(e.state, GameEngine.State.WON, "vittoria")
	t.eq(e.goals[0], 0, "obiettivo azzerato")

	# cascata: il refill crea un match di colore 1
	e = _scenario([1, 1, 1, 4, 5, 4], 5, {0: 3, 1: 3})
	ev = e.try_swap(Vector2i(2, 2), Vector2i(3, 2))
	var clears: int = 0
	for x in ev:
		if x["type"] == "clear":
			clears += 1
	t.eq(clears, 2, "due fasi di clear (cascata)")
	t.eq(e.state, GameEngine.State.WON, "vittoria dopo cascata")

	# sconfitta: mosse finite
	e = _scenario([4, 4, 5], 1, {0: 9})
	e.try_swap(Vector2i(2, 2), Vector2i(3, 2))
	t.eq(e.state, GameEngine.State.LOST, "sconfitta")
	t.check(not e.is_valid_swap(Vector2i(0, 0), Vector2i(1, 0)), "nessuna mossa dopo la fine")


	# 4 in linea: nasce un razzo
	var b4: BoardState = TestHelper.board_from([
		[1, 2, 1, 2, 1],
		[2, 1, 2, 1, 2],
		[0, 0, 1, 0, 2],
		[3, 2, 0, 3, 1]])
	var e4 := GameEngine.new()
	e4.setup(b4, TestHelper.ScriptedSource.new([5, 6, 7]), 5, {9: 1})
	ev = e4.try_swap(Vector2i(2, 2), Vector2i(2, 3))
	var spawned: int = -1
	for x in ev:
		if x["type"] == "special_spawn":
			spawned = x["special"]
	t.eq(spawned, SpecialType.ROCKET_H, "4 in linea genera razzo")

	# criceto speciale scambiato: elimina un colore
	var bs: BoardState = TestHelper.board_from([
		[BoardState.ANY, 1, 2, 3],
		[2, 3, 1, 2],
		[1, 2, 3, 1],
		[3, 1, 2, 3]])
	bs.set_special(Vector2i(0, 0), SpecialType.COLOR_BOMB)
	var es := GameEngine.new()
	es.setup(bs, TestHelper.ScriptedSource.new([4, 5, 6, 7]), 5, {1: 5})
	ev = es.try_swap(Vector2i(0, 0), Vector2i(1, 0))
	t.eq(es.state, GameEngine.State.WON, "criceto speciale: obiettivo colore raggiunto")
	t.eq(es.moves_left, 4, "criceto speciale: mossa consumata")

	# due dorati: doppia esplosione, tutta la griglia
	var bg: BoardState = TestHelper.board_from([
		[BoardState.ANY, BoardState.ANY, 2],
		[1, 2, 0],
		[2, 0, 1]])
	bg.set_special(Vector2i(0, 0), SpecialType.GOLDEN)
	bg.set_special(Vector2i(1, 0), SpecialType.GOLDEN)
	var eg := GameEngine.new()
	eg.setup(bg, TestHelper.ScriptedSource.new([4, 5, 6, 5, 6, 4, 6, 4, 5]), 5, {0: 2})
	ev = eg.try_swap(Vector2i(0, 0), Vector2i(1, 0))
	var blasts: int = 0
	var cleared_n: int = 0
	for x in ev:
		if x["type"] == "mega_blast":
			blasts += 1
		if x["type"] == "clear" and x["cascade"] == 0:
			cleared_n = x["cells"].size()
	t.eq(blasts, 2, "dorato+dorato: 2 esplosioni")
	t.eq(cleared_n, 9, "dorato+dorato: griglia intera")
