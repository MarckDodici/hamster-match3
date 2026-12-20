class_name SimulationEngine
extends RefCounted
## Simula partite senza grafica con bot di diversa abilita'. Nessun booster/acquisto viene mai usato.
## Report: {level, profile, mode, n, win_rate, avg_moves_left_ratio, avg_goal_completion, goal_completion{},
##          avg_shuffles, avg_est_time, avg_attempts_to_win, stuck, booster_use}

var _gen: LevelGenerator
var _cfg: Dictionary
var _rng_cfg: Dictionary
var _powerups := PowerUpManager.new()
var _detector := MatchDetector.new()
var _shuffle := ShuffleManager.new()


func _init(gen: LevelGenerator, cfg: Dictionary, rng_cfg: Dictionary) -> void:
	_gen = gen
	_cfg = cfg
	_rng_cfg = rng_cfg


static func from_files() -> SimulationEngine:
	return SimulationEngine.new(LevelGenerator.from_files(),
		ConfigLoader.load_dict("res://resources/configuration/simulation.json"),
		ConfigLoader.load_dict("res://resources/configuration/adaptive_rng.json"))


func simulate_level(def: LevelDef, profile_name: String, mode: int, n: int) -> Dictionary:
	var profile: Dictionary = _cfg["profiles"][profile_name]
	var wins: int = 0
	var stuck: int = 0
	var sum_left: float = 0.0
	var sum_comp: float = 0.0
	var sum_shuffles: float = 0.0
	var sum_moves_used: float = 0.0
	var goal_sum: Dictionary = {}
	var sample_count: int = maxi(1, n)
	for i in sample_count:
		var r: Dictionary = play_game(def, profile, mode, int(_cfg["sim_player_id"]) + i)
		if r["won"]:
			wins += 1
		if r["stuck"]:
			stuck += 1
		sum_left += r["moves_left_ratio"]
		sum_comp += r["completion"]
		sum_shuffles += r["shuffles"]
		sum_moves_used += r["moves_used"]
		for k in r["goal_completion"]:
			goal_sum[k] = goal_sum.get(k, 0.0) + r["goal_completion"][k]
	var gc: Dictionary = {}
	for k in goal_sum:
		gc[k] = goal_sum[k] / float(sample_count)
	var win_rate: float = float(wins) / float(sample_count)
	var confidence: Dictionary = _wilson_interval(wins, sample_count)
	return {
		"level": def.id, "profile": profile_name, "mode": mode, "n": sample_count,
		"win_rate": win_rate, "win_rate_ci95": confidence,
		"avg_moves_left_ratio": sum_left / float(sample_count),
		"avg_goal_completion": sum_comp / float(sample_count),
		"goal_completion": gc,
		"avg_shuffles": sum_shuffles / float(sample_count),
		"avg_est_time": sum_moves_used / float(sample_count) * float(_cfg["seconds_per_move"]),
		"avg_attempts_to_win": (1.0 / win_rate) if wins > 0 else -1.0,
		"stuck": stuck,
		"booster_use": 0.0,
	}


## Confronto delle tre modalita' RNG sullo stesso livello e profilo.
func compare_modes(def: LevelDef, profile_name: String, n: int) -> Dictionary:
	var out: Dictionary = {}
	for m in [RngFactory.Mode.STANDARD, RngFactory.Mode.INTELLIGENT, RngFactory.Mode.ADAPTIVE]:
		out[m] = simulate_level(def, profile_name, m, n)
	return out


func _wilson_interval(successes: int, total: int) -> Dictionary:
	var n: float = float(maxi(1, total))
	var z: float = 1.96
	var p: float = float(successes) / n
	var denominator: float = 1.0 + z * z / n
	var center: float = (p + z * z / (2.0 * n)) / denominator
	var margin: float = z * sqrt((p * (1.0 - p) + z * z / (4.0 * n)) / n) / denominator
	return {"lower": clampf(center - margin, 0.0, 1.0), "upper": clampf(center + margin, 0.0, 1.0)}


