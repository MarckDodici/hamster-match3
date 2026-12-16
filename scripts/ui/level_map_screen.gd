extends ScreenBase

var _scroll: ScrollContainer
var _map: MapView

## Booster di inizio livello: id inventario -> [colore tessera, power-up mostrato]
const PRE_BOOSTERS := {
	"bomb": [1, SpecialType.BOMB],
	"rocket": [2, SpecialType.ROCKET_H],
	"plane": [3, SpecialType.FLYING],
	"special": [BoardState.ANY, SpecialType.COLOR_BOMB],
}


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
	var picked: Dictionary = {}
	for kind in PRE_BOOSTERS:
		picked[kind] = false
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

	# booster di inizio livello: sempre visibili; quelli non posseduti sono disattivati
	add_label("Booster iniziali", 34, true, box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)
	for kind in PRE_BOOSTERS:
		row.add_child(_booster_button(kind, picked))
	if ctx.profile.bonus_moves > 0:
		add_label("Bonus serie: +%d mosse" % ctx.profile.bonus_moves, 34, true, box)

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
	var cancel: Button = add_button("Annulla", close_overlay, btns, "ButtonBlue")
	cancel.custom_minimum_size = Vector2(0, 120)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Pulsante a scelta (toggle) per un booster di inizio livello: icona, nome e quantita'.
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
	icon.custom_minimum_size = Vector2(110, 110)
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
	q.add_theme_font_size_override("font_size", 36)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(q)
	if have <= 0:
		b.modulate = Color(1, 1, 1, 0.55)
	b.toggled.connect(func(on: bool) -> void:
		picked[kind] = on
		ctx.play("click"))
	return b
