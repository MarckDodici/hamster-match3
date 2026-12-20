extends RefCounted

func run(t: TestHelper) -> void:
	var registry := ObstacleRegistry.from_files()
	t.check(registry.has_obstacle("crate") and registry.has_obstacle("carpet"), "registry ostacoli caricato")
	t.check(registry.available_at(14).is_empty(), "ostacoli non introdotti prima del livello 15")
	t.check(registry.available_at(150).has("color_crate"), "registro rispetta sblocco color crate")

	var shape_gen := ShapeGenerator.new()
	var shape_a: Dictionary = shape_gen.generate("shape_U", 98765, 6, 10, 6, 10)
	var shape_b: Dictionary = shape_gen.generate("shape_U", 98765, 6, 10, 6, 10)
	t.check(shape_a == shape_b, "geometria procedurale deterministica")
	t.check(int(shape_a["cols"]) >= 6 and int(shape_a["cols"]) <= 10, "larghezza geometria entro limiti")
	t.check(int(shape_a["row_count"]) >= 6 and int(shape_a["row_count"]) <= 10, "altezza geometria entro limiti")

	var rows: Array = ["########", "########", "########", "########", "########", "########", "########", "########"]
	var plan: Dictionary = RegionGenerator.new().create_unlock_plan(rows, 900, 12345, 12)
	t.check(not plan["area_unlocks"].is_empty(), "region generator crea area bloccata")
	var board: BoardState = BoardLayout.from_rows(rows)
	var area: Dictionary = plan["area_unlocks"][0]
	for cell in area["cells"]:
		board.set_region_unlocked(Vector2i(int(cell[0]), int(cell[1])), false)
	var first: Array = area["cells"][0]
	t.check(not board.is_active(Vector2i(int(first[0]), int(first[1]))), "celle future non accessibili inizialmente")
	var engine := GameEngine.new()
	engine.setup(board, StandardTileSource.new(77, 4), 20, {"crate": 1}, 5, false, [area])
	engine.goals["crate"] = 0
	var events: Array = []
	engine._check_area_unlocks(events)
	t.check(board.is_active(Vector2i(int(first[0]), int(first[1]))), "sblocco area aggiorna board state")
	t.check(not events.is_empty() and events[0]["type"] == "area_unlock", "evento area_unlock emesso")

	var gen := LevelGenerator.from_files()
	var same_a: Dictionary = gen.generate(1200).to_dict()
	var same_b: Dictionary = gen.generate(1200).to_dict()
	t.check(same_a == same_b, "nuovo generatore conserva determinismo")
	var candidate: LevelDef = gen.generate_candidate(1200, 1)
	t.check(candidate.id == 1200 and candidate.seed != gen.generate(1200).seed, "candidati alternativi mantengono ID e variano seed")
	var def: LevelDef = gen.generate(1500)
	t.check(["normal", "hard", "very_hard", "super_hard"].has(def.difficulty_class), "classe difficolta valida")

	var layered_def := LevelDef.new()
	layered_def.id = 200
	layered_def.shape_rows = ["######", "######", "######", "######", "######", "######"]
	layered_def.colors = 4
	layered_def.moves = 20
	layered_def.goals = {0: 3, "crate": 1, "carpet": 1}
	layered_def.obstacles = [
		{"cell": [1, 1], "kind": "crate", "hp": 1, "color": -1},
		{"cell": [1, 1], "kind": "carpet", "hp": 1, "color": -1}
	]
	var layered_issues: Array = LevelValidator.new(ConfigLoader.load_dict("res://resources/configuration/simulation.json").get("validation", {}), registry).validate_structure(layered_def)
	t.check(layered_issues.is_empty(), "validator accetta tappeto sotto ostacolo compatibile")
	var layered_board: BoardState = BoardLayout.from_rows(layered_def.shape_rows)
	BoardLayout.apply_obstacles(layered_board, layered_def.obstacles)
	t.eq(layered_board.get_main_obstacle(Vector2i(1, 1)), ObstacleType.CRATE, "strato principale mantenuto")
	t.eq(layered_board.get_underlay(Vector2i(1, 1)), ObstacleType.CARPET, "strato tappeto indipendente")
	t.eq(layered_board.clone().get_underlay(Vector2i(1, 1)), ObstacleType.CARPET, "clone conserva gli strati")

	var sim_cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/simulation.json")
	var validator := LevelValidator.new(sim_cfg.get("validation", {}), registry)
	var optimizer := LevelOptimizer.new(gen, validator, null, 3)
	var optimized: Dictionary = optimizer.generate_validated(1300, false)
	t.check(bool(optimized["validated"]) and optimized["level"].id == 1300, "ottimizzatore seleziona candidato strutturalmente valido")

	# Aree concatenabili: il secondo gate compare solo dopo lo sblocco della prima area.
	var chain_plan: Dictionary = RegionGenerator.new().create_unlock_plan(rows, 1200, 24680, 12)
	t.check(chain_plan["area_unlocks"].size() >= 2, "region generator crea catena di aree quando la forma lo consente")
	if chain_plan["area_unlocks"].size() >= 2:
		var chain_board: BoardState = BoardLayout.from_rows(rows)
		for cell in chain_plan["locked_cells"]:
			chain_board.set_region_unlocked(Vector2i(int(cell[0]), int(cell[1])), false)
		var chain_engine := GameEngine.new()
		chain_engine.setup(chain_board, StandardTileSource.new(88, 4), 20, {"crate": 1}, 6, false, chain_plan["area_unlocks"])
		chain_engine.goals["crate"] = 0
		chain_engine._check_area_unlocks([])
		var second_gate_data: Array = chain_plan["area_unlocks"][0]["spawn_obstacles"][0]["cell"]
		var second_gate := Vector2i(int(second_gate_data[0]), int(second_gate_data[1]))
		t.check(chain_board.is_active(second_gate) and chain_board.get_obstacle(second_gate) == ObstacleType.CRATE, "secondo gate generato all'apertura della prima area")
		t.eq(int(chain_engine.goals.get("crate", 0)), 1, "obiettivo del gate successivo aggiunto al momento dello spawn")
		chain_engine._cleared_obstacle_cells[second_gate] = true
		chain_engine._check_area_unlocks([])
		var final_cell: Array = chain_plan["area_unlocks"][1]["cells"][0]
		t.check(chain_board.is_active(Vector2i(int(final_cell[0]), int(final_cell[1]))), "seconda area sbloccata dal gate specifico")

	# Gravita' orizzontale e portale bidirezionale.
	var portal_board := BoardState.new(5, 3)
	portal_board.gravity_direction = Vector2i.RIGHT
	portal_board.portal_links = [
		{"from": [2, 1], "to": [4, 1]},
		{"from": [4, 1], "to": [2, 1]}
	]
	portal_board.set_tile(Vector2i(0, 1), 2)
	var portal_falls: Array = GravitySystem.new().apply(portal_board)
	t.check(portal_board.get_tile(Vector2i(4, 1)) == 2, "gravita' orizzontale trasferisce la tessera attraverso il portale")
	t.check(not portal_falls.is_empty(), "movimento attraverso portale produce eventi di caduta")
	var gravity_block_id: int = ObstacleType.register_custom_type("test_gravity_block", false, false, true)
	var gravity_board := BoardState.new(4, 1)
	gravity_board.gravity_direction = Vector2i.RIGHT
	gravity_board.add_obstacle_layer(Vector2i(2, 0), gravity_block_id, 1)
	gravity_board.set_tile(Vector2i(0, 0), 1)
	GravitySystem.new().apply(gravity_board)
	t.check(gravity_board.get_tile(Vector2i(1, 0)) == 1, "ostacolo personalizzato puo' bloccare la gravita' senza bloccare gli scambi")

	# Stack runtime oltre i due strati storici.
	var stack_board := BoardState.new(3, 3)
	stack_board.add_obstacle_layer(Vector2i(1, 1), ObstacleType.CRATE, 2)
	stack_board.add_obstacle_layer(Vector2i(1, 1), ObstacleType.CAGE, 1)
	t.eq(stack_board.get_obstacle_layers(Vector2i(1, 1)).size(), 2, "board conserva stack multipli di ostacoli")
	stack_board.clear_obstacle(Vector2i(1, 1))
	t.eq(stack_board.get_obstacle(Vector2i(1, 1)), ObstacleType.CRATE, "rimozione strato superiore conserva quello sottostante")

	# Handler estensibile per un nuovo ostacolo senza modificare GameEngine.
	var custom_id: int = ObstacleType.register_custom_type("test_shell", false)
	var custom_board := BoardState.new(3, 3)
	custom_board.add_obstacle_layer(Vector2i(1, 1), custom_id, 2)
	var custom_engine := GameEngine.new()
	custom_engine.setup(custom_board, StandardTileSource.new(99, 4), 10, {"test_shell": 1})
	custom_engine.register_obstacle_handler("test_shell", func(b: BoardState, cell: Vector2i, hits: int, context: Dictionary) -> Dictionary:
		var remaining: int = b.get_obstacle_hp(cell) - hits
		if remaining <= 0:
			b.clear_obstacle(cell)
		return {"handled": true, "destroyed": remaining <= 0, "remaining_hp": maxi(0, remaining), "goal_key": "test_shell"}
	)
	var custom_events: Array = []
	custom_engine._damage(custom_events, Vector2i(1, 1), 2)
	t.check(custom_board.get_obstacle(Vector2i(1, 1)) == ObstacleType.NONE and custom_engine.goals["test_shell"] == 0, "handler personalizzato applica danno e aggiorna goal")

	var round_trip: LevelDef = LevelDef.from_dict(def.to_dict())
	t.check(round_trip.to_dict() == def.to_dict(), "serializzazione LevelDef conserva il livello")
