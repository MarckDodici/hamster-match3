class_name GooglePlayPurchaseProvider
extends PurchaseProvider
## SEGNAPOSTO: da implementare con il plugin Google Play Billing. Non simula nulla: ogni acquisto fallisce.


func mode_name() -> String:
	return "GOOGLE_PLAY"


func purchase(_product: Dictionary, _request_id: String) -> Dictionary:
	return {"ok": false, "error": "not_implemented"}
