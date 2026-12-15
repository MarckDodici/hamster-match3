extends ScreenBase


func build() -> void:
	var p: PlayerProfile = ctx.profile
	add_title("Inventario")
	var box: VBoxContainer = add_scroll()
	add_label("Power-up", 42, true, box)
	for k in UiText.BOOSTER_NAMES:
		add_label("%s: %d (serie: %d)" % [UiText.BOOSTER_NAMES[k], int(p.inventory[k]), int(p.streak_items[k])], 36, true, box)
	add_label("Gadget rari (max %d per tipo)" % int(ctx.rewards.config()["gadgets"]["inventory_cap_per_type"]), 42, true, box)
	for k in UiText.GADGET_NAMES:
		add_label("%s: %d" % [UiText.GADGET_NAMES[k], int(p.gadgets[k])], 36, true, box)
	add_label("Serie e bonus", 42, true, box)
	var sc: Dictionary = ctx.rewards.config()["streak"]
	var missing: int = int(sc["wins_required"]) - (p.win_streak % int(sc["repeat_every"]))
	add_label("Vittorie consecutive: %d (prossimo bonus tra %d)" % [p.win_streak, missing], 34, true, box)
	add_label("Mosse bonus in attesa: %d" % p.bonus_moves, 34, true, box)
	var golden: String = "attivo" if ctx.rewards.golden_active(p) else ("perso, torna con nuove vittorie" if p.golden_lost else "dopo %d vittorie totali" % int(ctx.rewards.config()["golden"]["total_wins_required"]))
	add_label("Criceto Dorato: %s" % golden, 34, true, box)
	add_back()
