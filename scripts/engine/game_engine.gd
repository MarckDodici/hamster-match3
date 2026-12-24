class_name GameEngine
extends RefCounted
## Orchestratore: scambio, match, power-up, ostacoli, cascate, obiettivi, mosse, shuffle, vittoria/sconfitta.
## Restituisce eventi (Dictionary), nessuna dipendenza dalla grafica.
## Eventi: swap, rejected, activate{cell,special[,targets,target,combo,convert,...]}, mega_blast{stage}, clear{cells,cascade},
## obstacle{cell,kind,hp}, goal{key,remaining}, special_spawn{cell,special}, fall{moves},
## spawn{spawns}, shuffle{ok,tiles}, win, lose
## goals: chiavi int = colore, chiavi String = ostacolo ("crate","color_crate","cage","carpet").
## action_log: azioni valide eseguite (swap, tap, gadget; con i seed permette la riproduzione).
##
## Un power-up si usa in 3 modi, tutti a costo di 1 mossa: tap; scambio con un altro power-up (combinazione dal
## punto di destinazione); scambio con una tessera normale (si sposta e si attiva dalla destinazione).

enum State { PLAYING, WON, LOST }

const MAX_CASCADES := 100
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var board: BoardState
var moves_left: int = 0
var goals: Dictionary = {}
var goal_totals: Dictionary = {}
var state: State = State.PLAYING
var golden_active: bool = false
var shuffle_count: int = 0
var action_log: Array = []

var _source: TileSource
var _detector := MatchDetector.new()
var _gravity := GravitySystem.new()
var _refill := RefillSystem.new()
var _shuffle := ShuffleManager.new()
var _powerups: PowerUpManager = PowerUpManager.new()
var _shuffle_seed: int = 1
var _area_unlocks: Array = []
var _unlocked_areas: Dictionary = {}
var _cleared_obstacle_cells: Dictionary = {}
var obstacle_runtime: ObstacleRuntimeRegistry = ObstacleRuntimeRegistry.new()
var mechanic_runtime: MechanicRuntime = MechanicRuntime.new()
var objective_manager: ObjectiveManager = ObjectiveManager.new()
var _turn_had_match: bool = false


func setup(p_board: BoardState, p_source: TileSource, p_moves: int, p_goals: Dictionary, p_shuffle_seed: int = 1, p_golden: bool = false, p_area_unlocks: Array = []) -> void:
	_shuffle_seed = p_shuffle_seed
	shuffle_count = 0
	_area_unlocks = p_area_unlocks.duplicate(true)
	_unlocked_areas.clear()
	_cleared_obstacle_cells.clear()
	golden_active = p_golden
	board = p_board
	_source = p_source
	moves_left = p_moves
	goals = p_goals.duplicate()
	goal_totals = p_goals.duplicate()
	state = State.PLAYING
	action_log = []
	_source.bind(board, goals)
	mechanic_runtime.reset()
	objective_manager = ObjectiveManager.new()
	objective_manager.setup(goals)
	_turn_had_match = false


func is_valid_swap(a: Vector2i, b: Vector2i) -> bool:
	return state == State.PLAYING and SwapRules.is_valid(board, a, b, _detector)


## True se la cella contiene un power-up attivabile con un tap.
func can_activate(c: Vector2i) -> bool:
	return state == State.PLAYING and board.is_active(c) \
		and board.get_tile(c) != BoardState.EMPTY \
		and board.get_special(c) != SpecialType.NONE and not board.is_locked(c)


## Numero deterministico derivato dallo stato (per le scelte "casuali" riproducibili: orientamento razzi, bersagli).
func _salt() -> int:
	return _shuffle_seed * 31 + action_log.size() * 131 + moves_left * 7


## Attiva il power-up in c (senza consumare mosse): effetto, catene, cascate.
func _run_activation(events: Array, c: Vector2i) -> void:
	var sp: int = board.get_special(c)
	var eff: Dictionary = _powerups.effect_cells(board, c, sp, goals)
	var ch: Dictionary = _powerups.expand_chain(board, eff, goals, {c: true})
	var activated: Array = [{"cell": c, "special": sp}]
	activated.append_array(ch["activated"])
	_apply_clear(events, ch["cells"], [], 0, activated, {}, 1)
	_resolve(events, 1, [])


