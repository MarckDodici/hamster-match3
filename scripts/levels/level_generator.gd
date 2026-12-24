class_name LevelGenerator
extends RefCounted
## Generatore deterministico. I candidati alternativi usano seed derivati senza cambiare l'ID.

var _cfg: Dictionary
var _shapes: Dictionary
var _diff: DifficultyManager
var _registry: ObstacleRegistry
var _mechanic_registry: MechanicDefinitionRegistry
var _difficulty_analyzer: DifficultyAnalyzer
var _region_generator := RegionGenerator.new()
var _shape_generator := ShapeGenerator.new()
var difficulty_override: float = -1.0 # solo strumenti di sviluppo


func _init(cfg: Dictionary, shapes: Dictionary, diff: DifficultyManager, registry: ObstacleRegistry = null) -> void:
	_cfg = cfg
	_shapes = shapes
	_diff = diff
	_registry = registry if registry != null else ObstacleRegistry.from_files()
	_mechanic_registry = MechanicDefinitionRegistry.new()
	_difficulty_analyzer = DifficultyAnalyzer.new(_registry, _cfg.get("difficulty_classes", {}))


static func from_files() -> LevelGenerator:
	var cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/level_gen.json")
	var curve: Dictionary = ConfigLoader.load_dict("res://resources/configuration/difficulty_curve.json")
	var shapes: Dictionary = ConfigLoader.load_dict("res://resources/levels/shapes.json")
	return LevelGenerator.new(cfg, shapes, DifficultyManager.new(curve, cfg), ObstacleRegistry.from_files())


func generate(level_id: int) -> LevelDef:
	return _generate(level_id, 0)


func generate_candidate(level_id: int, candidate_index: int) -> LevelDef:
	return _generate(level_id, maxi(0, candidate_index))


func requested_difficulty(def: LevelDef) -> float:
	return def.difficulty


func obstacle_registry() -> ObstacleRegistry:
	return _registry


func difficulty_analyzer() -> DifficultyAnalyzer:
	return _difficulty_analyzer


## Configurazione (per le UI: colori e monete delle difficolta').
func config() -> Dictionary:
	return _cfg


func preset_info(preset: String) -> Dictionary:
	return DifficultyPreset.info(_cfg, preset)


func difficulty_target(difficulty_name: String) -> Dictionary:
	return _cfg.get("difficulty_classes", {}).get(difficulty_name, {}).duplicate(true)


