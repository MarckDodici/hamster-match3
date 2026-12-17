class_name PowerUpManager
extends RefCounted
## Creazione ed effetti dei power-up (solo logica: restituisce celle, mai grafica).
## Priorita' forme: 5 in linea > T/L > 4 in linea > 2x2.
## I power-up NON hanno colore (tessera BoardState.ANY): non entrano nei match, si attivano con tap o scambio.
##
## Combinazioni (scambio di due power-up), "info" descrive l'effetto per le animazioni:
##  volante + volante      = 3 volanti su 3 bersagli diversi (+ croce attorno)
##  volante + razzo/bomba  = il volante porta l'effetto sul bersaglio
##  razzo + razzo          = riga E colonna intere
##  bomba + bomba          = esplosione grande (almeno 7x7)
##  razzo + bomba          = croce spessa 3
##  sfera + sfera          = 2 colori; sfera + dorata = 3 colori; dorata + dorata = tutto, due volte

const BIG_BOMB_MIN_RADIUS := 3

var bomb_radius: int = 2
var bomb_combo_radius: int = 3


func _init(cfg: Dictionary = {}) -> void:
	bomb_radius = int(cfg.get("bomb_radius", 2))
	bomb_combo_radius = int(cfg.get("bomb_combo_radius", 3))


static func from_file(path: String = "res://resources/configuration/powerups.json") -> PowerUpManager:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return PowerUpManager.new()
	var d: Variant = JSON.parse_string(f.get_as_text())
	return PowerUpManager.new(d if typeof(d) == TYPE_DICTIONARY else {})


func classify(group: Dictionary) -> int:
	var max_h: int = 0
	var max_v: int = 0
	for r in group["runs"]:
		var n: int = r["cells"].size()
		if r["horizontal"]:
			max_h = maxi(max_h, n)
		else:
			max_v = maxi(max_v, n)
	if maxi(max_h, max_v) >= 5:
		return SpecialType.COLOR_BOMB
	if max_h >= 3 and max_v >= 3:
		return SpecialType.BOMB
	if max_h == 4:
		return SpecialType.ROCKET_H
	if max_v == 4:
		return SpecialType.ROCKET_V
	if group["has_square"]:
		return SpecialType.FLYING
	return SpecialType.NONE


## {} se nessun power-up; altrimenti {"cell", "special", "color"}. Il power-up e' sempre senza colore.
func spawn_plan(board: BoardState, group: Dictionary, hints: Array, golden_active: bool) -> Dictionary:
	var sp: int = classify(group)
	if sp == SpecialType.NONE:
		return {}
	if sp == SpecialType.COLOR_BOMB and golden_active:
		sp = SpecialType.GOLDEN
	var candidates: Array = []
	for c in group["cells"].keys():
		if board.get_special(c) == SpecialType.NONE and not board.is_locked(c):
			candidates.append(c)
	if candidates.is_empty():
		return {}
	candidates.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))
	var chosen: Vector2i = candidates[candidates.size() / 2]
	for h in hints:
		if candidates.has(h):
			chosen = h
			break
	return {"cell": chosen, "special": sp, "color": BoardState.ANY}


