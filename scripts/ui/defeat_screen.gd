extends ScreenBase


func build() -> void:
	var def: LevelDef = args["def"]
	add_title("Livello non superato")
	add_label("Ci riproverai con una griglia identica: la struttura del livello non cambia.", 34)
	var rw: Dictionary = args["outcome"]["reward"]
	if rw.get("streak_lost", false):
		add_label("La serie di vittorie si e' interrotta.", 32)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	add_message()
	add_button("Riprova", func() -> void:
		if ctx.economy.can_start_level(ctx.profile, ctx.now()):
			go("gameplay", {"level_id": def.id, "items": []})
		else:
			say("Nessuna vita: attendi il recupero o ricaricale nel negozio."))
	add_button("Negozio", func() -> void: go("shop"))
	add_button("Mappa", func() -> void: go("level_map", {"page": (def.id - 1) / 10}))