## Tap su un power-up: lo attiva da solo e consuma 1 mossa. Stessa pipeline dello scambio (catene, cascate).
func try_activate(c: Vector2i) -> Array:
	var events: Array = []
	if not can_activate(c):
		return events
	action_log.append({"type": "tap", "cell": c})
	moves_left -= 1
	_run_activation(events, c)
	_finish_turn(events)
	return events


func try_swap(a: Vector2i, b: Vector2i) -> Array:
	var events: Array = []
	if not is_valid_swap(a, b):
		events.append({"type": "rejected", "a": a, "b": b})
		return events
	action_log.append({"type": "swap", "a": a, "b": b})
	moves_left -= 1
	var sa: int = board.get_special(a)
	var sb: int = board.get_special(b)
	# un solo power-up (non sfera) scambiato con una tessera normale: si sposta e si attiva a destinazione
	var move_a: bool = sa != SpecialType.NONE and sb == SpecialType.NONE and not SwapRules.is_colorlike(sa)
	var move_b: bool = sb != SpecialType.NONE and sa == SpecialType.NONE and not SwapRules.is_colorlike(sb)
	if move_a or move_b:
		events.append({"type": "swap", "a": a, "b": b, "activation": false})
		board.swap_tiles(a, b)
		_run_activation(events, b if move_a else a)
		_finish_turn(events)
		return events
	events.append({"type": "swap", "a": a, "b": b, "activation": SwapRules.is_activation(sa, sb)})
	if SwapRules.is_activation(sa, sb):
		var eff: Dictionary = _powerups.swap_effect(board, a, b, goals, _salt())
		var ch: Dictionary = _powerups.expand_chain(board, eff["cells"], goals, {a: true, b: true})
		var activated: Array = []
		var info: Dictionary = eff.get("info", {})
		if info.is_empty():
			for c in [a, b]:
				if board.get_special(c) != SpecialType.NONE:
					activated.append({"cell": c, "special": board.get_special(c)})
		else:
			# combinazione: un solo evento che descrive l'effetto (per le animazioni)
			var entry: Dictionary = info.duplicate()
			entry["cell"] = info["origin"]
			entry["combo"] = info["kind"]
			activated.append(entry)
			# sfera + power-up: ogni tessera trasformata si attiva con il proprio effetto
			for conv in info.get("converted", []):
				var e2: Dictionary = conv.duplicate()
				e2["convert"] = true
				activated.append(e2)
		activated.append_array(ch["activated"])
		var stages: int = int(eff["stages"])
		if stages > 1:
			for s in range(1, stages + 1):
				events.append({"type": "mega_blast", "stage": s})
		_apply_clear(events, ch["cells"], [], 0, activated, {}, stages)
		_resolve(events, 1, [])
	else:
		board.swap_tiles(a, b)
		_resolve(events, 0, [a, b])
	_finish_turn(events)
	return events


func _resolve(events: Array, start_cascade: int, hints: Array) -> void:
	var cascade: int = start_cascade
	var h: Array = hints
	while cascade < start_cascade + MAX_CASCADES:
		var groups: Array = _detector.find_groups(board)
		if groups.is_empty():
			break
		var cells: Dictionary = {}
		var spawns: Array = []
		for g in groups:
			for c in g["cells"]:
				cells[c] = true
			var sp: Dictionary = _powerups.spawn_plan(board, g, h, golden_active)
			if not sp.is_empty():
				spawns.append(sp)
		var matched: Dictionary = cells.duplicate()
		var ch: Dictionary = _powerups.expand_chain(board, cells, goals, {})
		var final_cells: Dictionary = ch["cells"]
		for s in spawns:
			final_cells.erase(s["cell"])
		_apply_clear(events, final_cells, spawns, cascade, ch["activated"], matched, 1)
		cascade += 1
		h = []


