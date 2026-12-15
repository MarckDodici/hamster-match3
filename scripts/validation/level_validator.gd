class_name LevelValidator
extends RefCounted
## Controlli strutturali e statistici di un livello. Le simulazioni non usano mai booster/acquisti,
## quindi "completabile" qui significa completabile senza booster.

var _cfg: Dictionary


func _init(cfg: Dictionary) -> void:
	_cfg = cfg


func validate_structure(def: LevelDef) -> Array:
	var issues: Array = []
	var cells: int = 0
	var shape_cells: Dictionary = {}
	for y in def.shape_rows.size():
		for x in String(def.shape_rows[y]).length():
			if def.shape_rows[y][x] == "#":
				cells += 1
				shape_cells[Vector2i(x, y)] = true
	if cells < int(_cfg.get("min_cells", 12)):
		issues.append("too_few_cells")
	if def.moves <= 0:
		issues.append("no_moves")
	if def.goals.is_empty():
		issues.append("no_goals")
	var counts: Dictionary = {}
	var used: Dictionary = {}
	var blocked: int = 0
	for o in def.obstacles:
		var c := Vector2i(int(o["cell"][0]), int(o["cell"][1]))
		if not shape_cells.has(c):
			issues.append("obstacle_outside_shape")
		if used.has(c):
			issues.append("obstacle_duplicate_cell")
		used[c] = true
		counts[o["kind"]] = counts.get(o["kind"], 0) + 1
		if ObstacleType.is_blocking(ObstacleType.from_name(o["kind"])):
			blocked += 1
	if cells > 0 and float(blocked) / float(cells) > float(_cfg.get("max_blocked_fraction", 0.35)):
		issues.append("too_many_blocked")
	for k in def.goals:
		if typeof(k) == TYPE_INT:
			if k < 0 or k >= def.colors:
				issues.append("goal_color_out_of_range")
		elif counts.get(k, 0) != def.goals[k]:
			issues.append("goal_obstacle_mismatch")
	return issues


## reports: {"expert": report, "average": report} (da SimulationEngine).
func validate(def: LevelDef, reports: Dictionary) -> Dictionary:
	var issues: Array = validate_structure(def)
	var ex: Dictionary = reports["expert"]
	var av: Dictionary = reports["average"]
	if int(ex["n"]) < int(_cfg["min_games"]):
		issues.append("insufficient_samples")
	if float(ex["win_rate"]) <= float(_cfg["impossible_expert_win_max"]):
		issues.append("impossible")
	elif float(ex["win_rate"]) < float(_cfg["too_hard_expert_win_below"]):
		issues.append("too_hard")
	if def.tier != "intro" and float(av["win_rate"]) > float(_cfg["too_easy_average_win_above"]) and float(av["avg_moves_left_ratio"]) > float(_cfg["too_easy_moves_left_above"]):
		issues.append("too_easy")
	if float(ex["win_rate"]) < float(_cfg["insufficient_moves_win_below"]) and float(ex["avg_goal_completion"]) >= float(_cfg["insufficient_moves_completion_min"]):
		issues.append("insufficient_moves")
	var gc: Dictionary = ex["goal_completion"]
	if gc.size() >= 2:
		var lo: float = 2.0
		var hi: float = -1.0
		for k in gc:
			lo = minf(lo, gc[k])
			hi = maxf(hi, gc[k])
		if hi > 0.0 and lo / hi < float(_cfg["goal_imbalance_ratio"]):
			issues.append("unbalanced_goals")
	if int(ex["stuck"]) > 0:
		issues.append("stuck_games")
	return {"ok": issues.is_empty(), "issues": issues}
