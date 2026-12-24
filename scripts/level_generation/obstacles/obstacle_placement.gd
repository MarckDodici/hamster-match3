class_name ObstaclePlacement
extends RefCounted
## Dove mettere gli ostacoli come farebbe un progettista umano: non a caso, ma con uno schema leggibile.
## order() riordina le celle candidate in base allo schema scelto; chi usa il risultato prende le prime N.
##  barrier   - muro davanti al punto di sblocco di un'area bloccata (si scava per aprire il passaggio)
##  cluster   - un unico blocco compatto
##  line      - una fascia (riga o colonna) e le adiacenti
##  frame     - cornice: prima il bordo esterno
##  symmetric - coppie speculari rispetto all'asse verticale
##  checker   - a scacchiera
## Tutto deterministico (usa solo l'rng passato).

const PATTERNS := ["cluster", "line", "frame", "symmetric", "checker"]


## Sceglie lo schema: i livelli facili usano blocchi e fasce, quelli difficili anche cornici e simmetrie.
static func choose_pattern(d: float, rng: RandomNumberGenerator) -> String:
	var w: Array = [
		lerpf(50.0, 20.0, d),  # cluster
		lerpf(30.0, 15.0, d),  # line
		lerpf(10.0, 20.0, d),  # frame
		lerpf(10.0, 25.0, d),  # symmetric
		lerpf(0.0, 20.0, d)]   # checker
	var total: float = 0.0
	for x in w:
		total += float(x)
	var r: float = rng.randf() * total
	for i in w.size():
		r -= float(w[i])
		if r <= 0.0:
			return PATTERNS[i]
	return PATTERNS[0]


## positions: celle libere (Vector2i). gate: punto di sblocco o (-1,-1). Ritorna le stesse celle riordinate.
static func order(positions: Array, rows: Array, gate: Vector2i, d: float, rng: RandomNumberGenerator, pattern: String = "") -> Array:
	if positions.size() <= 1:
		return positions.duplicate()
	var pat: String = pattern
	if pat == "":
		pat = "barrier" if gate.x >= 0 else choose_pattern(d, rng)
	var cols: int = 0
	for r in rows:
		cols = maxi(cols, String(r).length())
	var nrows: int = rows.size()
	var keyed: Array = []
	var anchor: Vector2i = positions[rng.randi_range(0, positions.size() - 1)]
	var band_horizontal: bool = rng.randf() < 0.5
	var band: int = anchor.y if band_horizontal else anchor.x
	for p in positions:
		var cell: Vector2i = p
		var key: float = 0.0
		if pat == "barrier":
			key = float(absi(cell.x - gate.x) + absi(cell.y - gate.y))
		elif pat == "cluster":
			key = float(absi(cell.x - anchor.x) + absi(cell.y - anchor.y))
		elif pat == "line":
			key = float(absi((cell.y if band_horizontal else cell.x) - band))
		elif pat == "frame":
			key = float(mini(mini(cell.x, cols - 1 - cell.x), mini(cell.y, nrows - 1 - cell.y)))
		elif pat == "symmetric":
			# prima le celle piu' vicine ai lati, in coppie specchiate (la cella e il suo opposto hanno la stessa chiave)
			key = float(mini(cell.x, cols - 1 - cell.x)) + float(cell.y) * 0.01
		else: # checker
			key = float((cell.x + cell.y) % 2) * 100.0 + float(cell.y)
		keyed.append([key + rng.randf() * 0.4, cell])
	keyed.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var out: Array = []
	for k in keyed:
		out.append(k[1])
	return out
