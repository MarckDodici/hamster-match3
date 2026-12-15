class_name SeedStreams
extends RefCounted
## Flussi di seed indipendenti e deterministici (mix interi, nessuna dipendenza da hash() del motore).
## LevelSeed: struttura condivisa. PlayerSeed/AdaptiveSeed/ShuffleSeed: casualita' individuale.


static func _shr(z: int, n: int) -> int:
	return (z >> n) & ((1 << (64 - n)) - 1)


static func mix(x: int) -> int:
	var z: int = x * 0x2545F4914F6CDD1D + 0x1B873593
	z = z ^ _shr(z, 29)
	z = z * 0x27D4EB2F165667C5
	z = z ^ _shr(z, 32)
	return z & 0x7FFFFFFFFFFFFFFF


static func derive(seed: int, salt: int) -> int:
	return mix(seed ^ mix(salt))


static func level_seed(world_seed: int, level_id: int) -> int:
	return derive(mix(world_seed), level_id)


static func player_seed(player_id: int, level_id: int, attempt: int) -> int:
	return derive(derive(mix(player_id), level_id), attempt + 1)


static func adaptive_seed(p_seed: int) -> int:
	return derive(p_seed, 0xADA)


static func shuffle_seed(p_seed: int) -> int:
	return derive(p_seed, 0x5F1)
