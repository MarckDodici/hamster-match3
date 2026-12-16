extends ScreenBase


func show_top_bar() -> bool:
	return false


func build() -> void:
	var def: LevelDef = args["def"]
	var stars: int = int(args["outcome"].get("stars", 1))
	add_title("VITTORIA!")
	add_label("Livello %d completato" % def.id, 46)
	var row: HBoxContainer = UiKit.stars_row(stars, 3, 110.0)
	content.add_child(row)
	var i: int = 0
	for ch in row.get_children():
		ch.pivot_offset = ch.custom_minimum_size / 2.0
		if is_inside_tree() and i < stars:
			ch.scale = Vector2.ZERO
			create_tween().tween_property(ch, "scale", Vector2.ONE, 0.35).set_delay(0.3 + 0.28 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1
	var econ: Dictionary = args["econ"]
	var card: VBoxContainer = add_card(null, "Ricompense")
	var coins: int = int(econ.get("coins", 0))
	var cl: Label = add_label("+%d" % coins, 48, true, card)
	if is_inside_tree():
		cl.text = "+0"
		create_tween().tween_method(func(v: float) -> void: cl.text = "+%d" % int(v), 0.0, float(coins), 0.9).set_delay(0.3)
	add_row(card, "coin", "Monete guadagnate")
	var rw: Dictionary = args["outcome"]["reward"]
	if rw.get("streak_bonus", false):
		add_row(card, "gift", "Bonus serie: +%d mosse, bomba, razzo, criceto speciale" % int(ctx.rewards.config()["streak"]["bonus_moves"]))
	if rw.get("golden_unlocked", false):
		add_row(card, "star", "Criceto Dorato sbloccato!")
	if rw.get("gadget", "") != "":
		add_row(card, "hammer", "Gadget raro: %s" % UiText.GADGET_NAMES[rw["gadget"]])
	for u in args["outcome"]["unlocks"]:
		add_row(card, "palette", "Sbloccato: %s" % str(u).split(":")[1])
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 20)
	content.add_child(btns)
	var nxt: Button = add_button("AVANTI", func() -> void: go("level_map"), btns, "ButtonGreen")
	nxt.custom_minimum_size = Vector2(0, 120)
	nxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var menu: Button = add_button("Menu", func() -> void: go("main_menu"), btns, "ButtonBlue")
	menu.custom_minimum_size = Vector2(0, 120)
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_inside_tree():
		_confetti()


func _confetti() -> void:
	var colors: Array = ["#ff6b6b", "#ffd93d", "#6bcb77", "#4d96ff", "#b983ff"]
	var w: float = get_viewport_rect().size.x
	for c in colors:
		var p := CPUParticles2D.new()
		p.position = Vector2(w / 2.0, -20)
		p.one_shot = true
		p.amount = 36
		p.lifetime = 3.2
		p.explosiveness = 0.5
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(w / 2.0 - 20.0, 10)
		p.direction = Vector2.DOWN
		p.spread = 25.0
		p.gravity = Vector2(0, 500)
		p.initial_velocity_min = 200.0
		p.initial_velocity_max = 520.0
		p.scale_amount_min = 6.0
		p.scale_amount_max = 14.0
		p.color = Color(c)
		add_child(p)
		p.emitting = true
