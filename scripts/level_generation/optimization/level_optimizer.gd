class_name LevelOptimizer
extends RefCounted
## Cerca una variante deterministica, la valida e restituisce la migliore candidata.
## La simulazione completa e' opzionale per mantenere economica la generazione runtime.

var _generator: LevelGenerator
var _validator: LevelValidator
var _simulation: SimulationEngine
var _max_candidates: int = 8
var _repair := LevelRepair.new()
var _geometry_optimizer := GeometryOptimizer.new()
var _difficulty_optimizer := DifficultyOptimizer.new()
var _fairness_validator := FairnessValidator.new()

func _init(generator: LevelGenerator, validator: LevelValidator, simulation: SimulationEngine = null, max_candidates: int = 8) -> void:
	_generator = generator
	_validator = validator
	_simulation = simulation
	_max_candidates = maxi(1, max_candidates)


func generate_validated(level_id: int, run_simulation: bool = false, games_per_profile: int = 20) -> Dictionary:
	var best: LevelDef = null
	var best_score: float = INF
	var best_report: Dictionary = {}
	var best_simulation_validated: bool = false
	for candidate_index in _max_candidates:
		var candidate: LevelDef = _generator.generate_candidate(level_id, candidate_index)
		var structural: Array = _validator.validate_structure(candidate)
		if not structural.is_empty():
			candidate = _repair.repair(candidate, structural)
			structural = _validator.validate_structure(candidate)
		if not structural.is_empty():
			continue
		var score: float = _difficulty_optimizer.distance_to_target(candidate, _generator.difficulty_analyzer())
		score += _geometry_optimizer.score(candidate) * 0.1
		var report: Dictionary = {}
		var simulation_ok: bool = false
		var target_mismatch: bool = false
		if run_simulation and _simulation != null:
			for repair_round in 3:
				report = {
					"expert": _simulation.simulate_level(candidate, "expert", RngFactory.Mode.STANDARD, games_per_profile),
					"average": _simulation.simulate_level(candidate, "average", RngFactory.Mode.STANDARD, games_per_profile)
				}
				var validation: Dictionary = _validator.validate(candidate, report)
				var fairness_issues: Array = _fairness_validator.validate_reports(candidate, report, {"win_rate_min": 0.10, "win_rate_max": 0.95})
				var target: Dictionary = _generator.difficulty_target(candidate.difficulty_class)
				var actual: float = float(report["average"]["win_rate"])
				target_mismatch = actual < float(target.get("average_win_min", 0.0)) or actual > float(target.get("average_win_max", 1.0))
				var combined_issues: Array = validation["issues"].duplicate()
				combined_issues.append_array(fairness_issues)
				if actual < float(target.get("average_win_min", 0.0)):
					combined_issues.append("average_win_rate_below_target")
				elif actual > float(target.get("average_win_max", 1.0)):
					combined_issues.append("average_win_rate_above_target")
				if validation["ok"] and fairness_issues.is_empty() and not target_mismatch:
					simulation_ok = true
					break
				if repair_round < 2:
					candidate = _repair.repair_from_report(candidate, combined_issues)
				else:
					score += float(combined_issues.size()) * 10.0
			if simulation_ok:
				score -= 1.0
			else:
				if float(report.get("expert", {}).get("win_rate", 0.0)) < 0.10:
					score += 5.0
				if target_mismatch:
					score += 5.0
		if score < best_score:
			best = candidate
			best_score = score
			best_report = report
			best_simulation_validated = simulation_ok
			if score <= 0.0 and (not run_simulation or simulation_ok):
				break
	if best == null:
		best = _generator.generate(level_id)
		best_report = {"validation_issues": _validator.validate_structure(best)}
	var structural_valid: bool = _validator.validate_structure(best).is_empty()
	var fully_valid: bool = structural_valid and (not run_simulation or best_simulation_validated)
	return {"level": best, "score": best_score, "simulation": best_report,
		"candidate_count": _max_candidates, "structural_validated": structural_valid,
		"simulation_validated": best_simulation_validated, "validated": fully_valid}
