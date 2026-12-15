class_name AdaptiveTileSource
extends TileSource
## Sorgente di tessere per refill. assist=0 -> "Intelligent RNG" (evita match immediati);
## assist>0 -> "Adaptive RNG" (in piu' favorisce leggermente i colori obiettivo e i raggruppamenti).
## Modifica SOLO le probabilita' delle tessere nuove; non tocca mai quelle presenti.

var assist: float = 0.0
var avoid_match_prob: float = 0.7
var goal_boost: float = 4.0
var cluster_boost: float = 2.0
var board: BoardState = null
var goals: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _init(p_seed: int = 1, p_colors: int = 5, p_assist: float = 0.0, cfg: Dictionary = {}) -> void:
	_rng.seed = p_seed
	color_count = p_colors
	assist = p_assist
	avoid_match_prob = float(cfg.get("avoid_match_prob", 0.7))
	goal_boost = float(cfg.get("goal_boost", 4.0))
	cluster_boost = float(cfg.get("cluster_boost", 2.0))


func bind(p_board: BoardState, p_goals: Dictionary) -> void:
	board = p_board
	goals = p_goals


func weights(cell: Vector2i, avoid: bool) -> Array:
	var w: Array = []
	for c in color_count:
		var x: float = 1.0
		if assist > 0.0:
			if goals.get(c, 0) > 0:
				x *= 1.0 + assist * goal_boost
			if board != null and (board.get_tile(cell + Vector2i(-1, 0)) == c or board.get_tile(cell + Vector2i(0, -1)) == c):
				x *= 1.0 + assist * cluster_boost
		if avoid and board != null and MatchDetector.would_match(board, cell, c):
			x = 0.0
		w.append(x)
	return w


## Probabilita' per colore (per il pannello debug).
func probabilities(cell: Vector2i, avoid: bool = false) -> Array:
	var w: Array = weights(cell, avoid)
	var total: float = 0.0
	for x in w:
		total += x
	if total <= 0.0:
		w = weights(cell, false)
		total = 0.0
		for x in w:
			total += x
	var p: Array = []
	for x in w:
		p.append(x / total)
	return p


func next_tile(cell: Vector2i) -> int:
	var roll: float = _rng.randf()
	var avoid: bool = board != null and roll < avoid_match_prob
	var w: Array = weights(cell, avoid)
	var total: float = 0.0
	for x in w:
		total += x
	if total <= 0.0:
		w = weights(cell, false)
		total = 0.0
		for x in w:
			total += x
	var r: float = _rng.randf() * total
	var acc: float = 0.0
	for c in w.size():
		acc += w[c]
		if r < acc:
			return c
	return w.size() - 1
