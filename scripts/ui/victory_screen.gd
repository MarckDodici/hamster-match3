extends ScreenBase


func show_top_bar() -> bool:
	return false


func max_content_width() -> int:
	return 1500


func build() -> void:
	var def: LevelDef = args["def"]
	var econ: Dictionary = args["econ"]
	var out: Dictionary = args["outcome"]
	var rw: Dictionary = out["reward"]
	add_title("VITTORIA!")
	var dc: Color = DifficultyPreset.color(ctx.gen.config(), def.preset)
	var dl: Label = add_label("Livello %d  -  %s" % [def.id, DifficultyPreset.display_name(def.preset)], 40)
	UiKit.outline(dl, 40, dc, Color("#3b2410"), 8)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 40)
	content.add_child(row)

	# --- sinistra: una sola stella per livello, con animazione +1 ---
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(left)
	var star := IconView.new("star", 220.0)
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	star.pivot_offset = Vector2(110, 110)
	left.add_child(star)
	var gained: bool = int(out.get("stars_gained", 0)) > 0
	var plus: Label = add_label("+1" if gained else "Stella gia' ottenuta", 64 if gained else 34, true, left)
	UiKit.outline(plus, 64 if gained else 34, Color("#ffd23f"), Color("#3b2410"), 10)
	var tot: Label = add_label("Stelle totali: %d" % ctx.total_stars(), 34, true, left)
	if is_inside_tree():
		star.scale = Vector2.ZERO
		var tw := create_tween()
		tw.tween_property(star, "scale", Vector2(1.3, 1.3), 0.3).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(star, "scale", Vector2.ONE, 0.12)
		plus.modulate.a = 0.0
		tot.modulate.a = 0.0
		var tw2 := create_tween()
		tw2.tween_property(plus, "modulate:a", 1.0, 0.25).set_delay(0.55)
		tw2.tween_property(tot, "modulate:a", 1.0, 0.25)

	# --- destra: monete, XP, serie ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 14)
	row.add_child(right)
	var card: VBoxContainer = add_card(right, "Ricompense")
	var coins: int = int(econ.get("coins", 0))
	var crow: HBoxContainer = add_row(card, "coin", "Monete", "+%d" % coins)
	var cl: Label = crow.get_child(2)
	if is_inside_tree():
		cl.text = "+0"
		create_tween().tween_method(func(v: float) -> void: cl.text = "+%d" % int(v), 0.0, float(coins), 0.9).set_delay(0.4)
	_add_xp(card, econ)
	if rw.get("gadget", "") != "":
		_banner(card, "Gadget raro: %s" % UiText.GADGET_NAMES[rw["gadget"]], Color("#8cf59a"))
	for u in out["unlocks"]:
		_banner(card, "Sbloccato: %s" % str(u).split(":")[1], Color("#8cf59a"))
	if rw.get("boost_unlocked", false):
		_banner(right, "BONUS SERIE ATTIVO! +%d mosse, razzo e sfera a ogni partita" % ctx.rewards.boost_moves(ctx.profile), Color("#8cf59a"))
	if rw.get("golden_unlocked", false):
		_banner(right, "CRICETO DORATO ATTIVO! La sfera diventa dorata", Color("#ffe27a"))
	var sp := StreakPanel.new()
	sp.setup(ctx)
	right.add_child(sp)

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


## Barra XP animata; se si sale di livello si riempie, mostra "LIVELLO N!" e riparte.
func _add_xp(card: Node, econ: Dictionary) -> void:
	var lb: int = int(econ.get("level_before", 1))
	var la: int = int(econ.get("level_after", 1))
	var nb: float = float(maxi(1, int(econ.get("xp_needed_before", 1))))
	var na: float = float(maxi(1, int(econ.get("xp_needed_after", 1))))
	var f0: float = float(econ.get("xp_before", 0)) / nb
	var f1: float = float(econ.get("xp_after", 0)) / na
	var head: HBoxContainer = add_row(card, "user", "Livello giocatore %d" % lb, "+%d XP" % int(econ.get("xp", 0)))
	var hl: Label = head.get_child(1)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 34)
	bar.max_value = 1.0
	bar.show_percentage = false
	bar.value = f0 if is_inside_tree() else f1
	card.add_child(bar)
	if not is_inside_tree():
		return
	var tw := create_tween()
	if la == lb:
		tw.tween_property(bar, "value", f1, 0.8).set_delay(0.7)
	else:
		tw.tween_property(bar, "value", 1.0, 0.5).set_delay(0.7)
		tw.tween_callback(func() -> void:
			hl.text = "LIVELLO %d!" % la
			ctx.play("win")
			bar.value = 0.0)
		tw.tween_property(bar, "value", f1, 0.6)
		if int(econ.get("level_coins", 0)) > 0:
			_banner(card, "Salito di livello: +%d monete" % int(econ["level_coins"]), Color("#ffe27a"))


## Scritta evidenziata con piccola animazione di comparsa.
func _banner(parent: Node, text: String, col: Color) -> void:
	var l: Label = add_label(text, 32, true, parent)
	UiKit.outline(l, 32, col, Color("#3b2410"), 8)
	if is_inside_tree():
		l.modulate.a = 0.0
		l.pivot_offset = Vector2(300, 20)
		l.scale = Vector2(0.6, 0.6)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(l, "modulate:a", 1.0, 0.25).set_delay(1.0)
		tw.tween_property(l, "scale", Vector2.ONE, 0.35).set_delay(1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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
