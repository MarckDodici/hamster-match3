class_name LevelDef
extends RefCounted
## Definizione immutabile di un livello (uguale per tutti i giocatori).

var id: int = 0
var seed: int = 0
var shape: String = ""
var shape_rows: Array = []
var colors: int = 4
var obstacles: Array = []   # [{cell:[x,y], kind, hp, color}]
var goals: Dictionary = {}  # colore (int) o ostacolo (String) -> quantita'
var moves: int = 0
var difficulty: float = 0.0
var tier: String = ""
var preset: String = "normal" # difficolta' preimpostata: normal, hard, very_hard, super_hard
var special: Dictionary = {} # configurazione speciale (es. {"relief": true})


func to_dict() -> Dictionary:
	var g: Array = []
	for c in goals.keys():
		g.append({"key": c, "count": goals[c]})
	return {"id": id, "seed": seed, "shape": shape, "shape_rows": shape_rows, "colors": colors,
		"obstacles": obstacles, "goals": g, "moves": moves, "difficulty": difficulty,
		"tier": tier, "preset": preset, "special": special}
