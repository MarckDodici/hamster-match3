extends RefCounted


func _scenario(kind: int, hp: int, cell: Vector2i, color: int, queue: Array, goals: Dictionary) -> GameEngine:
	var b: BoardState = TestHelper.board_from([
		[1, 2, 1, 2],
		[2, 1, 2, 1],
		[0, 0, 1, 0],
		[3, 2, 3, 2]])
	b.set_obstacle(cell, kind, hp, color)
	var e := GameEngine.new()
	e.setup(b, TestHelper.ScriptedSource.new(queue), 5, goals)
	return e


func run(t: TestHelper) -> void:
	var swap_a := Vector2i(2, 2)
	var swap_b := Vector2i(3, 2)
	var crate := Vector2i(2, 1)

	var e: GameEngine = _scenario(ObstacleType.CRATE, 2, crate, -1, [4, 5, 6], {"crate": 1})
	e.try_swap(swap_a, swap_b)
	t.eq(e.board.get_obstacle_hp(crate), 1, "cassa: un colpo per adiacenza")
	t.eq(e.state, GameEngine.State.PLAYING, "cassa non ancora distrutta")

	e = _scenario(ObstacleType.CRATE, 1, crate, -1, [4, 5, 6], {"crate": 1})
	e.try_swap(swap_a, swap_b)
	t.eq(e.board.get_obstacle(crate), ObstacleType.NONE, "cassa distrutta")
	t.eq(e.state, GameEngine.State.WON, "obiettivo cassa -> vittoria")

	e = _scenario(ObstacleType.COLOR_CRATE, 2, crate, 3, [4, 5, 6], {"color_crate": 1})
	e.try_swap(swap_a, swap_b)
	t.eq(e.board.get_obstacle_hp(crate), 2, "cassa colorata: colore diverso, nessun danno")

	e = _scenario(ObstacleType.COLOR_CRATE, 2, crate, 0, [4, 5, 6], {"color_crate": 1})
	e.try_swap(swap_a, swap_b)
	t.eq(e.board.get_obstacle_hp(crate), 1, "cassa colorata: stesso colore, danno")

	e = _scenario(ObstacleType.CAGE, 1, Vector2i(0, 2), -1, [4, 5], {"cage": 1})
	e.try_swap(swap_a, swap_b)
	t.eq(e.board.get_obstacle(Vector2i(0, 2)), ObstacleType.NONE, "gabbia rotta")
	t.eq(e.board.get_tile(Vector2i(0, 2)), 0, "la tessera liberata resta")
	t.eq(e.state, GameEngine.State.WON, "obiettivo gabbia -> vittoria")

	e = _scenario(ObstacleType.CAGE, 1, Vector2i(0, 0), -1, [4, 5], {"cage": 1})
	t.check(not e.is_valid_swap(Vector2i(0, 0), Vector2i(1, 0)), "tessera in gabbia non si sposta")

	e = _scenario(ObstacleType.CARPET, 1, Vector2i(1, 2), -1, [4, 5, 6], {"carpet": 1})
	e.try_swap(swap_a, swap_b)
	t.eq(e.board.get_obstacle(Vector2i(1, 2)), ObstacleType.NONE, "tappeto rimosso")
	t.eq(e.state, GameEngine.State.WON, "obiettivo tappeto -> vittoria")

	# gravita' e refill con cassa
	var b: BoardState = BoardLayout.from_rows(["#", "#", "#"])
	b.set_obstacle(Vector2i(0, 1), ObstacleType.CRATE, 1)
	b.set_tile(Vector2i(0, 0), 1)
	GravitySystem.new().apply(b)
	t.eq(b.get_tile(Vector2i(0, 0)), 1, "tessera non attraversa la cassa")
	var sp: Array = RefillSystem.new().refill(b, TestHelper.ScriptedSource.new([2]))
	t.eq(sp.size(), 1, "refill salta la cassa")
	t.eq(b.get_tile(Vector2i(0, 1)), BoardState.EMPTY, "cella cassa senza tessera")
