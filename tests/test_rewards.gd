extends RefCounted
## Serie di vittorie consecutive: bonus serie (3), sfera dorata (10), perdita alla prima sconfitta.


func run(t: TestHelper) -> void:
	var rm := RewardManager.from_files()
	var p := PlayerProfile.new()
	t.check(not rm.boost_active(p) and not rm.golden_active(p), "serie: all'inizio nessun bonus")
	t.eq(rm.start_level(p), 0, "serie: nessuna mossa bonus all'inizio")
	t.check(rm.start_items(p).is_empty(), "serie: nessun power-up gratuito all'inizio")
	for i in 2:
		rm.on_win(p, i + 1, 0.1, 1, true)
	t.check(not rm.boost_active(p), "serie: a 2 vittorie niente bonus")
	t.eq(rm.next_milestone(p)["target"], 3, "serie: prossimo traguardo 3")

	var o3: Dictionary = rm.on_win(p, 3, 0.1, 1, true)
	t.check(o3["boost_unlocked"] and rm.boost_active(p), "serie: a 3 vittorie il bonus si attiva")
	t.eq(rm.start_level(p), 3, "serie: +3 mosse")
	t.eq(rm.start_level(p), 3, "serie: le mosse bonus non si consumano (valgono a ogni partita)")
	var items: Dictionary = rm.start_items(p)
	t.check(items.get("rocket", 0) == 1 and items.get("special", 0) == 1 and not items.has("bomb"), "serie: razzo e sfera (niente bomba)")
	t.check(int(p.inventory["rocket"]) == 0 and int(p.inventory["special"]) == 0, "serie: l'inventario non viene toccato")
	t.eq(rm.next_milestone(p)["target"], 10, "serie: prossimo traguardo 10")

	var no_reward: bool = true
	for i in range(4, 10):
		var o: Dictionary = rm.on_win(p, i, 0.1, 1, true)
		if o["boost_unlocked"] or o["golden_unlocked"]:
			no_reward = false
	t.check(no_reward, "serie: da 4 a 9 vittorie nessun premio nuovo")
	t.check(not rm.golden_active(p), "serie: a 9 vittorie non c'e' ancora la sfera dorata")

	var o10: Dictionary = rm.on_win(p, 10, 0.1, 1, true)
	t.check(o10["golden_unlocked"] and rm.golden_active(p), "serie: a 10 vittorie consecutive la sfera diventa dorata")
	t.eq(rm.next_milestone(p)["target"], 0, "serie: traguardi completati")

	# alla prima sconfitta si perde tutto
	var l: Dictionary = rm.on_loss(p)
	t.check(l["streak_lost"] and l["boost_lost"] and l["golden_lost"], "sconfitta: serie, bonus e dorata perduti")
	t.eq(l["streak_before"], 10, "sconfitta: registra la serie persa")
	t.eq(p.win_streak, 0, "sconfitta: serie azzerata")
	t.check(not rm.boost_active(p) and not rm.golden_active(p), "sconfitta: nessun bonus attivo")
	t.eq(rm.start_level(p), 0, "sconfitta: niente mosse bonus")
	t.check(rm.start_items(p).is_empty(), "sconfitta: niente power-up gratuiti")
	var again: Dictionary = rm.on_loss(p)
	t.check(not again["streak_lost"] and not again["boost_lost"], "sconfitta senza serie: nulla da perdere")

	# booster scelti prima della partita e gadget
	p.inventory["rocket"] = 1
	t.check(rm.use_booster(p, "rocket"), "booster: consumato dall'inventario")
	t.check(not rm.use_booster(p, "rocket"), "booster: esaurito")
	t.eq(rm.grant_gadget(p, "hammer", 5), 3, "gadget: limite di inventario")
	var cfg: Dictionary = rm.config()
	t.eq(int(cfg["gadgets"]["prices"]["hammer"]), 600, "gadget: prezzo martello")

	# una sola stella per livello e salvataggi vecchi
	t.eq(ProgressionManager.from_files().stars_for(0.9), 1, "stelle: sempre una")
	var old := PlayerProfile.from_dict({"completed": {"5": {"wins": 2, "best_moves_left_ratio": 0.5, "stars": 3}}})
	t.eq(old.completed[5]["stars"], 1, "stelle: i salvataggi con 3 stelle diventano 1")

	# livello giocatore
	var eco := EconomyManager.from_files()
	var xp := PlayerProfile.new()
	t.eq(eco.xp_info(xp)["level"], 1, "xp: livello 1 all'inizio")
	xp.xp = eco.xp_needed(1)
	t.eq(eco.xp_info(xp)["level"], 2, "xp: passaggio al livello 2")
	t.eq(eco.xp_info(xp)["xp"], 0, "xp: riparte da zero nel nuovo livello")
