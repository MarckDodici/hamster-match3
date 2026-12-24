extends RefCounted
## Difficolta' preimpostate (deterministiche), forme dei tabelloni e riduzione delle mosse.


func run(t: TestHelper) -> void:
	var gen: LevelGenerator = LevelGenerator.from_files()
	var cfg: Dictionary = gen.config()

	# i primi livelli sono sempre normali; assegnazione deterministica
	var normal_first: bool = true
	for id in range(1, int(cfg["presets"]["free_levels"]) + 1):
		if DifficultyPreset.of(cfg, id) != DifficultyPreset.NORMAL:
			normal_first = false
	t.check(normal_first, "difficolta': i primi livelli sono normali")
	var counts: Dictionary = {"normal": 0, "hard": 0, "very_hard": 0, "super_hard": 0}
	var deterministic: bool = true
	var super_pairs: int = 0
	var run: int = 0
	var max_run: int = 0
	var prev: String = ""
	for id in range(11, 3011):
		var p: String = DifficultyPreset.of(cfg, id)
		if p != DifficultyPreset.of(cfg, id):
			deterministic = false
		counts[p] += 1
		if p == DifficultyPreset.SUPER_HARD and prev == DifficultyPreset.SUPER_HARD:
			super_pairs += 1
		run = run + 1 if p != DifficultyPreset.NORMAL else 0
		max_run = maxi(max_run, run)
		prev = p
	t.check(deterministic, "difficolta': assegnazione deterministica")
	t.eq(super_pairs, 0, "difficolta': mai due super difficili di fila")
	t.check(max_run <= 2, "difficolta': dopo due livelli impegnativi ne arriva uno normale (respiro)")
	t.check(counts["normal"] > 1600 and counts["normal"] < 2300, "difficolta': normali la maggioranza")
	t.check(counts["hard"] > 450 and counts["hard"] < 900, "difficolta': difficili presenti")
	t.check(counts["very_hard"] > 150 and counts["very_hard"] < 500, "difficolta': molto difficili presenti")
	t.check(counts["super_hard"] > 40 and counts["super_hard"] < 200, "difficolta': super difficili rare")
	t.check(DifficultyPreset.of(cfg, 20) != DifficultyPreset.VERY_HARD and DifficultyPreset.of(cfg, 20) != DifficultyPreset.SUPER_HARD, "difficolta': le classi piu' dure si sbloccano gradualmente")

	# la classe mostrata e' quella misurata dal generatore e coincide con quella del livello
	var classes_match: bool = true
	for id in range(1, 301):
		var dd: LevelDef = gen.generate(id)
		if dd.preset != dd.difficulty_class or not DifficultyPreset.ORDER.has(dd.preset):
			classes_match = false
	t.check(classes_match, "difficolta': preset = classe di difficolta' del livello")

	# tutte le 85 meccaniche compaiono, dalle piu' facili (livelli bassi) alle piu' difficili (livelli alti)
	var reg := MechanicDefinitionRegistry.new()
	var first: Dictionary = {}
	for id in range(1, 2600):
		for m in gen.generate(id).mechanics:
			if not first.has(str(m["id"])):
				first[str(m["id"])] = id
	var ids: Array = cfg["mechanic_generation"]["pool"]
	var all_seen: bool = true
	for mid in ids:
		if not first.has(str(mid)):
			all_seen = false
	t.check(all_seen and ids.size() == 85, "meccaniche: tutte le 85 compaiono nei livelli generati")
	var by_weight: Array = ids.duplicate()
	by_weight.sort_custom(func(a: String, b: String) -> bool: return float(reg.get_definition(a).get("difficulty_weight", 1.0)) < float(reg.get_definition(b).get("difficulty_weight", 1.0)))
	var easy_avg: float = 0.0
	var hard_avg: float = 0.0
	for k in 10:
		easy_avg += float(first.get(str(by_weight[k]), 0)) / 10.0
		hard_avg += float(first.get(str(by_weight[by_weight.size() - 1 - k]), 0)) / 10.0
	t.check(easy_avg < hard_avg, "meccaniche: le piu' facili appaiono prima delle piu' difficili")

	# livelli: preset presente, mosse sensate, stessa definizione a ogni generazione
	var same: bool = true
	var moves_ok: bool = true
	for id in range(1, 400):
		var a: LevelDef = gen.generate(id)
		var b: LevelDef = gen.generate(id)
		if a.to_dict() != b.to_dict():
			same = false
		if a.moves < int(cfg["presets"]["min_moves"]) or a.moves > 80:
			moves_ok = false
	t.check(same, "livelli: generazione deterministica")
	t.check(moves_ok, "livelli: numero di mosse sensato")

	# forme: tutte presenti, entro 10x10, senza celle isolate
	var shapes: Dictionary = ConfigLoader.load_dict("res://resources/levels/shapes.json")
	var shapes_ok: bool = true
	for name in shapes:
		var rows: Array = shapes[name]
		if rows.size() > 10 or rows.size() < 3:
			shapes_ok = false
		var w: int = String(rows[0]).length()
		for y in rows.size():
			var row: String = rows[y]
			if row.length() != w or w > 10:
				shapes_ok = false
			for x in row.length():
				if row[x] != "#":
					continue
				var linked: bool = false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if ny >= 0 and ny < rows.size() and nx >= 0 and nx < w and String(rows[ny])[nx] == "#":
						linked = true
				if not linked:
					shapes_ok = false
	t.check(shapes_ok, "forme: dimensioni <= 10x10, righe uniformi, nessuna cella isolata")
	var pools_ok: bool = true
	for tier in cfg["shape_pools"]:
		for name in cfg["shape_pools"][tier]:
			if not shapes.has(name) and not ShapeGenerator.TEMPLATES.has(name):
				pools_ok = false
	t.check(pools_ok, "forme: tutte le forme dei pool esistono")
	t.check(shapes.size() >= 20, "forme: almeno 20 forme diverse")
