extends RefCounted


func run(t: TestHelper) -> void:
	var rw: RewardManager = RewardManager.from_files()

	# bonus tre vittorie consecutive
	var p := PlayerProfile.new()
	p.inventory["bomb"] = 2
	var r: Dictionary
	for i in 2:
		r = rw.on_win(p, i + 1, 0.1, 1, true)
		t.check(not r["streak_bonus"], "nessun bonus prima della 3a vittoria")
	r = rw.on_win(p, 3, 0.1, 1, true)
	t.check(r["streak_bonus"], "bonus alla 3a vittoria")
	t.eq(p.bonus_moves, 3, "+3 mosse")
	t.check(p.streak_items["bomb"] == 1 and p.streak_items["rocket"] == 1 and p.streak_items["special"] == 1, "bomba, razzo, speciale")
	t.eq(rw.start_level(p), 3, "mosse bonus applicate")
	t.eq(rw.start_level(p), 0, "mosse bonus consumate una volta")

	# sconfitta: azzera serie e bonus, non l'inventario permanente
	rw.on_loss(p)
	t.eq(p.win_streak, 0, "serie azzerata")
	t.eq(p.bonus_moves, 0, "mosse bonus rimosse")
	t.check(p.streak_items["bomb"] == 0 and p.streak_items["rocket"] == 0 and p.streak_items["special"] == 0, "power-up bonus rimossi")
	t.eq(p.inventory["bomb"], 2, "inventario permanente intatto")
	for i in 2:
		r = rw.on_win(p, 10 + i, 0.1, 1, false)
		t.check(not r["streak_bonus"], "servono 3 nuove vittorie")
	r = rw.on_win(p, 12, 0.1, 1, false)
	t.check(r["streak_bonus"], "bonus di nuovo dopo 3 vittorie")

	# booster: prima quelli della serie
	t.check(rw.use_booster(p, "bomb"), "uso bomba serie")
	t.eq(p.streak_items["bomb"], 0, "bomba serie consumata")
	t.check(rw.use_booster(p, "bomb"), "poi inventario permanente")
	t.eq(p.inventory["bomb"], 1, "inventario decrementato")

	# Criceto Dorato
	var g := PlayerProfile.new()
	for i in 9:
		rw.on_win(g, i + 1, 0.1, 1, true)
	t.check(not rw.golden_active(g), "dorato non attivo a 9 vittorie")
	r = rw.on_win(g, 10, 0.1, 1, true)
	t.check(rw.golden_active(g) and r["golden_unlocked"], "dorato dopo 10 vittorie")
	rw.on_loss(g)
	t.check(not rw.golden_active(g), "dorato perso dopo sconfitta")
	rw.on_win(g, 11, 0.1, 1, false)
	rw.on_win(g, 12, 0.1, 1, false)
	t.check(not rw.golden_active(g), "dorato ancora perso dopo 2 vittorie")
	rw.on_win(g, 13, 0.1, 1, false)
	t.check(rw.golden_active(g), "dorato di nuovo dopo 3 vittorie")
	var early := PlayerProfile.new()
	rw.on_loss(early)
	t.check(not early.golden_lost, "sconfitta prima delle 10 vittorie non blocca il dorato")

	# limite inventario gadget
	var gp := PlayerProfile.new()
	t.eq(rw.grant_gadget(gp, "hammer", 5), 3, "gadget limitati dall'inventario")
	t.eq(rw.grant_gadget(gp, "hammer", 1), 0, "inventario pieno")

	# sblocchi
	var prog: ProgressionManager = ProgressionManager.from_files()
	var gen: LevelGenerator = LevelGenerator.from_files()
	var pr := PlayerProfile.new()
	var def10: LevelDef = gen.generate(10)
	pr.attempts[10] = 1
	var out: Dictionary = prog.complete(pr, def10, {"won": true, "moves_left_ratio": 0.3, "goal_completion": 1.0, "boosters_used": 0}, rw)
	t.check(out["unlocks"].has("character:hamster_explorer"), "sblocco livello 10")
	t.eq(pr.highest_unlocked, 11, "livello successivo sbloccato")
	out = prog.complete(pr, def10, {"won": true, "moves_left_ratio": 0.5, "goal_completion": 1.0, "boosters_used": 0}, rw)
	t.check(out["unlocks"].is_empty() and not out["first_time"], "sblocchi non ripetuti")
