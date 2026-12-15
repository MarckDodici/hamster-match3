extends RefCounted


func run(t: TestHelper) -> void:
	var g := GravitySystem.new()
	var b: BoardState = TestHelper.board_from([[1], [BoardState.EMPTY], [2], [BoardState.EMPTY]])
	g.apply(b)
	t.eq(b.get_tile(Vector2i(0, 3)), 2, "gravita': 2 in fondo")
	t.eq(b.get_tile(Vector2i(0, 2)), 1, "gravita': 1 sopra")
	t.eq(b.get_tile(Vector2i(0, 0)), BoardState.EMPTY, "gravita': cima vuota")

	var r := RefillSystem.new()
	var b2 := BoardState.new(4, 4)
	r.fill_initial(b2, StandardTileSource.new(42, 4))
	var det := MatchDetector.new()
	t.check(not det.has_any_match(b2), "griglia iniziale senza match")
	var full: bool = true
	for t_i in b2.tiles:
		if t_i == BoardState.EMPTY:
			full = false
	t.check(full, "griglia iniziale piena")

	var b3 := BoardState.new(4, 4)
	r.fill_initial(b3, StandardTileSource.new(42, 4))
	t.check(b2.tiles == b3.tiles, "stesso seed -> stessa griglia")

	var b4: BoardState = TestHelper.board_from([[BoardState.EMPTY, 1], [2, BoardState.EMPTY]])
	var sp: Array = r.refill(b4, TestHelper.ScriptedSource.new([7]))
	t.eq(sp.size(), 2, "refill riempie solo i vuoti")
