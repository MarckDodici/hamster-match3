class_name GenerationController
extends RefCounted

var _generator: LevelGenerator
var _optimizer: LevelOptimizer

func _init(generator: LevelGenerator, optimizer: LevelOptimizer) -> void:
	_generator = generator
	_optimizer = optimizer

func generate_one(level_id: int, validate_with_simulation: bool = false, games_per_profile: int = 20) -> Dictionary:
	return _optimizer.generate_validated(level_id, validate_with_simulation, games_per_profile)

func generate_batch(from_id: int, count: int, validate_with_simulation: bool = false, games_per_profile: int = 20) -> Array:
	var results: Array = []
	for offset in maxi(0, count):
		results.append(generate_one(from_id + offset, validate_with_simulation, games_per_profile))
	return results
