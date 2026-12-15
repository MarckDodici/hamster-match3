extends SceneTree
## Bilanciamento in batch (headless, solo PC):
##   godot --headless -s scripts/simulation/batch_runner.gd -- --games 10000 --levels 20 --mode adaptive
##   opzioni: --from N --to M (gruppo custom), --games (partite per gruppo e profilo), --levels (livelli campione per gruppo),
##            --mode standard|intelligent|adaptive, --out percorso.json (default user://simulation_report.json)
## ATTENZIONE: 10000 partite x gruppo x profilo in GDScript puo' richiedere molto tempo.


func _init() -> void:
	var args: Dictionary = _parse(OS.get_cmdline_user_args())
	var sim: SimulationEngine = SimulationEngine.from_files()
	var gen: LevelGenerator = LevelGenerator.from_files()
	var sim_cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/simulation.json")
	var validator := LevelValidator.new(sim_cfg["validation"])
	var curve: Dictionary = ConfigLoader.load_dict("res://resources/configuration/difficulty_curve.json")
	var mode: int = _mode(str(args.get("mode", "adaptive")))
	var games_total: int = int(args.get("games", 10000))
	var per_group: int = int(args.get("levels", 20))
	var groups: Array = []
	if args.has("from"):
		groups.append({"name": "custom", "from": int(args["from"]), "to": int(args.get("to", args["from"]))})
	else:
		for b in curve["bands"]:
			groups.append({"name": b["tier"], "from": int(b["from"]), "to": int(b["to"])})
	var out: Dictionary = {"mode": mode, "games_per_group": games_total, "groups": []}
	for g in groups:
		var ids: Array = _sample(g["from"], g["to"], per_group)
		var games_per_level: int = maxi(1, ceili(float(games_total) / float(ids.size())))
		var rep: Dictionary = {"name": g["name"], "games_per_level": games_per_level, "levels": [], "issue_counts": {}}
		for id in ids:
			var def: LevelDef = gen.generate(id)
			var reports: Dictionary = {
				"expert": sim.simulate_level(def, "expert", mode, games_per_level),
				"average": sim.simulate_level(def, "average", mode, games_per_level)}
			var v: Dictionary = validator.validate(def, reports)
			for issue in v["issues"]:
				rep["issue_counts"][issue] = rep["issue_counts"].get(issue, 0) + 1
			rep["levels"].append({"id": id, "expert": reports["expert"], "average": reports["average"], "issues": v["issues"]})
		out["groups"].append(rep)
		print("%s: livelli %d, problemi %s" % [g["name"], ids.size(), str(rep["issue_counts"])])
	var path: String = str(args.get("out", "user://simulation_report.json"))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))
		print("Report: ", ProjectSettings.globalize_path(path))
	quit()


func _parse(arr: PackedStringArray) -> Dictionary:
	var d: Dictionary = {}
	for i in arr.size():
		if arr[i].begins_with("--"):
			d[arr[i].substr(2)] = arr[i + 1] if i + 1 < arr.size() and not arr[i + 1].begins_with("--") else "true"
	return d


func _mode(n: String) -> int:
	if n == "standard":
		return RngFactory.Mode.STANDARD
	if n == "intelligent":
		return RngFactory.Mode.INTELLIGENT
	return RngFactory.Mode.ADAPTIVE


func _sample(from_id: int, to_id: int, count: int) -> Array:
	var ids: Array = []
	var span: int = to_id - from_id
	var n: int = mini(count, span + 1)
	for i in n:
		ids.append(from_id + (span * i) / maxi(1, n - 1) if n > 1 else from_id)
	return ids
