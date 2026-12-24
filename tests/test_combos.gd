extends RefCounted
## Combinazioni tra power-up: volanti, razzi, bombe, sfere; spostamento libero dei power-up.


func _pattern(cols: int, rows: int) -> BoardState:
	var b := BoardState.new(cols, rows)
	for y in rows:
		for x in cols:
			b.set_tile(Vector2i(x, y), (x + 2 * y) % 5)
	return b


func _ball(special: int, other: int) -> BoardState:
	# sfera in (0,0), power-up senza colore in (1,0)
	var b: BoardState = _pattern(7, 7)
	b.set_special(Vector2i(0, 0), special)
	b.set_tile(Vector2i(1, 0), BoardState.ANY)
	b.set_special(Vector2i(1, 0), other)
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

	# bomba singola 3x3; bomba + bomba 5x5
	var single: BoardState = _pattern(9, 9)
	t.eq(pm.effect_cells(single, Vector2i(4, 4), SpecialType.BOMB, {}).size(), 9, "bomba singola: 3x3")
	var bb: BoardState = _pattern(9, 9)
	bb.set_special(Vector2i(4, 4), SpecialType.BOMB)
	bb.set_special(Vector2i(4, 5), SpecialType.BOMB)
	var be: Dictionary = pm.swap_effect(bb, Vector2i(4, 4), Vector2i(4, 5), {})
	t.eq(be["info"]["kind"], "bomb_big", "2 bombe: esplosione grande")
	t.eq(int(be["info"]["radius"]), 2, "2 bombe: raggio 2 (5x5)")
	t.eq(be["cells"].size(), 25, "2 bombe: 5x5")

	# razzo + bomba: 3 righe + 3 colonne
	var rb: BoardState = _pattern(7, 7)
	rb.set_special(Vector2i(3, 3), SpecialType.ROCKET_H)
	rb.set_special(Vector2i(3, 4), SpecialType.BOMB)
	var rbe: Dictionary = pm.swap_effect(rb, Vector2i(3, 3), Vector2i(3, 4), {})
	t.eq(rbe["info"]["kind"], "cross3", "razzo + bomba: croce spessa")
	t.eq(rbe["cells"].size(), 7 * 3 + 7 * 3 - 9, "razzo + bomba: 3 righe + 3 colonne")

	# due sfere normali: doppio colore; sfera + dorata impossibile (la dorata sostituisce)
	var c2: BoardState = _pattern(7, 7)
	c2.set_special(Vector2i(0, 0), SpecialType.COLOR_BOMB)
	c2.set_special(Vector2i(1, 0), SpecialType.COLOR_BOMB)
	var ce: Dictionary = pm.swap_effect(c2, Vector2i(0, 0), Vector2i(1, 0), {})
	t.eq(ce["info"]["kind"], "color2", "2 sfere: doppio colore")
	t.eq(ce["stages"], 1, "2 sfere: una sola esplosione")
	var g: BoardState = _pattern(7, 7)
	g.set_special(Vector2i(0, 0), SpecialType.GOLDEN)
	g.set_special(Vector2i(1, 0), SpecialType.GOLDEN)
	var ge: Dictionary = pm.swap_effect(g, Vector2i(0, 0), Vector2i(1, 0), {})
	t.eq(ge["cells"].size(), 49, "2 dorate: tutto il tabellone")
	t.eq(ge["stages"], 2, "2 dorate: due volte")

	# sfera + razzo: le tessere del colore diventano razzi (orientamento casuale riproducibile)
	var sr: Dictionary = pm.swap_effect(_ball(SpecialType.COLOR_BOMB, SpecialType.ROCKET_H), Vector2i(0, 0), Vector2i(1, 0), {}, 5)
	t.eq(sr["info"]["kind"], "transform", "sfera + razzo: trasformazione")
	var conv: Array = sr["info"]["converted"]
	t.check(conv.size() > 0, "sfera + razzo: tessere trasformate")
	var orient: Dictionary = {}
	for cv in conv:
		t.check(cv["special"] == SpecialType.ROCKET_H or cv["special"] == SpecialType.ROCKET_V, "sfera + razzo: ogni tessera e' un razzo")
		orient[cv["special"]] = true
	t.check(orient.size() == 2, "sfera + razzo: orientamenti misti")
	var sr2: Dictionary = pm.swap_effect(_ball(SpecialType.COLOR_BOMB, SpecialType.ROCKET_H), Vector2i(0, 0), Vector2i(1, 0), {}, 5)
	t.eq(sr2["info"]["converted"], conv, "sfera + razzo: stesso risultato a parita' di stato")

	# sfera + bomba: tutte bombe; dorata: due colori
	var sb: Dictionary = pm.swap_effect(_ball(SpecialType.COLOR_BOMB, SpecialType.BOMB), Vector2i(0, 0), Vector2i(1, 0), {})
	var gb: Dictionary = pm.swap_effect(_ball(SpecialType.GOLDEN, SpecialType.BOMB), Vector2i(0, 0), Vector2i(1, 0), {})
	t.check(gb["info"]["converted"].size() > sb["info"]["converted"].size(), "dorata + bomba: due colori")
	for cv in sb["info"]["converted"]:
		t.eq(cv["special"], SpecialType.BOMB, "sfera + bomba: ogni tessera e' una bomba")

	# sfera + volante: ogni volante ha un bersaglio diverso, fuori dalle tessere trasformate
	var sp: Dictionary = pm.swap_effect(_ball(SpecialType.COLOR_BOMB, SpecialType.FLYING), Vector2i(0, 0), Vector2i(1, 0), {}, 3)
	var targets: Dictionary = {}
	var converted_cells: Dictionary = {}
	for cv in sp["info"]["converted"]:
		converted_cells[cv["cell"]] = true
	for cv in sp["info"]["converted"]:
		t.eq(cv["special"], SpecialType.FLYING, "sfera + volante: ogni tessera e' un volante")
		var tg: Vector2i = cv["target"]
		t.check(tg.x >= 0 and not targets.has(tg) and not converted_cells.has(tg), "sfera + volante: bersaglio diverso")
		targets[tg] = true

	# i power-up si spostano liberamente: l'effetto parte dalla destinazione, costo 1 mossa
	var fb: BoardState = TestHelper.board_from([[1, 2, 1, 2], [2, 1, 2, 1], [1, 2, 1, 2], [2, 1, 2, 1]])
	fb.set_tile(Vector2i(0, 0), BoardState.ANY)
	fb.set_special(Vector2i(0, 0), SpecialType.ROCKET_V)
	var eng := GameEngine.new()
	eng.setup(fb, TestHelper.ScriptedSource.new([3, 4, 3, 4, 3, 4, 3, 4]), 5, {9: 1})
	t.check(eng.is_valid_swap(Vector2i(0, 0), Vector2i(1, 0)), "spostamento libero: valido anche senza match")
	var ev: Array = eng.try_swap(Vector2i(0, 0), Vector2i(1, 0))
	t.eq(eng.moves_left, 4, "spostamento libero: una mossa")
	var at: Vector2i = Vector2i(-1, -1)
	for e in ev:
		if e["type"] == "activate":
			at = e["cell"]
			break
	t.eq(at, Vector2i(1, 0), "spostamento libero: l'effetto parte dalla destinazione")

	# il volante punta prima agli ostacoli necessari, poi alle tessere dei colori obiettivo, poi al resto
	var pt: BoardState = _pattern(7, 7)
	pt.set_obstacle(Vector2i(5, 5), ObstacleType.CRATE, 1)
	pt.set_special(Vector2i(0, 0), SpecialType.FLYING)
	var goals_both: Dictionary = {"crate": 1, 2: 6}
	var first: Vector2i = pm._flying_target(pt, {Vector2i(0, 0): true}, goals_both)
	t.eq(first, Vector2i(5, 5), "volante: prima l'ostacolo necessario al livello")
	var only_color: Vector2i = pm._flying_target(pt, {Vector2i(0, 0): true}, {2: 6})
	t.eq(pt.get_tile(only_color), 2, "volante: poi le tessere del colore obiettivo")
	var none_needed: Vector2i = pm._flying_target(pt, {Vector2i(0, 0): true}, {})
	t.check(none_needed.x >= 0, "volante: senza obiettivi colpisce comunque una tessera")
	var used: Dictionary = {Vector2i(0, 0): true, Vector2i(5, 5): true}
	var second: Vector2i = pm._flying_target(pt, used, goals_both)
	t.eq(pt.get_tile(second), 2, "volante: finiti gli ostacoli passa alle tessere obiettivo")
	t.check(pm.target_tier(pt, Vector2i(5, 5), goals_both) == 2 and pm.target_tier(pt, second, goals_both) == 1, "volante: priorita' ostacolo > colore")