## Celle colpite da un singolo power-up (incluso quello stesso). Dictionary usato come insieme.
func effect_cells(board: BoardState, cell: Vector2i, special: int, goals: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	_add(board, out, cell)
	if special == SpecialType.ROCKET_H:
		for x in board.cols:
			_add(board, out, Vector2i(x, cell.y))
	elif special == SpecialType.ROCKET_V:
		for y in board.rows:
			_add(board, out, Vector2i(cell.x, y))
	elif special == SpecialType.BOMB:
		_add_box(board, out, cell, bomb_radius)
	elif special == SpecialType.FLYING:
		out.merge(_plus(board, cell))
		var t: Vector2i = _flying_target(board, out, goals)
		if t.x >= 0:
			out[t] = true
	elif SwapRules.is_colorlike(special):
		var n: int = 2 if special == SpecialType.GOLDEN else 1
		for c in _cells_of_colors(board, _most_common_colors(board, n, [])):
			out[c] = true
	return out


## Effetto di uno scambio che attiva power-up. {"cells": set, "stages": int, "info": Dictionary}
## info vuoto per gli scambi normali; altrimenti descrive la combinazione (kind, origin, special, ...).
func swap_effect(board: BoardState, a: Vector2i, b: Vector2i, goals: Dictionary) -> Dictionary:
	var sa: int = board.get_special(a)
	var sb: int = board.get_special(b)
	var cl_a: bool = SwapRules.is_colorlike(sa)
	var cl_b: bool = SwapRules.is_colorlike(sb)
	var out: Dictionary = {}
	_add(board, out, a)
	_add(board, out, b)
	var stages: int = 1
	var info: Dictionary = {}
	if cl_a and cl_b:
		if sa == SpecialType.GOLDEN and sb == SpecialType.GOLDEN:
			for c in _all_cells(board):
				out[c] = true
			stages = 2
			info = {"kind": "golden2", "origin": b, "special": SpecialType.GOLDEN}
		else:
			var n: int = 3 if (sa == SpecialType.GOLDEN or sb == SpecialType.GOLDEN) else 2
			for c in _cells_of_colors(board, _most_common_colors(board, n, [])):
				out[c] = true
			info = {"kind": "color3" if n == 3 else "color2", "origin": b, "special": sb}
	elif cl_a or cl_b:
		var other: Vector2i = b if cl_a else a
		var bomb_sp: int = sa if cl_a else sb
		var other_sp: int = board.get_special(other)
		var oc: int = board.get_tile(other)
		if oc < 0: # power-up senza colore: si usa il colore piu' comune del tabellone
			var common: Array = _most_common_colors(board, 1, [])
			oc = int(common[0]) if not common.is_empty() else BoardState.EMPTY
		var colors: Array = [oc] if oc >= 0 else []
		if bomb_sp == SpecialType.GOLDEN:
			colors.append_array(_most_common_colors(board, 1, colors))
		for c in _cells_of_colors(board, colors):
			if other_sp == SpecialType.NONE:
				out[c] = true
			else:
				out.merge(effect_cells(board, c, other_sp, goals))
	else:
		var cb: Dictionary = _combo(board, sa, sb, a, b, goals)
		out.merge(cb["cells"])
		info = cb["info"]
	return {"cells": out, "stages": stages, "info": info}


## Attiva a catena i power-up presenti nelle celle colpite.
## Ritorna {"cells": set, "activated": [{"cell", "special"}]}. done: celle gia' attivate.
func expand_chain(board: BoardState, cells: Dictionary, goals: Dictionary, done: Dictionary) -> Dictionary:
	var result: Dictionary = cells.duplicate()
	var done_set: Dictionary = done.duplicate()
	var activated: Array = []
	var queue: Array = []
	for c in cells.keys():
		if board.get_special(c) != SpecialType.NONE and not board.is_locked(c):
			queue.append(c)
	queue.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y or (p.y == q.y and p.x < q.x))
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if done_set.has(c):
			continue
		done_set[c] = true
		var sp: int = board.get_special(c)
		activated.append({"cell": c, "special": sp})
		var eff: Dictionary = effect_cells(board, c, sp, goals)
		for e in eff.keys():
			result[e] = true
			if board.get_special(e) != SpecialType.NONE and not board.is_locked(e) and not done_set.has(e):
				queue.append(e)
	return {"cells": result, "activated": activated}


