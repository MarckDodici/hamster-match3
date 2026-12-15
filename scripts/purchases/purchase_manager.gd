class_name PurchaseManager
extends RefCounted
## Acquisti indipendenti da negozio ed economia: catalogo + provider + registro transazioni + consegna (Callable).
## validate(profile, contents) -> String ("" = ok); deliver(profile, contents) -> bool.
## Registro: pending -> delivered (recover_pending completa le consegne interrotte). Nessuna doppia assegnazione.

const DEMO_NOTICE := "ACQUISTO DIMOSTRATIVO: nessun pagamento reale."

var _catalog: ProductCatalog
var _provider: PurchaseProvider
var _validate: Callable
var _deliver: Callable


func _init(catalog: ProductCatalog, provider: PurchaseProvider, validate: Callable, deliver: Callable) -> void:
	_catalog = catalog
	_provider = provider
	_validate = validate
	_deliver = deliver


## null se la modalita' non e' disponibile (es. MOCK in build di rilascio).
static func create_provider(mode: String, allow_mock_in_release: bool = false, release: bool = OS.has_feature("release")) -> PurchaseProvider:
	if mode == "MOCK":
		return null if (release and not allow_mock_in_release) else MockPurchaseProvider.new()
	if mode == "GOOGLE_PLAY":
		return GooglePlayPurchaseProvider.new()
	return null


func mode() -> String:
	return _provider.mode_name()


func is_simulated() -> bool:
	return _provider.is_simulated()


func purchase(profile: PlayerProfile, product_id: String, now: float) -> Dictionary:
	if not _catalog.has(product_id):
		return _err("unknown_product")
	var product: Dictionary = _catalog.get_product(product_id)
	if product["type"] == "permanent" and profile.owned_products.has(product_id):
		return _err("already_owned")
	var e: String = _validate.call(profile, product["contents"])
	if e != "":
		return _err(e)
	var request_id: String = "req-%d-%d" % [profile.player_id, profile.purchase_seq]
	profile.purchase_seq += 1
	var receipt: Dictionary = _provider.purchase(product, request_id)
	if not receipt["ok"]:
		return _err(str(receipt.get("error", "provider_error")))
	var tx: String = str(receipt["transaction_id"])
	var idx: int = _find(profile, tx)
	if idx >= 0 and profile.transactions[idx]["state"] == "delivered":
		return _err("duplicate_transaction")
	if idx < 0:
		profile.transactions.append({"request_id": request_id, "transaction_id": tx, "product_id": product_id,
			"state": "pending", "simulated": _provider.is_simulated(), "time": now, "restored": false})
		idx = profile.transactions.size() - 1
	if not _deliver.call(profile, product["contents"]):
		return _err("delivery_failed")
	if product["type"] == "permanent" and not profile.owned_products.has(product_id):
		profile.owned_products.append(product_id)
	profile.transactions[idx]["state"] = "delivered"
	var simulated: bool = _provider.is_simulated()
	return {"ok": true, "error": "", "simulated": simulated, "status": "delivered_simulated" if simulated else "delivered",
		"transaction_id": tx, "notice": DEMO_NOTICE if simulated else ""}


## Ripristina i prodotti permanenti (mai i consumabili). Ritorna il numero di prodotti ripristinati.
func restore(profile: PlayerProfile, now: float) -> int:
	var n: int = 0
	for r in _provider.restore():
		var pid: String = str(r["product_id"])
		if not _catalog.has(pid) or profile.owned_products.has(pid):
			continue
		var product: Dictionary = _catalog.get_product(pid)
		if product["type"] != "permanent" or not _deliver.call(profile, product["contents"]):
			continue
		profile.owned_products.append(pid)
		if _find(profile, str(r["transaction_id"])) < 0:
			profile.transactions.append({"request_id": "restore", "transaction_id": str(r["transaction_id"]), "product_id": pid,
				"state": "delivered", "simulated": _provider.is_simulated(), "time": now, "restored": true})
		n += 1
	return n


## Completa le consegne rimaste "pending" (es. chiusura improvvisa). Ritorna quante ne ha completate.
func recover_pending(profile: PlayerProfile) -> int:
	var n: int = 0
	for tx in profile.transactions:
		if tx["state"] != "pending" or not _catalog.has(tx["product_id"]):
			continue
		var product: Dictionary = _catalog.get_product(tx["product_id"])
		if _deliver.call(profile, product["contents"]):
			if product["type"] == "permanent" and not profile.owned_products.has(tx["product_id"]):
				profile.owned_products.append(tx["product_id"])
			tx["state"] = "delivered"
			n += 1
	return n


func _find(profile: PlayerProfile, tx_id: String) -> int:
	for i in profile.transactions.size():
		if profile.transactions[i]["transaction_id"] == tx_id:
			return i
	return -1


func _err(code: String) -> Dictionary:
	return {"ok": false, "error": code, "simulated": _provider.is_simulated(), "status": "failed", "transaction_id": "", "notice": ""}
