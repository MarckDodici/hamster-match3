class_name StreakPanel
extends PanelContainer
## Riquadro della serie di vittorie consecutive: contatore, avanzamento al prossimo traguardo e stato
## di bonus serie (da 3 vittorie) e sfera dorata (da 10). Usato nel menu principale, prima della partita e in inventario.


func setup(ctx: GameContext) -> void:
	theme_type_variation = "PanelDark"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p: PlayerProfile = ctx.profile
	var r: RewardManager = ctx.rewards
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	_label(v, "Serie di vittorie: %d" % p.win_streak, 32, Color.WHITE)
	var ms: Dictionary = r.next_milestone(p)
	if int(ms["target"]) > 0:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 26)
		bar.max_value = float(ms["target"])
		bar.value = float(ms["have"])
		bar.show_percentage = false
		v.add_child(bar)
		_label(v, "%s a %d vittorie (ne mancano %d)" % [ms["name"], int(ms["target"]), int(ms["target"]) - int(ms["have"])], 26, Color(1, 1, 1, 0.85))
	if r.golden_active(p):
		_label(v, "Criceto Dorato ATTIVO", 30, Color("#ffe27a"))
	if r.boost_active(p):
		var items: Dictionary = r.start_items(p)
		_label(v, "Bonus serie ATTIVO: +%d mosse, %d razzo, %d sfera" % [r.boost_moves(p), int(items.get("rocket", 0)), int(items.get("special", 0))], 28, Color("#8cf59a"))
		_label(v, "Si perde alla prima sconfitta", 24, Color(1, 1, 1, 0.7))


func _label(parent: Node, text: String, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
