class_name FairnessValidator
extends RefCounted

func validate_reports(def: LevelDef, reports: Dictionary, targets: Dictionary) -> Array:
	var issues: Array = []
	if not reports.has("average") or not reports.has("expert"):
		return ["missing_simulation_profile"]
	var average: Dictionary = reports["average"]
	var expert: Dictionary = reports["expert"]
	var target_min: float = float(targets.get("win_rate_min", 0.15))
	var target_max: float = float(targets.get("win_rate_max", 0.92))
	if float(expert.get("win_rate", 0.0)) < target_min:
		issues.append("expert_win_rate_below_target")
	if float(average.get("win_rate", 0.0)) > target_max:
		issues.append("average_win_rate_above_target")
	if int(expert.get("stuck", 0)) > 0:
		issues.append("expert_stuck_games")
	return issues
