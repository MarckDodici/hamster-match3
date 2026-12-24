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


## Classe "grezza" del livello (sorteggio con sblocco graduale, senza regole di ritmo).
static func _raw(cfg: Dictionary, level_id: int) -> String:
	var p: Dictionary = cfg["presets"]
	if level_id <= int(p["free_levels"]):
		return NORMAL
	return _allowed(p, _pick(p["weights"], _roll(cfg, level_id)), level_id)


## Difficolta' del livello: sorteggio deterministico dal numero del livello (uguale per tutti).
## Come farebbe un progettista umano: i primi livelli sono normali, le classi difficili si sbloccano
## gradualmente (from_level), dopo due livelli impegnativi di fila ne arriva uno normale (respiro)
## e non ci sono mai due "super" di fila.
static func of(cfg: Dictionary, level_id: int) -> String:
	var s: String = _raw(cfg, level_id)
	if s == NORMAL:
		return NORMAL
	if level_id >= 3 and _raw(cfg, level_id - 1) != NORMAL and _raw(cfg, level_id - 2) != NORMAL:
		return NORMAL
	if s == SUPER_HARD and _raw(cfg, level_id - 1) == SUPER_HARD:
		return VERY_HARD
	return s


## Se la classe non e' ancora sbloccata a questo livello, scala a quella piu' facile disponibile.
static func _allowed(p: Dictionary, s: String, level_id: int) -> String:
	var i: int = ORDER.find(s)
	while i > 0 and level_id < int(p.get(ORDER[i], {}).get("from_level", 0)):
		i -= 1
	return ORDER[i]


static func info(cfg: Dictionary, preset: String) -> Dictionary:
	return cfg["presets"][preset]


static func color(cfg: Dictionary, preset: String) -> Color:
	return Color(str(cfg["presets"][preset]["color"]))


static func display_name(preset: String) -> String:
	return NAMES.get(preset, preset)
