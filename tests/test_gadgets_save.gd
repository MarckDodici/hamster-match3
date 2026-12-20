extends RefCounted


func _engine() -> GameEngine:
	var b: BoardState = TestHelper.board_from([
		[1, 2, 1, 2],
		[2, 1, 2, 1],
		[0, 0, 1, 0],
		[3, 2, 3, 2]])
	var e := GameEngine.new()
	e.setup(b, TestHelper.ScriptedSource.new([4, 5, 6, 7]), 5, {9: 1})
	return e


func run(t: TestHelper) -> void:
	var gm := GadgetManager.new()
	var p := PlayerProfile.new()
	for k in p.gadgets.keys():
		p.gadgets[k] = 2

	var e: GameEngine = _engine()
	var r: Dictionary = gm.use(p, e, "hammer", {"cell": Vector2i(0, 0)})
	t.check(r["ok"], "martello")
	t.eq(e.moves_left, 5, "martello non consuma mosse")
	t.eq(p.gadgets["hammer"], 1, "inventario decrementato")
	r = gm.use(p, e, "hammer", {"cell": Vector2i(9, 9)})
	t.check(not r["ok"] and p.gadgets["hammer"] == 1, "uso non valido non consuma il gadget")

	e = _engine()
	t.check(gm.use(p, e, "row_cleaner", {"row": 3})["ok"], "pulitore orizzontale")
	e = _engine()
	t.check(gm.use(p, e, "col_cleaner", {"col": 1})["ok"], "pulitore verticale")
	t.eq(e.moves_left, 5, "pulitori senza mosse")

	e = _engine()
	var sorted_before: Array = Array(e.board.tiles)
	sorted_before.sort()
	t.check(gm.use(p, e, "shuffle")["ok"], "rimescolamento")
	var sorted_after: Array = Array(e.board.tiles)
	sorted_after.sort()
	t.check(sorted_before == sorted_after and e.moves_left == 5, "rimescolamento conserva tessere e mosse")

	e = _engine()
	t.check(gm.use(p, e, "move", {"a": Vector2i(0, 0), "b": Vector2i(1, 0)})["ok"], "spostamento")
	t.eq(e.board.get_tile(Vector2i(0, 0)), 2, "tessera spostata")
	t.eq(e.moves_left, 5, "spostamento senza mosse")
	t.check(not gm.use(p, e, "move", {"a": Vector2i(0, 0), "b": Vector2i(2, 2)})["ok"], "spostamento non adiacente rifiutato")

	var empty := PlayerProfile.new()
	e = _engine()
	r = gm.use(empty, e, "hammer", {"cell": Vector2i(0, 0)})
	t.check(not r["ok"] and r["reason"] == "no_gadget", "senza gadget")

	# power-up iniziali
	var b: BoardState = BoardState.new(5, 5)
	RefillSystem.new().fill_initial(b, StandardTileSource.new(3, 5))
	var placed: Array = StartBoosters.place(b, {"bomb": 1, "rocket": 1, "special": 1}, 7, true)
	t.eq(placed.size(), 3, "tre power-up piazzati")
	var golden: int = 0
	for c in placed:
		if c["special"] == SpecialType.GOLDEN:
			golden += 1
	t.eq(golden, 1, "criceto speciale dorato se attivo")
	t.check(not MatchDetector.new().has_any_match(b), "nessun match dopo il piazzamento")

	# salvataggio
	var mem := MemorySaveBackend.new()
	var sm := SaveManager.new(mem)
	var prof := PlayerProfile.new()
	prof.player_id = 42
	prof.wins_total = 11
	prof.win_streak = 4
	prof.completed[7] = {"wins": 2, "best_moves_left_ratio": 0.4, "stars": 1}
	prof.attempts[7] = 3
	prof.gadgets["hammer"] = 2
	prof.unlocks.append("character:hamster_explorer")
	prof.stats.recent = [1, 0, 1]
	t.check(sm.save_profile(prof), "salvataggio")
	var loaded: PlayerProfile = sm.load_profile()
	t.check(loaded.to_dict() == prof.to_dict(), "salvataggio e caricamento coincidono")
	var exported: String = sm.export_json(prof)
	t.check(sm.import_json(exported).to_dict() == prof.to_dict(), "esportazione/ripristino")
	t.check(sm.import_json("non json") == null, "import non valido rifiutato")
	t.check(SaveManager.migrate({"version": 99}).is_empty(), "versione futura rifiutata")
	var old: Dictionary = SaveManager.migrate({"wins_total": 5})
	t.eq(old["version"], 1, "migrazione v0 -> v1")
	sm.save_profile(prof) # il backup contiene il salvataggio precedente
	mem.text = "{rotto"
	t.eq(sm.load_profile().player_id, 42, "ripristino dal backup se il file e' corrotto")

	# sessione: nessuna doppia assegnazione
	var save := SaveManager.new(MemorySaveBackend.new())
	var ls: LevelSession = LevelSession.from_files(save)
	var gen: LevelGenerator = LevelGenerator.from_files()
	var pl := PlayerProfile.new()
	var eng: GameEngine = ls.start(pl, gen.generate(5), RngFactory.Mode.ADAPTIVE)
	t.eq(pl.attempts[5], 1, "tentativo registrato")
	t.check(ls.finish().is_empty(), "finish ignorato a livello in corso")
	for k in eng.goals:
		eng.goals[k] = 0
	eng.state = GameEngine.State.WON
	var out: Dictionary = ls.finish()
	t.check(out["won"] and out["first_time"], "vittoria registrata")
	t.eq(pl.wins_total, 1, "una sola vittoria")
	t.check(ls.finish().is_empty(), "nessuna doppia assegnazione")
	t.eq(save.load_profile().wins_total, 1, "esito salvato")
