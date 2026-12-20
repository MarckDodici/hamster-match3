extends RefCounted


func _pattern(cols: int, rows: int) -> BoardState:
	var b := BoardState.new(cols, rows)
	for y in rows:
		for x in cols:
			b.set_tile(Vector2i(x, y), (x + 2 * y) % 5)
	return b


func _classify(rows_data: Array) -> int:
	var g: Array = MatchDetector.new().find_groups(TestHelper.board_from(rows_data))
	return PowerUpManager.new().classify(g[0])


func run(t: TestHelper) -> void:
	var pm := PowerUpManager.new()
	t.eq(_classify([[1, 1, 2], [1, 1, 3], [2, 3, 2]]), SpecialType.FLYING, "2x2 -> volante")
	t.eq(_classify([[1, 1, 1, 1], [2, 3, 2, 3], [3, 2, 3, 2]]), SpecialType.ROCKET_H, "4 orizzontale -> razzo H")
	t.eq(_classify([[1, 2], [1, 3], [1, 2], [1, 3]]), SpecialType.ROCKET_V, "4 verticale -> razzo V")
	t.eq(_classify([[1, 1, 1, 1, 1], [2, 3, 2, 3, 2]]), SpecialType.COLOR_BOMB, "5 -> criceto speciale")
	t.eq(_classify([[1, 1, 1], [2, 1, 3], [3, 1, 2]]), SpecialType.BOMB, "T -> bomba")
	t.eq(_classify([[1, 2, 3], [1, 3, 2], [1, 1, 1]]), SpecialType.BOMB, "L -> bomba")
	t.eq(_classify([[1, 1, 1], [2, 3, 2], [3, 2, 3]]), SpecialType.NONE, "3 semplice -> nessuno")

	var five: BoardState = TestHelper.board_from([[1, 1, 1, 1, 1], [2, 3, 2, 3, 2]])
	var g5: Dictionary = MatchDetector.new().find_groups(five)[0]
	var plan: Dictionary = pm.spawn_plan(five, g5, [Vector2i(3, 0)], true)
	t.eq(plan["special"], SpecialType.GOLDEN, "dorato se attivo")
	t.eq(plan["cell"], Vector2i(3, 0), "spawn sulla cella dello scambio")
	t.eq(plan["color"], BoardState.ANY, "speciale senza colore")

	# effetti
	var b: BoardState = _pattern(5, 5)
	t.eq(pm.effect_cells(b, Vector2i(2, 2), SpecialType.ROCKET_H, {}).size(), 5, "razzo H = riga")
	t.eq(pm.effect_cells(b, Vector2i(2, 2), SpecialType.ROCKET_V, {}).size(), 5, "razzo V = colonna")
	t.eq(pm.effect_cells(b, Vector2i(0, 0), SpecialType.BOMB, {}).size(), 4, "bomba all'angolo (3x3 ridotto)")
	t.eq(pm.effect_cells(b, Vector2i(2, 2), SpecialType.BOMB, {}).size(), 9, "bomba al centro 3x3")
	t.eq(pm.effect_cells(b, Vector2i(2, 2), SpecialType.FLYING, {}).size(), 6, "volante: croce + bersaglio")

	# catena: razzo H colpisce una bomba
	b.set_special(Vector2i(0, 0), SpecialType.ROCKET_H)
	b.set_special(Vector2i(4, 0), SpecialType.BOMB)
	var ch: Dictionary = pm.expand_chain(b, pm.effect_cells(b, Vector2i(0, 0), SpecialType.ROCKET_H, {}), {}, {Vector2i(0, 0): true})
	t.check(ch["cells"].has(Vector2i(3, 1)), "catena: bomba attivata dal razzo")

	# scambi speciali
	var d := MatchDetector.new()
	var c: BoardState = _pattern(5, 5)
	c.set_special(Vector2i(0, 0), SpecialType.COLOR_BOMB)
	t.check(SwapRules.is_valid(c, Vector2i(0, 0), Vector2i(1, 0), d), "criceto speciale: scambio sempre valido")
	var eff: Dictionary = pm.swap_effect(c, Vector2i(0, 0), Vector2i(1, 0), {})
	t.eq(eff["cells"].size(), 6, "elimina colore dell'altra tessera + se stesso")
	var r: BoardState = _pattern(5, 5)
	r.set_special(Vector2i(2, 2), SpecialType.ROCKET_H)
	r.set_special(Vector2i(2, 1), SpecialType.ROCKET_V)
	t.eq(pm.swap_effect(r, Vector2i(2, 2), Vector2i(2, 1), {})["cells"].size(), 9, "razzo+razzo = croce")
	var gg: BoardState = _pattern(5, 5)
	gg.set_special(Vector2i(0, 0), SpecialType.GOLDEN)
	gg.set_special(Vector2i(1, 0), SpecialType.GOLDEN)
	var ge: Dictionary = pm.swap_effect(gg, Vector2i(0, 0), Vector2i(1, 0), {})
	t.eq(ge["stages"], 2, "dorato+dorato: due esplosioni")
	t.eq(ge["cells"].size(), 25, "dorato+dorato: tutta la griglia")
	t.check(not SwapRules.is_valid(_pattern(5, 5), Vector2i(0, 0), Vector2i(1, 1), d), "diagonale non valida")