## Evento di attivazione per le animazioni: celle colpite (calcolate prima che il tabellone cambi)
## e bersaglio del volante. Combinazioni e tessere trasformate portano gia' i propri dati.
func _activate_event(a: Dictionary) -> Dictionary:
	var ev: Dictionary = {"type": "activate"}
	for k in a.keys():
		ev[k] = a[k]
	if a.has("combo") or a.has("convert"):
		return ev
	var sp: int = int(a["special"])
	if sp == SpecialType.ROCKET_H or sp == SpecialType.ROCKET_V or sp == SpecialType.BOMB or sp == SpecialType.FLYING:
		var tg: Dictionary = _powerups.effect_cells(board, a["cell"], sp, goals)
		ev["targets"] = tg.keys()
		if sp == SpecialType.FLYING:
			var origin: Vector2i = a["cell"]
			ev["target"] = Vector2i(-1, -1)
			for k in tg.keys():
				var kc: Vector2i = k
				if absi(kc.x - origin.x) + absi(kc.y - origin.y) > 1:
					ev["target"] = kc
	return ev


func _apply_clear(events: Array, cells: Dictionary, spawns: Array, cascade: int, activated: Array, matched: Dictionary, hits: int) -> void:
	for a in activated:
		events.append(_activate_event(a))
	var damage: Dictionary = {}
	var cleared: Array = []
	for c in cells.keys():
		var cell_obstacle: int = board.get_obstacle(c)
		var cell_obstacle_name: String = ObstacleType.name_of(cell_obstacle)
		if board.is_blocked(c) or (board.is_locked(c) and not board.can_clear_locked_tile_on_match(c)):
			damage[c] = hits if board.is_blocked(c) else 1
		elif cell_obstacle != ObstacleType.NONE and obstacle_runtime.has_handler(cell_obstacle_name):
			cleared.append(c)
			damage[c] = hits
		else:
			cleared.append(c)
			if cell_obstacle == ObstacleType.CARPET:
				damage[c] = 1
	for c in matched.keys(): # danno per adiacenza, solo da match
		var col: int = board.get_tile(c)
		for d in DIRS:
			var n: Vector2i = c + d
			var kind: int = board.get_obstacle(n)
			if kind == ObstacleType.NONE:
				continue
			var obstacle_name: String = ObstacleType.name_of(kind)
			if kind == ObstacleType.CRATE or (kind == ObstacleType.COLOR_CRATE and board.get_obstacle_color(n) == col) or obstacle_runtime.has_handler(obstacle_name):
				damage[n] = maxi(damage.get(n, 0), 1)
	var by_pos := func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x)
	cleared.sort_custom(by_pos)
	_turn_had_match = _turn_had_match or not cells.is_empty()
	var per_color: Dictionary = {}
	var matched_colors: Dictionary = {}
	for matched_cell in matched.keys():
		matched_colors[matched_cell] = board.get_tile(matched_cell)
	for c in cleared:
		var col: int = board.get_tile(c)
		if col >= 0:
			per_color[col] = per_color.get(col, 0) + 1
		board.set_tile(c, BoardState.EMPTY)
	var mechanic_events: Array = mechanic_runtime.on_match(board, matched, cells, activated, goals, matched_colors)
	_consume_mechanic_events(events, mechanic_events, per_color, cleared)
	var freed_events: Array = mechanic_runtime.on_cell_freed(board, cleared, goals)
	_consume_mechanic_events(events, freed_events, per_color, cleared)
	events.append({"type": "clear", "cells": cleared, "cascade": cascade})
	var dmg_cells: Array = damage.keys()
	dmg_cells.sort_custom(by_pos)
	for c in dmg_cells:
		if mechanic_runtime.last_interacted_cells.has(c) or not board.get_mechanics(c).is_empty():
			continue
		_damage(events, c, damage[c])
	for col in per_color:
		if goals.has(col):
			var color_result: Dictionary = objective_manager.advance(col, per_color[col])
			goals[col] = int(color_result.get("remaining", maxi(0, int(goals[col]) - per_color[col])))
			events.append({"type": "goal", "key": col, "remaining": goals[col]})
	_check_area_unlocks(events)
	for s in spawns:
		board.set_tile(s["cell"], s["color"])
		board.set_special(s["cell"], s["special"])
		events.append({"type": "special_spawn", "cell": s["cell"], "special": s["special"]})
	var fall_moves: Array = _gravity.apply(board)
	events.append({"type": "fall", "moves": fall_moves})
	for mechanic_move in _gravity.last_mechanic_moves:
		events.append({"type": "mechanic_move", "from": mechanic_move["from"], "to": mechanic_move["to"], "id": mechanic_move["id"]})
	for collected in _gravity.last_collected:
		var exit_goal_key: Variant = collected.get("goal_key", collected.get("id", ""))
		if goals.has(exit_goal_key):
			var exit_result: Dictionary = objective_manager.advance(exit_goal_key, 1)
			goals[exit_goal_key] = int(exit_result.get("remaining", maxi(0, int(goals[exit_goal_key]) - 1)))
			events.append({"type": "goal", "key": exit_goal_key, "remaining": goals[exit_goal_key]})
		events.append({"type": "mechanic_collected", "cell": collected["cell"], "id": collected["id"]})
	events.append({"type": "spawn", "spawns": _refill.refill(board, _source)})


