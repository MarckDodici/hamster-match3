class_name DifficultyOptimizer
extends RefCounted

func distance_to_target(def: LevelDef, analyzer: DifficultyAnalyzer) -> float:
	var metrics: Dictionary = analyzer.analyze(def)
	return absf(float(metrics.get("score", 0.0)) - def.difficulty)

func classify(def: LevelDef, analyzer: DifficultyAnalyzer) -> String:
	var metrics: Dictionary = analyzer.analyze(def)
	return analyzer.classify(maxf(def.difficulty, float(metrics.get("score", 0.0))))
