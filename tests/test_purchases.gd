extends RefCounted


func _pm(provider: PurchaseProvider, eco: EconomyManager) -> PurchaseManager:
	return PurchaseManager.new(ProductCatalog.from_files(), provider, eco.validate_contents, eco.deliver_contents)


func run(t: TestHelper) -> void:
	var eco: EconomyManager = EconomyManager.from_files()
	var cat: ProductCatalog = ProductCatalog.from_files()
	t.check(cat.errors().is_empty() and cat.ids().size() == 9, "catalogo valido")

	var mock := MockPurchaseProvider.new()
	var pm: PurchaseManager = _pm(mock, eco)
	var p := PlayerProfile.new()
	eco.init_profile(p)
	var r: Dictionary = pm.purchase(p, "coins_small", 10.0)
	t.check(r["ok"] and r["simulated"] and r["status"] == "delivered_simulated", "acquisto simulato consegnato")
	t.check(String(r["notice"]).contains("DIMOSTRATIVO"), "avviso acquisto dimostrativo")
	t.eq(p.coins, 600, "monete consegnate")
	t.check(p.transactions.size() == 1 and p.transactions[0]["simulated"] and p.transactions[0]["state"] == "delivered", "transazione registrata come simulata")
	t.eq(pm.mode(), "MOCK", "modalita' MOCK")

	# permanente: una sola volta
	t.check(pm.purchase(p, "season_pass_s1", 11.0)["ok"] and p.owned_products.has("season_pass_s1"), "prodotto permanente")
	t.eq(pm.purchase(p, "season_pass_s1", 12.0)["error"], "already_owned", "permanente non riacquistabile")

	# protezione dalla doppia assegnazione (stessa transazione)
	var seq: int = p.purchase_seq
	p.purchase_seq = 0
	var coins_before: int = p.coins
	var dup: Dictionary = pm.purchase(p, "coins_small", 13.0)
	t.check(not dup["ok"] and dup["error"] == "duplicate_transaction" and p.coins == coins_before, "transazione duplicata ignorata")
	p.purchase_seq = seq + 1

	# limite gadget: nessuna transazione
	var g := PlayerProfile.new()
	eco.init_profile(g)
	g.gadgets["hammer"] = 3
	var tx_before: int = g.transactions.size()
	t.eq(pm.purchase(g, "gadget_hammer_pack", 1.0)["error"], "gadget_cap", "gadget al limite")
	t.eq(g.transactions.size(), tx_before, "nessuna transazione se non consegnabile")

	# errore del provider
	mock.fail_next = true
	var f := PlayerProfile.new()
	eco.init_profile(f)
	t.check(not pm.purchase(f, "coins_small", 1.0)["ok"] and f.coins == 100 and f.transactions.is_empty(), "errore provider: nessuna consegna")
	t.eq(pm.purchase(f, "non_esiste", 1.0)["error"], "unknown_product", "prodotto sconosciuto")

	# recupero consegna interrotta
	var rp := PlayerProfile.new()
	eco.init_profile(rp)
	rp.transactions.append({"request_id": "x", "transaction_id": "mock:x", "product_id": "coins_small", "state": "pending", "simulated": true, "time": 0.0, "restored": false})
	t.eq(pm.recover_pending(rp), 1, "consegna pending completata")
	t.eq(rp.coins, 600, "monete consegnate dal recupero")
	t.eq(pm.recover_pending(rp), 0, "nessuna doppia consegna")

	# ripristino permanenti (mai consumabili)
	var known: Array = [{"product_id": "season_pass_s1", "transaction_id": "mock:old"}, {"product_id": "coins_small", "transaction_id": "mock:old2"}]
	var pm2: PurchaseManager = _pm(MockPurchaseProvider.new(known), eco)
	var rs := PlayerProfile.new()
	eco.init_profile(rs)
	t.eq(pm2.restore(rs, 5.0), 1, "ripristinato solo il permanente")
	t.check(rs.owned_products.has("season_pass_s1") and rs.coins == 100, "consumabile non ripristinato")
	t.eq(pm2.restore(rs, 6.0), 0, "ripristino idempotente")

	# provider reale non implementato: nessuna finta transazione
	var pm3: PurchaseManager = _pm(GooglePlayPurchaseProvider.new(), eco)
	var gp := PlayerProfile.new()
	eco.init_profile(gp)
	var gr: Dictionary = pm3.purchase(gp, "coins_small", 1.0)
	t.check(not gr["ok"] and gp.coins == 100 and not gr["simulated"], "Google Play non implementato: nessun acquisto")

	# MOCK vietato nelle build di rilascio
	t.check(PurchaseManager.create_provider("MOCK", false, true) == null, "MOCK non disponibile in release")
	t.check(PurchaseManager.create_provider("MOCK", false, false) != null, "MOCK disponibile in sviluppo")

	# profilo con dati economici: salvataggio e caricamento
	var sm := SaveManager.new(MemorySaveBackend.new())
	sm.save_profile(p)
	t.check(sm.load_profile().to_dict() == p.to_dict(), "economia e transazioni persistono")