func _consume_mechanic_events(events: Array, mechanic_events: Array, per_color: Dictionary, cleared_cells: Array) -> void:
	var pending: Array = mechanic_events.duplicate(true)
	var processed: int = 0
	while not pending.is_empty() and processed < 64:
		processed += 1
		var mechanic_event: Dictionary = pending.pop_front()
		var event_type: String = str(mechanic_event.get("type", ""))
		if event_type == "mechanic_goal_add":
			var added_key: Variant = mechanic_event.get("key", "")
			var added_amount: int = int(mechanic_event.get("amount", 1))
			goals[added_key] = int(goals.get(added_key, 0)) + added_amount
			goal_totals[added_key] = int(goal_totals.get(added_key, 0)) + added_amount
			objective_manager.add_goal(added_key, added_amount)
			events.append(mechanic_event)
			events.append({"type": "goal", "key": added_key, "remaining": goals[added_key]})
		elif event_type == "mechanic_goal":
			var goal_key: Variant = mechanic_event.get("key", "")
			if goals.has(goal_key):
				var goal_result: Dictionary = objective_manager.advance(goal_key, int(mechanic_event.get("amount", 1)))
				goals[goal_key] = int(goal_result.get("remaining", maxi(0, int(goals[goal_key]) - int(mechanic_event.get("amount", 1)))))
				events.append({"type": "goal", "key": goal_key, "remaining": goals[goal_key]})
			events.append(mechanic_event)
		elif event_type == "mechanic_effect" and str(mechanic_event.get("effect", "")) == "clear_color":
			var color: int = int(mechanic_event.get("color", -1))
			var effect_cells: Dictionary = {}
			if color >= 0:
				for y in board.rows:
					for x in board.cols:
						var cell := Vector2i(x, y)
						if board.get_tile(cell) == color:
							board.set_tile(cell, BoardState.EMPTY)
							if not cleared_cells.has(cell):
								cleared_cells.append(cell)
							per_color[color] = int(per_color.get(color, 0)) + 1
							effect_cells[cell] = true
			events.append({"type": "global_color_clear", "color": color, "cells": effect_cells.keys(), "source": mechanic_event.get("source", Vector2i(-1, -1))})
			if not effect_cells.is_empty():
				pending.append_array(mechanic_runtime.on_powerup_cells(board, effect_cells, goals, false))
		else:
			events.append(mechanic_event)
	if processed >= 64 and not pending.is_empty():
		events.append({"type": "mechanic_effect_limit", "remaining": pending.size()})

