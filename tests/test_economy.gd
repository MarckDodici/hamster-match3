extends RefCounted


func run(t: TestHelper) -> void:
	var eco: EconomyManager = EconomyManager.from_files()
	var p := PlayerProfile.new()
	eco.init_profile(p)
	t.check(p.lives == 5 and p.coins == 100, "profilo nuovo: vite e monete iniziali")

	# vite con recupero temporale
	eco.consume_life(p, 1000.0)
	t.eq(p.lives, 4, "vita consumata")
	t.eq(eco.refresh_lives(p, 1900.0), 4, "nessun recupero prima del tempo")
	t.eq(eco.seconds_to_next_life(p, 1900.0), 900, "secondi alla prossima vita")
	t.eq(eco.refresh_lives(p, 2800.0), 5, "vita recuperata")
	for i in 5:
		eco.consume_life(p, 5000.0)
	t.check(not eco.can_start_level(p, 5000.0), "senza vite non si parte")
	t.eq(eco.refresh_lives(p, 4000.0), 0, "orologio indietro: nessun guadagno")
	t.check(eco.can_start_level(p, 5000.0 + 1800.0), "vita recuperata col tempo")

	# monete
	var q := PlayerProfile.new()
	eco.init_profile(q)
	t.check(not eco.spend_coins(q, 101) and q.coins == 100, "monete insufficienti")
	var gen: LevelGenerator = LevelGenerator.from_files()
	var def: LevelDef = gen.generate(5)
	var out: Dictionary = eco.on_level_end(q, {"won": true, "first_time": true}, def, 0.0)
	t.check(out["coins"] > 0 and q.coins == 100 + out["coins"], "monete per la vittoria")
	var lost: Dictionary = eco.on_level_end(q, {"won": false, "first_time": false}, def, 10.0)
	t.check(lost["life_lost"] and q.lives == 4, "vita persa alla sconfitta")
	t.check(eco.on_level_end(q, {}, def, 0.0).is_empty(), "esito vuoto ignorato")

	# evento moltiplicatore
	var cfg: Dictionary = ConfigLoader.load_dict("res://resources/configuration/economy.json")
	cfg["events"] = [{"id": "x2", "type": "coin_multiplier", "start": 100.0, "end": 200.0, "multiplier": 2.0}]
	var eco2 := EconomyManager.new(cfg, RewardManager.from_files())
	var a := PlayerProfile.new()
	var b := PlayerProfile.new()
	var base: int = eco2.on_level_end(a, {"won": true, "first_time": false}, def, 0.0)["coins"]
	var dbl: int = eco2.on_level_end(b, {"won": true, "first_time": false}, def, 150.0)["coins"]
	t.check(dbl == base * 2, "evento doppie monete")

	# negozio a monete e limite gadget
	var s := PlayerProfile.new()
	s.coins = 5000
	s.gadgets["hammer"] = 3
	var r: Dictionary = eco.buy_with_coins(s, "gadget_hammer")
	t.check(not r["ok"] and s.coins == 5000, "gadget al limite: nessun addebito")
	t.check(eco.buy_with_coins(s, "bomb")["ok"] and s.inventory["bomb"] == 1 and s.coins == 4850, "acquisto booster con monete")
	t.check(not eco.buy_with_coins(s, "inesistente")["ok"], "oggetto sconosciuto")

	# mosse extra dopo sconfitta
	var bd: BoardState = TestHelper.board_from([[1, 2, 1, 2], [2, 1, 2, 1], [0, 0, 1, 0], [3, 2, 3, 2]])
	var e := GameEngine.new()
	e.setup(bd, TestHelper.ScriptedSource.new([4, 5, 6, 7]), 1, {9: 5})
	e.try_swap(Vector2i(2, 2), Vector2i(3, 2))
	t.eq(e.state, GameEngine.State.LOST, "partita persa")
	var m := PlayerProfile.new()
	m.coins = 500
	t.check(not eco.buy_extra_moves(m, e)["ok"] and m.coins == 500, "mosse extra: monete insufficienti")
	m.coins = 1000
	t.check(eco.buy_extra_moves(m, e)["ok"], "mosse extra acquistate")
	t.check(e.state == GameEngine.State.PLAYING and e.moves_left == 5 and m.coins == 100, "partita ripresa con +5 mosse")

	# ricompensa giornaliera
	var d := PlayerProfile.new()
	t.check(eco.claim_daily(d, 100)["ok"], "prima giornaliera")
	t.eq(eco.claim_daily(d, 100)["reason"], "already_claimed", "una volta al giorno")
	t.eq(eco.claim_daily(d, 101)["streak"], 1, "giorni consecutivi")
	t.eq(eco.claim_daily(d, 105)["streak"], 0, "serie interrotta: si riparte")
	t.eq(eco.claim_daily(d, 50)["reason"], "clock_back", "orologio indietro")
	for day in range(106, 112):
		eco.claim_daily(d, day)
	t.eq(eco.claim_daily(d, 112)["streak"], 7, "ottavo giorno consecutivo (giro del calendario)")

	# pass stagionale
	var sp := PlayerProfile.new()
	t.eq(eco.claim_season_tier(sp, 1, "free")["reason"], "tier_not_reached", "tier non raggiunto")
	sp.season_xp = 100
	t.check(eco.claim_season_tier(sp, 2, "free")["ok"], "tier gratuito")
	t.eq(eco.claim_season_tier(sp, 2, "free")["reason"], "already_claimed", "tier gia' ritirato")
	t.eq(eco.claim_season_tier(sp, 1, "premium")["reason"], "pass_not_owned", "premium richiede il pass")
	sp.owned_products.append("season_pass_s1")
	t.check(eco.claim_season_tier(sp, 1, "premium")["ok"], "tier premium con pass")

	# offerte: facoltative, con cooldown, indipendenti da prestazioni/spesa
	var o1 := PlayerProfile.new()
	o1.highest_unlocked = 20
	var o2 := PlayerProfile.new()
	o2.highest_unlocked = 20
	o2.stats.consecutive_losses = 9
	o2.coins = 0
	t.eq(eco.next_offer(o1, 0.0), eco.next_offer(o2, 0.0), "offerta indipendente da sconfitte e monete")
	eco.mark_offer_shown(o1, 0.0)
	t.eq(eco.next_offer(o1, 100.0), "", "cooldown offerta")
	t.check(eco.next_offer(o1, 90000.0) != "", "offerta di nuovo dopo il cooldown")
	t.eq(eco.next_offer(PlayerProfile.new(), 0.0), "", "nessuna offerta ai livelli iniziali")
