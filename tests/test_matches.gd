extends RefCounted


func run(t: TestHelper) -> void:
	var d := MatchDetector.new()
	var b: BoardState = TestHelper.board_from([[1, 1, 1, 2], [2, 3, 2, 3], [3, 2, 3, 2]])
	var m: Array = d.find_matches(b)
	t.eq(m.size(), 1, "un match orizzontale")
	t.eq(m[0]["cells"].size(), 3, "lunghezza 3")
	t.check(m[0]["horizontal"], "orizzontale")

	var v: BoardState = TestHelper.board_from([[1, 2], [1, 3], [1, 2], [1, 3]])
	var mv: Array = d.find_matches(v)
	t.eq(mv.size(), 1, "match verticale")
	t.eq(mv[0]["cells"].size(), 4, "lunghezza 4")

	var none: BoardState = TestHelper.board_from([[1, 2, 1], [2, 1, 2], [1, 2, 1]])
	t.check(d.find_matches(none).is_empty(), "nessun match")

	var l: BoardState = TestHelper.board_from([[1, 2, 3], [1, 3, 2], [1, 1, 1]])
	t.eq(d.matched_cells(d.find_matches(l)).size(), 5, "forma L: 5 celle uniche")

	var e := BoardState.new(3, 1)
	t.check(d.find_matches(e).is_empty(), "celle vuote non combinano")