func _check_area_unlocks(events: Array) -> void:
	# Ripete la valutazione finche' non ci sono altri sblocchi: consente catene
	# immediate basate su prerequisite_areas/area_unlocked.
	var changed: bool = true
	var passes: int = 0
	while changed and passes < _area_unlocks.size() + 1:
		changed = false
		passes += 1
		for area in _area_unlocks:
			var area_id: String = str(area.get("id", ""))
			if area_id.is_empty() or _unlocked_areas.has(area_id):
				continue
			var prerequisites: Array = area.get("prerequisite_areas", [])
			var prerequisites_ok: bool = true
			for prerequisite in prerequisites:
				if not bool(_unlocked_areas.get(str(prerequisite), false)):
					prerequisites_ok = false
					break
			if not prerequisites_ok:
				continue
			var trigger: Dictionary = area.get("trigger", {"type": "never"})
			if not AreaUnlockEvaluator.evaluate(trigger, goals, _unlocked_areas, _cleared_obstacle_cells):
				continue
			var opened: Array = board.unlock_cells(area.get("cells", []))
			_unlocked_areas[area_id] = true
			changed = true
			if not opened.is_empty():
				events.append({"type": "area_unlock", "id": area_id, "cells": opened})
			for obstacle in area.get("spawn_obstacles", []):
				var pos: Array = obstacle.get("cell", [])
				if pos.size() < 2:
					continue
				var obstacle_cell := Vector2i(int(pos[0]), int(pos[1]))
				var obstacle_name: String = str(obstacle.get("kind", ""))
				var obstacle_type: int = ObstacleType.from_name(obstacle_name)
				if obstacle_type == ObstacleType.NONE or not board.is_active(obstacle_cell):
					continue
				var placed: bool = board.add_obstacle_layer(obstacle_cell, obstacle_type, int(obstacle.get("hp", 1)), int(obstacle.get("color", -1)), str(obstacle.get("layer", "main")))
				if not placed:
					continue
				var goal_key: Variant = obstacle.get("goal_key", obstacle_name)
				if bool(obstacle.get("count_as_goal", true)):
					goals[goal_key] = int(goals.get(goal_key, 0)) + 1
					goal_totals[goal_key] = int(goal_totals.get(goal_key, 0)) + 1
					objective_manager.add_goal(goal_key, 1)
					events.append({"type": "goal", "key": goal_key, "remaining": goals[goal_key]})
				events.append({"type": "obstacle_spawn", "cell": obstacle_cell, "kind": obstacle_name, "hp": int(obstacle.get("hp", 1))})


func register_obstacle_handler(kind: String, handler: Callable) -> bool:
	return obstacle_runtime.register(kind, handler)


func register_mechanic_handler(id: String, handler: Callable) -> bool:
	return mechanic_runtime.register_handler(id, handler)


func _damage(events: Array, c: Vector2i, hits: int) -> void:
	var kind: int = board.get_obstacle(c)
	if kind == ObstacleType.NONE:
		return
	var name: String = ObstacleType.name_of(kind)
	if obstacle_runtime.has_handler(name):
		var custom: Dictionary = obstacle_runtime.apply_damage(name, board, c, hits, {"goals": goals, "engine": self})
		if bool(custom.get("handled", false)):
			var custom_hp: int = int(custom.get("remaining_hp", board.get_obstacle_hp(c)))
			events.append({"type": "obstacle", "cell": c, "kind": name, "hp": custom_hp})
			if bool(custom.get("destroyed", false)):
				_cleared_obstacle_cells[c] = true
				var goal_key: Variant = custom.get("goal_key", name)
				if goals.has(goal_key):
					var custom_goal_result: Dictionary = objective_manager.advance(goal_key, 1)
					goals[goal_key] = int(custom_goal_result.get("remaining", maxi(0, int(goals[goal_key]) - 1)))
					events.append({"type": "goal", "key": goal_key, "remaining": goals[goal_key]})
			return
	var hp: int = board.get_obstacle_hp(c) - hits
	if hp <= 0:
		board.clear_obstacle(c)
		_cleared_obstacle_cells[c] = true
		events.append({"type": "obstacle", "cell": c, "kind": name, "hp": 0})
		if goals.has(name):
			var obstacle_goal_result: Dictionary = objective_manager.advance(name, 1)
			goals[name] = int(obstacle_goal_result.get("remaining", maxi(0, int(goals[name]) - 1)))
			events.append({"type": "goal", "key": name, "remaining": goals[name]})
	else:
		board.set_obstacle_hp(c, hp)
		events.append({"type": "obstacle", "cell": c, "kind": name, "hp": hp})


