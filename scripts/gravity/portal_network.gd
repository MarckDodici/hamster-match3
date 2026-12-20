class_name PortalNetwork
extends RefCounted
## Coppie di portali direzionali. Ogni ingresso conduce a una sola uscita.

var exits: Dictionary = {}

func configure(links: Array) -> void:
	exits.clear()
	for link in links:
		if typeof(link) != TYPE_DICTIONARY:
			continue
		var entry := _cell(link.get("from", []))
		var destination := _cell(link.get("to", []))
		if entry.x >= 0 and destination.x >= 0 and entry != destination:
			exits[entry] = destination

func destination(entry: Vector2i, gravity_direction: Vector2i = Vector2i(0, 1)) -> Vector2i:
	if not exits.has(entry):
		return Vector2i(-1, -1)
	# Il portale e' un collegamento topologico: puo' trasferire anche contro
	# la proiezione della gravita'. GravitySystem limita le iterazioni per evitare loop.
	return exits[entry]

func has_portal(entry: Vector2i) -> bool:
	return exits.has(entry)

func _cell(value: Variant) -> Vector2i:
	if typeof(value) == TYPE_VECTOR2I:
		return value
	if typeof(value) == TYPE_ARRAY and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return Vector2i(-1, -1)
