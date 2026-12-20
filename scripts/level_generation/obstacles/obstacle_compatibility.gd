class_name ObstacleCompatibility
extends RefCounted

var _registry: ObstacleRegistry

func _init(registry: ObstacleRegistry) -> void:
	_registry = registry

func can_combine(first: String, second: String) -> bool:
	return _registry.is_compatible(first, second)

func validate_level(def: LevelDef) -> Array:
	return CompatibilityAnalyzer.new(_registry).validate(def)
