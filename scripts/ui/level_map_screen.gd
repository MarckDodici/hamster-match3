extends ScreenBase

var _scroll: ScrollContainer
var _map: MapView


func build() -> void:
	add_title("Mappa dei livelli")
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(_scroll)
	_map = MapView.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_map)
	_map.setup(ctx.profile)
	_map.level_pressed.connect(_open_prelevel)
	add_message()
	add_back()
	call_deferred("_center")


func _center() -> void:
	_scroll.scroll_vertical = maxi(0, int(_map.node_pos(_map.cur).y - _scroll.size.y * 0.6))


func _open_prelevel(id: int) -> void:
	ctx.play("click")
	if not ctx.economy.can_start_level(ctx.profile, ctx.now()):
		show_overlay("Nessuna vita", "Attendi il recupero oppure ricaricale nel negozio.", [["Vai al negozio", func() -> void: go("shop")], ["Chiudi", close_overlay]])
		return
	var def: LevelDef = ctx.gen.generate(id)
	var picked: Dictionary = {"bomb": false, "rocket": false, "special": false}
	var box: VBoxContainer = show_overlay("Livello %d" % id, "", [])
	var best: int = int(ctx.profile.completed.get(id, {}).get("stars", 0))
	box.add_child(UiKit.stars_row(best, 3, 70.0))
	add_label("Mosse: %d" % def.moves, 40, true, box)
	var goals := HBoxContainer.new()
	goals.alignment = BoxContainer.ALIGNMENT_CENTER
	goals.add_theme_constant_override("separation", 30)
	box.add_child(goals)
	for k in def.goals:
		var item := HBoxContainer.new()
		var icon := TileView.new()
		icon.custom_minimum_size = Vector2(80, 80)
		if typeof(k) == TYPE_INT:
			icon.set_tile(k, 0)
		else:
			icon.set_obstacle(ObstacleType.from_name(k), 1, 0)
		item.add_child(icon)
		add_label("%d" % int(def.goals[k]), 44, false, item)
		goals.add_child(item)
	for kind in ["bomb", "rocket", "special"]:
		var have: int = int(ctx.profile.streak_items[kind]) + int(ctx.profile.inventory[kind])
		if have > 0:
			var cb := CheckBox.new()
			cb.text = "Usa %s (%d)" % [UiText.BOOSTER_NAMES[kind], have]
			cb.add_theme_font_size_override("font_size", 34)
			cb.toggled.connect(func(on: bool) -> void: picked[kind] = on)
			box.add_child(cb)
	if ctx.profile.bonus_moves > 0:
		add_label("Bonus serie: +%d mosse" % ctx.profile.bonus_moves, 34, true, box)
	var play: Button = add_button("GIOCA", func() -> void:
		var items: Array = []
		for k in picked:
			if picked[k]:
				items.append(k)
		go("gameplay", {"level_id": id, "items": items}), box, "ButtonGreen")
	play.custom_minimum_size = Vector2(0, 120)
	add_button("Annulla", close_overlay, box, "ButtonBlue")