func play_game(def: LevelDef, profile: Dictionary, mode: int, player_id: int) -> Dictionary:
	var ps: int = SeedStreams.player_seed(player_id, def.id, 0)
	var src: TileSource = RngFactory.create(mode, SeedStreams.adaptive_seed(ps), def.colors, float(_cfg["adaptive_assist"]), _rng_cfg)
	var e := GameEngine.new()
	e.setup(_gen.build_board(def), src, def.moves, def.goals, SeedStreams.shuffle_seed(ps), false, def.area_unlocks)
	var bot := RandomNumberGenerator.new()
	bot.seed = SeedStreams.derive(ps, 0xB07)
	var swaps: int = 0
	var stuck: bool = false
	while e.state == GameEngine.State.PLAYING and swaps < def.moves + 5:
		var mv: Dictionary = _choose_move(e, profile, bot)
		if mv.is_empty():
			stuck = true
			break
		e.try_swap(mv["a"], mv["b"])
		swaps += 1
	var total: float = 0.0
	var done: float = 0.0
	var gc: Dictionary = {}
	for k in e.goal_totals:
		var init: float = float(e.goal_totals[k])
		var d: float = init - float(e.goals.get(k, 0))
		total += init
		done += d
		gc[str(k)] = d / init if init > 0.0 else 1.0
	return {
		"won": e.state == GameEngine.State.WON, "stuck": stuck,
		"moves_used": def.moves - e.moves_left,
		"moves_left_ratio": (float(e.moves_left) / float(def.moves)) if e.state == GameEngine.State.WON else 0.0,
		"completion": done / total if total > 0.0 else 1.0,
		"goal_completion": gc, "shuffles": e.shuffle_count,
	}


func _choose_move(e: GameEngine, profile: Dictionary, bot: RandomNumberGenerator) -> Dictionary:
	var moves: Array = _shuffle.find_valid_moves(e.board)
	if moves.is_empty():
		return {}
	if bot.randf() < float(profile["random_prob"]):
		return moves[bot.randi_range(0, moves.size() - 1)]
	var scored: Array = []
	for i in moves.size():
		scored.append({"i": i, "s": _score(e, moves[i])})
	scored.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["s"] > q["s"] or (p["s"] == q["s"] and p["i"] < q["i"]))
	var k: int = clampi(int(profile["top_k"]), 1, scored.size())
	return moves[scored[bot.randi_range(0, k - 1)]["i"]]


func _score(e: GameEngine, m: Dictionary) -> float:
	var sc: Dictionary = _cfg["score"]
	var b: BoardState = e.board
	var a: Vector2i = m["a"]
	var c2: Vector2i = m["b"]
	var sa: int = b.get_special(a)
	var sb: int = b.get_special(c2)
	if SwapRules.is_activation(sa, sb):
		return float(sc["activation_colorlike"]) if (SwapRules.is_colorlike(sa) or SwapRules.is_colorlike(sb)) else float(sc["activation_other"])
	b.swap_tiles(a, c2)
	var s: float = 0.0
	for g in _detector.find_groups(b):
		var w: float = float(sc["goal_weight"]) if e.goals.get(g["color"], 0) > 0 else 1.0
		s += float(g["cells"].size()) * w
		if _powerups.classify(g) != SpecialType.NONE:
			s += float(sc["special_bonus"])
		for c in g["cells"]:
			if b.is_locked(c) and e.goals.get("cage", 0) > 0:
				s += float(sc["obstacle_adjacent"])
			if b.get_underlay(c) == ObstacleType.CARPET and e.goals.get("carpet", 0) > 0:
				s += float(sc["obstacle_adjacent"])
			for d in GameEngine.DIRS:
				var n: Vector2i = c + d
				if b.is_blocked(n) and e.goals.get(ObstacleType.name_of(b.get_obstacle(n)), 0) > 0:
					s += float(sc["obstacle_adjacent"])
	b.swap_tiles(a, c2)
	return s
