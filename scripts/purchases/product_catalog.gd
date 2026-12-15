class_name ProductCatalog
extends RefCounted
## Catalogo prodotti configurabile. ID stabili e univoci. Il prezzo qui e' solo di riferimento (il negozio reale fornisce il suo).

var mode: String = "MOCK"
var allow_mock_in_release: bool = false
var _products: Dictionary = {}
var _errors: Array = []


func _init(data: Dictionary = {}) -> void:
	mode = str(data.get("mode", "MOCK"))
	allow_mock_in_release = bool(data.get("allow_mock_in_release", false))
	for p in data.get("products", []):
		var id: String = str(p.get("id", ""))
		if id == "" or _products.has(id):
			_errors.append("id_invalid_or_duplicate:" + id)
			continue
		if not ["consumable", "permanent"].has(p.get("type", "")):
			_errors.append("type_invalid:" + id)
		if p.get("contents", {}).is_empty():
			_errors.append("no_contents:" + id)
		if float(p.get("price", {}).get("amount", -1.0)) < 0.0:
			_errors.append("price_invalid:" + id)
		_products[id] = p


static func from_files(path: String = "res://resources/configuration/shop_catalog.json") -> ProductCatalog:
	return ProductCatalog.new(ConfigLoader.load_dict(path))


func has(id: String) -> bool:
	return _products.has(id)


func get_product(id: String) -> Dictionary:
	return _products.get(id, {})


func ids() -> Array:
	return _products.keys()


func errors() -> Array:
	return _errors
