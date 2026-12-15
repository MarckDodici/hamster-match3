class_name PurchaseProvider
extends RefCounted
## Interfaccia sostituibile (MOCK, Google Play Billing, StoreKit).
## purchase() -> {"ok", "transaction_id", "product_id", "error"}; restore() -> [{"product_id", "transaction_id"}]


func mode_name() -> String:
	return "NONE"


func is_simulated() -> bool:
	return false


func purchase(_product: Dictionary, _request_id: String) -> Dictionary:
	return {"ok": false, "error": "not_implemented"}


func restore() -> Array:
	return []
