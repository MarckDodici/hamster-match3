extends ScreenBase


func build() -> void:
	add_title("Criceti Match")
	add_label("Livello %d" % ctx.profile.highest_unlocked, 46)
	if ctx.rewards.golden_active(ctx.profile):
		add_label("Criceto Dorato attivo!", 34)
	if ctx.profile.win_streak > 0:
		add_label("Serie di vittorie: %d" % ctx.profile.win_streak, 32)
	add_button("Gioca", func() -> void: go("level_map"))
	add_button("Ricompense", func() -> void: go("daily"))
	add_button("Negozio", func() -> void: go("shop"))
	add_button("Inventario", func() -> void: go("inventory"))
	add_button("Storia", func() -> void: go("story"))
	add_button("Personalizza", func() -> void: go("customize"))
	add_button("Profilo", func() -> void: go("profile"))
	add_button("Impostazioni", func() -> void: go("settings"))
	if DevTools.available():
		add_button("Strumenti sviluppo", func() -> void: go("debug"))
