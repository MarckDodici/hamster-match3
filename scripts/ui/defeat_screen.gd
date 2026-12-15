extends ScreenBase


func build() -> void:
	var def: LevelDef = args["def"]
	add_title("Peccato!")
	var mc := CenterContainer.new()
	content.add_child(mc)
	var mascot := TileView.new()
	mascot.custom_minimum_size = Vector2(300, 300)
	mascot.set_tile(3, 0)
	mc.add_child(mascot)
	add_label("Livello %d non superato. Riprova: la griglia iniziale e gli obiettivi sono identici." % def.id, 38)
	var rw: Dictionary = args["outcome"]["reward"]
	if rw.get("streak_lost", false):
		add_label("La serie di vittorie si e' interrotta, ma tutto cio' che hai acquistato resta tuo.", 30)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	add_message()
	var again: Button = add_button("RIPROVA", func() -> void:
		if ctx.economy.can_start_level(ctx.profile, ctx.now()):
			go("gameplay", {"level_id": def.id, "items": []})
		else:
			say("Nessuna vita: attendi il recupero o ricaricale nel negozio."), null, "ButtonGreen")
	again.custom_minimum_size = Vector2(0, 130)
	add_button("Negozio", func() -> void: go("shop"), null, "ButtonGold")
	add_button("Mappa", func() -> void: go("level_map"), null, "ButtonBlue")
