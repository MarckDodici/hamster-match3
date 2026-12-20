class_name UiText
extends RefCounted
## Testi italiani dell'interfaccia.

const COLOR_NAMES := ["Rosso", "Giallo", "Verde", "Blu", "Viola", "Rosa"]
const OBSTACLE_NAMES := {"crate": "Casse", "color_crate": "Casse colorate", "cage": "Gabbie", "carpet": "Tappeti"}
const GADGET_NAMES := {"hammer": "Martello", "row_cleaner": "Pulitore riga", "col_cleaner": "Pulitore colonna", "shuffle": "Rimescolamento", "move": "Spostamento"}
const BOOSTER_NAMES := {"bomb": "Bomba", "rocket": "Razzo", "special": "Criceto speciale", "plane": "Volante"}
const ERRORS := {
	"unknown_product": "Prodotto sconosciuto", "already_owned": "Gia' posseduto", "gadget_cap": "Inventario gadget pieno",
	"duplicate_transaction": "Transazione gia' registrata", "delivery_failed": "Consegna non riuscita",
	"provider_failure": "Errore del servizio acquisti", "not_implemented": "Acquisti reali non ancora disponibili",
	"not_enough_coins": "Monete insufficienti", "unknown_item": "Oggetto sconosciuto", "already_claimed": "Gia' ritirato",
	"tier_not_reached": "Livello pass non raggiunto", "pass_not_owned": "Serve il pass stagionale", "clock_back": "Orologio del dispositivo incoerente",
	"not_allowed": "Non disponibile ora", "invalid_tier": "Premio non valido"}


static func goal_name(key: Variant) -> String:
	if typeof(key) == TYPE_INT:
		return COLOR_NAMES[key % COLOR_NAMES.size()]
	return OBSTACLE_NAMES.get(key, str(key))


static func contents(c: Dictionary) -> String:
	var parts: Array = []
	if c.has("coins"):
		parts.append("%d monete" % int(c["coins"]))
	if c.get("lives", "") == "refill":
		parts.append("vite al completo")
	for k in c.get("boosters", {}):
		parts.append("%d x %s" % [int(c["boosters"][k]), BOOSTER_NAMES.get(k, k)])
	for k in c.get("gadgets", {}):
		parts.append("%d x %s" % [int(c["gadgets"][k]), GADGET_NAMES.get(k, k)])
	if not c.get("flags", []).is_empty():
		parts.append("pass stagionale")
	return ", ".join(parts)


static func error(code: String) -> String:
	return ERRORS.get(code, code)
