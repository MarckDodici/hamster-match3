extends RefCounted
## Combinazioni tra power-up: volanti, razzi, bombe, sfere.


func _pattern(cols: int, rows: int) -> BoardState:
	var b := BoardState.new(cols, rows)
	for y in rows:
		for x in cols:
			b.set_tile(Vector2i(x, y), (x + 2 * y) % 5)
	return b


func run(t: TestHelper) -> void:
	var pm := PowerUpManager.new()

	# volante + volante: 3 volanti su 3 bersagli diversi
	var p: BoardState = _pattern(7, 7)
	p.set_special(Vector2i(3, 3), SpecialType.FLYING)
	p.set_special(Vector2i(3, 4), SpecialType.FLYING)
	var pe: Dictionary = pm.swap_effect(p, Vector2i(3, 3), Vector2i(3, 4), {})
	t.eq(pe["info"]["kind"], "planes", "2 volanti: combinazione riconosciuta")
	var flyers: Array = pe["info"]["flyers"]
	t.eq(flyers.size(), 3, "2 volanti: partono 3 volanti")
	var seen: Dictionary = {}
	for f in flyers:
		seen[f] = true
	t.eq(seen.size(), 3, "2 volanti: bersagli tutti diversi")
	t.eq(pe["cells"].size(), 8, "2 volanti: croce (5) + 3 bersagli")

	# razzo + razzo (anche stesso orientamento): riga e colonna intere
	var r: BoardState = _pattern(7, 7)
	r.set_special(Vector2i(3, 3), SpecialType.ROCKET_H)
	r.set_special(Vector2i(3, 4), SpecialType.ROCKET_H)
	var re: Dictionary = pm.swap_effect(r, Vector2i(3, 3), Vector2i(3, 4), {})
	t.eq(re["info"]["kind"], "cross", "2 razzi: croce")
	t.eq(re["cells"].size(), 13, "2 razzi: riga + colonna intere")

	# bomba + bomba: piu' grande di 5x5
	var bb: BoardState = _pattern(9, 9)
	bb.set_special(Vector2i(4, 4), SpecialType.BOMB)
	bb.set_special(Vector2i(4, 5), SpecialType.BOMB)
	var be: Dictionary = pm.swap_effect(bb, Vector2i(4, 4), Vector2i(4, 5), {})
	t.eq(be["info"]["kind"], "bomb_big", "2 bombe: esplosione grande")
	t.check(int(be["info"]["radius"]) >= 3, "2 bombe: raggio almeno 3 (7x7)")
	t.check(be["cells"].size() > 25, "2 bombe: piu' grande di 5x5")

	# due sfere normali: doppio colore
	var c2: BoardState = _pattern(7, 7)
	c2.set_special(Vector2i(0, 0), SpecialType.COLOR_BOMB)
	c2.set_special(Vector2i(1, 0), SpecialType.COLOR_BOMB)
	var ce: Dictionary = pm.swap_effect(c2, Vector2i(0, 0), Vector2i(1, 0), {})
	t.eq(ce["info"]["kind"], "color2", "2 sfere: doppio colore")
	t.eq(ce["stages"], 1, "2 sfere: una sola esplosione")
	var normal: Dictionary = pm.swap_effect(_with_ball(), Vector2i(0, 0), Vector2i(1, 0), {})
	t.check(ce["cells"].size() > normal["cells"].size(), "2 sfere: piu' tessere di una sfera sola")

	# due sfere dorate: tutto, due volte
	var g: BoardState = _pattern(7, 7)
	g.set_special(Vector2i(0, 0), SpecialType.GOLDEN)
	g.set_special(Vector2i(1, 0), SpecialType.GOLDEN)
	var ge: Dictionary = pm.swap_effect(g, Vector2i(0, 0), Vector2i(1, 0), {})
	t.eq(ge["cells"].size(), 49, "2 dorate: tutto il tabellone")
	t.eq(ge["stages"], 2, "2 dorate: due volte")


func _with_ball() -> BoardState:
	var b: BoardState = _pattern(7, 7)
	b.set_special(Vector2i(0, 0), SpecialType.COLOR_BOMB)
	return b
