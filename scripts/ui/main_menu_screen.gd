extends ScreenBase
## Menu principale orizzontale: a sinistra logo e mascotte, a destra GIOCA e le sezioni.


func max_content_width() -> int:
	return 0


func build() -> void:
	var root := HBoxContainer.new()
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 40)
	content.add_child(root)

	# --- sinistra: logo + mascotte ---
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	var logo := Label.new()
	logo.text = "CRICETI\nMATCH"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.outline(logo, 96, Color("#fff3c4"), Color("#8a4a12"), 18)
	logo.add_theme_constant_override("line_spacing", -12)
	left.add_child(logo)
	var mc := CenterContainer.new()
	mc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(mc)
	var mascot := TileView.new()
	mascot.custom_minimum_size = Vector2(330, 330)
	mascot.set_tile(1, 0) # la mascotte e' sempre il criceto; il power-up dorato non e' una tessera colorata
	mc.add_child(mascot)
	if ctx.rewards.golden_active(ctx.profile):
		var gl: Label = add_label("Criceto Dorato attivo", 34, true, left)
		UiKit.outline(gl, 34, Color("#ffe27a"), Color("#8a4a12"), 8)
	if is_inside_tree():
		var tw := create_tween().set_loops()
		tw.tween_property(mascot, "scale", Vector2(1.07, 1.07), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mascot, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)

	# --- destra: GIOCA + sezioni ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 18)
	root.add_child(right)
	var play: Button = add_button("GIOCA   Livello %d" % ctx.profile.highest_unlocked, func() -> void: go("level_map"), right, "ButtonGreen")
	play.custom_minimum_size = Vector2(0, 130)
	play.add_theme_font_size_override("font_size", 54)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	right.add_child(grid)
	var daily_ready: bool = ctx.profile.daily_last_day != ctx.today()
	var items: Array = [
		["gift", "Ricompense", "daily", "ButtonRed", daily_ready], ["bag", "Negozio", "shop", "ButtonBlue", false],
		["box", "Inventario", "inventory", "ButtonGold", false], ["book", "Storia", "story", "ButtonGreen", false],
		["palette", "Personalizza", "customize", "ButtonBlue", false], ["user", "Profilo", "profile", "ButtonGold", false],
		["gear", "Impostazioni", "settings", "ButtonGhost", false]]
	for it in items:
		var target: String = it[2]
		var b: Button = UiKit.icon_button(it[0], it[1], func() -> void: go(target), it[3], Vector2(260, 120), it[4])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	if DevTools.available():
		var d: Button = UiKit.icon_button("gear", "Sviluppo", func() -> void: go("debug"), "ButtonGhost", Vector2(260, 120))
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(d)
	var foot: String = "v0.1" + ("   -   acquisti dimostrativi" if ctx.purchases.is_simulated() else "")
	var fl: Label = add_label(foot, 26, true, right)
	fl.modulate = Color(1, 1, 1, 0.8)
