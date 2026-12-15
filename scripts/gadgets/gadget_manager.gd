class_name GadgetManager
extends RefCounted
## Gadget rari: martello, pulitori riga/colonna, rimescolamento, spostamento. Mai obbligatori, mai consumano mosse.
## L'inventario cala solo se l'uso e' valido. use() -> {"ok", "reason", "events"}


func count(profile: PlayerProfile, type: String) -> int:
	return int(profile.gadgets.get(type, 0))


func use(profile: PlayerProfile, engine: GameEngine, type: String, args: Dictionary = {}) -> Dictionary:
	if not profile.gadgets.has(type):
		return {"ok": false, "reason": "unknown_gadget", "events": []}
	if profile.gadgets[type] <= 0:
		return {"ok": false, "reason": "no_gadget", "events": []}
	var r: Dictionary
	if type == "hammer":
		r = engine.gadget_clear([args.get("cell", Vector2i(-1, -1))])
	elif type == "row_cleaner":
		var cells: Array = []
		for x in engine.board.cols:
			cells.append(Vector2i(x, int(args.get("row", -1))))
		r = engine.gadget_clear(cells)
	elif type == "col_cleaner":
		var cells2: Array = []
		for y in engine.board.rows:
			cells2.append(Vector2i(int(args.get("col", -1)), y))
		r = engine.gadget_clear(cells2)
	elif type == "shuffle":
		r = engine.gadget_shuffle()
	else:
		r = engine.gadget_move(args.get("a", Vector2i(-1, -1)), args.get("b", Vector2i(-1, -1)))
	if not r["ok"]:
		return {"ok": false, "reason": "invalid_use", "events": []}
	profile.gadgets[type] -= 1
	return {"ok": true, "reason": "", "events": r["events"]}
