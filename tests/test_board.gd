extends RefCounted


func run(t: TestHelper) -> void:
	var b := BoardState.new(3, 3)
	b.set_tile(Vector2i(0, 0), 1)
	b.set_tile(Vector2i(1, 0), 2)
	b.swap_tiles(Vector2i(0, 0), Vector2i(1, 0))
	t.eq(b.get_tile(Vector2i(0, 0)), 2, "swap a")
	t.eq(b.get_tile(Vector2i(1, 0)), 1, "swap b")
	var c: BoardState = b.clone()
	c.set_tile(Vector2i(0, 0), 9)
	t.eq(b.get_tile(Vector2i(0, 0)), 2, "clone indipendente")
	b.set_active(Vector2i(2, 2), false)
	t.check(not b.is_active(Vector2i(2, 2)), "cella disattivata")
	t.eq(b.get_tile(Vector2i(2, 2)), BoardState.EMPTY, "cella inattiva vuota")
	t.check(not b.is_active(Vector2i(5, 5)), "fuori griglia")
