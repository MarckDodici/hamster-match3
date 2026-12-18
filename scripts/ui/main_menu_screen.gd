extends ScreenBase
## Menu principale orizzontale: a sinistra logo, mascotte, livello giocatore (XP) e serie di vittorie;
## a destra il pulsante del prossimo livello (bordo del colore della difficolta') e le sezioni.


func max_content_width() -> int:
	return 0


func build() -> void:
	var root := HBoxContainer.new()
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 40)
	content.add_child(root)

	# --- sinistra ---
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	var logo := Label.new()
	logo.text = "CRICETI\nMATCH"
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.outline(logo, 84, Color("#fff3c4"), Color("#8a4a12"), 16)
	logo.add_theme_constant_override("line_spacing", -12)
	left.add_child(logo)
	var mc := CenterContainer.new()
	mc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(mc)
	var mascot := TileView.new()
	mascot.custom_minimum_size = Vector2(240, 240)
	mascot.set_tile(1, 0) # la mascotte e' sempre il criceto
	mc.add_child(mascot)
	if is_inside_tree():
		var tw := create_tween().set_loops()
		tw.tween_property(mascot, "scale", Vector2(1.07, 1.07), 0.9).set_trans(Tween.TRANS_SINE)
		tw.tween_property(mascot, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	_add_xp_bar(left)
	var sp := StreakPanel.new()
	sp.setup(ctx)
	left.add_child(sp)

	# --- destra: prossimo livello + sezioni ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 14)
	root.add_child(right)
	var level: int = ctx.profile.highest_unlocked
	var def: LevelDef = ctx.gen.generate(level)
	var col: Color = DifficultyPreset.color(ctx.gen.config(), def.preset)
	var play: Button = add_button("LIVELLO %d" % level, func() -> void: go("level_map"), right, "ButtonGreen")
	play.custom_minimum_size = Vector2(0, 130)
	play.add_theme_font_size_override("font_size", 58)
	_color_border(play, col)
	var dl: Label = add_label(DifficultyPreset.display_name(def.preset), 30, true, right)
	UiKit.outline(dl, 30, col, Color("#3b2410"), 8)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	right.add_child(grid)
	var daily_ready: bool = ctx.profile.daily_last_day != ctx.today()
	var items: Array = [
		["gift", "Giornaliere", "daily", "ButtonRed", daily_ready], ["crown", "Pass", "pass", "ButtonGold", false],
		["bag", "Negozio", "shop", "ButtonBlue", false], ["box", "Inventario", "inventory", "ButtonGold", false],
		["book", "Storia", "story", "ButtonGreen", false], ["palette", "Personalizza", "customize", "ButtonBlue", false],
		["user", "Profilo", "profile", "ButtonGold", false], ["gear", "Impostazioni", "settings", "ButtonGhost", false]]
	for it in items:
		var target: String = it[2]
		var b: Button = UiKit.icon_button(it[0], it[1], func() -> void: go(target), it[3], Vector2(260, 100), it[4])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
	if DevTools.available():
		var d: Button = UiKit.icon_button("gear", "Sviluppo", func() -> void: go("debug"), "ButtonGhost", Vector2(260, 100))
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(d)
	var foot: String = "v0.1" + ("   -   acquisti dimostrativi" if ctx.purchases.is_simulated() else "")
	var fl: Label = add_label(foot, 24, true, right)
	fl.modulate = Color(1, 1, 1, 0.8)


## Barra XP del livello giocatore: livello attuale, avanzamento e XP mancante al prossimo.
func _add_xp_bar(parent: Node) -> void:
	var info: Dictionary = ctx.economy.xp_info(ctx.profile)
	var card := PanelContainer.new()
	card.theme_type_variation = "PanelDark"
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var l: Label = add_label("Livello giocatore %d" % int(info["level"]), 32, true, v)
	l.add_theme_color_override("font_color", Color.WHITE)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 30)
	bar.max_value = float(info["needed"])
	bar.value = float(info["xp"])
	bar.show_percentage = false
	v.add_child(bar)
	var t: Label = add_label("%d / %d XP  -  ne mancano %d al livello %d" % [int(info["xp"]), int(info["needed"]), int(info["needed"]) - int(info["xp"]), int(info["level"]) + 1], 24, true, v)
	t.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))


## Bordo colorato (difficolta') sul pulsante del livello.
func _color_border(b: Button, col: Color) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#4caf50") if state != "pressed" else Color("#3d8c41")
		sb.set_corner_radius_all(44)
		sb.set_border_width_all(12)
		sb.border_color = col
		sb.set_content_margin_all(16)
		sb.shadow_size = 8
		sb.shadow_color = Color(0, 0, 0, 0.3)
		b.add_theme_stylebox_override(state, sb)
