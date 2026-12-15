class_name DifficultyManager
extends RefCounted
## Difficolta' prevista (0..1) per id livello, da difficulty_curve.json + level_gen.json.
## Oltre l'ultima fascia si ripete la difficolta' massima dell'ultima fascia.

var _bands: Array = []
var _tier_d: Dictionary = {}
var _relief_every: int = 10
var _relief_factor: float = 0.5


func _init(curve: Dictionary = {}, gen: Dictionary = {}) -> void:
	_bands = curve.get("bands", [])
	_relief_every = int(curve.get("relief_every_n_levels", 10))
	_tier_d = gen.get("tier_difficulty", {})
	_relief_factor = float(gen.get("relief_factor", 0.5))


func tier(level_id: int) -> String:
	for b in _bands:
		if level_id >= int(b["from"]) and level_id <= int(b["to"]):
			return b["tier"]
	return _bands[_bands.size() - 1]["tier"]


func is_relief(level_id: int) -> bool:
	return _relief_every > 0 and level_id % _relief_every == 0


func difficulty(level_id: int) -> float:
	var last: Dictionary = _bands[_bands.size() - 1]
	var range_d: Array = _tier_d[tier(level_id)]
	var d: float
	if level_id > int(last["to"]):
		d = float(range_d[1])
	else:
		for b in _bands:
			if level_id >= int(b["from"]) and level_id <= int(b["to"]):
				var span: float = maxf(1.0, float(int(b["to"]) - int(b["from"])))
				var t: float = float(level_id - int(b["from"])) / span
				d = lerpf(float(range_d[0]), float(range_d[1]), t)
				break
	if is_relief(level_id):
		d *= _relief_factor
	return d
