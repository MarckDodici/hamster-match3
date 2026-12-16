extends RefCounted
## Tap su un power-up: attivazione singola, consumo mosse, rifiuto dei tap non validi.


func _board() -> BoardState:
	return TestHelper.board_from([
		[1, 2, 1, 2],
		[2, 1, 2, 1],
		[1, 2, 1, 2],
		[2, 1, 2, 1]])


func run(t: TestHelper) -> void:
	var b: BoardState = _board()
	b.set_special(Vector2i(1, 1), SpecialType.ROCKET_H)
	var e := GameEngine.new()
	e.setup(b, TestHelper.ScriptedSource.new([3, 4, 3, 4, 3, 4, 3, 4]), 5, {9: 1})
	t.check(e.can_activate(Vector2i(1, 1)), "tap: il razzo e' attivabile")
	t.check(not e.can_activate(Vector2i(0, 0)), "tap: una tessera normale non e' attivabile")
	t.check(not e.can_activate(Vector2i(9, 9)), "tap: cella fuori griglia non attivabile")

	# tap su una tessera normale: nessun evento, nessuna mossa consumata
	var none: Array = e.try_activate(Vector2i(0, 0))
	t.eq(none.size(), 0, "tap normale: nessun evento")
	t.eq(e.moves_left, 5, "tap normale: mosse invariate")

	# tap sul razzo orizzontale: elimina la riga, consuma 1 mossa, registra l'azione
	var ev: Array = e.try_activate(Vector2i(1, 1))
	t.eq(e.moves_left, 4, "tap razzo: una mossa consumata")
	t.eq(e.action_log.size(), 1, "tap razzo: azione registrata")
	t.eq(e.action_log[0]["type"], "tap", "tap razzo: tipo azione")
	var activated: bool = false
	var first_clear: int = -1
	for x in ev:
		if x["type"] == "activate" and x["special"] == SpecialType.ROCKET_H:
			activated = true
		if x["type"] == "clear" and first_clear < 0:
			first_clear = x["cells"].size()
	t.check(activated, "tap razzo: evento activate")
	t.eq(first_clear, 4, "tap razzo: riga intera eliminata")

	# dopo la fine della partita il tap non e' piu' possibile
	var b2: BoardState = _board()
	b2.set_special(Vector2i(1, 1), SpecialType.ROCKET_V)
	var e2 := GameEngine.new()
	e2.setup(b2, TestHelper.ScriptedSource.new([3, 4, 3, 4, 3, 4, 3, 4]), 1, {9: 1})
	e2.try_activate(Vector2i(1, 1))
	t.eq(e2.state, GameEngine.State.LOST, "tap razzo: ultima mossa -> sconfitta")
	t.check(not e2.can_activate(Vector2i(0, 1)), "tap: nessuna attivazione a partita finita")
