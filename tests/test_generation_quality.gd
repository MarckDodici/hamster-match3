extends RefCounted
## Qualita' della generazione: rimescolamento veloce, barriera davanti ai punti di sblocco, schemi leggibili.


func run(t: TestHelper) -> void:
	var gen: LevelGenerator = LevelGenerator.from_files()
	var sm := ShuffleManager.new()

	# rimescolamento forzato: sempre una mossa valida, senza tris, con pochi tentativi
	var all_ok: bool = true
	var max_attempts: int = 0
	for id in range(100, 4100, 40):
		var def: LevelDef = gen.generate(id)
		var board: BoardState = gen.build_board(def)
		var r: Dictionary = sm.ensure_playable(board, id, true)
		if not r["ok"] or MatchDetector.new().has_any_match(board) or not sm.has_valid_move(board):
			all_ok = false
		max_attempts = maxi(max_attempts, int(r["attempts"]))
	t.check(all_ok, "rimescolamento: sempre una mossa valida e nessun tris")
	t.check(max_attempts <= 12, "rimescolamento: pochi tentativi (nessun blocco)")

	# barriera: le casse stanno vicino al punto di sblocco dell'area bloccata
	var with_gate: int = 0
	var near: int = 0
	for id in range(501, 3000):
		var def2: LevelDef = gen.generate(id)
		var gate: Array = def2.special.get("gate_cell", [])
		if gate.size() < 2:
			continue
		var crates: Array = []
		for o in def2.obstacles:
			if str(o["kind"]) == "crate":
				crates.append(o)
		if crates.size() < 3:
			continue
		with_gate += 1
		var total_dist: float = 0.0
		for o in crates:
			total_dist += float(absi(int(o["cell"][0]) - int(gate[0])) + absi(int(o["cell"][1]) - int(gate[1])))
		if total_dist / float(crates.size()) <= 4.5:
			near += 1
	t.check(with_gate > 20, "barriera: ci sono livelli con area bloccata e casse")
	t.check(near * 10 >= with_gate * 8, "barriera: le casse sono concentrate vicino al punto di sblocco")

	# la zona libera iniziale non e' mai troppo piccola
	var roomy: bool = true
	for id in range(1, 3000, 7):
		var d3: LevelDef = gen.generate(id)
		var cells: int = 0
		for r2 in d3.shape_rows:
			cells += String(r2).count("#")
		cells -= d3.special.get("locked_cells", []).size()
		for o in d3.obstacles:
			if str(o["kind"]) != "carpet":
				cells -= 1
		cells -= d3.mechanics.size()
		if cells < 14:
			roomy = false
	t.check(roomy, "livelli: area giocabile iniziale sempre sufficiente")