func _generate(level_id: int, candidate_index: int) -> LevelDef:
	var base_seed: int = SeedStreams.level_seed(int(_cfg["world_seed"]), level_id)
	var ls: int = base_seed if candidate_index == 0 else SeedStreams.derive(base_seed, candidate_index + 1)
	var rng := RandomNumberGenerator.new()
	rng.seed = SeedStreams.derive(ls, 1)
	var tier: String = _diff.tier(level_id)
	var d: float = clampf(_diff.difficulty(level_id) + rng.randf_range(-1.0, 1.0) * float(_cfg["jitter"]), 0.0, 1.0)
	if _diff.is_relief(level_id):
		d = minf(d, 0.3)
	# la difficolta' di ogni livello e' scelta in modo deterministico (uguale per tutti) ma alternata:
	# normale/difficile/molto difficile/super difficile; il punteggio di difficolta' cade nella fascia della classe
	if not _diff.is_relief(level_id):
		var target_class: String = DifficultyPreset.of(_cfg, level_id)
		var band: Dictionary = _cfg.get("difficulty_classes", {}).get(target_class, {})
		if not band.is_empty():
			d = lerpf(float(band["score_min"]), float(band["score_max"]), rng.randf())
	if difficulty_override >= 0.0:
		d = clampf(difficulty_override, 0.0, 1.0)

	var pool: Array = _cfg["shape_pools"][tier]
	var shape: String = str(pool[rng.randi_range(0, pool.size() - 1)])
	var rows_data: Array = []
	var geometry_cfg: Dictionary = _cfg.get("dynamic_geometry", {})
	if bool(geometry_cfg.get("enabled", false)) and ShapeGenerator.TEMPLATES.has(shape):
		var generated: Dictionary = _shape_generator.generate(shape, SeedStreams.derive(ls, 0x6E0),
			int(geometry_cfg.get("min_cols", 6)), int(geometry_cfg.get("max_cols", 10)),
			int(geometry_cfg.get("min_rows", 6)), int(geometry_cfg.get("max_rows", 10)))
		shape = str(generated["name"])
		rows_data = generated["rows"]
	else:
		rows_data = _shapes[shape].duplicate(true)
	var cells: int = 0
	for row in rows_data:
		cells += String(row).count("#")

	var def := LevelDef.new()
	def.id = level_id
	def.seed = ls
	def.shape = shape
	def.shape_rows = rows_data
	def.tier = tier
	def.difficulty = d
	def.special = {"relief": _diff.is_relief(level_id), "candidate": candidate_index}
	def.colors = roundi(lerpf(float(_cfg["colors"][0]), float(_cfg["colors"][1]), d))

	var region_plan: Dictionary = {"area_unlocks": [], "locked_cells": [], "gate_cell": Vector2i(-1, -1)}
	if not _diff.is_relief(level_id):
		region_plan = _region_generator.create_unlock_plan(rows_data, level_id, ls, int(_cfg.get("unlock_min_initial_cells", 12)))
	def.area_unlocks = region_plan["area_unlocks"]
	def.special["locked_cells"] = region_plan["locked_cells"]
	var gate_pos: Vector2i = region_plan["gate_cell"]
	def.special["gate_cell"] = [gate_pos.x, gate_pos.y] if gate_pos.x >= 0 else []
	def.special["gate_cells"] = region_plan.get("gate_cells", [])

	# zona giocabile piccola (forma stretta o area bloccata): pochi colori, altrimenti non esistono tris possibili
	var playable: int = cells - int(region_plan["locked_cells"].size())
	def.colors = mini(def.colors, maxi(4, int(float(playable) * 0.75 / 5.0)))
	var k: int = clampi(roundi(lerpf(1.0, float(_cfg["goal_colors_max"]), d)), 1, mini(int(_cfg["goal_colors_max"]), def.colors))
	var palette: Array = []
	for c in def.colors:
		palette.append(c)
	for i in range(palette.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = palette[i]
		palette[i] = palette[j]
		palette[j] = tmp
	var total: int = roundi(cells * lerpf(float(_cfg["goal_ratio"][0]), float(_cfg["goal_ratio"][1]), d))
	var per: int = maxi(3, int(total / k))
	for i in k:
		def.goals[palette[i]] = per
	var tpm: float = lerpf(float(_cfg["tiles_per_move"][0]), float(_cfg["tiles_per_move"][1]), d)
	def.moves = ceili(float(per * k) / tpm) + roundi(lerpf(float(_cfg["move_slack"][0]), float(_cfg["move_slack"][1]), d))
	_add_obstacles(def, rng, d, cells)
	_add_advanced_mechanics(def, rng)
	_add_catalog_mechanics(def, rng)
	_ensure_playable_area(def)
	# meno mosse: riduzione globale richiesta (-20%)
	def.moves = maxi(int(_cfg["presets"]["min_moves"]), roundi(float(def.moves) * float(_cfg["presets"]["moves_global_mult"])))
	def.difficulty_metrics = _difficulty_analyzer.analyze(def)
	var measured: float = float(def.difficulty_metrics.get("score", d))
	def.difficulty_class = _difficulty_analyzer.classify(maxf(d, measured))
	def.preset = def.difficulty_class # la difficolta' mostrata al giocatore e' quella misurata
	return def


func _add_advanced_mechanics(def: LevelDef, rng: RandomNumberGenerator) -> void:
	var cfg: Dictionary = _cfg.get("advanced_mechanics", {})
	if not bool(cfg.get("enabled", false)) or def.id < int(cfg.get("min_level", 1500)):
		return
	if rng.randf() < float(cfg.get("horizontal_gravity_chance", 0.0)):
		var directions: Array = cfg.get("horizontal_gravity_directions", [[1, 0], [-1, 0]])
		if not directions.is_empty():
			var chosen: Array = directions[rng.randi_range(0, directions.size() - 1)]
			if chosen.size() >= 2:
				def.gravity_direction = Vector2i(int(chosen[0]), int(chosen[1]))
	if rng.randf() >= float(cfg.get("portal_chance", 0.0)):
		return
	var occupied: Dictionary = {}
	for obstacle in def.obstacles:
		var pos: Array = obstacle.get("cell", [])
		if pos.size() >= 2:
			occupied[Vector2i(int(pos[0]), int(pos[1]))] = true
	for locked_cell in def.special.get("locked_cells", []):
		occupied[Vector2i(int(locked_cell[0]), int(locked_cell[1]))] = true
	var candidates: Array = []
	for y in def.shape_rows.size():
		for x in String(def.shape_rows[y]).length():
			var cell := Vector2i(x, y)
			if String(def.shape_rows[y]).substr(x, 1) == "#" and not occupied.has(cell):
				candidates.append(cell)
	if candidates.size() < 2:
		return
	var first_index: int = rng.randi_range(0, candidates.size() - 1)
	var first: Vector2i = candidates[first_index]
	var second_candidates: Array = []
	for cell in candidates:
		if cell != first and absi(cell.x - first.x) + absi(cell.y - first.y) >= 3:
			second_candidates.append(cell)
	if second_candidates.is_empty():
		return
	var second: Vector2i = second_candidates[rng.randi_range(0, second_candidates.size() - 1)]
	def.portal_links = [
		{"id": "portal_a", "from": [first.x, first.y], "to": [second.x, second.y]},
		{"id": "portal_b", "from": [second.x, second.y], "to": [first.x, first.y]}
	]


## Meccaniche del catalogo (85): le piu' facili compaiono ai livelli bassi, le piu' difficili ai livelli alti.
## Come farebbe un progettista umano: ogni nuova meccanica viene presentata da sola, in pochi pezzi, nei primi
## livelli dopo il suo sblocco; poi ricompare con probabilita' crescente e in gruppi piu' grandi, raggruppata
## in un blocco, una fascia o una cornice (ObstaclePlacement) e mai sparsa a caso.
func _add_catalog_mechanics(def: LevelDef, rng: RandomNumberGenerator) -> void:
	var cfg: Dictionary = _cfg.get("mechanic_generation", {})
	if not bool(cfg.get("enabled", false)) or def.id < int(cfg.get("min_level", 30)) or _diff.is_relief(def.id):
		return
	var unlocked: Array = []
	for id_value in cfg.get("pool", []):
		var id: String = str(id_value)
		var definition: Dictionary = _mechanic_registry.get_definition(id)
		if not definition.is_empty() and bool(definition.get("runtime_supported", false)) and def.id >= int(definition.get("unlock_level", 1)):
			unlocked.append(id)
	if unlocked.is_empty():
		return
	unlocked.sort_custom(func(a: String, b: String) -> bool:
		var ua: int = int(_mechanic_registry.get_definition(a).get("unlock_level", 1))
		var ub: int = int(_mechanic_registry.get_definition(b).get("unlock_level", 1))
		return ua < ub or (ua == ub and a < b))
	# presentazione: nei primi livelli dopo lo sblocco la nuova meccanica compare sempre, da sola e in pochi pezzi
	var intro: String = ""
	var intro_levels: int = int(cfg.get("intro_levels", 2))
	for id in unlocked:
		var ul: int = int(_mechanic_registry.get_definition(id).get("unlock_level", 1))
		if def.id >= ul and def.id < ul + intro_levels:
			intro = id
	var chosen: String = intro
	var count: int
	if chosen != "":
		count = 2 + (def.id % maxi(1, intro_levels))
	else:
		var ch: Array = cfg.get("chance", [0.15, 0.4])
		var chance: float = lerpf(float(ch[0]), float(ch[1]), clampf(float(def.id) / 2000.0, 0.0, 1.0))
		if rng.randf() >= chance:
			return
		var window: int = mini(int(cfg.get("recent_window", 8)), unlocked.size())
		if rng.randf() < float(cfg.get("recent_bias", 0.6)):
			chosen = unlocked[unlocked.size() - 1 - rng.randi_range(0, window - 1)]
		else:
			chosen = unlocked[rng.randi_range(0, unlocked.size() - 1)]
		var cr: Array = cfg.get("count", [1, 6])
		count = clampi(int(cr[0]) + roundi(float(int(cr[1]) - int(cr[0])) * def.difficulty) + rng.randi_range(0, 1), int(cr[0]), int(cr[1]))
	var occupied: Dictionary = {}
	for obstacle in def.obstacles:
		var pos: Array = obstacle.get("cell", [])
		if pos.size() >= 2:
			occupied[Vector2i(int(pos[0]), int(pos[1]))] = true
	for mechanic in def.mechanics:
		var pos2: Array = mechanic.get("cell", [])
		if pos2.size() >= 2:
			occupied[Vector2i(int(pos2[0]), int(pos2[1]))] = true
	for portal in def.portal_links:
		for endpoint in [portal.get("from", []), portal.get("to", [])]:
			if endpoint.size() >= 2:
				occupied[Vector2i(int(endpoint[0]), int(endpoint[1]))] = true
	var candidates: Array = []
	for y in def.shape_rows.size():
		for x in String(def.shape_rows[y]).length():
			var cell := Vector2i(x, y)
			if String(def.shape_rows[y]).substr(x, 1) == "#" and not occupied.has(cell) and not def.special.get("locked_cells", []).has([x, y]):
				candidates.append(cell)
	if candidates.is_empty():
		return
	# non riempire il tabellone: ostacoli + meccaniche entro un limite
	var budget: int = int(float(candidates.size() + occupied.size()) * float(cfg.get("max_fraction", 0.15))) - def.mechanics.size()
	count = mini(count, maxi(1, budget))
	count = mini(count, candidates.size())
	var ordered: Array = ObstaclePlacement.order(candidates, def.shape_rows, Vector2i(-1, -1), def.difficulty, rng)
	var definition2: Dictionary = _mechanic_registry.get_definition(chosen)
	var hp: int = int(definition2.get("hp", 1))
	for i in count:
		var cell: Vector2i = ordered[i]
		var initial_state: Dictionary = {}
		if chosen in ["colored_boxes", "color_lock", "lava_lamp", "jam_jars"]:
			initial_state["color"] = rng.randi_range(0, maxi(0, def.colors - 1))
		def.mechanics.append({"cell": [cell.x, cell.y], "id": chosen, "hp": hp, "state": initial_state})
		if bool(definition2.get("goal", false)):
			var gk: String = str(definition2.get("goal_key", chosen))
			def.goals[gk] = int(def.goals.get(gk, 0)) + 1
		def.moves += ceili(float(hp) * float(cfg.get("moves_per_hp", 0.45)))
	def.special["intro_mechanic"] = intro


## Zona giocabile minima: tolti gli ostacoli/meccaniche in eccesso finche' restano abbastanza celle libere
## (altrimenti i colori non bastano a formare tris e la partita si blocca).
func _ensure_playable_area(def: LevelDef) -> void:
	var need: int = maxi(14, def.colors * 4)
	while _movable_estimate(def) < need:
		var removed: bool = false
		if not def.mechanics.is_empty():
			var m: Dictionary = def.mechanics.pop_back()
			var gk: String = str(_mechanic_registry.get_definition(str(m["id"])).get("goal_key", m["id"]))
			if def.goals.has(gk):
				def.goals[gk] = int(def.goals[gk]) - 1
				if int(def.goals[gk]) <= 0:
					def.goals.erase(gk)
			removed = true
		else:
			for i in range(def.obstacles.size() - 1, -1, -1):
				var o: Dictionary = def.obstacles[i]
				if str(o.get("role", "")) == "area_gate" or str(o["kind"]) == "carpet":
					continue
				def.obstacles.remove_at(i)
				var k: String = str(o["kind"])
				if def.goals.has(k):
					def.goals[k] = int(def.goals[k]) - 1
					if int(def.goals[k]) <= 0:
						def.goals.erase(k)
				removed = true
				break
		if not removed:
			return
	if def.goals.is_empty():
		def.goals[0] = 8


## Celle libere all'inizio: forma - area bloccata - ostacoli e meccaniche che occupano la cella.
func _movable_estimate(def: LevelDef) -> int:
	var cells: int = 0
	for r in def.shape_rows:
		cells += String(r).count("#")
	cells -= def.special.get("locked_cells", []).size()
	for o in def.obstacles:
		if str(o["kind"]) != "carpet":
			cells -= 1
	cells -= def.mechanics.size()
	return cells


## Griglia iniziale identica per tutti (solo LevelSeed), senza match e con almeno una mossa.
func build_board(def: LevelDef) -> BoardState:
	var refill := RefillSystem.new()
	var shuffle := ShuffleManager.new()
	var board: BoardState = BoardLayout.from_rows(def.shape_rows)
	board.color_count = def.colors
	for i in 20:
		board = BoardLayout.from_rows(def.shape_rows)
		board.color_count = def.colors
		BoardLayout.apply_obstacles(board, def.obstacles)
		BoardLayout.apply_mechanics(board, def.mechanics, def.id)
		BoardLayout.configure_level(board, def)
		for cell in def.special.get("locked_cells", []):
			board.set_region_unlocked(Vector2i(int(cell[0]), int(cell[1])), false)
		refill.fill_initial(board, StandardTileSource.new(SeedStreams.derive(def.seed, 100 + i), def.colors))
		if shuffle.has_valid_move(board):
			return board
	# ultima risorsa (ostacoli molto fitti): rimescola le tessere mobili finche' esiste una mossa
	shuffle.ensure_playable(board, SeedStreams.derive(def.seed, 999))
	return board


func _add_obstacles(def: LevelDef, rng: RandomNumberGenerator, d: float, cells: int, mult: float = 1.0) -> void:
	var oc: Dictionary = _cfg.get("obstacles", {})
	var used: Dictionary = {}
	var locked: Dictionary = {}
	for cell in def.special.get("locked_cells", []):
		locked[Vector2i(int(cell[0]), int(cell[1]))] = true
	var gate_data: Array = def.special.get("gate_cell", [])
	var gate := Vector2i(int(gate_data[0]), int(gate_data[1])) if gate_data.size() >= 2 else Vector2i(-1, -1)
	if gate.x >= 0 and gate.y >= 0 and _registry.has_obstacle("crate") and def.id >= int(_registry.get_definition("crate").get("unlock_level", 1)):
		var gate_hp: int = 1 if d < 0.65 else 2
		def.obstacles.append({"cell": [gate.x, gate.y], "kind": "crate", "hp": gate_hp, "color": -1, "role": "area_gate"})
		def.goals["crate"] = int(def.goals.get("crate", 0)) + 1
		def.moves += ceili(float(gate_hp) * float(oc.get("moves_per_hp", 0.7)))
		used[gate] = true
	for area in def.area_unlocks:
		for spawned in area.get("spawn_obstacles", []):
			var spawned_hp: int = 1 if d < 0.65 else 2
			spawned["hp"] = spawned_hp
			def.moves += ceili(float(spawned_hp) * float(oc.get("moves_per_hp", 0.7)))
	if oc.is_empty() or _diff.is_relief(def.id):
		return
	var kinds: Array = _registry.available_at(def.id)
	var configured: Dictionary = oc.get("kinds", {})
	var eligible: Array = []
	for kind in kinds:
		if configured.has(kind) and bool(_registry.get_definition(str(kind)).get("runtime_supported", false)) and ObstacleType.from_name(str(kind)) != ObstacleType.NONE:
			eligible.append(kind)
	if eligible.is_empty():
		return
	if rng.randf() >= minf(1.0, lerpf(float(oc["chance"][0]), float(oc["chance"][1]), d) * mult):
		return
	for i in range(eligible.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = eligible[i]
		eligible[i] = eligible[j]
		eligible[j] = tmp
	var n_kinds: int = clampi(roundi(lerpf(1.0, float(oc["max_kinds"]), d)), 1, eligible.size())
	var total: int = maxi(3, roundi(cells * lerpf(float(oc["frac"][0]), float(oc["frac"][1]), d) * mult))
	# tetto: la difficolta' non deve mai riempire il tabellone di ostacoli (nessuna mossa valida)
	total = mini(total, maxi(3, int(float(cells) * float(oc.get("max_fraction", 0.25)))))
	var positions: Array = []
	for y in def.shape_rows.size():
		for x in String(def.shape_rows[y]).length():
			var p := Vector2i(x, y)
			if def.shape_rows[y][x] == "#" and not locked.has(p) and not used.has(p):
				positions.append(p)
	# posizionamento "da progettista": barriera davanti al punto di sblocco, altrimenti blocco, fascia, cornice, simmetria o scacchiera
	positions = ObstaclePlacement.order(positions, def.shape_rows, gate, d, rng)
	if gate.x >= 0 and eligible.has("crate"):
		eligible.erase("crate")
		eligible.push_front("crate")
	var idx: int = 0
	var hp_sum: int = 0
	var share: int = maxi(1, int(total / n_kinds))
	for ki in n_kinds:
		var kind: String = eligible[ki]
		var kcfg: Dictionary = configured[kind]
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
			def.goals[kind] = int(def.goals.get(kind, 0)) + placed
	for key in def.goals.keys():
		if typeof(key) == TYPE_INT:
			def.goals[key] = maxi(3, int(def.goals[key] / 2))
	def.moves += ceili(float(hp_sum) * float(oc["moves_per_hp"]))
	_add_carpet_layers(def, rng, d, oc)
	_add_generic_obstacle_layers(def, rng, d, oc)


func _add_generic_obstacle_layers(def: LevelDef, rng: RandomNumberGenerator, d: float, obstacle_cfg: Dictionary) -> void:
	var chance: float = float(obstacle_cfg.get("extra_layer_chance", 0.0))
	if chance <= 0.0:
		return
	var configured: Dictionary = obstacle_cfg.get("kinds", {})
	var existing: Array = def.obstacles.duplicate(true)
	for base in existing:
		if rng.randf() >= chance:
			continue
		var pos: Array = base.get("cell", [])
		if pos.size() < 2:
			continue
		var current_cell := Vector2i(int(pos[0]), int(pos[1]))
		var current_kinds: Array = []
		for placed in def.obstacles:
			if placed.get("cell", []) == pos:
				current_kinds.append(str(placed.get("kind", "")))
		var eligible: Array = []
		for candidate in _registry.available_at(def.id):
			var kind: String = str(candidate)
			if kind == "carpet" or not configured.has(kind) or not _registry.can_layer(kind):
				continue
			if not bool(_registry.get_definition(kind).get("runtime_supported", false)):
				continue
			var compatible: bool = true
			for previous in current_kinds:
				if not _registry.is_compatible(previous, kind):
					compatible = false
					break
			if compatible:
				eligible.append(kind)
		if eligible.is_empty():
			continue
		var selected: String = str(eligible[rng.randi_range(0, eligible.size() - 1)])
		var hp_range: Array = configured[selected].get("hp", [1, 1])
		var hp_min: int = int(hp_range[0])
		var hp_max: int = maxi(hp_min, roundi(lerpf(float(hp_range[0]), float(hp_range[1]), d)))
		var hp: int = rng.randi_range(hp_min, hp_max)
		def.obstacles.append({"cell": [current_cell.x, current_cell.y], "kind": selected, "hp": hp, "color": -1, "layer": "stack"})
		def.goals[selected] = int(def.goals.get(selected, 0)) + 1
		def.moves += ceili(float(hp) * float(obstacle_cfg.get("moves_per_hp", 0.7)))


func _add_carpet_layers(def: LevelDef, rng: RandomNumberGenerator, d: float, obstacle_cfg: Dictionary) -> void:
	if not _registry.has_obstacle("carpet") or def.id < int(_registry.get_definition("carpet").get("unlock_level", 1)):
		return
	var candidates: Array = []
	for obstacle in def.obstacles:
		var kind: String = str(obstacle.get("kind", ""))
		if kind == "carpet" or not _registry.is_compatible(kind, "carpet"):
			continue
		if rng.randf() < lerpf(0.08, 0.30, d):
			candidates.append(obstacle)
	for obstacle in candidates:
		var hp: int = 1 if d < 0.7 else 2
		def.obstacles.append({"cell": obstacle["cell"].duplicate(), "kind": "carpet", "hp": hp, "color": -1, "layer": "underlay"})
		def.goals["carpet"] = int(def.goals.get("carpet", 0)) + 1
		def.moves += ceili(float(hp) * float(obstacle_cfg.get("moves_per_hp", 0.7)))
