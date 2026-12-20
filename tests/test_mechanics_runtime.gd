extends RefCounted

func run(t: TestHelper) -> void:
	var registry := MechanicDefinitionRegistry.new()
	t.check(registry.definitions.size() >= 75, "catalogo meccaniche Homescapes caricato")
	t.check(registry.has("chains") and registry.has("oil") and registry.has("plasma_globe") and registry.has("donut_maker"), "catalogo include famiglie principali")
	t.check(registry.validate("explosive_barrel").is_empty(), "definizione esplosive barrel valida")

	var board := BoardState.new(5, 5)
	var chain_id: int = ObstacleType.from_name("chains")
	t.check(chain_id != ObstacleType.NONE, "ID dinamico catene registrato")
	t.check(board.add_mechanic(Vector2i(2, 2), "chains", 1, {"variant": "tile_lock", "match_tile_clears": true}), "meccanica aggiunta alla board")
	t.check(board.is_locked(Vector2i(2, 2)), "catena blocca lo scambio ma non elimina la tessera")
	var clone: BoardState = board.clone()
	t.eq(clone.get_mechanics(Vector2i(2, 2)).size(), 1, "clone conserva istanze meccaniche")

	var runtime := MechanicRuntime.new(registry)
	var matched := {Vector2i(2, 2): true}
	var events: Array = runtime.on_match(board, matched, matched, [], {})
	t.check(board.get_mechanics(Vector2i(2, 2)).is_empty(), "match diretto rimuove catena")
	t.check(not events.is_empty(), "interazione meccanica emette eventi")

	var barrel_board := BoardState.new(4, 4)
	barrel_board.add_mechanic(Vector2i(1, 1), "explosive_barrel", 5)
	var barrel_runtime := MechanicRuntime.new(registry)
	for i in 4:
		barrel_runtime.interact(barrel_board, Vector2i(1, 1), "match_adjacent")
	t.eq(barrel_board.get_obstacle_hp(Vector2i(1, 1)), 1, "barile accumula cinque colpi indipendenti")
	barrel_runtime.interact(barrel_board, Vector2i(1, 1), "powerup_hit")
	t.check(barrel_board.get_mechanics(Vector2i(1, 1)).is_empty(), "barile distrutto al quinto intervento")

	var plasma_board := BoardState.new(4, 4)
	plasma_board.add_mechanic(Vector2i(1, 1), "plasma_globe", 1)
	var plasma_runtime := MechanicRuntime.new(registry)
	for i in 2:
		plasma_runtime.interact(plasma_board, Vector2i(1, 1), "match_adjacent")
	t.check(not plasma_board.get_mechanics(Vector2i(1, 1)).is_empty(), "plasma globe conserva la carica prima del terzo intervento")
	plasma_runtime.interact(plasma_board, Vector2i(1, 1), "match_adjacent")
	t.check(plasma_board.get_mechanics(Vector2i(1, 1)).is_empty(), "plasma globe completa la carica al terzo intervento")

	var gramophone_board := BoardState.new(3, 3)
	gramophone_board.color_count = 4
	gramophone_board.set_tile(Vector2i(1, 1), 0)
	gramophone_board.add_mechanic(Vector2i(0, 0), "gramophone", 1)
	var gramophone_runtime := MechanicRuntime.new(registry)
	for i in 3:
		gramophone_runtime.interact(gramophone_board, Vector2i(0, 0), "match_adjacent")
	var note_events: Array = gramophone_runtime.end_turn(gramophone_board, true)
	t.check(gramophone_board.has_note(Vector2i(1, 1)) and gramophone_board.get_tile(Vector2i(1, 1)) == 1, "grammofono attiva le note e cambia colore a fine turno")
	t.check(_has_event(note_events, "notes_cycle"), "grammofono emette evento di ciclo note")

	var pool_board := BoardState.new(4, 4)
	pool_board.add_mechanic(Vector2i(1, 1), "pool_table", 1)
	var pool_runtime := MechanicRuntime.new(registry)
	var pool_events: Array = pool_runtime.interact(pool_board, Vector2i(1, 1), "powerup_hit")
	var pool_balls: int = 0
	for y in pool_board.rows:
		for x in pool_board.cols:
			for instance in pool_board.get_mechanics(Vector2i(x, y)):
				if str(instance.get("id", "")) == "pool_ball":
					pool_balls += 1
	t.eq(pool_balls, 3, "pool table rilascia tre palle colorate con un potenziamento")
	var pool_goal_adds: int = 0
	for pool_event in pool_events:
		if str(pool_event.get("type", "")) == "mechanic_goal_add":
			pool_goal_adds += 1
	t.eq(pool_goal_adds, 3, "palle da biliardo aggiungono tre obiettivi")

	var capsule_board := BoardState.new(4, 4)
	capsule_board.add_mechanic(Vector2i(1, 1), "capsule", 1)
	var capsule_runtime := MechanicRuntime.new(registry)
	capsule_runtime.interact(capsule_board, Vector2i(1, 1), "match_adjacent")
	var capsule_specials: int = 0
	for y in capsule_board.rows:
		for x in capsule_board.cols:
			if capsule_board.get_special(Vector2i(x, y)) != SpecialType.NONE:
				capsule_specials += 1
	t.eq(capsule_specials, 2, "capsula rivela due potenziamenti distinti")

	var toaster_board := BoardState.new(4, 4)
	toaster_board.add_mechanic(Vector2i(1, 1), "toaster", 1)
	var toaster_runtime := MechanicRuntime.new(registry)
	var toaster_events: Array = toaster_runtime.interact(toaster_board, Vector2i(1, 1), "match_adjacent")
	var toast_count: int = 0
	for y in toaster_board.rows:
		for x in toaster_board.cols:
			for instance in toaster_board.get_mechanics(Vector2i(x, y)):
				if str(instance.get("id", "")) == "toast":
					toast_count += 1
	t.eq(toast_count, 1, "tostapane genera un toast-obiettivo")
	t.check(_has_event(toaster_events, "mechanic_goal_add"), "toast aggiunge un obiettivo dinamico")

	var yarn_board := BoardState.new(4, 3)
	yarn_board.add_mechanic(Vector2i(0, 1), "ball_of_yarn", 1, {"target": [2, 1]})
	var yarn_runtime := MechanicRuntime.new(registry)
	yarn_runtime.interact(yarn_board, Vector2i(0, 1), "match_adjacent")
	var yarn_events: Array = yarn_runtime.interact(yarn_board, Vector2i(1, 1), "match_adjacent")
	t.check(yarn_board.get_mechanics(Vector2i(2, 1)).is_empty() and _has_event(yarn_events, "mechanic_goal"), "gomitolo raggiunge il cestino e completa l'obiettivo")

	var parrot_board := BoardState.new(3, 3)
	parrot_board.goal_exits = [[1, 0]]
	parrot_board.add_mechanic(Vector2i(1, 2), "parrot", 1)
	var parrot_runtime := MechanicRuntime.new(registry)
	parrot_runtime.end_turn(parrot_board, false)
	var parrot_events: Array = parrot_runtime.end_turn(parrot_board, false)
	t.check(parrot_board.get_mechanics(Vector2i(1, 0)).is_empty() and _has_event(parrot_events, "mechanic_goal"), "pappagallo sale e viene raccolto all'uscita")

	var color_board := BoardState.new(3, 3)
	color_board.add_mechanic(Vector2i(1, 1), "lava_lamp", 1, {"color": 2})
	var color_runtime := MechanicRuntime.new(registry)
	color_runtime.interact(color_board, Vector2i(1, 1), "match_color", {"match_color": 1})
	t.check(not color_board.get_mechanics(Vector2i(1, 1)).is_empty(), "elemento colorato ignora match del colore errato")
	color_runtime.interact(color_board, Vector2i(1, 1), "match_color", {"match_color": 2})
	t.check(color_board.get_mechanics(Vector2i(1, 1)).is_empty(), "elemento colorato accetta il match del colore corretto")

	var color_lock_board := BoardState.new(2, 2)
	color_lock_board.add_mechanic(Vector2i(0, 0), "color_lock", 1, {"blocks_refill": true})
	RefillSystem.new().refill(color_lock_board, StandardTileSource.new(9, 4))
	t.check(color_lock_board.get_tile(Vector2i(0, 0)) == BoardState.EMPTY, "color lock impedisce il refill della cella coperta")

	var web_board := BoardState.new(3, 3)
	web_board.add_mechanic(Vector2i(1, 1), "cobwebs", 1, {"match_tile_clears": true})
	web_board.set_tile(Vector2i(1, 0), 2)
	GravitySystem.new().apply(web_board)
	t.check(web_board.get_tile(Vector2i(1, 2)) == 2, "ragnatela non blocca la caduta delle tessere")

	var feather_board := BoardState.new(3, 3)
	feather_board.add_mechanic(Vector2i(1, 0), "feather", 1)
	GravitySystem.new().apply(feather_board)
	t.check(feather_board.get_mechanics(Vector2i(1, 2)).size() == 1, "piuma si sposta sulle celle libere seguendo la gravita'")

	var propagation_board := BoardState.new(5, 5)
	for y in propagation_board.rows:
		for x in propagation_board.cols:
			propagation_board.set_tile(Vector2i(x, y), 1)
	propagation_board.add_mechanic(Vector2i(2, 2), "suds", 1, {"match_tile_clears": true})
	var propagation_events: Array = MechanicRuntime.new(registry).end_turn(propagation_board, true)
	t.check(_has_event(propagation_events, "mechanic_goal_add"), "la propagazione aggiunge dinamicamente gli obiettivi")

	var spread_a := BoardState.new(5, 5)
	var spread_b := BoardState.new(5, 5)
	for c in [Vector2i(2, 2), Vector2i(2, 1), Vector2i(2, 3), Vector2i(1, 2), Vector2i(3, 2)]:
		spread_a.set_tile(c, 1)
		spread_b.set_tile(c, 1)
	spread_a.add_mechanic(Vector2i(2, 2), "suds", 1)
	spread_b.add_mechanic(Vector2i(2, 2), "suds", 1)
	var spread_system := PropagationSystem.new()
	var a: Array = spread_system.spread(spread_a, registry, 7)
	var b: Array = spread_system.spread(spread_b, registry, 7)
	t.check(a == b, "propagazione deterministica a parita' di stato e turno")
	t.check(not a.is_empty(), "schiuma si propaga su una cella valida")

	var globe_board := BoardState.new(3, 3)
	for y in globe_board.rows:
		for x in globe_board.cols:
			globe_board.set_tile(Vector2i(x, y), 2)
	globe_board.add_mechanic(Vector2i(1, 1), "plasma_globe", 1, {"charge": 2})
	var globe_engine := GameEngine.new()
	globe_engine.setup(globe_board, StandardTileSource.new(202, 4), 10, {"plasma_globe": 1, 2: 9})
	var globe_events: Array = []
	globe_engine._apply_clear(globe_events, {Vector2i(1, 0): true}, [], 0, [], {Vector2i(1, 0): true}, 1)
	t.check(globe_engine.goals.get(2, -1) == 0 and globe_engine.goals.get("plasma_globe", -1) == 0, "plasma globe elimina un colore e aggiorna entrambi gli obiettivi")
	t.check(_has_event(globe_events, "global_color_clear"), "plasma globe emette evento di eliminazione globale")

	var integration_board := BoardState.new(5, 5)
	integration_board.add_mechanic(Vector2i(2, 2), "chains", 1, {"match_tile_clears": true})
	var integration_engine := GameEngine.new()
	integration_engine.setup(integration_board, StandardTileSource.new(101, 4), 10, {"chains": 1})
	var integration_events: Array = []
	integration_engine._apply_clear(integration_events, {Vector2i(2, 2): true}, [], 0, [], {Vector2i(2, 2): true}, 1)
	t.check(integration_board.get_mechanics(Vector2i(2, 2)).is_empty(), "GameEngine integra interazioni meccaniche e rimozione")
	t.eq(int(integration_engine.goals.get("chains", -1)), 0, "ObjectiveManager aggiorna obiettivo meccanica")

	var donut_board := BoardState.new(5, 1)
	donut_board.gravity_direction = Vector2i.RIGHT
	donut_board.goal_exits = [[4, 0]]
	donut_board.add_mechanic(Vector2i(0, 0), "donuts", 1)
	var donut_gravity := GravitySystem.new()
	donut_gravity.apply(donut_board)
	t.check(donut_board.get_mechanics(Vector2i(4, 0)).is_empty() and donut_gravity.last_collected.size() == 1, "ciambella segue la gravita' e viene raccolta all'uscita")

	var objectives := ObjectiveManager.new()
	objectives.setup({"apple": 3})
	objectives.advance("apple", 2)
	t.eq(objectives.remaining["apple"], 1, "objective manager aggiorna progressi")
	objectives.advance("apple", 5)
	t.check(objectives.is_complete(), "objective manager completa obiettivo senza valori negativi")

	var mechanic_level := LevelDef.new()
	mechanic_level.id = 2000
	mechanic_level.shape_rows = ["######", "######", "######", "######", "######", "######"]
	mechanic_level.colors = 4
	mechanic_level.moves = 20
	mechanic_level.goals = {"chains": 1}
	mechanic_level.mechanics = [{"cell": [2, 2], "id": "chains", "hp": 1, "state": {"match_tile_clears": true}}]
	var validation_cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/simulation.json").get("validation", {})
	var mechanic_validator := LevelValidator.new(validation_cfg, ObstacleRegistry.from_files())
	t.check(mechanic_validator.validate_structure(mechanic_level).is_empty(), "validator accetta una meccanica supportata e sbloccata")
	var pending_level: LevelDef = mechanic_level.duplicate_def()
	pending_level.mechanics = [{"cell": [2, 2], "id": "parrot", "hp": 1, "state": {}}]
	pending_level.goals = {"parrot": 1}
	t.check(mechanic_validator.validate_structure(pending_level).has("missing_goal_exit_for_mobile_objective"), "validator richiede un'uscita per gli obiettivi mobili")
	var mechanic_metrics: Dictionary = LevelGenerator.from_files().difficulty_analyzer().analyze(mechanic_level)
	t.check(mechanic_metrics["obstacle_metrics"]["counts"].has("chains"), "analisi difficolta' considera le meccaniche nuove")

	var def := LevelDef.new()
	def.id = 7
	def.shape_rows = ["#####", "#####", "#####", "#####", "#####"]
	def.mechanics = [{"cell": [2, 2], "id": "chains", "hp": 1, "state": {"variant": "test"}}]
	var restored := LevelDef.from_dict(def.to_dict())
	t.check(restored.to_dict() == def.to_dict(), "serializzazione LevelDef conserva meccaniche")


func _has_event(events: Array, event_type: String) -> bool:
	for event in events:
		if typeof(event) == TYPE_DICTIONARY and str(event.get("type", "")) == event_type:
			return true
	return false
