extends ScreenBase


func max_content_width() -> int:
	return 1300


## Nessuno scorrimento: RIPROVA e' sempre visibile.
func wrap_in_scroll() -> bool:
	return false


func build() -> void:
	var def: LevelDef = args["def"]
	var rw: Dictionary = args["outcome"]["reward"]
	add_title("Peccato!")
	var dc: Color = DifficultyPreset.color(ctx.gen.config(), def.preset)
	var dl: Label = add_label("Livello %d  -  %s" % [def.id, DifficultyPreset.display_name(def.preset)], 38)
	UiKit.outline(dl, 38, dc, Color("#3b2410"), 8)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 40)
	content.add_child(row)
	var left := CenterContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var mascot := TileView.new()
	mascot.custom_minimum_size = Vector2(190, 190)
	mascot.set_tile(3, 0)
	left.add_child(mascot)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 14)
	row.add_child(right)
	add_label("Livello non superato. Riprova: griglia iniziale e obiettivi sono identici.", 34, true, right)
	# cosa si e' perso (animato): serie, bonus serie, sfera dorata
	var k: int = 0
	if rw.get("streak_lost", false):
		_lost(right, "Serie di %d vittorie interrotta" % int(rw.get("streak_before", 0)), 0.3 + 0.3 * float(k))
		k += 1
	if rw.get("boost_lost", false):
		_lost(right, "Bonus serie perso", 0.3 + 0.3 * float(k))
		k += 1
	if rw.get("golden_lost", false):
		_lost(right, "Criceto Dorato perso", 0.3 + 0.3 * float(k))
		k += 1
	if k > 0:
		add_label("Ricomincia da zero vittorie: tre di fila riattivano il bonus.", 26, true, right)
	add_message()
	var again: Button = add_button("RIPROVA", func() -> void:
		if ctx.economy.can_start_level(ctx.profile, ctx.now()):
			go("level_map")
		else:
			say("Nessuna vita: attendi il recupero o ricaricale nel negozio."), right, "ButtonGreen")
	again.custom_minimum_size = Vector2(0, 120)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 20)
	content.add_child(btns)
	var shop: Button = add_button("Negozio", func() -> void: go("shop"), btns, "ButtonGold")
	shop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var menu: Button = add_button("Menu", func() -> void: go("main_menu"), btns, "ButtonBlue")
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Perdita evidenziata: compare scuotendosi, in rosso.
func _lost(parent: Node, text: String, delay: float) -> void:
	var l: Label = add_label(text, 38, true, parent)
	UiKit.outline(l, 38, Color("#ff8a80"), Color("#3b2410"), 8)
	if not is_inside_tree():
		return
	l.modulate.a = 0.0
	l.pivot_offset = Vector2(300, 22)
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.2).set_delay(delay)
	for i in 4:
		tw.tween_property(l, "rotation", 0.05 if i % 2 == 0 else -0.05, 0.05)
	tw.tween_property(l, "rotation", 0.0, 0.05)
