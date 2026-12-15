extends ScreenBase


func build() -> void:
	var res: Dictionary = args
	var def: LevelDef = res["def"]
	add_title("Vittoria!")
	add_label("Livello %d completato" % def.id, 46)
	var econ: Dictionary = res["econ"]
	add_label("Monete guadagnate: %d" % int(econ.get("coins", 0)), 40)
	var rw: Dictionary = res["outcome"]["reward"]
	if rw.get("streak_bonus", false):
		add_label("Bonus serie! +%d mosse, bomba, razzo e criceto speciale" % int(ctx.rewards.config()["streak"]["bonus_moves"]), 36)
	if rw.get("golden_unlocked", false):
		add_label("Criceto Dorato sbloccato!", 40)
	if rw.get("gadget", "") != "":
		add_label("Gadget raro ottenuto: %s" % UiText.GADGET_NAMES[rw["gadget"]], 38)
	for u in res["outcome"]["unlocks"]:
		add_label("Sbloccato: %s" % u.split(":")[1], 34)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	add_button("Livello successivo", func() -> void: go("level_map", {"page": (def.id) / 10}))
	add_button("Menu", func() -> void: go("main_menu"))
