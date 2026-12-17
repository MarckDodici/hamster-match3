extends ScreenBase


func build() -> void:
	var p: PlayerProfile = ctx.profile
	add_title("Inventario")
	var box: VBoxContainer = add_scroll()
	var c1: VBoxContainer = add_card(box, "Power-up")
	var icons := {"bomb": "bomb", "rocket": "rocket", "special": "special", "plane": "plane"}
	for k in UiText.BOOSTER_NAMES:
		add_row(c1, icons.get(k, "star"), UiText.BOOSTER_NAMES[k], "x%d  (serie x%d)" % [int(p.inventory[k]), int(p.streak_items[k])])
	var c2: VBoxContainer = add_card(box, "Gadget rari (max %d)" % int(ctx.rewards.config()["gadgets"]["inventory_cap_per_type"]))
	var gi := {"hammer": "hammer", "row_cleaner": "row", "col_cleaner": "col", "shuffle": "shuffle", "move": "arrows_h"}
	for k in UiText.GADGET_NAMES:
		var r: HBoxContainer = add_row(c2, gi[k], UiText.GADGET_NAMES[k], "x%d" % int(p.gadgets[k]))
		r.get_child(0).modulate = Color(0.45, 0.3, 0.15) if gi[k] in ["shuffle", "arrows_h", "row", "col"] else Color.WHITE
	var c3: VBoxContainer = add_card(box, "Serie di vittorie")
	var sc: Dictionary = ctx.rewards.config()["streak"]
	var step: int = int(sc["repeat_every"])
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 40)
	bar.max_value = step
	bar.value = p.win_streak % step
	bar.show_percentage = false
	c3.add_child(bar)
	add_label("Vittorie consecutive: %d. Bonus ogni %d: +%d mosse, bomba, razzo e criceto speciale." % [p.win_streak, step, int(sc["bonus_moves"])], 30, true, c3)
	if p.bonus_moves > 0:
		add_label("Mosse bonus in attesa: %d" % p.bonus_moves, 30, true, c3)
	var golden: String = "ATTIVO" if ctx.rewards.golden_active(p) else ("perso" if p.golden_lost else "dopo %d vittorie" % int(ctx.rewards.config()["golden"]["total_wins_required"]))
	add_row(c3, "star", "Criceto Dorato", golden)
	if p.golden_lost and not ctx.rewards.golden_active(p):
		add_label("Il Criceto Dorato torna con nuove vittorie.", 28, true, c3)
	add_back()
