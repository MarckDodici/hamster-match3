extends RefCounted


func _struggling() -> PerformanceStats:
	var s := PerformanceStats.new()
	s.attempts_total = 20
	s.wins_total = 4
	s.recent = [0, 0, 0, 0, 0]
	s.consecutive_losses = 5
	s.avg_attempts_per_level = 4.0
	s.recent_goal_completion = 0.3
	s.recent_moves_left_ratio = 0.0
	s.booster_use_rate = 0.6
	return s


func _strong() -> PerformanceStats:
	var s := PerformanceStats.new()
	s.attempts_total = 100
	s.wins_total = 90
	s.recent = [1, 1, 1, 1, 1]
	s.consecutive_wins = 5
	return s


func run(t: TestHelper) -> void:
	var cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/adaptive_rng.json")
	var cap: float = float(cfg["assist_max"])

	# aumento graduale e limitato dalla soglia
	var a: float = 0.0
	var first: float = AdaptiveRNG.update_assist(0.0, _struggling(), 0.5, cfg)
	t.check(first > 0.0 and first <= float(cfg["assist_step_up"]) + 0.0001, "aumento graduale")
	for i in 30:
		a = AdaptiveRNG.update_assist(a, _struggling(), 0.5, cfg)
	t.check(a > 0.1 and a <= cap + 0.0001, "assistenza limitata da soglia")

	# esperto: nessuna assistenza; vittorie ripetute riducono
	t.check(AdaptiveRNG.update_assist(0.0, _strong(), 0.5, cfg) == 0.0, "esperto non assistito")
	var dec: float = AdaptiveRNG.update_assist(0.2, _strong(), 0.5, cfg)
	t.check(absf(dec - (0.2 - float(cfg["assist_step_down"]))) < 0.0001, "riduzione graduale dopo vittorie")

	# non basata solo sulle sconfitte consecutive
	var only_streak := _strong()
	only_streak.consecutive_wins = 0
	only_streak.consecutive_losses = 4
	t.check(AdaptiveRNG.raw_need(only_streak, 0.5, cfg) < AdaptiveRNG.raw_need(_struggling(), 0.5, cfg), "serie di sconfitte da sola pesa meno")

	# nessun dato economico fra gli input
	var bad: bool = false
	for p in PerformanceStats.new().get_property_list():
		var n: String = String(p["name"]).to_lower()
		for w in ["spend", "purchase", "balance", "coin", "money", "price"]:
			if n.contains(w):
				bad = true
	t.check(not bad, "PerformanceStats senza dati economici")

	# sorgente: probabilita' e determinismo
	var src := AdaptiveTileSource.new(5, 5, 0.25, cfg)
	var bd := BoardState.new(4, 4)
	src.bind(bd, {2: 5})
	var p: Array = src.probabilities(Vector2i(1, 1))
	var sum: float = 0.0
	for x in p:
		sum += x
	t.check(absf(sum - 1.0) < 0.0001, "probabilita' sommano a 1")
	t.check(p[2] > p[0], "colore obiettivo piu' probabile")
	var flat := AdaptiveTileSource.new(5, 5, 0.0, cfg)
	t.check(absf(flat.probabilities(Vector2i(0, 0))[0] - 0.2) < 0.0001, "senza assistenza distribuzione uniforme")
	var s1 := AdaptiveTileSource.new(9, 5, 0.2, cfg)
	var s2 := AdaptiveTileSource.new(9, 5, 0.2, cfg)
	var same: bool = true
	for i in 30:
		if s1.next_tile(Vector2i(0, 0)) != s2.next_tile(Vector2i(0, 0)):
			same = false
	t.check(same, "stesso seed -> stessa sequenza")

	# Intelligent: i refill non creano match immediati
	var b: BoardState = BoardState.new(6, 6)
	RefillSystem.new().fill_initial(b, StandardTileSource.new(11, 6))
	for c in [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(4, 1), Vector2i(4, 2)]:
		b.set_tile(c, BoardState.EMPTY)
	var smart := AdaptiveTileSource.new(3, 6, 0.0, {"avoid_match_prob": 1.0})
	smart.bind(b, {})
	RefillSystem.new().refill(b, smart)
	t.check(not MatchDetector.new().has_any_match(b), "intelligent: nessun match immediato dal refill")

	# riproducibilita' con seed + log azioni
	var gen: LevelGenerator = LevelGenerator.from_files()
	var def: LevelDef = gen.generate(50)
	var e1: GameEngine = _engine(gen, def)
	var sm := ShuffleManager.new()
	for i in 6:
		if e1.state != GameEngine.State.PLAYING:
			break
		var mv: Array = sm.find_valid_moves(e1.board)
		if mv.is_empty():
			break
		e1.try_swap(mv[0]["a"], mv[0]["b"])
	var e2: GameEngine = _engine(gen, def)
	for act in e1.action_log:
		e2.try_swap(act["a"], act["b"])
	t.check(e1.board.tiles == e2.board.tiles and e1.moves_left == e2.moves_left, "riproduzione da seed e log")


func _engine(gen: LevelGenerator, def: LevelDef) -> GameEngine:
	var ps: int = SeedStreams.player_seed(1, def.id, 0)
	var src := AdaptiveTileSource.new(SeedStreams.adaptive_seed(ps), def.colors, 0.2)
	var e := GameEngine.new()
	e.setup(gen.build_board(def), src, def.moves, def.goals, SeedStreams.shuffle_seed(ps))
	return e