func _check_end(events: Array) -> void:
	var done: bool = true
	for k in goals:
		if goals[k] > 0:
			done = false
	if done:
		state = State.WON
		events.append({"type": "win", "moves_left": moves_left})
	elif moves_left <= 0:
		state = State.LOST
		events.append({"type": "lose"})


func _ensure_playable(events: Array) -> void:
	var r: Dictionary = _shuffle.ensure_playable(board, _shuffle_seed + shuffle_count)
	if r["needed"]:
		shuffle_count += 1
		events.append({"type": "shuffle", "ok": r["ok"], "attempts": r["attempts"], "tiles": board.tiles.duplicate()})


func _finish_turn(events: Array) -> void:
	var mechanic_turn_events: Array = mechanic_runtime.end_turn(board, _turn_had_match)
	_consume_mechanic_events(events, mechanic_turn_events, {}, [])
	_check_area_unlocks(events)
	_turn_had_match = false
	_check_end(events)
	if state == State.PLAYING:
		_ensure_playable(events)


## Gadget: eliminazione di celle. Non consuma mosse; aggiorna ostacoli, gravita', cascate, obiettivi.
func gadget_clear(cells: Array) -> Dictionary:
	var events: Array = []
	if state != State.PLAYING:
		return {"ok": false, "events": events}
	var set: Dictionary = {}
	for c in cells:
		if board.is_active(c) and (board.get_tile(c) != BoardState.EMPTY or board.is_blocked(c)):
			set[c] = true
	if set.is_empty():
		return {"ok": false, "events": events}
	action_log.append({"type": "gadget_clear", "cells": cells})
	var ch: Dictionary = _powerups.expand_chain(board, set, goals, {})
	_apply_clear(events, ch["cells"], [], 0, ch["activated"], {}, 1)
	_resolve(events, 1, [])
	_finish_turn(events)
	return {"ok": true, "events": events}


## Gadget: sposta una tessera in una cella adiacente senza consumare mosse.
func gadget_move(a: Vector2i, b: Vector2i) -> Dictionary:
	var events: Array = []
	if state != State.PLAYING or absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return {"ok": false, "events": events}
	if not board.is_open(a) or not board.is_open(b) or board.is_locked(a) or board.is_locked(b):
		return {"ok": false, "events": events}
	var ta: int = board.get_tile(a)
	var tb: int = board.get_tile(b)
	if ta == BoardState.EMPTY or tb == BoardState.EMPTY or (ta == tb and board.get_special(a) == board.get_special(b)):
		return {"ok": false, "events": events}
	action_log.append({"type": "gadget_move", "a": a, "b": b})
	board.swap_tiles(a, b)
	events.append({"type": "swap", "a": a, "b": b, "free": true})
	_resolve(events, 0, [a, b])
	_finish_turn(events)
	return {"ok": true, "events": events}


## Gadget: rimescolamento forzato delle tessere mobili.
func gadget_shuffle() -> Dictionary:
	var events: Array = []
	if state != State.PLAYING:
		return {"ok": false, "events": events}
	var r: Dictionary = _shuffle.ensure_playable(board, _shuffle_seed + shuffle_count, true)
	if not r["ok"]:
		return {"ok": false, "events": events}
	action_log.append({"type": "gadget_shuffle"})
	shuffle_count += 1
	events.append({"type": "shuffle", "ok": true, "tiles": board.tiles.duplicate()})
	return {"ok": true, "events": events}


## Mosse extra (acquistate): puo' far ripartire una partita appena persa. {"ok","events"}
func add_moves(n: int) -> Dictionary:
	var events: Array = []
	if n <= 0 or state == State.WON:
		return {"ok": false, "events": events}
	moves_left += n
	state = State.PLAYING
	_ensure_playable(events)
	return {"ok": true, "events": events}
