extends RefCounted


func run(t: TestHelper) -> void:
	# gravita' bloccata da un buco
	var b: BoardState = BoardLayout.from_rows(["#", "#", ".", "#", "#"])
	b.set_tile(Vector2i(0, 0), 1)
	b.set_tile(Vector2i(0, 4), 2)
	GravitySystem.new().apply(b)
	t.eq(b.get_tile(Vector2i(0, 1)), 1, "tessera si ferma sopra il buco")
	t.eq(b.get_tile(Vector2i(0, 0)), BoardState.EMPTY, "cima libera")
	t.eq(b.get_tile(Vector2i(0, 4)), 2, "segmento inferiore invariato")
	var sp: Array = RefillSystem.new().refill(b, TestHelper.ScriptedSource.new([3]))
	t.eq(sp.size(), 2, "refill in entrambi i segmenti")
	t.eq(b.get_tile(Vector2i(0, 3)), 3, "refill segmento inferiore")

	# match non attraversa celle inattive
	var m: BoardState = BoardLayout.from_rows(["##.##", "#####"])
	for x in 5:
		m.set_tile(Vector2i(x, 1), 9 if x != 2 else 8)
	m.set_tile(Vector2i(0, 0), 1)
	m.set_tile(Vector2i(1, 0), 1)
	m.set_tile(Vector2i(3, 0), 1)
	m.set_tile(Vector2i(4, 0), 1)
	t.check(not MatchDetector.new().has_any_match(m), "buco interrompe il match")

	# tutte le forme valide, con celle attive e griglia iniziale senza match
	var f := FileAccess.open("res://resources/levels/shapes.json", FileAccess.READ)
	var shapes: Dictionary = JSON.parse_string(f.get_as_text())
	for name in shapes:
		var sb: BoardState = BoardLayout.load_shape(name)
		t.check(sb != null, "forma caricata: " + name)
		RefillSystem.new().fill_initial(sb, StandardTileSource.new(7, 5))
		t.check(not MatchDetector.new().has_any_match(sb), "senza match: " + name)