## Combinazione di due power-up non-sfera. {"cells": set, "info": Dictionary}
func _combo(board: BoardState, sa: int, sb: int, a: Vector2i, b: Vector2i, goals: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	_add(board, out, a)
	_add(board, out, b)
	var info: Dictionary = {}
	var rocket_a: bool = sa == SpecialType.ROCKET_H or sa == SpecialType.ROCKET_V
	var rocket_b: bool = sb == SpecialType.ROCKET_H or sb == SpecialType.ROCKET_V
	if sa == SpecialType.FLYING or sb == SpecialType.FLYING:
		var other: int = sb if sa == SpecialType.FLYING else sa
		var plus: Dictionary = _plus(board, b)
		out.merge(plus)
		if other == SpecialType.FLYING:
			# due volanti = mossa speciale doppia: partono 3 volanti, ognuno su un bersaglio diverso
			var flyers: Array = []
			for i in 3:
				var t2: Vector2i = _flying_target(board, out, goals)
				if t2.x >= 0:
					out[t2] = true
					flyers.append(t2)
			info = {"kind": "planes", "origin": b, "special": SpecialType.FLYING, "targets": plus.keys(), "flyers": flyers}
		else:
			var t: Vector2i = _flying_target(board, out, goals)
			var carry_cells: Array = []
			if t.x >= 0:
				var eff: Dictionary = effect_cells(board, t, other, goals)
				out.merge(eff)
				carry_cells = eff.keys()
			info = {"kind": "plane_carry", "origin": b, "special": SpecialType.FLYING, "targets": plus.keys(), "target": t, "carry": other, "carry_targets": carry_cells}
	elif rocket_a and rocket_b:
		# due razzi: riga E colonna intere, qualunque sia l'orientamento
		out.merge(effect_cells(board, b, SpecialType.ROCKET_H, goals))
		out.merge(effect_cells(board, b, SpecialType.ROCKET_V, goals))
		info = {"kind": "cross", "origin": b, "special": SpecialType.ROCKET_H, "targets": out.keys()}
	elif sa == SpecialType.BOMB and sb == SpecialType.BOMB:
		var rad: int = maxi(maxi(bomb_combo_radius, bomb_radius + 1), BIG_BOMB_MIN_RADIUS)
		_add_box(board, out, b, rad)
		info = {"kind": "bomb_big", "origin": b, "special": SpecialType.BOMB, "targets": out.keys(), "radius": rad}
	else: # razzo + bomba: croce spessa 3
		for d in [-1, 0, 1]:
			for x in board.cols:
				_add(board, out, Vector2i(x, b.y + d))
			for y in board.rows:
				_add(board, out, Vector2i(b.x + d, y))
		info = {"kind": "cross3", "origin": b, "special": SpecialType.ROCKET_H, "targets": out.keys()}
	return {"cells": out, "info": info}


func _add(board: BoardState, out: Dictionary, c: Vector2i) -> void:
	if board.is_active(c):
		out[c] = true


func _add_box(board: BoardState, out: Dictionary, center: Vector2i, r: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			_add(board, out, center + Vector2i(dx, dy))


func _plus(board: BoardState, cell: Vector2i) -> Dictionary:
	var out: Dictionary = {}
	for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		_add(board, out, cell + d)
	return out


func _all_cells(board: BoardState) -> Array:
	var cells: Array = []
	for y in board.rows:
		for x in board.cols:
			if board.is_active(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells


func _flying_target(board: BoardState, exclude: Dictionary, goals: Dictionary) -> Vector2i:
	# priorita': ostacoli che sono obiettivo, poi tessere di un colore obiettivo
	for y in board.rows:
		for x in board.cols:
			var oc := Vector2i(x, y)
			if not exclude.has(oc) and board.is_blocked(oc) and goals.get(ObstacleType.name_of(board.get_obstacle(oc)), 0) > 0:
				return oc
	var fallback := Vector2i(-1, -1)
	for y in board.rows:
		for x in board.cols:
			var c := Vector2i(x, y)
			var t: int = board.get_tile(c)
			if exclude.has(c) or t == BoardState.EMPTY:
				continue
			if goals.get(t, 0) > 0:
				return c
			if fallback.x < 0:
				fallback = c
	return fallback


func _most_common_colors(board: BoardState, n: int, exclude: Array) -> Array:
	var counts: Dictionary = {}
	for c in _all_cells(board):
		var t: int = board.get_tile(c)
		if t >= 0 and not exclude.has(t):
			counts[t] = counts.get(t, 0) + 1
	var colors: Array = counts.keys()
	colors.sort_custom(func(p: int, q: int) -> bool: return counts[p] > counts[q] or (counts[p] == counts[q] and p < q))
	return colors.slice(0, n)


func _cells_of_colors(board: BoardState, colors: Array) -> Array:
	var cells: Array = []
	for c in _all_cells(board):
		if colors.has(board.get_tile(c)):
			cells.append(c)
	return cells
