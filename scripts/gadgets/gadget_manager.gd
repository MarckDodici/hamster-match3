class_name GadgetManager
extends RefCounted
## Gadget: martello, pulitori riga/colonna, rimescolamento, spostamento. Mai obbligatori, mai consumano mosse.
## L'inventario (o le monete) cala solo se l'uso e' valido. use() -> {"ok", "reason", "events"}
## use_or_buy(): usa prima il gadget posseduto; se non c'e', lo paga in monete (prezzi in rewards.json).


func count(profile: PlayerProfile, type: String) -> int:
	return int(profile.gadgets.get(type, 0))


## Esegue l'azione sul motore. {"ok", "events"}
func _execute(engine: GameEngine, type: String, args: Dictionary) -> Dictionary:
	if type == "hammer":
		return engine.gadget_clear([args.get("cell", Vector2i(-1, -1))])
	if type == "row_cleaner":
		var cells: Array = []
		for x in engine.board.cols:
			cells.append(Vector2i(x, int(args.get("row", -1))))
		return engine.gadget_clear(cells)
	if type == "col_cleaner":
		var cells2: Array = []
		for y in engine.board.rows:
			cells2.append(Vector2i(int(args.get("col", -1)), y))
		return engine.gadget_clear(cells2)
	if type == "shuffle":
		return engine.gadget_shuffle()
	return engine.gadget_move(args.get("a", Vector2i(-1, -1)), args.get("b", Vector2i(-1, -1)))


func use(profile: PlayerProfile, engine: GameEngine, type: String, args: Dictionary = {}) -> Dictionary:
	if not profile.gadgets.has(type):
		return {"ok": false, "reason": "unknown_gadget", "events": []}
	if profile.gadgets[type] <= 0:
		return {"ok": false, "reason": "no_gadget", "events": []}
	var r: Dictionary = _execute(engine, type, args)
	if not r["ok"]:
		return {"ok": false, "reason": "invalid_use", "events": []}
	profile.gadgets[type] -= 1
	return {"ok": true, "reason": "", "events": r["events"]}


## Costo in monete di un uso (0 se il gadget e' nell'inventario).
func cost(profile: PlayerProfile, type: String, prices: Dictionary) -> int:
	return 0 if count(profile, type) > 0 else int(prices.get(type, 0))


## Usa il gadget posseduto; se non ce n'e', lo paga in monete. Nulla viene consumato se l'uso non e' valido.
func use_or_buy(profile: PlayerProfile, engine: GameEngine, type: String, args: Dictionary, prices: Dictionary) -> Dictionary:
	if not profile.gadgets.has(type):
		return {"ok": false, "reason": "unknown_gadget", "events": [], "cost": 0}
	var owned: bool = count(profile, type) > 0
	var price: int = 0 if owned else int(prices.get(type, 0))
	if not owned and profile.coins < price:
		return {"ok": false, "reason": "not_enough_coins", "events": [], "cost": price}
	var r: Dictionary = _execute(engine, type, args)
	if not r["ok"]:
		return {"ok": false, "reason": "invalid_use", "events": [], "cost": price}
	if owned:
		profile.gadgets[type] -= 1
	else:
		profile.coins -= price
	return {"ok": true, "reason": "", "events": r["events"], "cost": price}
