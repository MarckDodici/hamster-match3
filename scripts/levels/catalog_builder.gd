extends SceneTree
## Esporta un catalogo deterministico. La simulazione di massa e' opzionale e offline.
## godot --headless -s scripts/levels/catalog_builder.gd -- --from 1 --count 10000 --out user://level_catalog.json
## Aggiungere --simulate true per ottimizzazione tramite bot; --games 30 --candidates 6.

func _init() -> void:
	var args: Dictionary = _parse(OS.get_cmdline_user_args())
	var from_id: int = int(args.get("from", 1))
	var count: int = clampi(int(args.get("count", 10000)), 1, 100000)
	var output: String = str(args.get("out", "user://level_catalog.json"))
	var use_simulation: bool = str(args.get("simulate", "false")).to_lower() in ["true", "1", "yes"]
	var games: int = maxi(4, int(args.get("games", 30)))
	var candidates: int = clampi(int(args.get("candidates", 6)), 1, 32)
	var gen: LevelGenerator = LevelGenerator.from_files()
	var sim: SimulationEngine = SimulationEngine.from_files() if use_simulation else null
	var sim_cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/simulation.json")
	var validation_cfg: Dictionary = sim_cfg.get("validation", {}).duplicate(true)
	if use_simulation:
		validation_cfg["min_games"] = mini(int(validation_cfg.get("min_games", games)), games)
	var validator := LevelValidator.new(validation_cfg, gen.obstacle_registry())
	var optimizer := LevelOptimizer.new(gen, validator, sim, candidates)
	var levels: Array = []
	var invalid: Array = []
	var generation_reports: Array = []
	for offset in count:
		var level_id: int = from_id + offset
		var def: LevelDef
		var result: Dictionary = {}
		if use_simulation:
			result = optimizer.generate_validated(level_id, true, games)
			def = result["level"]
		else:
			def = gen.generate(level_id)
		var issues: Array = validator.validate_structure(def)
		if not issues.is_empty() or (use_simulation and not bool(result.get("validated", false))):
			invalid.append({"id": def.id, "issues": issues, "simulation_validated": bool(result.get("simulation_validated", false))})
		if use_simulation:
			generation_reports.append({"id": def.id, "validated": result.get("validated", false), "score": result.get("score", -1.0), "simulation": result.get("simulation", {})})
		levels.append(def.to_dict())
		if (offset + 1) % 1000 == 0:
			print("Generati %d/%d" % [offset + 1, count])
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file == null:
		push_error("Impossibile scrivere il catalogo: %s" % output)
		quit(1)
		return
	file.store_string(JSON.stringify({"version": 2, "from": from_id, "count": count,
		"simulation_optimized": use_simulation, "games_per_profile": games if use_simulation else 0,
		"levels": levels, "invalid": invalid, "generation_reports": generation_reports}, "\t"))
	print("Catalogo: %s | livelli: %d | non validi: %d | simulazione: %s" % [ProjectSettings.globalize_path(output), levels.size(), invalid.size(), str(use_simulation)])
	quit(0)


func _parse(args: PackedStringArray) -> Dictionary:
	var result: Dictionary = {}
	var index: int = 0
	while index < args.size():
		if args[index].begins_with("--"):
			var key: String = args[index].trim_prefix("--")
			if index + 1 < args.size() and not args[index + 1].begins_with("--"):
				result[key] = args[index + 1]
				index += 1
			else:
				result[key] = true
		index += 1
	return result
