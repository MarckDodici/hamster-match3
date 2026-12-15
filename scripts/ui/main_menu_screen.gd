extends ScreenBase


func build() -> void:
	var logo := Label.new()
	logo.text = "CRICETI\nMATCH"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.outline(logo, 120, Color("#fff3c4"), Color("#8a4a12"), 22)
	logo.add_theme_constant_override("line_spacing", -14)
	content.add_child(logo)
	var mc := CenterContainer.new()
	mc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(mc)
	var mascot := TileView.new()
	mascot.custom_minimum_size = Vector2(430, 430)
	mascot.set_tile(1, SpecialType.GOLDEN if ctx.rewards.golden_active(ctx.profile) else 0)
	mc.add_child(mascot)
	if is_inside_tree():
		var tw := create_tween().set_loops()
		tw.tween_property(mascot, "scale", Vector2(1.07, 1.07), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mascot, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	var play: Button = add_button("GIOCA   Livello %d" % ctx.profile.highest_unlocked, func() -> void: go("level_map"), null, "ButtonGreen")
	play.custom_minimum_size = Vector2(0, 150)
	play.add_theme_font_size_override("font_size", 60)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	content.add_child(grid)
	var daily_ready: bool = ctx.profile.daily_last_day != ctx.today()
	var items: Array = [
		["gift", "Ricompense", "daily", "ButtonRed", daily_ready], ["bag", "Negozio", "shop", "ButtonBlue", false],
		["box", "Inventario", "inventory", "ButtonGold", false], ["book", "Storia", "story", "ButtonGreen", false],
		["palette", "Personalizza", "customize", "ButtonBlue", false], ["user", "Profilo", "profile", "ButtonGold", false],
		["gear", "Impostazioni", "settings", "ButtonGhost", false]]
	for it in items:
		var target: String = it[2]
		var b: Button = UiKit.icon_button(it[0], it[1], func() -> void: go(target), it[3], Vector2(300, 180), it[4])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	if DevTools.available():
		var d: Button = UiKit.icon_button("gear", "Sviluppo", func() -> void: go("debug"), "ButtonGhost", Vector2(300, 180))
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(d)
	var foot: String = "v0.1" + ("   -   acquisti dimostrativi" if ctx.purchases.is_simulated() else "")
	var fl: Label = add_label(foot, 26)
	fl.modulate = Color(1, 1, 1, 0.8)
