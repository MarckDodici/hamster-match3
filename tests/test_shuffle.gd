extends RefCounted


func run(t: TestHelper) -> void:
	var sm := ShuffleManager.new()
	# quadrato latino 3x3: nessuna mossa valida
	var dead: BoardState = TestHelper.board_from([[0, 1, 2], [1, 2, 0], [2, 0, 1]])
	t.check(not sm.has_valid_move(dead), "nessuna mossa valida")
	var before: Array = Array(dead.tiles)
	before.sort()
	var r: Dictionary = sm.ensure_playable(dead, 5)
	t.check(r["needed"] and r["ok"], "shuffle riuscito")
	t.check(sm.has_valid_move(dead), "dopo shuffle esiste una mossa")
	t.check(not MatchDetector.new().has_any_match(dead), "dopo shuffle nessun match")
	var after: Array = Array(dead.tiles)
	after.sort()
	t.check(before == after, "tessere conservate")

	# determinismo
	var d1: BoardState = TestHelper.board_from([[0, 1, 2], [1, 2, 0], [2, 0, 1]])
	var d2: BoardState = TestHelper.board_from([[0, 1, 2], [1, 2, 0], [2, 0, 1]])
	sm.ensure_playable(d1, 5)
	sm.ensure_playable(d2, 5)
	t.check(d1.tiles == d2.tiles, "shuffle deterministico")

	# griglia gia' giocabile: nessuno shuffle
	var ok: BoardState = TestHelper.board_from([[1, 2, 1, 2], [2, 1, 2, 1], [0, 0, 1, 0], [3, 2, 3, 2]])
	t.check(not sm.ensure_playable(ok, 1)["needed"], "nessuno shuffle se giocabile")

	# impossibile (colori insufficienti): griglia ripristinata
	var imp: BoardState = TestHelper.board_from([[0, 1], [1, 0]])
	var snap: PackedInt32Array = imp.tiles.duplicate()
	var ri: Dictionary = sm.ensure_playable(imp, 1)
	t.check(not ri["ok"] and imp.tiles == snap, "impossibile: ok=false, griglia ripristinata")

	# forma irregolare: maschera rispettata
	var ir: BoardState = BoardLayout.load_shape("shape_T")
	RefillSystem.new().fill_initial(ir, StandardTileSource.new(3, 4))
	sm.ensure_playable(ir, 2)
	var mask_ok: bool = true
	for y in ir.rows:
		for x in ir.cols:
			var c := Vector2i(x, y)
			if not ir.is_active(c) and ir.get_tile(c) != BoardState.EMPTY:
				mask_ok = false
	t.check(mask_ok, "shuffle rispetta la maschera")
