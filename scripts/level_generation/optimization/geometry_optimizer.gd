class_name GeometryOptimizer
extends RefCounted

var _spatial := SpatialAnalyzer.new()

func score(def: LevelDef) -> float:
	var metrics: Dictionary = _spatial.analyze(def)
	var locked_ratio: float = float(metrics["locked_ratio"])
	var components: int = int(metrics["components"])
	var initial: int = int(metrics["initial_cells"])
	if initial < 12:
		return 1000.0 + float(12 - initial)
	if locked_ratio > 0.65:
		return 1000.0 + locked_ratio * 100.0
	return absf(locked_ratio - 0.25) + maxf(0.0, float(components - 1)) * 0.1
