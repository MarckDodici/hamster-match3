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
	var prev: String = ""
	for id in range(11, 3011):
		var p: String = DifficultyPreset.of(cfg, id)
		if p != DifficultyPreset.of(cfg, id):
			deterministic = false
		counts[p] += 1
		if p == DifficultyPreset.SUPER_HARD and prev == DifficultyPreset.SUPER_HARD:
			super_pairs += 1
		prev = p
	t.check(deterministic, "difficolta': assegnazione deterministica")
	t.eq(super_pairs, 0, "difficolta': mai due super difficili di fila")
	t.check(counts["normal"] > 1300 and counts["normal"] < 1900, "difficolta': frequenza normale circa 55%")
	t.check(counts["hard"] > 650 and counts["hard"] < 1050, "difficolta': frequenza difficile circa 28%")
	t.check(counts["very_hard"] > 200 and counts["very_hard"] < 520, "difficolta': frequenza molto difficile circa 12%")
	t.check(counts["super_hard"] > 60 and counts["super_hard"] < 260, "difficolta': frequenza super difficile circa 5%")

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
