class_name SpatialValidator
extends RefCounted

var _analyzer := SpatialAnalyzer.new()

func validate(def: LevelDef) -> Array:
	var issues: Array = []
	var metrics: Dictionary = _analyzer.analyze(def)
	if int(metrics["initial_cells"]) < 12:
		issues.append("initial_region_too_small")
	if float(metrics["locked_ratio"]) > 0.65:
		issues.append("too_much_locked_area")
	for area in def.area_unlocks:
		if area.get("cells", []).is_empty():
			issues.append("empty_unlock_region")
		if not area.has("trigger"):
			issues.append("unlock_without_trigger")
	return issues
