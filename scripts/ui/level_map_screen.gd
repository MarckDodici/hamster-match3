extends ScreenBase
## Prossimo livello: niente mappa. Mostra subito il pannello pre-partita del livello successivo,
## con bordo del colore della difficolta', serie di vittorie e scelta dei booster.

## Booster di inizio livello: id inventario -> [colore tessera, power-up mostrato]
const PRE_BOOSTERS := {
	"bomb": [1, SpecialType.BOMB],
	"rocket": [2, SpecialType.ROCKET_H],
	"plane": [3, SpecialType.FLYING],
	"special": [BoardState.ANY, SpecialType.COLOR_BOMB],
}


func build() -> void:
	_open_prelevel(ctx.profile.highest_unlocked)


func _open_prelevel(id: int) -> void:
	ctx.play("click")
	if not ctx.economy.can_start_level(ctx.profile, ctx.now()):
		show_overlay("Nessuna vita", "Attendi il recupero oppure ricaricale nel negozio.", [["Vai al negozio", func() -> void: go("shop")], ["Menu", func() -> void: go("main_menu")]])
		return
	var def: LevelDef = ctx.gen.generate(id)
	var col: Color = DifficultyPreset.color(ctx.gen.config(), def.preset)
	var picked: Dictionary = {}
	for kind in PRE_BOOSTERS:
		picked[kind] = false
	var box: VBoxContainer = show_overlay("Livello %d" % id, "", [])
	_style_panel(box, col)
	var dl: Label = add_label(DifficultyPreset.display_name(def.preset), 38, true, box)
	UiKit.outline(dl, 38, col, Color("#3b2410"), 8)
	var bonus: int = ctx.rewards.start_level(ctx.profile)
	var mv: String = "Mosse: %d" % def.moves
	if bonus > 0:
		mv += "  (+%d bonus serie)" % bonus
	add_label(mv, 38, true, box)
	var goals := HBoxContainer.new()
	goals.alignment = BoxContainer.ALIGNMENT_CENTER
	goals.add_theme_constant_override("separation", 30)
	box.add_child(goals)
	for k in def.goals:
		var item := HBoxContainer.new()
		var icon := TileView.new()
		icon.custom_minimum_size = Vector2(76, 76)
		if typeof(k) == TYPE_INT:
			icon.set_tile(k, 0)
		else:
			icon.set_obstacle(ObstacleType.from_name(k), 1, 0)
		item.add_child(icon)
		add_label("%d" % int(def.goals[k]), 42, false, item)
		goals.add_child(item)

	var sp := StreakPanel.new()
	sp.setup(ctx)
	box.add_child(sp)

	# booster di inizio livello: attivabili e disattivabili liberamente; i selezionati sono ben evidenti
	add_label("Booster iniziali (tocca per usare o togliere)", 30, true, box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	for kind in PRE_BOOSTERS:
		row.add_child(_booster_button(kind, picked))

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 20)
	box.add_child(btns)
	var play: Button = add_button("GIOCA", func() -> void:
		var items: Array = []
		for k in picked:
			if picked[k]:
				items.append(k)
		go("gameplay", {"level_id": id, "items": items}), btns, "ButtonGreen")
	play.custom_minimum_size = Vector2(0, 120)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back: Button = add_button("Menu", func() -> void: go("main_menu"), btns, "ButtonBlue")
	back.custom_minimum_size = Vector2(0, 120)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Bordo del pannello nel colore della difficolta'.
func _style_panel(box: Control, col: Color) -> void:
	var panel: Node = box.get_parent().get_parent()
	if not (panel is PanelContainer):
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#fff1d0")
	sb.set_corner_radius_all(40)
	sb.set_border_width_all(12)
	sb.border_color = col
	sb.set_content_margin_all(28)
	sb.shadow_size = 18
	sb.shadow_color = Color(0, 0, 0, 0.35)
	panel.add_theme_stylebox_override("panel", sb)


## Pulsante a scelta (toggle): icona, nome, quantita'. Da selezionato diventa verde con "USATO", altrimenti blu.
func _booster_button(kind: String, picked: Dictionary) -> Button:
	var have: int = int(ctx.profile.streak_items[kind]) + int(ctx.profile.inventory[kind])
	var b := Button.new()
	b.toggle_mode = true
	b.theme_type_variation = "ButtonBlue"
	b.custom_minimum_size = Vector2(200, 230)
	b.disabled = have <= 0
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var cfg: Array = PRE_BOOSTERS[kind]
	var icon := TileView.new()
	icon.custom_minimum_size = Vector2(100, 100)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.set_tile(int(cfg[0]), int(cfg[1]))
	v.add_child(icon)
	var nm := Label.new()
	nm.text = UiText.BOOSTER_NAMES[kind]
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 26)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(nm)
	var q := Label.new()
	q.text = "x%d" % have
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", 32)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(q)
	var state := Label.new()
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.add_theme_font_size_override("font_size", 28)
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(state)
	if have <= 0:
		b.modulate = Color(1, 1, 1, 0.55)
	b.pivot_offset = b.custom_minimum_size / 2.0
	b.toggled.connect(func(on: bool) -> void:
		picked[kind] = on
		b.theme_type_variation = "ButtonGreen" if on else "ButtonBlue"
		state.text = "USATO" if on else ""
		ctx.play("click")
		var tw: Tween = b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.1, 1.1) if on else Vector2(0.95, 0.95), 0.08)
		tw.tween_property(b, "scale", Vector2.ONE, 0.1))
	return b
