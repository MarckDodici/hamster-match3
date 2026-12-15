class_name MockPurchaseProvider
extends PurchaseProvider
## Acquisti DIMOSTRATIVI: nessun pagamento, nessun server, nessuna chiave. Le transazioni sono marcate simulate.

var fail_next: bool = false
var _receipts: Array = []


func _init(known_receipts: Array = []) -> void:
	_receipts = known_receipts.duplicate(true)


func mode_name() -> String:
	return "MOCK"


func is_simulated() -> bool:
	return true


func purchase(product: Dictionary, request_id: String) -> Dictionary:
	if fail_next:
		fail_next = false
		return {"ok": false, "error": "provider_failure"}
	var tx: String = "mock:" + request_id
	if product["type"] == "permanent":
		_receipts.append({"product_id": product["id"], "transaction_id": tx})
	return {"ok": true, "transaction_id": tx, "product_id": product["id"]}


func restore() -> Array:
	return _receipts.duplicate(true)
