extends RefCounted


func run(t: TestHelper) -> void:
	var sim: SimulationEngine = SimulationEngine.from_files()
	var gen: LevelGenerator = LevelGenerator.from_files()
	var def: LevelDef = gen.generate(5)
	var r1: Dictionary = sim.simulate_level(def, "expert", RngFactory.Mode.ADAPTIVE, 4)
	var r2: Dictionary = sim.simulate_level(def, "expert", RngFactory.Mode.ADAPTIVE, 4)
	t.check(r1 == r2, "simulazione deterministica")
	t.check(r1["win_rate"] >= 0.0 and r1["win_rate"] <= 1.0, "win_rate in [0,1]")
	t.eq(r1["booster_use"], 0.0, "nessun booster nelle simulazioni")
	t.eq(r1["n"], 4, "numero partite")
	var cmp: Dictionary = sim.compare_modes(def, "average", 3)
	t.eq(cmp.size(), 3, "confronto delle tre modalita'")

	var sim_cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/simulation.json")
	var v := LevelValidator.new(sim_cfg["validation"])
	t.check(v.validate_structure(def).is_empty(), "struttura livello valida")
	var broken: LevelDef = gen.generate(5)
	broken.moves = 0
	broken.goals[99] = 3
	var issues: Array = v.validate_structure(broken)
	t.check(issues.has("no_moves") and issues.has("goal_color_out_of_range"), "struttura: errori rilevati")

	var base := {"n": 100, "win_rate": 0.0, "avg_moves_left_ratio": 0.0, "avg_goal_completion": 0.2, "goal_completion": {"0": 0.2}, "stuck": 0}
	var hard: Dictionary = v.validate(def, {"expert": base, "average": base})
	t.check(hard["issues"].has("impossible"), "livello impossibile rilevato")
	var easy_report := {"n": 100, "win_rate": 1.0, "avg_moves_left_ratio": 0.8, "avg_goal_completion": 1.0, "goal_completion": {"0": 1.0}, "stuck": 0}
	var mid: LevelDef = gen.generate(300)
	var easy: Dictionary = v.validate(mid, {"expert": easy_report, "average": easy_report})
	t.check(easy["issues"].has("too_easy"), "livello troppo facile rilevato")
	var few := {"n": 100, "win_rate": 0.1, "avg_moves_left_ratio": 0.0, "avg_goal_completion": 0.9, "goal_completion": {"0": 0.9}, "stuck": 0}
	t.check(v.validate(mid, {"expert": few, "average": few})["issues"].has("insufficient_moves"), "mosse insufficienti rilevate")
	var unb := {"n": 100, "win_rate": 0.4, "avg_moves_left_ratio": 0.1, "avg_goal_completion": 0.5, "goal_completion": {"0": 0.9, "1": 0.2}, "stuck": 0}
	t.check(v.validate(mid, {"expert": unb, "average": unb})["issues"].has("unbalanced_goals"), "obiettivi sbilanciati rilevati")
