class_name LevelDef
extends RefCounted
## Definizione immutabile di un livello (uguale per tutti i giocatori).

var id: int = 0
var seed: int = 0
var shape: String = ""
var shape_rows: Array = []
var colors: int = 4
var obstacles: Array = []   # [{cell:[x,y], kind, hp, color}]
var mechanics: Array = []   # meccaniche data-driven: [{cell:[x,y], id, hp, state}]
var area_unlocks: Array = [] # aree con trigger/prerequisiti concatenabili
var portal_links: Array = [] # [{id,from:[x,y],to:[x,y]}]
var goal_exits: Array = [] # coordinate [x,y] where mobile objectives are collected
var gravity_direction: Vector2i = Vector2i(0, 1)
var difficulty_class: String = "normal"
var difficulty_metrics: Dictionary = {}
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
		"obstacles": obstacles, "mechanics": mechanics, "area_unlocks": area_unlocks, "portal_links": portal_links, "goal_exits": goal_exits, "gravity_direction": [gravity_direction.x, gravity_direction.y], "goals": g, "moves": moves, "difficulty": difficulty,
		"difficulty_class": difficulty_class, "difficulty_metrics": difficulty_metrics,
		"tier": tier, "preset": preset, "special": special}


func duplicate_def() -> LevelDef:
	var copy := LevelDef.new()
	copy.id = id
	copy.seed = seed
	copy.shape = shape
	copy.shape_rows = shape_rows.duplicate(true)
	copy.colors = colors
	copy.obstacles = obstacles.duplicate(true)
	copy.mechanics = mechanics.duplicate(true)
	copy.area_unlocks = area_unlocks.duplicate(true)
	copy.portal_links = portal_links.duplicate(true)
	copy.goal_exits = goal_exits.duplicate(true)
	copy.gravity_direction = gravity_direction
	copy.difficulty_class = difficulty_class
	copy.difficulty_metrics = difficulty_metrics.duplicate(true)
	copy.goals = goals.duplicate(true)
	copy.moves = moves
	copy.difficulty = difficulty
	copy.tier = tier
	copy.preset = preset
	copy.special = special.duplicate(true)
	return copy


static func from_dict(data: Dictionary) -> LevelDef:
	var def := LevelDef.new()
	def.id = int(data.get("id", 0))
	def.seed = int(data.get("seed", 0))
	def.shape = str(data.get("shape", ""))
	def.shape_rows = data.get("shape_rows", []).duplicate(true)
	def.colors = int(data.get("colors", 4))
	def.obstacles = data.get("obstacles", []).duplicate(true)
	def.mechanics = data.get("mechanics", []).duplicate(true)
	def.area_unlocks = data.get("area_unlocks", []).duplicate(true)
	def.portal_links = data.get("portal_links", []).duplicate(true)
	def.goal_exits = data.get("goal_exits", []).duplicate(true)
	var gravity_data: Array = data.get("gravity_direction", [0, 1])
	if gravity_data.size() >= 2:
		def.gravity_direction = Vector2i(int(gravity_data[0]), int(gravity_data[1]))
	def.difficulty_class = str(data.get("difficulty_class", "normal"))
	def.difficulty_metrics = data.get("difficulty_metrics", {}).duplicate(true)
	for goal in data.get("goals", []):
		def.goals[goal.get("key")] = int(goal.get("count", 0))
	def.moves = int(data.get("moves", 0))
	def.difficulty = float(data.get("difficulty", 0.0))
	def.tier = str(data.get("tier", ""))
	def.preset = str(data.get("preset", "normal"))
	def.special = data.get("special", {}).duplicate(true)
	return def
