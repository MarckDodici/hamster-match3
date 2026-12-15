class_name StandardTileSource
extends TileSource
## RNG uniforme deterministico.

var _rng := RandomNumberGenerator.new()


func _init(p_seed: int = 1, p_colors: int = 5) -> void:
	color_count = p_colors
	_rng.seed = p_seed


func next_tile(_cell: Vector2i) -> int:
	return _rng.randi_range(0, color_count - 1)
