extends RefCounted


func run(t: TestHelper) -> void:
	var gen: LevelGenerator = LevelGenerator.from_files()
	var a: Dictionary = gen.generate(1234).to_dict()
	var b: Dictionary = gen.generate(1234).to_dict()
	t.check(a == b, "generazione deterministica")
	t.check(gen.generate(1235).seed != gen.generate(1234).seed, "seed diversi per livelli diversi")
	t.check(SeedStreams.player_seed(1, 5, 0) != SeedStreams.player_seed(1, 5, 1), "seed giocatore varia col tentativo")
	t.check(SeedStreams.level_seed(1, 5) == SeedStreams.level_seed(1, 5), "level seed stabile")

	var ids: Array = []
	for i in range(1, 301):
		ids.append(i)
	ids.append_array([999, 1000, 2000, 5000, 7500, 9999, 10000, 10001, 25000])
	var det := MatchDetector.new()
	var sm := ShuffleManager.new()
	for id in ids:
		var def: LevelDef = gen.generate(id)
		var board: BoardState = gen.build_board(def)
		var ok: bool = def.moves > 0 and def.colors >= 4 and def.colors <= 6 and not def.goals.is_empty()
		for c in def.goals:
			if typeof(c) == TYPE_INT and (c < 0 or c >= def.colors or def.goals[c] < 3):
				ok = false
		t.check(ok, "parametri validi livello %d" % id)
		t.check(not det.has_any_match(board) and sm.has_valid_move(board), "griglia valida livello %d" % id)
		var same: BoardState = gen.build_board(gen.generate(id))
		t.check(board.tiles == same.tiles, "griglia identica livello %d" % id)

	var dm := DifficultyManager.new(ConfigLoader.load_dict("res://resources/configuration/difficulty_curve.json"), ConfigLoader.load_dict("res://resources/configuration/level_gen.json"))
	t.check(dm.difficulty(10) < dm.difficulty(9), "livello di sollievo piu' facile")
	t.check(dm.difficulty(5000) > dm.difficulty(500), "difficolta' crescente")
	t.eq(dm.tier(10001), "advanced", "oltre 10000: ultima fascia")

	# ostacoli: assenti nei primi livelli, presenti piu' avanti, celle bloccate senza tessera
	var with_obstacles: int = 0
	for id in range(1, 400):
		var d2: LevelDef = gen.generate(id)
		if id < 15:
			t.check(d2.obstacles.is_empty(), "nessun ostacolo prima del livello 15 (id %d)" % id)
		if not d2.obstacles.is_empty():
			with_obstacles += 1
			var b2: BoardState = gen.build_board(d2)
			for o in d2.obstacles:
				var cc := Vector2i(o["cell"][0], o["cell"][1])
				if ObstacleType.is_blocking(ObstacleType.from_name(o["kind"])):
					t.eq(b2.get_tile(cc), BoardState.EMPTY, "cella bloccata senza tessera")
			for k in d2.goals:
				if typeof(k) == TYPE_STRING:
					var n: int = 0
					for o in d2.obstacles:
						if o["kind"] == k:
							n += 1
					for m in d2.mechanics:
						if str(m["id"]) == k or str(_mech_goal_key(m["id"])) == k:
							n += 1
					t.eq(d2.goals[k], n, "obiettivo ostacolo = ostacoli piazzati")
	t.check(with_obstacles > 20, "ostacoli presenti nei livelli")


func _mech_goal_key(id: String) -> String:
	var reg := MechanicDefinitionRegistry.new()
	return str(reg.get_definition(id).get("goal_key", id))
