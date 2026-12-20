extends RefCounted
## Booster di inizio livello "plane" (criceto volante), power-up senza colore e compatibilita' dei salvataggi vecchi.


func run(t: TestHelper) -> void:
	var b: BoardState = TestHelper.board_from([
		[1, 2, 1, 2],
		[2, 1, 2, 1],
		[1, 2, 1, 2],
		[2, 1, 2, 1]])
	var placed: Array = StartBoosters.place(b, {"plane": 2, "bomb": 1}, 7, false)
	var planes: int = 0
	var bombs: int = 0
	var colorless: bool = true
	for p in placed:
		if p["special"] == SpecialType.FLYING:
			planes += 1
		if p["special"] == SpecialType.BOMB:
			bombs += 1
		if b.get_tile(p["cell"]) != BoardState.ANY:
			colorless = false
	t.eq(planes, 2, "booster: due volanti piazzati")
	t.eq(bombs, 1, "booster: la bomba resta invariata")
	t.check(colorless, "booster: i power-up non hanno colore")

	# arcobaleno + razzo senza colore: usa il colore piu' comune
	var c: BoardState = TestHelper.board_from([
		[1, 2, 1, 2],
		[2, 1, 2, 1],
		[1, 2, 1, 2],
		[2, 1, 2, 1]])
	c.set_tile(Vector2i(0, 0), BoardState.ANY)
	c.set_special(Vector2i(0, 0), SpecialType.ROCKET_H)
	c.set_tile(Vector2i(1, 0), BoardState.ANY)
	c.set_special(Vector2i(1, 0), SpecialType.COLOR_BOMB)
	var eff: Dictionary = PowerUpManager.new().swap_effect(c, Vector2i(0, 0), Vector2i(1, 0), {})
	t.check(eff["cells"].size() > 2, "arcobaleno + razzo senza colore: effetto su piu' celle")

	var prof := PlayerProfile.new()
	t.check(prof.inventory.has("plane") and prof.streak_items.has("plane"), "profilo: chiave plane presente")
	# salvataggio vecchio senza la chiave plane
	var old := PlayerProfile.from_dict({"inventory": {"bomb": 3, "rocket": 1, "special": 2}})
	t.eq(old.inventory["bomb"], 3, "salvataggio vecchio: bombe conservate")
	t.eq(old.inventory["plane"], 0, "salvataggio vecchio: plane parte da zero")

	var rm := RewardManager.from_files()
	prof.inventory["plane"] = 1
	t.check(rm.use_booster(prof, "plane"), "booster: volante consumato")
	t.check(not rm.use_booster(prof, "plane"), "booster: volante esaurito")
