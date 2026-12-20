class_name DifficultyPreset
extends RefCounted
## Le 4 difficolta' preimpostate (normale, difficile, molto difficile, super difficile).
## Assegnazione casuale ma DETERMINISTICA dal numero del livello (uguale per tutti i giocatori).
## Tutti i numeri (pesi, moltiplicatori, monete, colori) sono in level_gen.json -> "presets".

const NORMAL := "normal"
const HARD := "hard"
const VERY_HARD := "very_hard"
const SUPER_HARD := "super_hard"
const ORDER := [NORMAL, HARD, VERY_HARD, SUPER_HARD]
const NAMES := {NORMAL: "Normale", HARD: "Difficile", VERY_HARD: "Molto difficile", SUPER_HARD: "Super difficile"}


static func _roll(cfg: Dictionary, level_id: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = SeedStreams.derive(SeedStreams.level_seed(int(cfg["world_seed"]), level_id), 7)
	return rng.randf()


static func _pick(weights: Dictionary, r: float) -> String:
	var total: float = 0.0
	for k in ORDER:
		total += float(weights.get(k, 0.0))
	var acc: float = 0.0
	for k in ORDER:
		acc += float(weights.get(k, 0.0)) / total
		if r < acc:
			return k
	return NORMAL


## Difficolta' del livello. I primi livelli sono sempre normali; mai due "super" di fila.
static func of(cfg: Dictionary, level_id: int) -> String:
	var p: Dictionary = cfg["presets"]
	var free: int = int(p["free_levels"])
	if level_id <= free:
		return NORMAL
	var s: String = _pick(p["weights"], _roll(cfg, level_id))
	if s == SUPER_HARD and level_id - 1 > free and _pick(p["weights"], _roll(cfg, level_id - 1)) == SUPER_HARD:
		return VERY_HARD
	return s


static func info(cfg: Dictionary, preset: String) -> Dictionary:
	return cfg["presets"][preset]


static func color(cfg: Dictionary, preset: String) -> Color:
	return Color(str(cfg["presets"][preset]["color"]))


static func display_name(preset: String) -> String:
	return NAMES.get(preset, preset)
