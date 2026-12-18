extends ScreenBase


func build() -> void:
	var p: PlayerProfile = ctx.profile
	add_title("Inventario")
	var box: VBoxContainer = add_scroll()
	var c1: VBoxContainer = add_card(box, "Power-up")
	var icons := {"bomb": "bomb", "rocket": "rocket", "special": "special", "plane": "plane"}
	for k in UiText.BOOSTER_NAMES:
		add_row(c1, icons.get(k, "star"), UiText.BOOSTER_NAMES[k], "x%d" % int(p.inventory[k]))
	var c2: VBoxContainer = add_card(box, "Gadget rari (max %d)" % int(ctx.rewards.config()["gadgets"]["inventory_cap_per_type"]))
	var gi := {"hammer": "hammer", "row_cleaner": "row", "col_cleaner": "col", "shuffle": "shuffle", "move": "arrows_h"}
	for k in UiText.GADGET_NAMES:
		var r: HBoxContainer = add_row(c2, gi[k], UiText.GADGET_NAMES[k], "x%d" % int(p.gadgets[k]))
		r.get_child(0).modulate = Color(0.45, 0.3, 0.15) if gi[k] in ["shuffle", "arrows_h", "row", "col"] else Color.WHITE
	var sp := StreakPanel.new()
	sp.setup(ctx)
	box.add_child(sp)
	add_back()
