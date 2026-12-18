class_name LevelGenerator
extends RefCounted
## Genera livelli deterministici da id (nessuno stato, nessun file per livello).
## NOTA: i parametri in level_gen.json sono stime iniziali, da calibrare con SimulationEngine (FASE 6).
## Difficolta' preimpostate (DifficultyPreset) scalano mosse, ostacoli e obiettivi; moves_global_mult riduce tutte le mosse.

var _cfg: Dictionary
var _shapes: Dictionary
var _diff: DifficultyManager
var difficulty_override: float = -1.0 # solo strumenti di sviluppo


func _init(cfg: Dictionary, shapes: Dictionary, diff: DifficultyManager) -> void:
	_cfg = cfg
	_shapes = shapes
	_diff = diff


static func from_files() -> LevelGenerator:
	var cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/level_gen.json")
	var curve: Dictionary = ConfigLoader.load_dict("res://resources/configuration/difficulty_curve.json")
	var shapes: Dictionary = ConfigLoader.load_dict("res://resources/levels/shapes.json")
	return LevelGenerator.new(cfg, shapes, DifficultyManager.new(curve, cfg))


## Configurazione (per le UI: colori e monete delle difficolta').
func config() -> Dictionary:
	return _cfg


func preset_info(preset: String) -> Dictionary:
	return DifficultyPreset.info(_cfg, preset)


func generate(level_id: int) -> LevelDef:
	var ls: int = SeedStreams.level_seed(int(_cfg["world_seed"]), level_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = SeedStreams.derive(ls, 1)
	var tier: String = _diff.tier(level_id)
	var d: float = clampf(_diff.difficulty(level_id) + rng.randf_range(-1.0, 1.0) * float(_cfg["jitter"]), 0.0, 1.0)
	if _diff.is_relief(level_id):
		d = minf(d, 0.3)
	if difficulty_override >= 0.0:
		d = clampf(difficulty_override, 0.0, 1.0)
	# i livelli di sollievo restano normali
	var preset: String = DifficultyPreset.NORMAL if _diff.is_relief(level_id) else DifficultyPreset.of(_cfg, level_id)
	var pm: Dictionary = DifficultyPreset.info(_cfg, preset)

	var pool: Array = _cfg["shape_pools"][tier]
	var shape: String = pool[rng.randi_range(0, pool.size() - 1)]
	var rows_data: Array = _shapes[shape]
	var cells: int = 0
	for r in rows_data:
		cells += String(r).count("#")

	var def := LevelDef.new()
	def.id = level_id
	def.seed = ls
	def.shape = shape
	def.shape_rows = rows_data
	def.tier = tier
	def.preset = preset
	def.difficulty = d
	def.special = {"relief": _diff.is_relief(level_id)}
	def.colors = roundi(lerpf(float(_cfg["colors"][0]), float(_cfg["colors"][1]), d))

	var k: int = clampi(roundi(lerpf(1.0, float(_cfg["goal_colors_max"]), d)), 1, mini(int(_cfg["goal_colors_max"]), def.colors))
	var palette: Array = []
	for c in def.colors:
		palette.append(c)
	for i in range(palette.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = palette[i]
		palette[i] = palette[j]
		palette[j] = tmp
	var total: int = roundi(cells * lerpf(float(_cfg["goal_ratio"][0]), float(_cfg["goal_ratio"][1]), d) * float(pm["goals"]))
	var per: int = maxi(3, total / k)
	for i in k:
		def.goals[palette[i]] = per
	var tpm: float = lerpf(float(_cfg["tiles_per_move"][0]), float(_cfg["tiles_per_move"][1]), d)
	def.moves = ceili(float(per * k) / tpm) + roundi(lerpf(float(_cfg["move_slack"][0]), float(_cfg["move_slack"][1]), d))
	_add_obstacles(def, rng, d, cells, float(pm["obstacles"]))
	# meno mosse: riduzione globale e moltiplicatore della difficolta'
	def.moves = maxi(int(_cfg["presets"]["min_moves"]), roundi(float(def.moves) * float(_cfg["presets"]["moves_global_mult"]) * float(pm["moves"])))
	return def


## Griglia iniziale identica per tutti (solo LevelSeed), senza match e con almeno una mossa.
func build_board(def: LevelDef) -> BoardState:
	var refill := RefillSystem.new()
	var shuffle := ShuffleManager.new()
	var board: BoardState = BoardLayout.from_rows(def.shape_rows)
	for i in 20:
		board = BoardLayout.from_rows(def.shape_rows)
		BoardLayout.apply_obstacles(board, def.obstacles)
		refill.fill_initial(board, StandardTileSource.new(SeedStreams.derive(def.seed, 100 + i), def.colors))
		if shuffle.has_valid_move(board):
			return board
	return board


func _add_obstacles(def: LevelDef, rng: RandomNumberGenerator, d: float, cells: int, mult: float) -> void:
	var oc: Dictionary = _cfg.get("obstacles", {})
	if oc.is_empty() or _diff.is_relief(def.id):
		return
	var kinds: Array = []
	for k in oc["kinds"].keys():
		if def.id >= int(oc["kinds"][k]["from_level"]):
			kinds.append(k)
	kinds.sort()
	if kinds.is_empty():
		return
	if rng.randf() >= minf(1.0, lerpf(float(oc["chance"][0]), float(oc["chance"][1]), d) * mult):
		return
	for i in range(kinds.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = tmp
	var n_kinds: int = clampi(roundi(lerpf(1.0, float(oc["max_kinds"]), d)), 1, kinds.size())
	var total: int = maxi(3, roundi(cells * lerpf(float(oc["frac"][0]), float(oc["frac"][1]), d) * mult))
	var positions: Array = []
	for y in def.shape_rows.size():
		for x in String(def.shape_rows[y]).length():
			if def.shape_rows[y][x] == "#":
				positions.append(Vector2i(x, y))
	for i in range(positions.size() - 1, 0, -1):
		var j2: int = rng.randi_range(0, i)
		var tmp2: Vector2i = positions[i]
		positions[i] = positions[j2]
		positions[j2] = tmp2
	var idx: int = 0
	var hp_sum: int = 0
	var share: int = maxi(1, total / n_kinds)
	for ki in n_kinds:
		var kind: String = kinds[ki]
		var kcfg: Dictionary = oc["kinds"][kind]
		var hp_lo: int = int(kcfg["hp"][0])
		var hp_hi: int = maxi(hp_lo, roundi(lerpf(float(kcfg["hp"][0]), float(kcfg["hp"][1]), d)))
		var placed: int = 0
		for i in share:
			if idx >= positions.size():
				break
			var p: Vector2i = positions[idx]
			idx += 1
			var hp: int = rng.randi_range(hp_lo, hp_hi)
			var color: int = rng.randi_range(0, def.colors - 1) if kind == "color_crate" else -1
			def.obstacles.append({"cell": [p.x, p.y], "kind": kind, "hp": hp, "color": color})
			hp_sum += hp
			placed += 1
		if placed > 0:
			def.goals[kind] = placed
	for key in def.goals.keys():
		if typeof(key) == TYPE_INT:
			def.goals[key] = maxi(3, def.goals[key] / 2)
	def.moves += ceili(float(hp_sum) * float(oc["moves_per_hp"]))
