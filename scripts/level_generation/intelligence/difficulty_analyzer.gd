class_name DifficultyAnalyzer
extends RefCounted

var _spatial := SpatialAnalyzer.new()
var _obstacles: ObstacleAnalyzer
var _classes: Dictionary = {}

func _init(registry: ObstacleRegistry, difficulty_classes: Dictionary = {}) -> void:
	_obstacles = ObstacleAnalyzer.new(registry)
	_classes = difficulty_classes.duplicate(true)


func analyze(def: LevelDef) -> Dictionary:
	var s: Dictionary = _spatial.analyze(def)
	var o: Dictionary = _obstacles.analyze(def)
	var cells: float = float(s["cells"])
	var spatial_score: float = clampf(
		0.30 * (float(s["locked_ratio"]) / 0.55) +
		0.25 * (float(s["unlock_count"]) / 2.0) +
		0.20 * (float(s["unlock_cost"]) / 8.0) +
		0.15 * (float(s["components"]) - 1.0) / 2.0 +
		0.10 * (1.0 - float(s["initial_cells"]) / maxf(1.0, cells)) +
		0.10 * float(s["narrow_cells"]) / maxf(1.0, cells), 0.0, 1.0)
	var obstacle_score: float = clampf(
		float(o["weighted_difficulty"]) / maxf(1.0, cells * 0.35) +
		float(o["hp_total"]) / maxf(1.0, cells * 5.0) +
		maxf(0.0, float(o["distinct_kinds"]) - 1.0) * 0.08, 0.0, 1.0)
	var goal_total: int = 0
	for value in def.goals.values():
		goal_total += int(value)
	for area in def.area_unlocks:
		for spawned in area.get("spawn_obstacles", []):
			if bool(spawned.get("count_as_goal", true)):
				goal_total += 1
	var goal_score: float = clampf(float(goal_total) / maxf(1.0, cells * 0.85), 0.0, 1.0)
	var mechanic_score: float = minf(1.0, float(def.portal_links.size()) * 0.06 + (0.12 if def.gravity_direction != Vector2i(0, 1) else 0.0))
	var geometry_score: float = clampf(0.15 * absf(float(s["aspect_ratio"]) - 1.0) + 0.12 * maxf(0.0, float(s["components"]) - 1.0) + mechanic_score, 0.0, 1.0)
	var score: float = clampf(spatial_score * 0.30 + obstacle_score * 0.30 + goal_score * 0.20 + geometry_score * 0.20, 0.0, 1.0)
	return {"score": score, "spatial": spatial_score, "obstacles": obstacle_score,
		"goals": goal_score, "geometry": geometry_score, "mechanics": mechanic_score, "spatial_metrics": s,
		"obstacle_metrics": o}


func classify(score: float) -> String:
	for name in ["normal", "hard", "very_hard", "super_hard"]:
		if not _classes.has(name):
			continue
		var band: Dictionary = _classes[name]
		if score >= float(band.get("score_min", 0.0)) and score <= float(band.get("score_max", 1.0)):
			return name
	if score < 0.35:
		return "normal"
	if score < 0.60:
		return "hard"
	if score < 0.80:
		return "very_hard"
	return "super_hard"
