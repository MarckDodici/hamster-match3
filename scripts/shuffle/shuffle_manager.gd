class_name ShuffleManager
extends RefCounted
## Rileva mosse valide e rimescola le tessere mobili (determinismo da seed).
## Colore e power-up di una tessera si muovono insieme.
## Se nessun tentativo riesce, la griglia originale viene ripristinata e ok=false.

var max_attempts: int = 200
var _detector := MatchDetector.new()


func _init(p_max_attempts: int = 200) -> void:
	max_attempts = p_max_attempts


func find_valid_moves(board: BoardState) -> Array:
	var moves: Array = []
	for y in board.rows:
		for x in board.cols:
			var a := Vector2i(x, y)
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if SwapRules.is_valid(board, a, b, _detector):
					moves.append({"a": a, "b": b})
	return moves


func has_valid_move(board: BoardState) -> bool:
	for y in board.rows:
		for x in board.cols:
			var a := Vector2i(x, y)
			if SwapRules.is_valid(board, a, a + Vector2i(1, 0), _detector) or SwapRules.is_valid(board, a, a + Vector2i(0, 1), _detector):
				return true
	return false


## Ritorna {"needed": bool, "ok": bool, "attempts": int}
## Rimescolamento veloce: ogni tentativo riempie le celle una alla volta scegliendo solo tessere che non
## formano tris con i vicini (quasi sempre riesce al primo tentativo), poi controlla che esista una mossa.
## Prima si provavano permutazioni totalmente casuali (fino a 200): su forme strette impiegavano centinaia
## di millisecondi e la schermata si bloccava durante la caduta.
func ensure_playable(board: BoardState, seed: int, force: bool = false) -> Dictionary:
	if not force and not _detector.has_any_match(board) and has_valid_move(board):
		return {"needed": false, "ok": true, "attempts": 0}
	var cells: Array[Vector2i] = []
	var colors: Array[int] = []
	var specials: Array[int] = []
	var notes: Array[bool] = []
	for y in board.rows:
		for x in board.cols:
			var c := Vector2i(x, y)
			if board.is_active(c) and board.get_tile(c) != BoardState.EMPTY and not board.is_locked(c):
				cells.append(c)
				colors.append(board.get_tile(c))
				specials.append(board.get_special(c))
				notes.append(board.has_note(c))
	var tries: int = mini(max_attempts, 12)
	for i in tries:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed * 1000003 + i
		_fill_without_matches(board, cells, colors, specials, notes, rng)
		if not _detector.has_any_match(board) and has_valid_move(board):
			return {"needed": true, "ok": true, "attempts": i + 1}
		# nessuna mossa: ne costruisce una (tre tessere uguali a un passo da un tris)
		if not _detector.has_any_match(board) and _construct_move(board, cells, rng):
			return {"needed": true, "ok": true, "attempts": i + 1}
	for k in cells.size():
		board.set_tile(cells[k], colors[k])
		board.set_special(cells[k], specials[k])
		board.set_note(cells[k], notes[k])
	return {"needed": true, "ok": false, "attempts": tries}


## Riempie le celle in ordine di lettura con le tessere esistenti (colore, power-up e nota viaggiano insieme),
## evitando quando possibile i tris. Le celle non ancora riempite risultano vuote.
func _fill_without_matches(board: BoardState, cells: Array[Vector2i], colors: Array[int], specials: Array[int], notes: Array[bool], rng: RandomNumberGenerator) -> void:
	for c in cells:
		board.set_tile(c, BoardState.EMPTY)
		board.set_special(c, 0)
		board.set_note(c, false)
	var remaining: Array[int] = []
	for k in cells.size():
		remaining.append(k)
	for k in range(remaining.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, k)
		var tmp: int = remaining[k]
		remaining[k] = remaining[j]
		remaining[j] = tmp
	for c in cells:
		var pick: int = 0
		for r in remaining.size():
			if not _forms_triple(board, c, colors[remaining[r]]):
				pick = r
				break
		var idx: int = remaining.pop_at(pick)
		board.set_tile(c, colors[idx])
		board.set_special(c, specials[idx])
		board.set_note(c, notes[idx])


## True se mettere `color` in `c` creerebbe un tris con le tessere gia' presenti.
func _forms_triple(board: BoardState, c: Vector2i, color: int) -> bool:
	if color < 0:
		return false
	for axis in [Vector2i(1, 0), Vector2i(0, 1)]:
		var run: int = 1
		for sign in [-1, 1]:
			var p: Vector2i = c + axis * sign
			while board.is_active(p) and board.get_tile(p) == color and board.get_special(p) == SpecialType.NONE:
				run += 1
				p += axis * sign
		if run >= 3:
			return true
	return false


## Garantisce una mossa valida su una griglia senza tris: porta tre tessere dello stesso colore in A, B e D
## con A-B-C in fila e D adiacente a C; scambiando C e D nasce un tris. Ritorna true se ci riesce senza creare tris.
func _construct_move(board: BoardState, cells: Array[Vector2i], rng: RandomNumberGenerator) -> bool:
	var movable: Dictionary = {}
	var by_color: Dictionary = {}
	for c in cells:
		movable[c] = true
		var t: int = board.get_tile(c)
		if t >= 0 and board.get_special(c) == SpecialType.NONE:
			if not by_color.has(t):
				by_color[t] = []
			by_color[t].append(c)
	var colors: Array = []
	for t in by_color:
		if by_color[t].size() >= 3:
			colors.append(t)
	if colors.is_empty():
		return false
	var geoms: Array = []
	for a in cells:
		for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
			var b: Vector2i = a + dir
			var c2: Vector2i = b + dir
			if not (movable.has(b) and movable.has(c2)):
				continue
			var perp := Vector2i(dir.y, dir.x)
			for d in [c2 + perp, c2 - perp, c2 + dir]:
				if movable.has(d):
					geoms.append([a, b, c2, d])
	for k in range(geoms.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, k)
		var tmp: Array = geoms[k]
		geoms[k] = geoms[j]
		geoms[j] = tmp
	for trial in mini(geoms.size(), 40):
		var g: Array = geoms[trial]
		var x: int = colors[rng.randi() % colors.size()]
		var targets: Array = [g[0], g[1], g[3]]
		var snap: Array = []
		for c in cells:
			snap.append([board.get_tile(c), board.get_special(c), board.has_note(c)])
		var used: Dictionary = {}
		var ok: bool = true
		for t in targets:
			used[t] = true
		for t in targets:
			if board.get_tile(t) == x and board.get_special(t) == SpecialType.NONE:
				continue
			var donor: Vector2i = Vector2i(-1, -1)
			for q in by_color[x]:
				if not used.has(q) and board.get_tile(q) == x and board.get_special(q) == SpecialType.NONE:
					donor = q
					break
			if donor.x < 0:
				ok = false
				break
			used[donor] = true
			_swap_bundle(board, t, donor)
		if ok and not _detector.has_any_match(board) and has_valid_move(board):
			return true
		for k in cells.size():
			board.set_tile(cells[k], snap[k][0])
			board.set_special(cells[k], snap[k][1])
			board.set_note(cells[k], snap[k][2])
	return false


func _swap_bundle(board: BoardState, p: Vector2i, q: Vector2i) -> void:
	var tp: int = board.get_tile(p)
	var sp: int = board.get_special(p)
	var np: bool = board.has_note(p)
	board.set_tile(p, board.get_tile(q))
	board.set_special(p, board.get_special(q))
	board.set_note(p, board.has_note(q))
	board.set_tile(q, tp)
	board.set_special(q, sp)
	board.set_note(q, np)
